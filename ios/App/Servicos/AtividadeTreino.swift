import ActivityKit
import AnilhaCore
import Foundation

/// Live Activity do treino em andamento, sem push (a conta gratuita não tem APNs): o `ContaStore`
/// chama `sincronizar` depois de cada gravação ou pull. Começa com o treino ativo, atualiza quando
/// a série ou o descanso mudam e termina quando não há mais treino ativo (concluído, descartado,
/// apagado em outro aparelho ou saída da conta). Sem a extensão instalada, nada aparece e o treino segue.
@MainActor
final class AtividadeTreino {
    /// Quanto o cartão de "Treino concluído" fica na tela bloqueada.
    static let resumoFinal: TimeInterval = 10 * 60

    private var ultimo: TreinoAoVivoAtributos.ContentState?
    private var sessao: String?

    func sincronizar(_ snapshot: LiveWorkoutSnapshot?, concluida: (String) -> Bool) {
        guard let snapshot else { encerrar(concluida: sessao.map(concluida) ?? false); return }
        let estado = Self.estado(snapshot)
        let atividades = Activity<TreinoAoVivoAtributos>.activities
        // Outra sessão (o app foi fechado no meio de um treino descartado em outro aparelho): some a velha.
        // Só ids atravessam para as tarefas: o objeto `Activity` não é Sendable.
        let velhas = atividades.filter { $0.attributes.sessaoID != snapshot.sessionID }.map(\.id)
        if !velhas.isEmpty { Self.terminar(velhas, conteudo: nil, politica: .immediate) }
        if let atual = atividades.first(where: { $0.attributes.sessaoID == snapshot.sessionID }) {
            sessao = snapshot.sessionID
            guard estado != ultimo else { return }
            ultimo = estado
            let conteudo = ActivityContent(state: estado, staleDate: estado.fimDescanso)
            let id = atual.id
            Task.detached {
                for a in Activity<TreinoAoVivoAtributos>.activities where a.id == id { await a.update(conteudo) }
            }
            return
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        do {
            _ = try Activity.request(
                attributes: TreinoAoVivoAtributos(titulo: snapshot.title, sessaoID: snapshot.sessionID),
                content: ActivityContent(state: estado, staleDate: estado.fimDescanso))
            sessao = snapshot.sessionID
            ultimo = estado
        } catch {
            // Live Activities desligadas, limite do sistema ou extensão removida na instalação.
        }
    }

    /// O próximo `sincronizar` reenvia o estado mesmo sem mudança (o botão da tela bloqueada espera resposta).
    func forcar() { ultimo = nil }

    /// Concluído: fica o resumo por alguns minutos. Descartado ou conta encerrada: some na hora.
    func encerrar(concluida: Bool = false) {
        let final = ultimo.map { estado -> TreinoAoVivoAtributos.ContentState in
            var fim = estado
            fim.concluido = true
            fim.inicioDescanso = nil
            fim.fimDescanso = nil
            fim.exercicio = nil
            fim.serieID = nil
            fim.serie = nil
            fim.alvo = nil
            return fim
        }
        sessao = nil
        ultimo = nil
        let ids = Activity<TreinoAoVivoAtributos>.activities.map(\.id)
        guard !ids.isEmpty else { return }
        if concluida, let final {
            Self.terminar(ids, conteudo: ActivityContent(state: final, staleDate: nil), politica: .after(.now + Self.resumoFinal))
        } else {
            Self.terminar(ids, conteudo: nil, politica: .immediate)
        }
    }

    private static func terminar(_ ids: [String], conteudo: ActivityContent<TreinoAoVivoAtributos.ContentState>?,
                                 politica: ActivityUIDismissalPolicy) {
        Task.detached {
            for a in Activity<TreinoAoVivoAtributos>.activities where ids.contains(a.id) {
                await a.end(conteudo, dismissalPolicy: politica)
            }
        }
    }

    static func estado(_ s: LiveWorkoutSnapshot) -> TreinoAoVivoAtributos.ContentState {
        TreinoAoVivoAtributos.ContentState(
            exercicio: s.exercise, serieID: s.setID, serie: s.setLine, alvo: s.target,
            inicioDescanso: s.restStart.map { Date(timeIntervalSince1970: $0 / 1000) },
            fimDescanso: s.restEnd.map { Date(timeIntervalSince1970: $0 / 1000) },
            feitas: s.done, total: s.total, concluido: false)
    }
}
