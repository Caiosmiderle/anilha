import AnilhaCore
import SwiftUI

struct HistoryEntry: Identifiable {
    let id: String
    let date: String
    let order: Double
    let title: String
    let detail: String
    let corrida: Bool
    let concluido: Bool
    let grupo: String?
    static func entries(_ data: ReadData) -> [HistoryEntry] {
        let sessions = data.active("sessions").map { row in
            HistoryEntry(id: "session:\(row.id)", date: row.string("local_date") ?? "",
                order: row.number("started_at") ?? 0,
                title: row.string("title") ?? nomeSplit(row.string("split_key")),
                detail: resumoHistorico(row, data: data),
                corrida: false, concluido: row.string("status") == "done",
                grupo: ["sky": "costas", "peach": "peito", "lime": "pernas", "lavender": "ombros", "pink": "bracos"][Planning.splits.first { $0.id == row.string("split_key") }?.pastel ?? ""])
        }
        let runs = data.active("runs").map { row in
            let source = row.string("source") == "crunning" ? " do CRUNNING" : row.string("strava_id") != nil ? " do Strava" : ""
            let title = Cardio.name(row) + source
            return HistoryEntry(id: "run:\(row.id)", date: row.string("local_date") ?? "",
                order: 0, title: title,
                detail: resumoCardio(row), corrida: true, concluido: true, grupo: nil)
        }
        return (sessions + runs).sorted {
            if $0.date != $1.date { return $0.date > $1.date }
            if $0.order != $1.order { return $0.order > $1.order }
            if $0.corrida != $1.corrida { return !$0.corrida }
            return $0.id < $1.id
        }
    }
}

struct HistoricoView: View {
    let conta: ContaStore
    let today: String
    @State private var parte: String
    init(conta: ContaStore, parteInicial: String = "Treinos", today: String = LocalDay.today()) {
        self.conta = conta; self.today = today
        _parte = State(initialValue: parteInicial)
    }
    private var entries: [HistoryEntry] { HistoryEntry.entries(conta.dados).filter(\.concluido) }
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                CabecalhoAnilha(titulo: "Histórico", selo: "Seus registros", icone: "clock")
                Text("O que foi feito, o que evoluiu e como andam as semanas.").foregroundStyle(Tema.tintaSuave)
                Picker("Seção do histórico", selection: $parte) {
                    ForEach(["Treinos", "Progresso", "Semanas", "Corpo"], id: \.self) { Text($0).tag($0) }
                }.pickerStyle(.segmented)
                StatusSyncView(conta: conta)
                switch parte {
                case "Progresso": ProgressoHistorico(conta: conta, today: today)
                case "Semanas": SemanasHistorico(conta: conta, today: today)
                case "Corpo": CorpoHistorico(conta: conta, today: today)
                default: treinos
                }
            }.padding(20)
        }
        .background { FundoAnilha() }
        .navigationTitle("Histórico").navigationBarTitleDisplayMode(.inline).semTituloNaBarra().refreshable { await conta.atualizar() }
    }
    @ViewBuilder private var treinos: some View {
        if entries.isEmpty { Text("Nenhum treino registrado ainda.").foregroundStyle(Tema.tintaSuave) }
        else {
            // The integrated Calendário (done and planned, strength and runs) replaces the
            // done-only month grid that used to sit here.
            NavigationLink { CalendarioView(conta: conta, today: today) } label: {
                Label("Ver no calendário", systemImage: "calendar").frame(maxWidth: .infinity, minHeight: 44)
            }.buttonStyle(.glass)
            ForEach(Array(Set(entries.map { History.weekStart($0.date) })).sorted(by: >), id: \.self) { week in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Semana de \(historicoDia(week))").font(.headline)
                        Spacer()
                        EstadoSemana(report: History.weekReport(conta.dados, day: week, today: today))
                    }
                    VStack(spacing: 0) {
                        ForEach(entries.filter { History.weekStart($0.date) == week }) { entry in
                            linha(entry)
                            Divider()
                        }
                    }.padding(.horizontal, 16).cartao()
                }
            }
        }
    }
    @ViewBuilder private func linha(_ entry: HistoryEntry) -> some View {
        if entry.corrida {
            NavigationLink { DetalheCardioHistorico(conta: conta, entry: entry) } label: { HistoricoLinha(entry: entry) }.buttonStyle(.plain)
        } else {
            Button { conta.sessaoAberta = String(entry.id.dropFirst("session:".count)) } label: { HistoricoLinha(entry: entry) }.buttonStyle(.plain)
        }
    }
}

