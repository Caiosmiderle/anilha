import AnilhaCore
import SwiftUI
import UIKit

/// As folhas do treino em andamento que o site já tinha (Session.tsx): digitar séries, onde dói,
/// notas e o histórico do exercício.
enum FolhaTreino: Identifiable, Hashable {
    case adicionar
    case digitar(String)          // item
    case dor(String)              // item
    case notaExercicio(String)    // item
    case notaSerie(String)        // série
    case notaTreino
    case historico(String)        // exercício

    var id: String {
        switch self {
        case .adicionar: "adicionar"
        case .digitar(let id): "digitar:\(id)"
        case .dor(let id): "dor:\(id)"
        case .notaExercicio(let id): "nota:\(id)"
        case .notaSerie(let id): "notaSerie:\(id)"
        case .notaTreino: "notaTreino"
        case .historico(let id): "historico:\(id)"
        }
    }
}

/// "6kg 15 15 15 pesado" vira três séries feitas, como no site (quickEntry.ts). Se o texto
/// começa pelo nome de um exercício que não está no treino, ele entra no fim.
struct DigitarSeries: View {
    let conta: ContaStore
    let sessionID: String
    let itemID: String
    let today: String
    @Environment(\.dismiss) private var dismiss
    @State private var texto = ""
    @FocusState private var focado: Bool

    private var exercises: [String: ReadRow] { conta.dados.exercises(catalog: conta.catalogo) }
    private var items: [ReadRow] { Workout.items(conta.dados, sessionID) }
    private var item: ReadRow? { items.first { $0.id == itemID } }
    private var resultado: QuickEntry.Result? {
        let limpo = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpo.isEmpty else { return nil }
        let doTreino = items.compactMap { exercises[$0.string("exercise_id") ?? ""] }
        let resto = exercises.values.filter { !$0.deleted && $0.bool("archived") != true }
            .sorted { ($0.string("name") ?? "") < ($1.string("name") ?? "") }
        return QuickEntry.parse(limpo, current: item.flatMap { exercises[$0.string("exercise_id") ?? ""] }, candidates: doTreino + resto)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("6kg 15 15 15 pesado", text: $texto, axis: .vertical)
                        .lineLimit(1...4).focused($focado).autocorrectionDisabled().textInputAutocapitalization(.never)
                        .submitLabel(.done).onSubmit(salvar)
                        .accessibilityLabel("Séries em texto")
                } footer: {
                    Text("Carga, repetições ou segundos e, se quiser, o esforço (fácil, ok, pesado, no limite). Exemplos: 12,5 kg 3x10 · prancha 40s 3x · 4kg 2x15 aquecimento.")
                }
                if let resultado {
                    Section {
                        if resultado.ok {
                            Label(resultado.preview, systemImage: "checkmark.circle").foregroundStyle(Tema.marcaForte)
                        } else {
                            Label("Não entendi: \(resultado.unknown.isEmpty ? "nenhuma série" : resultado.unknown.joined(separator: ", ")).",
                                  systemImage: "questionmark.circle").foregroundStyle(Tema.perigo)
                        }
                    }
                }
                if let erro = conta.erro { Text(erro).foregroundStyle(Tema.perigo) }
            }
            .navigationTitle("Digitar séries").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Salvar", action: salvar).disabled(resultado?.ok != true) }
            }
            .onAppear { focado = true }
        }
    }

    private func salvar() {
        guard let resultado, resultado.ok else { return }
        var alvo: ReadRow?
        if let id = resultado.exerciseID {
            alvo = items.first { $0.string("exercise_id") == id && $0.string("status") != "skipped" }
            if alvo == nil, let exercise = exercises[id] {
                let novo = Workout.addExercise(conta.dados, session: sessionID, exercise: exercise, today: today)
                guard let novoID = novo.first(where: { $0.table == "session_items" })?.row.id, conta.gravar(novo) else { return }
                alvo = Workout.items(conta.dados, sessionID).first { $0.id == novoID }
            }
        } else { alvo = item }
        guard let alvo else { return }
        let changes = Workout.applyParsed(conta.dados, item: alvo, sets: resultado.sets, now: Date.now.timeIntervalSince1970 * 1000)
        if !changes.isEmpty, conta.gravar(changes) {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            dismiss()
        }
    }
}

