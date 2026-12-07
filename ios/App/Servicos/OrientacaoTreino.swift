import UIKit

/// O Anilha é feito para o iPhone em pé. Na tela do treino ele também pode ficar deitado (no banco,
/// no suporte): `ExecucaoTreino` libera ao abrir e devolve ao fechar. Quem responde ao iOS é o
/// delegate do app (`AnilhaMain.swift` sozinho; no C.A.I., o do casco pela `AnilhaEntrada`).
@MainActor
enum OrientacaoTreino {
    private(set) static var mascara: UIInterfaceOrientationMask = .portrait

    static func treinoAberto(_ aberto: Bool) {
        let nova: UIInterfaceOrientationMask = aberto ? .allButUpsideDown : .portrait
        guard nova != mascara else { return }
        mascara = nova
        for case let cena as UIWindowScene in UIApplication.shared.connectedScenes {
            cena.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            if !aberto { cena.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait)) { _ in } }
        }
    }
}
