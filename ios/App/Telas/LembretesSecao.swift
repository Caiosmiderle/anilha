import AnilhaCore
import SwiftUI
import UIKit

/// Lembretes na aba Você: os mesmos campos do site (`profiles.reminders`), agora entregues por
/// notificação local neste iPhone. Ligar pede a permissão de notificações no próprio toque.
struct LembretesSecao: View {
    let conta: ContaStore
    @State private var salvando = false
    @State private var agendados: Int?
    @State private var negado = false
    @State private var teste: String?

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
            if ligado {
                VStack(alignment: .leading, spacing: 4) {
                    Text(proximo).font(.subheadline)
                    if let agendados {
                        Text(agendados == 1 ? "1 lembrete agendado neste iPhone." : "\(agendados) lembretes agendados neste iPhone.")
                            .font(.caption).foregroundStyle(Tema.tintaSuave)
                    }
                    if negado {
                        Text("As notificações do Anilha estão desligadas nos Ajustes do iPhone.")
                            .font(.caption).foregroundStyle(Tema.perigo)
                    }
                }
            }
            Button {
                Task {
                    teste = await conta.testarNotificacao()
                        ? "Bloqueie o iPhone: o aviso de teste chega em 5 segundos."
                        : "O iPhone não deixou mandar notificações. Confira Ajustes > Notificações > Anilha."
                    await conferir()
                }
            } label: {
                Label("Testar notificação", systemImage: "bell")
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
            Text("Um aviso por dia: no horário escolhido nos dias de academia do plano, ou na véspera de corrida. Dia com treino já feito não recebe aviso. O treino em andamento aparece na tela bloqueada. Vale também para o site.")
        }
        .task(id: lembretes) { await conferir() }
        .alert("Teste de notificação", isPresented: Binding(get: { teste != nil }, set: { if !$0 { teste = nil } })) {
            Button("OK") { teste = nil }
        } message: { Text(teste ?? "") }
    }

    /// "Próximo: quarta, 02/12, às 05:30. Hoje tem Ficha B às 18:00."
    private var proximo: String {
        guard let r = conta.proximosLembretes().first else {
            return "Nenhum lembrete nos próximos 14 dias. O plano precisa ter dia de academia ou de corrida."
        }
        let partes = r.date.split(separator: "-").compactMap { Int($0) }
        var c = DateComponents(); c.year = partes.first; c.month = partes.dropFirst().first; c.day = partes.last
        let dia = Calendar.current.date(from: c).map {
            $0.formatted(.dateTime.weekday(.wide).day().month(.twoDigits).locale(Locale(identifier: "pt_BR")))
        } ?? r.date
        return "Próximo: \(dia), às \(String(format: "%02d:%02d", r.hour, r.minute)). \(r.body)"
    }

    private func conferir() async {
        // Dá tempo de o agendamento (em fila) terminar antes de contar.
        try? await Task.sleep(for: .milliseconds(400))
        agendados = await LembretesLocais.agendados()
        negado = await LembretesLocais.permissao() == .denied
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
