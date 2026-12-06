import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// Sem `@main` (fica em AnilhaWidgetsMain.swift): o C.A.I. Superapp junta esta Live Activity
/// com as dos outros apps numa extensão só.
struct AnilhaWidgets: WidgetBundle {
    var body: some Widget {
        TreinoAoVivo()
    }
}

/// --brand-500 do Harbor UI, o mesmo azul do app.
private let marca = Color(red: 0x00 / 255, green: 0x99 / 255, blue: 0xFF / 255)

/// Live Activity do treino de academia: exercício, série X de Y, carga e repetições alvo e o
/// descanso contando sozinho. Tela bloqueada e Dynamic Island (compacta, expandida e mínima).
/// O fim do descanso chega como "conteúdo velho" (`staleDate` = fim do descanso): o app está
/// dormindo nessa hora, e a tela troca o cronômetro por "Hora da série" sem precisar de push.
struct TreinoAoVivo: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TreinoAoVivoAtributos.self) { contexto in
            TelaBloqueada(contexto: contexto)
                .activityBackgroundTint(Color.black.opacity(0.85))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { contexto in
            let estado = contexto.state
            let descanso = Descanso(estado: estado, velho: contexto.isStale)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label(estado.concluido ? "Concluído" : descanso.ativo ? "Descanso" : "Agora",
                              systemImage: "dumbbell.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(marca)
                        Text(estado.exercicio ?? contexto.attributes.titulo)
                            .font(.headline)
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(estado.feitas) de \(estado.total)")
                            .font(.headline)
                            .monospacedDigit()
                        Text(estado.total == 1 ? "série" : "séries")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        if descanso.ativo {
                            descanso.contador
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                            descanso.barra
                        }
                        Text(linhaSerie(estado, velho: contexto.isStale))
                            .font(.subheadline)
                            .monospacedDigit()
                            .lineLimit(1)
                            .foregroundStyle(descanso.ativo ? .secondary : .primary)
                        BotaoSerieFeita(estado: estado)
                    }
                }
            } compactLeading: {
                Image(systemName: "dumbbell.fill").foregroundStyle(marca)
            } compactTrailing: {
                if descanso.ativo {
                    descanso.contador
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: 48)
                } else {
                    Text("\(estado.feitas)/\(estado.total)")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                }
            } minimal: {
                if descanso.ativo {
                    descanso.contador
                        .font(.caption2.weight(.semibold))
                        .frame(maxWidth: 40)
                } else {
                    Image(systemName: "dumbbell.fill").foregroundStyle(marca)
                }
            }
            .keylineTint(marca)
        }
    }
}

/// "Série 2 de 4 · 40 kg x 10", com "Próxima:" no descanso e o resumo no fim.
private func linhaSerie(_ estado: TreinoAoVivoAtributos.ContentState, velho: Bool) -> String {
    if estado.concluido { return "Treino concluído · \(estado.feitas) \(estado.feitas == 1 ? "série feita" : "séries feitas")" }
    guard let serie = estado.serie else { return "Tudo registrado. Conclua o treino no app." }
    let alvo = estado.alvo.map { " · \($0)" } ?? ""
    return Descanso(estado: estado, velho: velho).ativo ? "Próxima: \(serie)\(alvo)" : "\(serie)\(alvo)"
}

/// Descanso em andamento: cronômetro e barra que andam sozinhos até o fim.
private struct Descanso {
    let inicio: Date
    let fim: Date
    let ativo: Bool

    init(estado: TreinoAoVivoAtributos.ContentState, velho: Bool) {
        fim = estado.fimDescanso ?? .distantPast
        inicio = min(estado.inicioDescanso ?? fim, fim)
        ativo = !estado.concluido && !velho && estado.fimDescanso != nil && fim > .now
    }

    var contador: some View {
        Text(timerInterval: inicio...max(fim, inicio), countsDown: true)
            .monospacedDigit()
            .multilineTextAlignment(.center)
    }

    var barra: some View {
        ProgressView(timerInterval: inicio...max(fim, inicio), countsDown: true) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .tint(marca)
    }
}

/// Registra a série mostrada sem abrir o app (o intent roda no app em segundo plano). Só aparece
/// com carga e repetições definidas; sem elas, a série precisa ser anotada no app.
struct BotaoSerieFeita: View {
    let estado: TreinoAoVivoAtributos.ContentState

    var body: some View {
        if !estado.concluido, let id = estado.serieID, estado.alvo != nil {
            Button(intent: SerieFeitaIntent(serieID: id)) {
                Label("Série feita", systemImage: "checkmark")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(marca)
            .accessibilityHint(estado.alvo.map { "Registra \($0)" } ?? "")
        }
    }
}

struct TelaBloqueada: View {
    let contexto: ActivityViewContext<TreinoAoVivoAtributos>

    var body: some View {
        let estado = contexto.state
        let descanso = Descanso(estado: estado, velho: contexto.isStale)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(contexto.attributes.titulo, systemImage: "dumbbell.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                Text("\(estado.feitas) de \(estado.total) \(estado.total == 1 ? "série" : "séries")")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(titulo(estado, descanso: descanso))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(marca)
                    Text(estado.concluido ? "Bom treino!" : estado.exercicio ?? "Tudo registrado")
                        .font(.title3.weight(.bold))
                        .lineLimit(1)
                    Text(linhaSerie(estado, velho: contexto.isStale))
                        .font(.subheadline)
                        .monospacedDigit()
                        .lineLimit(1)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                if descanso.ativo {
                    descanso.contador
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .frame(maxWidth: 130, alignment: .trailing)
                }
            }
            if descanso.ativo {
                descanso.barra
            } else if estado.total > 0 {
                ProgressView(value: Double(min(estado.feitas, estado.total)), total: Double(estado.total))
                    .tint(marca)
            }
            BotaoSerieFeita(estado: estado)
        }
        .foregroundStyle(.white)
        .padding(16)
    }

    private func titulo(_ estado: TreinoAoVivoAtributos.ContentState, descanso: Descanso) -> String {
        if estado.concluido { return "Treino concluído" }
        if descanso.ativo { return "Descanso" }
        if estado.fimDescanso != nil { return "Hora da série" }
        return estado.serie == nil ? "Treino em andamento" : "Agora"
    }
}
