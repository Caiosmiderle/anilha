import Foundation

/// quickEntry.ts parseQuickEntry: "6kg 15 15 15 pesado", "prancha 40s 3x", "12,5 kg 3x10",
/// "4kg 2x15 aquecimento". Determinístico, sem rede, as mesmas regras do site.
public enum QuickEntry {
    public struct ParsedSet: Equatable, Sendable {
        public var kind: String
        public var load_kg: Double?
        public var reps: Double?
        public var seconds: Double?
        public var rir: Double?
    }

    public struct Result: Equatable, Sendable {
        public let ok: Bool
        public let text: String
        public let exerciseID: String?
        public let exerciseName: String?
        public let sets: [ParsedSet]
        public let unknown: [String]
        public let preview: String
    }

    /// Palavras de esforço, as mais longas primeiro. Valores em RIR.
    static let effortWords: [(String, Double)] = [
        ("muita dificuldade", 0), ("muito pesado", 0), ("no limite", 0), ("ate a falha", 0), ("limite", 0),
        ("falha", 0), ("dificil", 1), ("pesado", 1), ("puxado", 1), ("tranquilo", 3), ("facil", 3), ("leve", 3),
        ("ok", 2), ("normal", 2), ("bom", 2),
    ]
    static let warmupWords: Set<String> = ["aquecimento", "aquec", "aq", "warmup"]
    static let filler: Set<String> = ["de", "com", "e", "x", "series", "serie", "reps", "rep", "repeticoes", "na", "no", "a"]

