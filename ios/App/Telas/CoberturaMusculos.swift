import AnilhaCore
import SwiftUI

/// "Músculos da ficha", como no site: barra por músculo dentro de cada região trabalhada;
/// o músculo dessa região que fica sem nenhuma série aparece em destaque.
struct CoberturaMusculos: View {
    let regioes: [MuscleCoverage.Region]

    var body: some View {
        let maximo = max(1, regioes.flatMap { $0.muscles.map(\.sets) }.max() ?? 1)
        VStack(alignment: .leading, spacing: 14) {
            Text("Séries por músculo. Quando o músculo só ajuda, conta meia série.")
                .font(.footnote).foregroundStyle(Tema.tintaSuave)
            ForEach(regioes, id: \.id) { regiao in
                VStack(alignment: .leading, spacing: 8) {
                    Text(regiao.label).font(.subheadline.weight(.semibold)).accessibilityAddTraits(.isHeader)
                    ForEach(regiao.muscles, id: \.muscle) { m in
                        linha(m, maximo: maximo)
                    }
                }
            }
        }
        .padding(.vertical, 6)
    }

    private func linha(_ m: MuscleCoverage.Share, maximo: Double) -> some View {
        let nome = MuscleCoverage.labels[m.muscle] ?? m.muscle
        let vazio = m.sets == 0
        let valor = vazio ? "sem trabalho"
            : "\(m.sets.formatted(.number.precision(.fractionLength(0...1)))) \(m.sets == 1 ? "série" : "séries")"
        return HStack(spacing: 10) {
            Text(nome).font(.subheadline).foregroundStyle(vazio ? Tema.perigo : Tema.tinta)
                .frame(width: 128, alignment: .leading).lineLimit(2).minimumScaleFactor(0.8)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Tema.sutil)
                    Capsule().fill(Tema.marca).frame(width: geo.size.width * m.sets / maximo)
                }
            }
            .frame(height: 8).accessibilityHidden(true)
            Text(valor).font(.footnote.weight(vazio ? .semibold : .regular)).monospacedDigit()
                .foregroundStyle(vazio ? Tema.perigo : Tema.tintaSuave).fixedSize()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(nome): \(valor)")
    }
}

/// "Ombro posterior, ajuda trapézio": o detalhe que o grupo sozinho não mostra.
func descricaoMusculos(_ exercicio: ReadRow?) -> String? {
    guard let exercicio else { return nil }
    func lista(_ key: String) -> [String] {
        guard case .array(let a) = exercicio.fields[key] else { return [] }
        return a.compactMap { if case .string(let s) = $0 { return MuscleCoverage.labels[s] ?? s }; return nil }
    }
    let principais = lista("muscles"), ajuda = lista("secondary_muscles").filter { !principais.contains($0) }
    guard !principais.isEmpty else { return nil }
    let texto = principais.joined(separator: " e ")
    return ajuda.isEmpty ? texto : "\(texto); ajuda \(ajuda.map { $0.lowercased() }.joined(separator: ", "))"
}
