import AnilhaCore
import Foundation

/// Uma conversa com o Waltér guardada neste aparelho: o que a tela mostra (entries) e as
/// mensagens no formato do modelo (history), para continuar de onde parou.
struct ConversaWalter: Codable, Identifiable, Equatable {
    let id: String
    let inicio: Date
    var atualizada: Date
    var titulo: String
    var entries: [ReadRow]
    var history: [ReadRow]
}

/// As conversas do Waltér ficam só neste iPhone, num arquivo por conta, protegido pelo iOS
/// enquanto o aparelho está bloqueado depois de ligar. Não vão para o servidor nem para o
/// backup do iCloud. Saem quando a pessoa apaga, sai da conta ou tira a permissão de saúde.
enum ConversasWalter {
    static let limite = 30

    private static func arquivo(_ dono: String) -> URL? {
        guard dono.range(of: "^[0-9a-f-]{36}$", options: .regularExpression) != nil else { return nil }
        let pasta = URL.applicationSupportDirectory.appending(path: "walter", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        var semBackup = URLResourceValues()
        semBackup.isExcludedFromBackup = true
        var url = pasta
        try? url.setResourceValues(semBackup)
        return pasta.appending(path: "\(dono).json")
    }

    static func ler(_ dono: String) -> [ConversaWalter] {
        guard let url = arquivo(dono), let dados = try? Data(contentsOf: url),
              let lista = try? JSONDecoder().decode([ConversaWalter].self, from: dados) else { return [] }
        return lista.sorted { $0.atualizada > $1.atualizada }
    }

    @discardableResult
    static func gravar(_ lista: [ConversaWalter], dono: String) -> Bool {
        guard let url = arquivo(dono) else { return false }
        let ordenada = Array(lista.sorted { $0.atualizada > $1.atualizada }.prefix(limite))
        guard let dados = try? JSONEncoder().encode(ordenada) else { return false }
        return (try? dados.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])) != nil
    }

    static func apagar(_ dono: String) {
        guard let url = arquivo(dono) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    /// O título na lista: o primeiro pedido, numa linha.
    static func titulo(_ entries: [ReadRow]) -> String {
        let primeiro = entries.first { $0.string("role") == "user" }?.string("text") ?? "Conversa"
        let linha = primeiro.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        return linha.count > 80 ? String(linha.prefix(79)) + "…" : linha
    }
}
