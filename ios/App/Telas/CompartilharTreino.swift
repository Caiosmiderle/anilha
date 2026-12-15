import AnilhaCore
import SwiftUI

/// Compartilhar treino, como ShareCardSheet no site: a imagem do treino no tamanho de story
/// (1080 x 1920), com a prévia e o menu de compartilhar do iOS. Só nomes e números do treino.
struct CompartilharTreino: View {
    let card: ShareCard
    @Environment(\.dismiss) private var dismiss
    @State private var imagem: UIImage?

    var body: some View {
        NavigationStack {
            VStack(spacing: Tema.Espaco.e4) {
                if let imagem {
                    Image(uiImage: imagem).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .shadow(color: .black.opacity(0.18), radius: 16, y: 6)
                        .accessibilityLabel("Prévia da imagem do treino \(card.title)")
                    ShareLink(item: Image(uiImage: imagem),
                              preview: SharePreview(card.title, image: Image(uiImage: imagem))) {
                        Label("Compartilhar imagem", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.principalAnilha)
                    Text("Vai só o treino: exercícios, séries e recordes. Nada do corpo, dor ou notas.")
                        .font(.footnote).foregroundStyle(Tema.tintaSuave).multilineTextAlignment(.center)
                } else {
                    ProgressView("Montando a imagem")
                }
            }
            .padding(Tema.Espaco.e5)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { FundoAnilha() }
            .navigationTitle("Compartilhar treino").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fechar") { dismiss() } } }
        }
        .task {
            let renderer = ImageRenderer(content: CartaoTreinoImagem(card: card).environment(\.colorScheme, .light))
            renderer.scale = 1
            renderer.proposedSize = ProposedViewSize(width: CartaoTreinoImagem.largura, height: CartaoTreinoImagem.altura)
            imagem = renderer.uiImage
        }
    }
}

/// A imagem em si, desenhada em pontos que valem pixels (scale 1): as mesmas medidas do canvas
/// de src/lib/shareCardImage.ts.
struct CartaoTreinoImagem: View {
    static let largura: CGFloat = 1080
    static let altura: CGFloat = 1920
    let card: ShareCard
    private let x: CGFloat = 72
    private let marca = Color(red: 0, green: 0x99 / 255, blue: 1)
    private let marcaEscura = Color(red: 0, green: 0x6B / 255, blue: 0xB3 / 255)
    private let tinta = Color(red: 0x16 / 255, green: 0x17 / 255, blue: 0x1A / 255)
    private let apagada = Color(red: 0x62 / 255, green: 0x63 / 255, blue: 0x6A / 255)
    private let linha = Color(red: 0xE9 / 255, green: 0xE9 / 255, blue: 0xEC / 255)
    private let manteiga = Color(red: 0xFD / 255, green: 0xE8 / 255, blue: 0x8A / 255)

