import ActivityKit
import Foundation

/// Dados da Live Activity do treino de academia (tela bloqueada e Dynamic Island), compartilhados
/// entre o app e a extensão. Sem push: o app inicia ao começar a ficha, atualiza a cada série ou
/// descanso e encerra ao concluir ou descartar; o descanso conta sozinho com `Text(timerInterval:)`.
struct TreinoAoVivoAtributos: ActivityAttributes, Sendable {
    struct ContentState: Codable, Hashable, Sendable {
        /// Exercício da próxima série; nil quando tudo foi registrado.
        var exercicio: String?
        /// Série que o botão "Série feita" registra.
        var serieID: String?
        /// "Série 2 de 4" ou "Aquecimento 1 de 2".
        var serie: String?
        /// "40 kg x 10", "45 s" ou "12 repetições".
        var alvo: String?
        var inicioDescanso: Date?
        var fimDescanso: Date?
        var feitas: Int
        var total: Int
        /// Treino concluído: o cartão fica alguns minutos com o resumo e some.
        var concluido: Bool
    }

    var titulo: String
    var sessaoID: String
}