/// "Onde dói?": dado de saúde, só aparece com a permissão de saúde ligada.
struct MarcarDor: View {
    let conta: ContaStore
    let itemID: String
    let today: String
    @Environment(\.dismiss) private var dismiss
    private var item: ReadRow? { conta.dados.active("session_items").first { $0.id == itemID } }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Workout.joints, id: \.self) { joint in
                        Button {
                            guard let item else { return }
                            let changes = Workout.markPain(conta.dados, item: item, joint: joint, today: today)
                            if !changes.isEmpty, conta.gravar(changes) { dismiss() }
                        } label: {
                            HStack {
                                Text(joint.prefix(1).uppercased() + joint.dropFirst()).foregroundStyle(Tema.tinta)
                                Spacer()
                                if item?.string("pain_joint") == joint { Image(systemName: "checkmark").foregroundStyle(Tema.marcaForte) }
                            }.frame(minHeight: 44).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } footer: {
                    Text("Nas próximas sessões o Anilha sugere trocar ou cortar o que carrega essa articulação.")
                }
                if let erro = conta.erro { Text(erro).foregroundStyle(Tema.perigo) }
            }
            .navigationTitle("Onde dói?").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } } }
        }
    }
}

/// Nota do exercício, da série ou do treino (vazia apaga).
struct NotaTreinoView: View {
    let titulo: String
    let limite: Int
    let salvar: (String) -> Bool
    @Environment(\.dismiss) private var dismiss
    @State private var texto: String
    @FocusState private var focado: Bool

    init(titulo: String, inicial: String?, limite: Int, salvar: @escaping (String) -> Bool) {
        self.titulo = titulo; self.limite = limite; self.salvar = salvar
        _texto = State(initialValue: inicial ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Como foi, ajuste do banco, pegada", text: $texto, axis: .vertical)
                        .lineLimit(3...8).focused($focado)
                        .onChange(of: texto) { _, novo in if novo.count > limite { texto = String(novo.prefix(limite)) } }
                } footer: { Text("\(texto.count) de \(limite)") }
            }
            .navigationTitle(titulo).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Salvar") { if salvar(texto) { dismiss() } } }
            }
            .onAppear { focado = true }
        }
    }
}

/// O que foi feito nas vezes anteriores, sem sair do treino.
struct HistoricoExercicioTreino: View {
    let conta: ContaStore
    let exerciseID: String
    let sessionID: String
    @Environment(\.dismiss) private var dismiss
    private var lb: Bool { conta.dados.active("profiles").first?.string("unit") == "lb" }

    var body: some View {
        let logs = Array(Workout.logs(conta.dados, exercise: exerciseID, exclude: sessionID, includeDeload: true).reversed().prefix(12))
        let nome = conta.dados.exercises(catalog: conta.catalogo)[exerciseID]?.string("name") ?? "Exercício"
        NavigationStack {
            List {
                if logs.isEmpty {
                    Text("Nenhum treino anterior com este exercício.").foregroundStyle(Tema.tintaSuave)
                }
                ForEach(Array(logs.enumerated()), id: \.offset) { _, log in
                    Section(dataCurta(log.string("local_date") ?? "")) {
                        ForEach(Array(log.array("sets").enumerated()), id: \.offset) { _, set in
                            HStack {
                                Text("\(set.string("kind") == "warmup" ? "Aquec." : "Série") · \(resumoSerie(set, lb: lb))")
                                    .font(.subheadline).monospacedDigit()
                                Spacer()
                                if set.string("kind") == "work", let esforco = QuickEntry.effortLabel(set.number("rir")) {
                                    Text(esforco).font(.caption).foregroundStyle(Tema.tintaSuave)
                                }
                            }
                        }
                    }
                }
                Section {
                    NavigationLink("Como fazer") { ExercicioView(conta: conta, exercicioID: exerciseID) }
                }
            }
            .navigationTitle(nome).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fechar") { dismiss() } } }
        }
    }
}
