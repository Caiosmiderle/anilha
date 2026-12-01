import AnilhaCore
import Foundation
import UserNotifications

/// Lembretes de treino locais (o iPhone nativo não recebe o web push do `send-reminders`).
/// `TrainingReminders` calcula os próximos 14 dias a partir do plano; aqui eles viram
/// `UNCalendarNotificationTrigger` com data e hora, reagendados quando a lista muda
/// (plano novo, treino feito, dia trocado para descanso, horário mudado, outra conta).
@MainActor
final class LembretesLocais {
    private var assinatura: String?
    private var fila: Task<Void, Never>?

    /// `lista` nil limpa tudo (saída da conta).
    func agendar(_ lista: [TrainingReminder]?) {
        let nova = (lista ?? []).map { "\($0.id)|\($0.hour):\($0.minute)|\($0.body)" }.joined(separator: "\n")
        guard nova != assinatura else { return }
        assinatura = nova
        let anterior = fila
        fila = Task {
            await anterior?.value
            let center = UNUserNotificationCenter.current()
            // Os ids são o prefixo e a data: limpa uma faixa folgada em volta de hoje, sem ler os pendentes.
            let hoje = LocalDay.today()
            let antigos = (-3..<(TrainingReminders.window + 14)).map { TrainingReminders.prefix + LocalDay.add(hoje, $0) }
            center.removePendingNotificationRequests(withIdentifiers: antigos)
            guard let lista, !lista.isEmpty else { return }
            let settings = await center.notificationSettings()
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
                // Sem permissão ainda: tenta de novo na próxima mudança, depois do pedido.
                assinatura = nil
                return
            }
            for lembrete in lista {
                let content = UNMutableNotificationContent()
                content.title = lembrete.title
                content.body = lembrete.body
                content.sound = .default
                content.threadIdentifier = "anilha-lembretes"
                var quando = DateComponents()
                let partes = lembrete.date.split(separator: "-").compactMap { Int($0) }
                guard partes.count == 3 else { continue }
                quando.year = partes[0]; quando.month = partes[1]; quando.day = partes[2]
                quando.hour = lembrete.hour; quando.minute = lembrete.minute
                let trigger = UNCalendarNotificationTrigger(dateMatching: quando, repeats: false)
                try? await center.add(UNNotificationRequest(identifier: lembrete.id, content: content, trigger: trigger))
            }
        }
    }

    /// Depois de um pedido de permissão: força o próximo `agendar` a gravar de novo.
    func esquecer() { assinatura = nil }

    /// Quantos lembretes de treino estão na fila do iPhone (para conferir na aba Você).
    nonisolated static func agendados() async -> Int {
        let pendentes = await UNUserNotificationCenter.current().pendingNotificationRequests()
        return pendentes.filter { $0.identifier.hasPrefix(TrainingReminders.prefix) }.count
    }

    nonisolated static func permissao() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    /// Notificação de teste em 5 segundos: dá tempo de bloquear o iPhone e ver se chega.
    nonisolated static func testar() async -> Bool {
        let content = UNMutableNotificationContent()
        content.title = "Teste do Anilha"
        content.body = "As notificações estão chegando. Os lembretes de treino vêm assim."
        content.sound = .default
        let request = UNNotificationRequest(identifier: "anilha-teste", content: content,
                                            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false))
        do { try await UNUserNotificationCenter.current().add(request); return true } catch { return false }
    }
}
