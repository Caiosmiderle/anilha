import Foundation

/// Port of `src/engine/highlight.ts`: the workout of the week where the person progressed the
/// most against the previous time of each exercise. Numbers only; the Portuguese text lives in
/// the UI. Checked against vectors generated from the TypeScript.
public enum WeekHighlight {
    public struct Item: Equatable, Sendable {
        public var exercise_id: String
        public var name: String
        public var from_load: Double
        public var from_reps: Double
        public var to_load: Double
        public var to_reps: Double
        public var gain: Double
        public var record: Bool
        public var since_plan: Double?
    }
    public struct Result: Equatable, Sendable {
        public var session_id: String
        public var local_date: String
        public var title: String
        public var score: Double
        public var items: [Item]
    }

    static let minGain = 0.025, minScore = 0.05, maxGain = 0.5, maxGapDays = 56, recordBonus = 0.05, maxReps = 30.0, maxItems = 3

    static func round4(_ n: Double) -> Double { Progression.round(n * 10000) / 10000 }

    /// Epley's estimate of the best work set: load x (1 + reps / 30).
    public static func bestSet(_ log: ReadRow) -> (load: Double, reps: Double, strength: Double)? {
        var best: (load: Double, reps: Double, strength: Double)?
        for s in log.array("sets") {
            guard s.string("kind") == "work", let load = s.number("load_kg"), load > 0 else { continue }
            let reps = s.number("reps") ?? 0
            guard reps >= 1, reps <= maxReps else { continue }
            let strength = load * (1 + reps / 30)
            if best == nil || strength > best!.strength + 1e-9 { best = (load, reps, strength) }
        }
        return best
    }

    /// Input in the shape of the TypeScript `HighlightInput`: week_start, plan_start, sessions, exercises.
    public static func compute(_ input: ReadRow) -> Result? {
        let weekStart = input.string("week_start") ?? ""
        let end = LocalDay.add(weekStart, 6)
        let planStart = input.string("plan_start")
        var inWeek: [String: ReadRow] = [:]
        for s in input.array("sessions") {
            let d = s.string("local_date") ?? ""
            if d >= weekStart && d <= end { inWeek[s.string("id") ?? s.id] = s }
        }
        var bySession: [String: [Item]] = [:]
        for ex in input.array("exercises") {
            // Same day: the order given (Workout.logs keeps the order the sets were done in).
            let ordered = ex.array("logs").enumerated().sorted {
                let a = $0.element.string("local_date") ?? "", b = $1.element.string("local_date") ?? ""
                return a == b ? $0.offset < $1.offset : a < b
            }.map(\.element).compactMap { log -> (log: ReadRow, best: (load: Double, reps: Double, strength: Double))? in
                bestSet(log).map { (log, $0) }
            }
            let keep = Progression.keepLoads(ordered.map { $0.best.load })
            let clean = ordered.indices.filter { keep[$0] }.map { ordered[$0] }
            for (i, cur) in clean.enumerated() where i > 0 {
                let sid = cur.log.string("session_id") ?? ""
                guard inWeek[sid] != nil else { continue }
                let prev = clean[i - 1]
                if LocalDay.distance(prev.log.string("local_date") ?? "", cur.log.string("local_date") ?? "") > maxGapDays { continue }
                let gain = cur.best.strength / prev.best.strength - 1
                if gain < minGain - 1e-9 || gain >= maxGain - 1e-9 { continue }
                let before = clean[..<i].map { $0.best.strength }.max() ?? 0
                var sincePlan: Double?
                if let planStart, let first = clean.firstIndex(where: { ($0.log.string("local_date") ?? "") >= planStart }), first < i - 1 {
                    sincePlan = round4(cur.best.strength / clean[first].best.strength - 1)
                }
                bySession[sid, default: []].append(Item(
                    exercise_id: ex.string("id") ?? ex.id, name: ex.string("name") ?? "",
                    from_load: prev.best.load, from_reps: prev.best.reps, to_load: cur.best.load, to_reps: cur.best.reps,
                    gain: round4(gain), record: cur.best.strength > before + 1e-9, since_plan: sincePlan))
            }
        }
        var best: Result?
        let candidates = inWeek.values.sorted {
            let a = $0.string("local_date") ?? "", b = $1.string("local_date") ?? ""
            return a == b ? ($0.string("id") ?? $0.id) < ($1.string("id") ?? $1.id) : a < b
        }
        for session in candidates {
            let id = session.string("id") ?? session.id
            guard let items = bySession[id] else { continue }
            let gains = round4(items.reduce(0) { $0 + $1.gain })
            if gains < minScore - 1e-9 { continue }
            let score = round4(items.reduce(0) { $0 + $1.gain + ($1.record ? recordBonus : 0) })
            if let best, score < best.score { continue }
            let top = items.sorted { $0.gain == $1.gain ? $0.name.localizedStandardCompare($1.name) == .orderedAscending : $0.gain > $1.gain }
            best = Result(session_id: id, local_date: session.string("local_date") ?? "", title: session.string("title") ?? "",
                          score: score, items: Array(top.prefix(maxItems)))
        }
        return best
    }

    /// Builds the input from the synced data, for the week that starts on `weekStart`.
    public static func input(_ data: ReadData, catalog: [String: ReadRow], weekStart: String, planStart: String?) -> ReadRow {
        let sessions = data.active("sessions").filter { $0.string("status") == "done" && $0.bool("deload") != true }
        let ids = Set(data.active("sets").filter { $0.string("kind") == "work" && $0.number("completed_at") != nil }.compactMap { $0.string("exercise_id") })
        let exercises: [JSONValue] = ids.sorted().map { id in
            .object(["id": .string(id), "name": .string(catalog[id]?.string("name") ?? id),
                     "logs": .array(Workout.logs(data, exercise: id).map { .object($0.fields) })])
        }
        return ReadRow(fields: [
            "week_start": .string(weekStart), "plan_start": planStart.map(JSONValue.string) ?? .null,
            "sessions": .array(sessions.map { .object(["id": .string($0.id), "local_date": $0.fields["local_date"] ?? .null, "title": $0.fields["title"] ?? .null]) }),
            "exercises": .array(exercises),
        ])
    }
}