    /// format.ts normalizeText: sem acento, minúsculo, sem espaço nas pontas.
    public static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func replacing(_ text: String, _ pattern: String, _ template: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        return regex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template)
    }

    /// Grupos da expressão inteira (âncoras ^$ no padrão), ou nil.
    private static func groups(_ pattern: String, _ text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (0..<match.numberOfRanges).map { i in
            Range(match.range(at: i), in: text).map { String(text[$0]) } ?? ""
        }
    }

    static func tokenize(_ text: String) -> [String] {
        var prepared = normalize(text)
        prepared = replacing(prepared, #"(\d),(\d)"#, "$1.$2")
        prepared = replacing(prepared, #"[;|/]"#, " ")
        prepared = prepared.replacingOccurrences(of: ",", with: " ")
        prepared = replacing(prepared, #"(\d+)\s*x\s*(\d)"#, "$1x $2")
        return prepared.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    }

    static func matchExercise(_ words: [String], current: ReadRow?, candidates: [ReadRow]) -> ReadRow? {
        guard !words.isEmpty else { return nil }
        let query = words.joined(separator: " ")
        let pool = (current.map { [$0] } ?? []) + candidates
        let scored = pool.enumerated().compactMap { index, e -> (ReadRow, Int, Int)? in
            let name = normalize(e.string("name") ?? "")
            let all = words.allSatisfy { name.contains($0) }
            let score = (all ? 2 : 0) + (name.hasPrefix(query) ? 1 : 0) + (name == query ? 2 : 0)
            return score >= 2 ? (e, index, score) : nil
        }.sorted { $0.2 == $1.2 ? $0.1 < $1.1 : $0.2 > $1.2 }
        return scored.first?.0
    }

    public static func parse(_ text: String, current: ReadRow? = nil, candidates: [ReadRow] = []) -> Result {
        let tokens = tokenize(text)
        var unknown: [String] = [], nameWords: [String] = []
        var load: Double?, count: Int?
        var kind = "work"
        var values: [(reps: Double?, seconds: Double?, rir: Double?)] = []
        var pendingRir: Double?
        var explicitRirNext = false
        func setRir(_ value: Double) {
            if values.isEmpty { pendingRir = value } else { values[values.count - 1].rir = value }
        }
        func isNumber(_ t: String) -> Bool { groups(#"^\d+(?:\.\d+)?$"#, t) != nil }
        func isInteger(_ t: String) -> Bool { groups(#"^\d+$"#, t) != nil }

        var i = 0
        while i < tokens.count {
            defer { i += 1 }
            let t = tokens[i]
            let next = i + 1 < tokens.count ? tokens[i + 1] : nil
            if explicitRirNext {
                explicitRirNext = false
                if let n = Int(t), (0...5).contains(n), isInteger(t) { setRir(Double(n)); continue }
                unknown.append(t); continue
            }
            let two = next.map { "\(t) \($0)" } ?? ""
            if let effort = effortWords.first(where: { $0.0 == two }) {
                i += 1; setRir(effort.1); continue
            }
            if let effort = effortWords.first(where: { $0.0 == t }) { setRir(effort.1); continue }
            if t == "rir" { explicitRirNext = true; continue }
            if let m = groups(#"^rir(\d)$"#, t), let n = Double(m[1]) { setRir(n); continue }
            if warmupWords.contains(t) { kind = "warmup"; continue }

            if let m = groups(#"^(\d+(?:\.\d+)?)(kg|kgs|quilos?)$"#, t) { load = Double(m[1]); continue }
            if isNumber(t), next == "kg" || next == "kgs" { load = Double(t); i += 1; continue }
            if let m = groups(#"^(\d+(?:\.\d+)?)(lb|lbs|libras?)$"#, t), let v = Double(m[1]) { load = v / Progression.lbPerKg; continue }
            if isNumber(t), next == "lb" || next == "lbs", let v = Double(t) { load = v / Progression.lbPerKg; i += 1; continue }
            if let m = groups(#"^(\d+)(s|seg|segs|segundos?)$"#, t) { values.append((nil, Double(m[1]), nil)); continue }
            if isInteger(t), next == "s" || next == "seg" || next == "segundos" { values.append((nil, Double(t), nil)); i += 1; continue }
            if let m = groups(#"^(\d+)x$"#, t) ?? groups(#"^x(\d+)$"#, t) { count = Int(m[1]); continue }
            if isInteger(t) { values.append((Double(t), nil, nil)); continue }
            if filler.contains(t) { continue }
            if groups(#"^[a-z]+$"#, t) != nil, values.isEmpty, load == nil, count == nil { nameWords.append(t); continue }
            unknown.append(t)
        }

        let matched = matchExercise(nameWords, current: current, candidates: candidates)
        if !nameWords.isEmpty && matched == nil { unknown.insert(contentsOf: nameWords, at: 0) }
        let exercise = matched ?? current
        let measure = exercise?.string("measure") ?? "weight_reps"
        if let pendingRir, !values.isEmpty, values[values.count - 1].rir == nil { values[values.count - 1].rir = pendingRir }
        // Número solto num exercício de tempo é segundos.
        if measure == "time" {
            for index in values.indices where values[index].seconds == nil && values[index].reps != nil {
                values[index].seconds = values[index].reps; values[index].reps = nil
            }
        }
        var expanded = values
        if let count {
            if values.count == 1 {
                let only = values[0]
                expanded = (0..<count).map { (only.reps, only.seconds, $0 == count - 1 ? only.rir : nil) }
            } else if values.count != count { unknown.append("\(count)x") }
        }
        let invalid = expanded.contains {
            ($0.reps.map { $0 < 1 || $0 > 200 } ?? false) || ($0.seconds.map { $0 < 1 || $0 > 3600 } ?? false)
        }
        if let load, load < 0 || load > 1000 { unknown.append("carga") }
        if invalid { unknown.append("valores") }
        let sets = expanded.map { ParsedSet(kind: kind, load_kg: load, reps: $0.reps, seconds: $0.seconds, rir: kind == "warmup" ? nil : $0.rir) }
        let ok = !sets.isEmpty && unknown.isEmpty && sets.count <= 20
        return Result(ok: ok, text: text, exerciseID: exercise?.id, exerciseName: exercise?.string("name"), sets: sets,
                      unknown: unknown, preview: ok ? preview(sets, name: exercise?.string("name")) : "")
    }

    /// format.ts fmtNum: até uma casa, vírgula decimal.
    static func number(_ value: Double, max: Int = 1) -> String {
        let factor = pow(10, Double(max))
        let rounded = (value * factor).rounded() / factor
        var text = rounded == rounded.rounded() ? String(Int(abs(rounded))) : String(abs(rounded))
        text = text.replacingOccurrences(of: ".", with: ",")
        return (rounded < 0 ? "-" : "") + text
    }

    public static func effortLabel(_ rir: Double?) -> String? {
        guard let rir else { return nil }
        if rir >= 3 { return "Fácil" }
        if rir == 2 { return "Ok" }
        if rir == 1 { return "Pesado" }
        return "No limite"
    }

    static func preview(_ sets: [ParsedSet], name: String?) -> String {
        guard let first = sets.first, let last = sets.last else { return "" }
        let n = sets.count
        let kindWord = first.kind == "warmup" ? (n == 1 ? "série de aquecimento" : "séries de aquecimento")
            : (n == 1 ? "série de trabalho" : "séries de trabalho")
        let vals = sets.map { $0.seconds.map { "\(number($0)) s" } ?? number($0.reps ?? 0) }
        let valText: String
        if vals.allSatisfy({ $0 == vals[0] }) { valText = vals[0] }
        else if vals.count <= 1 { valText = vals.joined() }
        else { valText = vals.dropLast().joined(separator: ", ") + " e " + vals[vals.count - 1] }
        let loadText = first.load_kg.map { "\(number(($0 * 2).rounded() / 2)) kg × " } ?? ""
        let effort = effortLabel(last.rir).map { ". Última: \($0.lowercased())" } ?? ""
        return "\(name.map { "\($0): " } ?? "")\(n) \(kindWord), \(loadText)\(valText)\(effort)."
    }
}
