import AnilhaCore
import SwiftUI
import UIKit

/// Registrar ou editar um cardio, como o RunSheet do site: tipo, dia, tempo, distância (quando o
/// esporte tem), tipo da corrida, esforço e nota. Grava na tabela `runs` pelo cache do iPhone.
struct FolhaCardio: View {
    let conta: ContaStore
    /// Cardio a editar; nil registra um novo.
    var existente: ReadRow?
    let fechar: () -> Void

    @AppStorage("anilha.ultimoCardio") private var ultimo = "corrida"
    @State private var tipo = "corrida"
    @State private var dia = Date.now
    @State private var tempo = ""
    @State private var distancia = ""
    @State private var tipoCorrida = "leve"
    @State private var esforco = 0
    @State private var nota = ""
    @State private var erro: String?
    @State private var apagar = false
    @State private var pronto = false

    private var kind: Cardio.Kind { Cardio.kind(tipo) }

    var body: some View {
        Form {
            Section {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                    ForEach(Cardio.kinds) { k in
                        Button { tipo = k.id } label: {
                            VStack(spacing: 4) {
                                Image(systemName: k.symbol).font(.title3)
                                Text(k.label).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                            }
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .foregroundStyle(tipo == k.id ? Color.white : Tema.marcaForte)
                            .background(tipo == k.id ? Tema.acao : Tema.marcaFundo, in: RoundedRectangle(cornerRadius: Tema.Raio.lg))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(k.label)
                        .accessibilityAddTraits(tipo == k.id ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
            }
            Section {
                DatePicker("Dia", selection: $dia, in: ...Date.now, displayedComponents: .date)
                LabeledContent("Tempo") {
                    TextField("45 ou 45:30", text: $tempo).multilineTextAlignment(.trailing).keyboardType(.numbersAndPunctuation)
                }
                if let unidade = kind.distance {
                    LabeledContent(kind.id == "corrida" ? "Distância (km)" : "Distância (\(unidade), opcional)") {
                        TextField(unidade == "m" ? "1500" : "5,0", text: $distancia).multilineTextAlignment(.trailing).keyboardType(.decimalPad)
                    }
                }
                if kind.id == "corrida" {
                    Picker("Tipo", selection: $tipoCorrida) {
                        ForEach(Cardio.runTypes, id: \.0) { Text($0.1).tag($0.0) }
                    }.pickerStyle(.segmented)
                }
            }
            Section("Esforço") {
                Picker("Esforço", selection: $esforco) {
                    Text("Não informar").tag(0)
                    ForEach(1...10, id: \.self) { n in Text("\(n) · \(rotuloEsforco(n))").tag(n) }
                }
            }
            Section("Nota") {
                TextField("Opcional", text: $nota, axis: .vertical).lineLimit(1...4)
            }
            if let erro { Text(erro).foregroundStyle(Tema.perigo) }
            Section {
                Button(existente == nil ? "Salvar \(kind.noun)" : "Salvar alterações") { salvar() }
                    .buttonStyle(.principalAnilha).frame(maxWidth: .infinity, minHeight: 44)
                if existente != nil {
                    Button("Apagar \(Cardio.kind(Cardio.activity(existente!)).noun)", role: .destructive) { apagar = true }
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
        }
        .navigationTitle(existente == nil ? "Registrar cardio" : "Editar cardio").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { fechar() } } }
        .confirmationDialog("Apagar este cardio?", isPresented: $apagar, titleVisibility: .visible) {
            Button("Apagar", role: .destructive) { remover() }
            Button("Manter", role: .cancel) {}
        } message: {
            Text("Some do histórico, da semana e dos recordes em todos os aparelhos.")
        }
        .onAppear(perform: preencher)
    }

    private func preencher() {
        guard !pronto else { return }
        pronto = true
        guard let r = existente else { tipo = Cardio.kinds.contains { $0.id == ultimo } ? ultimo : "corrida"; return }
        tipo = Cardio.activity(r)
        if let d = r.string("local_date"), let data = Self.formato.date(from: d) { dia = data }
        let s = Int(r.number("duration_sec") ?? 0)
        tempo = s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s % 3600 / 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
        if let km = r.number("distance_km") {
            distancia = Cardio.kind(tipo).distance == "m" ? "\(Int((km * 1000).rounded()))"
                : km.formatted(.number.precision(.fractionLength(0...2)).locale(Locale(identifier: "pt_BR")).grouping(.never))
        }
        tipoCorrida = r.string("run_type") ?? "leve"
        esforco = Int(r.number("rpe") ?? 0)
        nota = r.string("note") ?? ""
    }

    private func salvar() {
        erro = nil
        guard let segundos = Cardio.parseDuration(tempo) else { erro = Cardio.Problem.duration.errorDescription; return }
        var km: Double?
        let texto = distancia.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        if kind.distance != nil, !texto.isEmpty {
            guard let v = Double(texto), v > 0 else { erro = Cardio.Problem.distance.errorDescription; return }
            km = kind.distance == "m" ? v / 1000 : v
        }
        do {
            let changes = try Cardio.save(conta.dados, .init(id: existente?.id, localDate: Self.formato.string(from: dia), activity: tipo,
                                                             distanceKm: km, durationSec: segundos, runType: tipoCorrida,
                                                             rpe: esforco == 0 ? nil : esforco, note: nota))
            if conta.gravar(changes) {
                ultimo = tipo
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                fechar()
            } else { erro = conta.erro }
        } catch { erro = error.localizedDescription }
    }

    private func remover() {
        guard let existente else { return }
        do {
            if conta.gravar(try Cardio.delete(conta.dados, run: existente)) { fechar() } else { erro = conta.erro }
        } catch { erro = error.localizedDescription }
    }

    private func rotuloEsforco(_ n: Int) -> String {
        switch n { case 1...3: "fácil"; case 4...6: "moderado"; case 7...8: "pesado"; default: "no limite" }
    }

    private static let formato: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX"); f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = .current; f.dateFormat = "yyyy-MM-dd"
        return f
    }()
}
