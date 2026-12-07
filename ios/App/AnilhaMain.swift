import SwiftUI
import UIKit

/// Conta, treino offline e sincronização com as mesmas RPCs do PWA. Ponto de entrada do Anilha
/// sozinho; o C.A.I. Superapp compila o resto do app sem este arquivo e mostra a `ContaRaiz`.
@main
struct AnilhaApp: App {
    @UIApplicationDelegateAdaptor(AnilhaDelegate.self) private var delegado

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

/// Em pé, ou também deitado com a tela do treino aberta (OrientacaoTreino).
final class AnilhaDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        MainActor.assumeIsolated { OrientacaoTreino.mascara }
    }
}
