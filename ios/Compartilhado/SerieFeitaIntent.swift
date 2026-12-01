import AppIntents
import Foundation

/// Botão "Série feita" da Live Activity. Um `LiveActivityIntent` roda no processo do app (que o
/// iPhone acorda em segundo plano, sem abrir a tela), então registra a série e atualiza a tela
/// bloqueada sem push. Compilado também na extensão, que só precisa do tipo para o botão.
struct SerieFeitaIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Série feita"
    static let openAppWhenRun = false

    @Parameter(title: "Série")
    var serieID: String

    init() {}

    init(serieID: String) {
        self.serieID = serieID
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if ANILHA_APP
        await ContaStore.compartilhada.registrarPelaTelaBloqueada(serieID)
        #endif
        return .result()
    }
}