    /// "Ficha A: Peito e tríceps" vira a linha de cima e o nome.
    private var partes: (linha: String, titulo: String) {
        if let r = card.title.range(of: "^Ficha [A-Z]: ", options: .regularExpression) {
            return ("\(card.date) · \(card.title[r].dropLast(2))", String(card.title[r.upperBound...]))
        }
        return (card.date, card.title)
    }
    private var numeros: [(String, String)] {
        var saida: [(String, String)] = []
        if let d = card.duration { saida.append((d, "de treino")) }
        saida.append(("\(card.workSets)", card.workSets == 1 ? "série" : "séries"))
        if let v = card.volume { saida.append((v, "levantados")) }
        return saida
    }
    /// Com recordes, cabem menos exercícios: o resto vira "e mais N".
    private var lista: (itens: [ShareCard.Exercise], mais: Int) {
        let cabem = card.records.isEmpty ? 9 : max(1, 9 - min(3, card.records.count) - 2)
        var itens = card.exercises, mais = card.more
        if itens.count + (mais > 0 ? 1 : 0) > cabem {
            let fica = max(1, cabem - 1)
            mais += itens.count - fica
            itens = Array(itens.prefix(fica))
        }
        return (itens, mais)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 26) {
                ZStack {
                    RoundedRectangle(cornerRadius: 26).fill(.white)
                    AnelAnilha().stroke(marca, style: StrokeStyle(lineWidth: 9, lineCap: .round)).frame(width: 55, height: 55)
                    Circle().fill(marca).frame(width: 19, height: 19)
                }.frame(width: 92, height: 92)
                Text("Anilha").font(.system(size: 58, weight: .bold)).foregroundStyle(.white)
            }
            .padding(.top, 110)
            Spacer(minLength: 60)
            VStack(alignment: .leading, spacing: 40) {
                VStack(alignment: .leading, spacing: 18) {
                    Text(partes.linha).font(.system(size: 46, weight: .medium)).foregroundStyle(.white.opacity(0.92))
                    Text(partes.titulo).font(.system(size: 92, weight: .heavy)).foregroundStyle(.white)
                        .lineLimit(2).minimumScaleFactor(0.6)
                }
                .padding(.bottom, 24)
                HStack(spacing: 0) {
                    ForEach(Array(numeros.enumerated()), id: \.offset) { i, n in
                        if i > 0 { Rectangle().fill(linha).frame(width: 2, height: 124) }
                        VStack(spacing: 14) {
                            Text(n.0).font(.system(size: 72, weight: .heavy)).foregroundStyle(tinta)
                                .lineLimit(1).minimumScaleFactor(0.4)
                            Text(n.1).font(.system(size: 34, weight: .medium)).foregroundStyle(apagada)
                        }
                        .frame(maxWidth: .infinity).padding(.horizontal, 36)
                    }
                }
                .frame(height: 220).background(.white, in: RoundedRectangle(cornerRadius: 44))
                if !lista.itens.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Array(lista.itens.enumerated()), id: \.offset) { i, e in
                            HStack(spacing: 32) {
                                Text(e.name).font(.system(size: 40, weight: .medium)).foregroundStyle(tinta).lineLimit(1)
                                Spacer(minLength: 0)
                                Text(e.best).font(.system(size: 40, weight: .bold)).foregroundStyle(marcaEscura).lineLimit(1)
                                    .fixedSize()
                            }
                            .frame(height: 92)
                            if i < lista.itens.count - 1 || lista.mais > 0 { Rectangle().fill(linha).frame(height: 2) }
                        }
                        if lista.mais > 0 {
                            Text("e mais \(lista.mais) \(lista.mais == 1 ? "exercício" : "exercícios")")
                                .font(.system(size: 36, weight: .medium)).foregroundStyle(apagada)
                                .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
                        }
                    }
                    .padding(.horizontal, 48).padding(.vertical, 40)
                    .background(.white, in: RoundedRectangle(cornerRadius: 44))
                }
                if !card.records.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("\(card.records.count) \(card.records.count == 1 ? "recorde" : "recordes") neste treino")
                            .font(.system(size: 46, weight: .heavy))
                        ForEach(Array(card.records.prefix(3).enumerated()), id: \.offset) { _, r in
                            Text(r).font(.system(size: 36, weight: .medium)).lineLimit(1)
                        }
                    }
                    .foregroundStyle(tinta)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 48).padding(.vertical, 40)
                    .background(manteiga, in: RoundedRectangle(cornerRadius: 44))
                }
            }
            Spacer(minLength: 60)
            Text("Registrado no Anilha").font(.system(size: 38, weight: .semibold)).foregroundStyle(.white.opacity(0.92))
                .frame(maxWidth: .infinity).padding(.bottom, 70)
        }
        .padding(.horizontal, x)
        .frame(width: Self.largura, height: Self.altura)
        .background(LinearGradient(colors: [Color(red: 0, green: 0x87 / 255, blue: 0xE1 / 255),
                                            Color(red: 0, green: 0x4F / 255, blue: 0x86 / 255)],
                                   startPoint: .top, endPoint: .bottom))
    }
}

/// O anel do logo, aberto em cima à esquerda (de -90° a 210°).
private struct AnelAnilha: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: min(rect.width, rect.height) / 2,
                 startAngle: .degrees(-90), endAngle: .degrees(210), clockwise: false)
        return p
    }
}
