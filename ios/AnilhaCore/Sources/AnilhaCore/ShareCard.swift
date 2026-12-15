import Foundation

/// O que vai na imagem de um treino concluído, como shareCardData em src/lib/shareCard.ts:
/// só nomes e números do treino. Sem dados do corpo, dor ou notas.
public struct ShareCard: Equatable, Sendable {
    public struct Exercise: Equatable, Sendable {
        public let name: String
        public let best: String
    }
    public let title: String
    /// "Segunda, 19/10"
    public let date: String
    /// "52 min", ou nil sem hora de fim.
    public let duration: String?
    public let workSets: Int
    /// Carga vezes repetições das séries com peso, "4.320 kg". Nil quando não há.
    public let volume: String?
    public let exercises: [Exercise]
    public let more: Int
    public let records: [String]

    /// No máximo tantos exercícios cabem no cartão; o resto vira "e mais N".
    public static let maxExercises = 6
    static let weekdays = ["segunda", "terça", "quarta", "quinta", "sexta", "sábado", "domingo"]

    public static func make(_ data: ReadData, sessionID: String, catalog: [ReadRow]) -> ShareCard? {
        guard let session = data.active("sessions").first(where: { $0.id == sessionID }) else { return nil }
        let lb = data.active("profiles").first?.string("unit") == "lb"
        let exercises = data.exercises(catalog: catalog)
        var volumeKg = 0.0
        var workSets = 0
        var done: [Exercise] = []
        let items = Workout.items(data, sessionID).sorted { ($0.number("position") ?? 0) < ($1.number("position") ?? 0) }
        for item in items {
            let list = Workout.sets(data, item.id).filter { $0.string("kind") == "work" && $0.number("completed_at") != nil }
            workSets += list.count
            guard item.string("status") == "done", let first = list.first else { continue }
            let ex = exercises[item.string("exercise_id") ?? ""]
            if ex?.string("measure") == "weight_reps" && ex?.bool("bodyweight") != true {
                for s in list { volumeKg += (s.number("load_kg") ?? 0) * (s.number("reps") ?? 0) }
            }
            let best = list.dropFirst().reduce(first) { better($1, than: $0, ex) ? $1 : $0 }
            done.append(Exercise(name: ex?.string("name") ?? item.string("exercise_id") ?? "Exercício",
                                 best: setText(best, ex, lb: lb)))
        }
        let duration = session.number("ended_at").flatMap { end in
            session.number("started_at").map { Self.duration(((end - $0) / 1000).rounded()) }
        }
        let volume = volumeKg > 0 ? "\(thousands(Int((volumeKg * (lb ? Progression.lbPerKg : 1)).rounded()))) \(lb ? "lb" : "kg")" : nil
        let records = (data.tables["records"] ?? []).filter { !$0.deleted && $0.string("session_id") == sessionID }.map { r in
            let value = r.number("value") ?? 0
            let unit = r.string("unit") ?? ""
            let text = unit == "kg" ? load(value, lb: lb) : "\(number(value)) \(unit)"
            return "\(r.string("exercise_name") ?? "Exercício"): \(text)\(r.string("kind") == "e1rm" ? " de 1RM estimado" : "")"
        }
        let day = session.string("local_date") ?? LocalDay.today()
        let weekday = weekdays[LocalDay.weekday(day)]
        return ShareCard(
            title: session.string("title") ?? "Treino",
            date: weekday.prefix(1).uppercased() + weekday.dropFirst() + ", \(day.suffix(2))/\(day.dropFirst(5).prefix(2))",
            duration: duration, workSets: workSets, volume: volume,
            exercises: Array(done.prefix(maxExercises)), more: max(0, done.count - maxExercises), records: records)
    }

    /// A série que aparece: a mais pesada, depois a de mais repetições ou segundos.
    static func better(_ a: ReadRow, than b: ReadRow, _ ex: ReadRow?) -> Bool {
        if ex?.string("measure") == "time" { return (a.number("seconds") ?? 0) > (b.number("seconds") ?? 0) }
        let la = a.number("load_kg") ?? 0, lb = b.number("load_kg") ?? 0
        if la != lb { return la > lb }
        return (a.number("reps") ?? 0) > (b.number("reps") ?? 0)
    }

    /// setText em src/data/display.ts.
    static func setText(_ set: ReadRow, _ ex: ReadRow?, lb: Bool) -> String {
        let kg = set.number("load_kg")
        let carga = kg.flatMap { $0 > 0 ? load($0, lb: lb) : nil }
        if ex?.string("measure") == "time" {
            let sec = set.number("seconds").map { "\(Int($0)) s" } ?? "segundos"
            return carga.map { "\($0) · \(sec)" } ?? sec
        }
        let reps = set.number("reps").map { String(Int($0)) } ?? "reps"
        if ex?.bool("bodyweight") == true || ex?.string("measure") == "reps" {
            return carga.map { "+\($0) × \(reps)" } ?? "\(reps)\(set.number("reps") != nil ? " reps" : "")"
        }
        return "\(carga ?? "carga") × \(reps)"
    }

    /// fmtLoad: arredonda a 0,5 na unidade da pessoa.
    static func load(_ kg: Double, lb: Bool) -> String {
        "\(number((kg * (lb ? Progression.lbPerKg : 1) * 2).rounded() / 2)) \(lb ? "lb" : "kg")"
    }

    /// fmtNum: uma casa, vírgula decimal.
    static func number(_ value: Double) -> String {
        let r = (value * 10).rounded() / 10
        return r == r.rounded() ? String(Int(r)) : String(format: "%.1f", r).replacingOccurrences(of: ".", with: ",")
    }

    /// fmtDuration: "45 s", "52 min", "1h05".
    static func duration(_ seconds: Double) -> String {
        let s = max(0, Int(seconds))
        if s < 60 { return "\(s) s" }
        let h = s / 3600
        let m = Int((Double(s % 3600) / 60).rounded())
        return h == 0 ? "\(m) min" : String(format: "%dh%02d", h, m)
    }

    /// "4.320", como toLocaleString('pt-BR').
    static func thousands(_ n: Int) -> String {
        var digits = String(abs(n)), out = ""
        while digits.count > 3 { out = "." + digits.suffix(3) + out; digits.removeLast(3) }
        return (n < 0 ? "-" : "") + digits + out
    }
}
