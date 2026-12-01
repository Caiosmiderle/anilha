import AnilhaCore
import SwiftUI
import UIKit

/// Lembretes na aba Você: os mesmos campos do site (`profiles.reminders`), agora entregues por
/// notificação local neste iPhone. Ligar pede a permissão de notificações no próprio toque.
struct LembretesSecao: View {
    let conta: ContaStore
    @State private var salvando = false

    private var lembretes: ReadRow { conta.lembreteTreino }
    private var ligado: Bool { lembretes.bool("enabled") == true }
    private var descansoLigado: Bool { lembretes.bool("rest") != false }

    var body: some View {
        Section {
            Toggle(isOn: Binding(get: { ligado }, set: { novo in salvar(["enabled": .bool(novo)]) })) {
                Label("Lembrete de treino", systemImage: "alarm")
            }
            .disabled(salvando)
            if ligado {
                DatePicker("Dia de academia", selection: Binding(
                    get: { Self.data(lembretes.string("gym_time"), padrao: "05:30") },
                    set: { nova in salvar(["gym_time": .string(Self.texto(nova))]) }),
                    displayedComponents: .hourAndMinute)
                DatePicker("Véspera de corrida", selection: Binding(
                    get: { Self.data(lembretes.string("run_eve_time"), padrao: "21:00") },
                    set: { nova in salvar(["run_eve_time": .string(Self.texto(nova))]) }),
                    displayedComponents: .hourAndMinute)
            }
            Toggle(isOn: Binding(get: { descansoLigado }, set: { novo in salvar(["rest": .bool(novo)]) })) {
                Label("Aviso do fim do descanso", systemImage: "bell.badge")
            }
            .disabled(salvando)
            if let ajustes = URL(string: UIApplication.openNotificationSettingsURLString) {
                Link(destination: ajustes) {
                    Label("Notificações e Atividades ao Vivo", systemImage: "gear")
                }
            }
        } header: {
            Text("Lembretes")
        } footer: {
            Text("Um aviso por dia: no horário escolhido nos dias de academia do plano, ou na véspera de corrida. O treino em andamento aparece na tela bloqueada. Vale também para o site.")
        }
    }

    private func salvar(_ mudancas: [String: JSONValue]) {
        guard !salvando else { return }
        salvando = true
        Task {
            _ = await conta.salvarLembretes(mudancas)
            salvando = false
        }
    }

    static func data(_ texto: String?, padrao: String) -> Date {
        let partes = (texto ?? padrao).split(separator: ":").compactMap { Int($0) }
        let h = partes.count >= 2 ? partes[0] : 5, m = partes.count >= 2 ? partes[1] : 30
        return Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: .now) ?? .now
    }

    static func texto(_ data: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: data)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
}
