import Foundation

/// What the Live Activity of the workout in progress shows (lock screen and Dynamic Island).
/// Pure: computed from the local data after every write, so the app can start, update and end
/// the activity without push. The rest countdown runs by itself on screen from `restStart`/`restEnd`.
public struct LiveWorkoutSnapshot: Equatable, Sendable {
    public var sessionID: String
    public var title: String
    /// Exercise of the next set to do; nil when every planned set is registered.
    public var exercise: String?
    /// Id of that set, for the "Série feita" button of the lock screen.
    public var setID: String?
    /// "Série 2 de 4" or "Aquecimento 1 de 2", the same line as the execution screen.
    public var setLine: String?
    /// "40 kg x 10", "45 s" or "12 repetições", the same text as the execution screen.
    public var target: String?
    /// Rest in milliseconds since 1970, as stored in the session. Kept even after the end passed:
    /// the screen decides (the app is asleep when a rest ends and cannot update).
    public var restStart: Double?
    public var restEnd: Double?
    /// Work sets registered and planned (skipped exercises excluded), for "7 de 16 séries".
    public var done: Int
    public var total: Int

    public var finished: Bool { exercise == nil }
}

public enum LiveWorkout {
    /// The active session, or nil when there is none (the activity must end).
    public static func snapshot(_ data: ReadData, catalog: [ReadRow]) -> LiveWorkoutSnapshot? {
        guard let session = data.active("sessions").first(where: { $0.string("status") == "active" }) else { return nil }
        let items = Workout.items(data, session.id)
        let skipped = Set(items.filter { $0.string("status") == "skipped" }.map(\.id))
        let sets = data.active("sets").filter { $0.string("session_id") == session.id }
        let work = sets.filter { $0.string("kind") == "work" && !skipped.contains($0.string("item_id") ?? "") }
        var snapshot = LiveWorkoutSnapshot(
            sessionID: session.id, title: session.string("title") ?? "Treino",
            exercise: nil, setID: nil, setLine: nil, target: nil,
            restStart: nil, restEnd: Workout.restEnd(session),
            done: work.filter { $0.number("completed_at") != nil }.count, total: work.count)
        if snapshot.restEnd != nil { snapshot.restStart = session.number("rest_started_at") }
        guard let next = Workout.next(items, sets: sets) else { return snapshot }
        let exercises = data.exercises(catalog: catalog)
        let exercise = exercises[next.string("exercise_id") ?? ""]
        snapshot.exercise = exercise?.string("name") ?? "Exercício"
        snapshot.setID = next.id
        let kind = next.string("kind") ?? "work"
        let itemSets = Workout.sets(data, next.string("item_id") ?? "")
        let same = itemSets.filter { $0.string("kind") == kind }
        let position = (same.firstIndex { $0.id == next.id } ?? 0) + 1
        snapshot.setLine = "\(kind == "warmup" ? "Aquecimento" : "Série") \(position) de \(same.count)"
        if let exercise {
            let lb = data.active("profiles").first?.string("unit") == "lb"
            snapshot.target = target(next, itemSets: itemSets, exercise: exercise, lb: lb)
        }
        return snapshot
    }

    /// "Série feita" from the lock screen: the set is registered with the values the focus screen
    /// would register with one tap (saved draft, else the prefill), with the same checks. Empty when
    /// the set is no longer pending or has no valid values (then the app has to be opened).
    public static func complete(_ data: ReadData, catalog: [ReadRow], setID: String, draft: ReadRow?, now: Double) -> [PushChange] {
        guard let set = data.active("sets").first(where: { $0.id == setID && $0.number("completed_at") == nil }),
              let exercise = data.exercises(catalog: catalog)[set.string("exercise_id") ?? ""] else { return [] }
        let unit = data.active("profiles").first?.string("unit") == "lb" ? "lb" : "kg"
        let seed = Workout.editorStart(set, itemSets: Workout.sets(data, set.string("item_id") ?? ""), exercise: exercise, unit: unit)
        let current = draft.flatMap { $0.id == set.id ? $0 : nil } ?? set.changing(Workout.editorSave(seed, exercise: exercise, unit: unit).fields)
        let time = exercise.string("measure") == "time"
        let weighted = seed.bool("showLoad") == true
        guard let value = current.number(time ? "seconds" : "reps"), value.isFinite, value > 0,
              value <= (time ? 7200 : 500), value == floor(value),
              !weighted || (current.number("load_kg").map { $0.isFinite && $0 >= 0 && $0 <= 1000 } ?? false) else { return [] }
        var values = ["load_kg", "reps", "seconds"].reduce(into: [String: JSONValue]()) { $0[$1] = current.fields[$1] ?? .null }
        if let kg = current.number("load_kg") { values["load_kg"] = .number(Progression.round(kg * 100) / 100) }
        return Workout.complete(data, set: set.changing(values), now: now)
    }

    /// Same prefill and wording as `ExecucaoTreino.what` (editorStart/editorSave, unit rounding).
    static func target(_ set: ReadRow, itemSets: [ReadRow], exercise: ReadRow, lb: Bool) -> String? {
        let unit = lb ? "lb" : "kg"
        let draft = Workout.editorStart(set, itemSets: itemSets, exercise: exercise, unit: unit)
        let saved = Workout.editorSave(draft, exercise: exercise, unit: unit)
        let time = exercise.string("measure") == "time"
        guard let value = saved.number(time ? "seconds" : "reps"), value.isFinite, value > 0 else { return nil }
        let amount = "\(number(value))\(time ? " s" : "")"
        if draft.bool("showLoad") == true, let kg = saved.number("load_kg"), kg > 0 {
            return "\(load(kg, lb: lb)) x \(amount)"
        }
        return time ? amount : "\(number(value)) \(value == 1 ? "repetição" : "repetições")"
    }

    /// `formatarCarga` of the app, with a fixed pt-BR format (the extension shows it as is).
    public static func load(_ kg: Double, lb: Bool) -> String {
        "\(number(kg * (lb ? Progression.lbPerKg : 1))) \(lb ? "lb" : "kg")"
    }

    static func number(_ value: Double) -> String {
        value.formatted(.number.locale(Locale(identifier: "pt_BR")).precision(.fractionLength(0...2)).grouping(.never))
    }
}
