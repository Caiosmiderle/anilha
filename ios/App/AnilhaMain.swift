import SwiftUI

/// Conta, treino offline e sincronização com as mesmas RPCs do PWA. Ponto de entrada do Anilha
/// sozinho; o C.A.I. Superapp compila o resto do app sem este arquivo e mostra a `ContaRaiz`.
@main
struct AnilhaApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ModoDemo.solicitado { DemoView(tela: ModoDemo.tela) }
            else { ContaRaiz() }
            #else
            ContaRaiz()
            #endif
        }
    }
}
