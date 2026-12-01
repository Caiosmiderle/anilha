import Foundation

/// A local training reminder at a calendar date and time of the iPhone.
public struct TrainingReminder: Equatable, Sendable {
    public var id: String
    public var date: String
    public var hour: Int
    public var minute: Int
    /// "treino" (workout today) or "vespera_corrida" (run tomorrow), as in `reminder_log`.
    public var kind: String
    public var title: String
    public var body: String
}

/// The training reminder of `claim_due_reminders` (send-reminders) computed on the iPhone, which
/// has no web push: at most one a day, workout today at `gym_time` or run tomorrow at
/// `run_eve_time`, from the plan of the week. The day projection is the calendar's (rotation,
/// rest/run day overrides, legs away from a hard run), so the name matches the Hoje screen.
/// The app schedules the next `window` days and recomputes after every local write or pull.
public enum TrainingReminders {
    public static let window = 14
    public static let prefix = "anilha-lembrete-"

    /// `minutesNow`: minutes since midnight of `today` on the iPhone; reminders already past are left out.
    public static func upcoming(_ data: ReadData, today: String, minutesNow: Int) -> [TrainingReminder] {
        guard let settings = data.active("profiles").first?.object("reminders"), settings.bool("enabled") == true else { return [] }
        let gym = clock(settings.string("gym_time")) ?? (5, 30)
        let eve = clock(settings.string("run_eve_time")) ?? (21, 0)
        let plans = data.active("plans").compactMap { try? $0.decode(Plan.self) }
        guard !plans.isEmpty else { return [] }
        let sessions = data.active("sessions").filter { $0.string("status") == "done" }
        let summaries = sessions.map { SessionSummary(local_date: $0.string("local_date") ?? "", split_key: $0.string("split_key")) }
        let runs = data.active("runs").map { RunSummary(local_date: $0.string("local_date") ?? "", run_type: $0.string("run_type")) }
        let overrides = data.active("day_overrides").map { OverrideSummary(local_date: $0.string("local_date") ?? "", action: $0.string("action") ?? "") }
        let external = data.active("external_plan_items").filter { $0.string("source") == "crunning" && $0.string("kind") == "corrida" }
            .map(ExternalRunSummary.init(row:))
        let routines = data.routines
        let training = data.active("sessions").contains { $0.string("status") == "active" && $0.string("local_date") == today }

        var projections: [String: [DayView]] = [:]
        func view(_ date: String) -> (DayView, Plan)? {
            guard let plan = Planning.planForDay(plans, day: date) else { return nil }
            if projections[plan.id] == nil {
                let input = ProjectionInput(plan: .init(days: plan.days, rules: plan.rules), sessions: summaries, runs: runs,
                                            overrides: overrides, today: today, externalPlans: external)
                projections[plan.id] = Planning.projectDays(input, from: today, count: window + 1)
            }
            return projections[plan.id]?.first { $0.date == date }.map { ($0, plan) }
        }

        var result: [TrainingReminder] = []
        for offset in 0..<window {
            let date = LocalDay.add(today, offset)
            guard let day = view(date)?.0 else { continue }
            var reminder: TrainingReminder?
            if day.kind == "gym", day.state != "feito" {
                // A workout already going today needs no reminder; any other gym day takes the slot.
                if !(date == today && training) {
                    // A gym day without a split (plan made by hand) still gets the reminder.
                    let split = day.split_key
                    let same = split.map { s in routines.filter { $0.string("split_key") == s } } ?? []
                    let name = (same.first(where: TrainingCalendar.isPlanRoutine) ?? same.first)?.string("name")
                        ?? Planning.splits.first { $0.id == split }.map { lowerFirst($0.name) } ?? "treino"
                    let at = day.time.flatMap { $0.isEmpty ? nil : $0 }.map { " às \($0)" } ?? ""
                    reminder = TrainingReminder(id: prefix + date, date: date, hour: gym.0, minute: gym.1, kind: "treino",
                                                title: "Treino de hoje", body: "Hoje tem \(name)\(at).")
                }
            } else if let next = view(LocalDay.add(date, 1)), next.0.kind == "run", next.0.state != "feito" {
                let tomorrow = next.0, plan = next.1
                // The plan's time only when the plan itself has a run that day (not a gym day switched to run).
                let planned = plan.days.first { $0.weekday == tomorrow.weekday }
                let time = planned?.kind == "run" ? planned?.time.flatMap { $0.isEmpty ? nil : $0 } : nil
                reminder = TrainingReminder(id: prefix + date, date: date, hour: eve.0, minute: eve.1, kind: "vespera_corrida",
                                            title: "Corrida amanhã",
                                            body: "Amanhã tem corrida\(time.map { " às \($0)" } ?? ""). Deixe a roupa separada.")
            }
            guard let reminder else { continue }
            if date == today && reminder.hour * 60 + reminder.minute <= minutesNow { continue }
            result.append(reminder)
        }
        return result
    }

    /// "Peito e tríceps" -> "peito e tríceps", in the middle of the sentence.
    static func lowerFirst(_ text: String) -> String { text.prefix(1).lowercased() + text.dropFirst() }

    /// "05:30" -> (5, 30). Anything else is nil (the default time is used).
    static func clock(_ text: String?) -> (Int, Int)? {
        guard let parts = text?.split(separator: ":"), parts.count >= 2,
              let h = Int(parts[0]), let m = Int(parts[1]), (0..<24).contains(h), (0..<60).contains(m) else { return nil }
        return (h, m)
    }
}