private struct DetalheCardioHistorico: View {
    let conta: ContaStore
    let entry: HistoryEntry
    @State private var editar = false
    @Environment(\.dismiss) private var voltar
    /// A linha de agora (some depois de apagada); as do CRUNNING se editam no CRUNNING.
    private var linha: ReadRow? { conta.dados.active("runs").first { "run:\($0.id)" == entry.id } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HistoricoLinha(entry: entry).padding(20).cartao()
                if let nota = linha?.string("note") { Text(nota).foregroundStyle(Tema.tintaSuave) }
                if linha?.string("source") == "crunning" {
                    Text("Veio do CRUNNING: para mudar, edite a corrida por lá.").font(.footnote).foregroundStyle(Tema.tintaSuave)
                }
            }.padding(20)
        }
        .background { FundoAnilha() }.navigationTitle(entry.title)
        .toolbar {
            if let linha, linha.string("source") != "crunning" {
                ToolbarItem(placement: .primaryAction) { Button("Editar") { editar = true } }
            }
        }
        .sheet(isPresented: $editar) {
            NavigationStack { FolhaCardio(conta: conta, existente: linha) { editar = false } }.tint(Tema.acao)
        }
        .onChange(of: linha == nil) { _, sumiu in if sumiu { voltar() } }
    }
}

func historicoDia(_ day: String) -> String { "\(day.suffix(2))/\(day.dropFirst(5).prefix(2))" }
func historicoNumero(_ value: Double) -> String {
    let n = floor(value * 10 + 0.5) / 10
    return n.formatted(.number.locale(Locale(identifier: "pt_BR")).precision(.fractionLength(0...1)))
}
func historicoCarga(_ kg: Double, unit: String) -> String {
    let value = kg * (unit == "lb" ? 2.2046226218 : 1)
    return "\(historicoNumero(floor(value * 2 + 0.5) / 2)) \(unit)"
}
private func duracaoHistorico(_ seconds: Double) -> String {
    let s = max(0, Int(floor(seconds + 0.5)))
    if s < 60 { return "\(s) s" }
    let h = s / 3600, m = Int(floor(Double(s % 3600) / 60 + 0.5))
    return h == 0 ? "\(m) min" : String(format: "%dh%02d", h, m)
}
private func resumoHistorico(_ row: ReadRow, data: ReadData) -> String {
    if row.string("status") != "done" { return "Treino em andamento" }
    if row.string("detail") == "summary" { return "Registro resumido" }
    let items = data.active("session_items").filter { $0.string("session_id") == row.id }
    let done = items.filter { $0.string("status") == "done" }.count
    let work = data.active("sets").filter { $0.string("session_id") == row.id && $0.string("kind") == "work" && $0.number("completed_at") != nil }.count
    let skipped = items.filter { $0.string("status") == "skipped" }.count
    let time = row.number("ended_at").map { duracaoHistorico(floor(($0 - (row.number("started_at") ?? 0)) / 1000 + 0.5)) + " · " } ?? ""
    return "\(time)\(done) \(done == 1 ? "exercício" : "exercícios") · \(work) \(work == 1 ? "série" : "séries")" + (skipped > 0 ? " · \(skipped) \(skipped == 1 ? "pulado" : "pulados")" : "")
}
private func resumoCardio(_ row: ReadRow) -> String {
    let activity = row.string("activity") ?? "corrida", km = row.number("distance_km") ?? 0, sec = row.number("duration_sec") ?? 0
    var parts: [String] = []
    if km > 0 {
        parts.append(["natacao", "remo"].contains(activity) ? "\(Int(floor(km * 1000 + 0.5)).formatted(.number.locale(Locale(identifier: "pt_BR")))) m" : "\(historicoNumero(km)) km")
    }
    parts.append(duracaoHistorico(sec))
    if km > 0 && sec > 0 {
        if activity == "bike" { parts.append("\(historicoNumero(km / (sec / 3600))) km/h") }
        else if ["corrida", "caminhada", "natacao", "remo"].contains(activity) {
            let pace = Int(floor(sec / (km * (activity == "natacao" ? 10 : activity == "remo" ? 2 : 1)) + 0.5))
            let label = activity == "natacao" ? "100 m" : activity == "remo" ? "500 m" : "km"
            parts.append(String(format: "%d:%02d /%@", pace / 60, pace % 60, label))
        }
    }
    return parts.joined(separator: " · ")
}

struct HistoricoLinha: View {
    let entry: HistoryEntry
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            DiscoExercicio(grupo: entry.grupo, icone: entry.corrida ? "figure.run" : "dumbbell")
            VStack(alignment: .leading, spacing: 5) {
                Text(entry.title).font(.headline)
                Text(dataRegistroHistorico(entry.date)).font(.subheadline).monospacedDigit().foregroundStyle(Tema.tintaSuave)
                Text(entry.detail).font(.subheadline).foregroundStyle(Tema.tintaSuave)
            }
        }
        .padding(.vertical, 10).frame(minHeight: 44).accessibilityElement(children: .combine)
    }
}

private func dataRegistroHistorico(_ day: String) -> String {
    let formato = DateFormatter()
    formato.locale = Locale(identifier: "pt_BR"); formato.dateFormat = "yyyy-MM-dd"
    guard let date = formato.date(from: day) else { return day }
    formato.dateFormat = "EEE, dd/MM"
    return formato.string(from: date)
}

func dataCurta(_ dia: String) -> String {
    if dia == LocalDay.today() { return "hoje" }
    let formato = DateFormatter()
    formato.locale = Locale(identifier: "pt_BR")
    formato.dateFormat = "yyyy-MM-dd"
    guard let data = formato.date(from: dia) else { return dia }
    formato.dateFormat = "EEE, dd/MM"
    return formato.string(from: data)
}
