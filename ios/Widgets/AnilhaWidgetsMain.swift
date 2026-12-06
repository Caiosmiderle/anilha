import SwiftUI
import WidgetKit

/// Ponto de entrada da extensão do Anilha sozinho. O C.A.I. Superapp usa `AnilhaWidgets`
/// dentro do próprio pacote de widgets.
@main
struct AnilhaWidgetsMain: WidgetBundle {
    var body: some Widget {
        AnilhaWidgets().body
    }
}
