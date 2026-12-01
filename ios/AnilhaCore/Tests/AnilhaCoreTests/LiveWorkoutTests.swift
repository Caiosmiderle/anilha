import Foundation
import XCTest
@testable import AnilhaCore

/// Live Activity snapshot, local training reminders and the set edits of a workout in progress
/// (unskip, one more set, one set less). Fictitious data only.
final class LiveWorkoutTests: XCTestCase {
    private let catalog = [
        ReadRow(fields: ["id": .string("supino"), "name": .string("Supino reto"), "measure": .string("weight_reps"), "increment_kg": .number(2.5)]),
        ReadRow(fields: ["id": .string("prancha"), "name": .string("Prancha"), "measure": .string("time"), "bodyweight": .bool(true)]),
    ]

    private func set(_ id: String, item: String, exercise: String, position: Int, kind: String = "work",
                     load: Double? = nil, reps: Double? = nil, seconds: Double? = nil, done: Bool = false) -> ReadRow {
        ReadRow(fields: ["id": .string(id), "deleted": .bool(false), "session_id": .string("s1"), "item_id": .string(item),
                         "exercise_id": .string(exercise), "position": .number(Double(position)), "kind": .string(kind),
                         "load_kg": load.map(JSONValue.number) ?? .null, "reps": reps.map(JSONValue.number) ?? .null,
                         "seconds": seconds.map(JSONValue.number) ?? .null, "rir": .null, "note": .null,
                         "completed_at": done ? .number(1000) : .null])
    }

    private func workout(rest: Bool = false) -> ReadData {
        var session = ReadRow(fields: ["id": .string("s1"), "status": .string("active"), "title": .string("Ficha A"),
                                       "local_date": .string("2026-11-30"), "started_at": .number(0)])
        if rest { session = session.changing(["rest_started_at": .number(60_000), "rest_duration_sec": .number(90)]) }
        let items = [
            ReadRow(fields: ["id": .string("i1"), "session_id": .string("s1"), "position": .number(0), "exercise_id": .string("supino"),
                             "status": .string("done"), "planned_sets": .number(3), "target_min": .number(8), "target_max": .number(12), "rest_sec": .number(90)]),
            ReadRow(fields: ["id": .string("i2"), "session_id": .string("s1"), "position": .number(1), "exercise_id": .string("prancha"),
                             "status": .string("pending"), "planned_sets": .number(2), "target_min": .number(30), "target_max": .number(60), "rest_sec": .number(60)]),
        ]
        let sets = [
            set("w1", item: "i1", exercise: "supino", position: 0, kind: "warmup", load: 20, reps: 10, done: true),
            set("a1", item: "i1", exercise: "supino", position: 1, load: 40, reps: 10, done: true),
            set("a2", item: "i1", exercise: "supino", position: 2, load: 40, reps: 10),
            set("a3", item: "i1", exercise: "supino", position: 3, load: 40, reps: 10),
            set("p1", item: "i2", exercise: "prancha", position: 0, seconds: 45),
            set("p2", item: "i2", exercise: "prancha", position: 1, seconds: 45),
        ]
        return ReadData(tables: ["sessions": [session], "session_items": items, "sets": sets,
                                 "profiles": [ReadRow(fields: ["id": .string("u"), "unit": .string("kg")])]])
    }

    private func apply(_ changes: [PushChange], to data: ReadData) -> ReadData { Workout.applying(changes, to: data) }

    // MARK: Live Activity

    func testSnapshotShowsNextSetTargetAndRest() throws {
        let snap = try XCTUnwrap(LiveWorkout.snapshot(workout(rest: true), catalog: catalog))
        XCTAssertEqual(snap.sessionID, "s1")
        XCTAssertEqual(snap.title, "Ficha A")
        XCTAssertEqual(snap.exercise, "Supino reto")
        XCTAssertEqual(snap.setLine, "Série 2 de 3")
        XCTAssertEqual(snap.target, "40 kg x 10")
        XCTAssertEqual(snap.done, 1)
        XCTAssertEqual(snap.total, 5)
        XCTAssertEqual(snap.restStart, 60_000)
        XCTAssertEqual(snap.restEnd, 150_000)
        XCTAssertFalse(snap.finished)
        let calm = try XCTUnwrap(LiveWorkout.snapshot(workout(), catalog: catalog))
        XCTAssertNil(calm.restStart)
        XCTAssertNil(calm.restEnd)
    }

    func testSnapshotFollowsTheWorkoutToTheEnd() throws {
        var data = workout()
        for id in ["a2", "a3"] {
            let row = try XCTUnwrap(data.active("sets").first { $0.id == id })
            data = apply(Workout.complete(data, set: row, now: 2000), to: data)
        }
        var snap = try XCTUnwrap(LiveWorkout.snapshot(data, catalog: catalog))
        XCTAssertEqual(snap.exercise, "Prancha")
        XCTAssertEqual(snap.setLine, "Série 1 de 2")
        XCTAssertEqual(snap.target, "45 s")
        XCTAssertEqual(snap.done, 3)
        // Skipping the last exercise: nothing left to do, and its sets leave the total.
        let plank = try XCTUnwrap(data.active("session_items").first { $0.id == "i2" })
        data = apply(Workout.skip(data, item: plank), to: data)
        snap = try XCTUnwrap(LiveWorkout.snapshot(data, catalog: catalog))
        XCTAssertTrue(snap.finished)
        XCTAssertNil(snap.setLine)
        XCTAssertEqual(snap.total, 3)
        // Finishing ends the activity.
        let session = try XCTUnwrap(data.active("sessions").first)
        data = apply(Workout.finish(data, session: session, now: 3000), to: data)
        XCTAssertNil(LiveWorkout.snapshot(data, catalog: catalog))
    }

    func testWarmupLineAndRepsWithoutLoad() throws {
        var data = workout()
        data.tables["sets"] = data.tables["sets"]?.map { $0.id == "w1" ? $0.changing(["completed_at": .null]) : $0 }
        let snap = try XCTUnwrap(LiveWorkout.snapshot(data, catalog: catalog))
        XCTAssertEqual(snap.setLine, "Aquecimento 1 de 1")
        XCTAssertEqual(snap.target, "20 kg x 10")
        let pull = ReadRow(fields: ["id": .string("barra"), "name": .string("Barra fixa"), "measure": .string("reps"), "bodyweight": .bool(true)])
        let row = set("b1", item: "x", exercise: "barra", position: 0, reps: 1)
        XCTAssertEqual(LiveWorkout.target(row, itemSets: [row], exercise: pull, lb: false), "1 repetição")
        XCTAssertEqual(LiveWorkout.load(42.5, lb: false), "42,5 kg")
    }

    // MARK: Unskip, one more set, one set less (ops.ts)

    func testUnskipBringsBackPlannedWorkSetsAfterExistingOnes() throws {
        var data = workout()
        let bench = try XCTUnwrap(data.active("session_items").first { $0.id == "i1" })
        data = apply(Workout.skip(data, item: bench), to: data)
        XCTAssertEqual(Workout.sets(data, "i1").count, 2, "the done warm-up and work set stay")
        var counter = 0
        let skipped = try XCTUnwrap(data.active("session_items").first { $0.id == "i1" })
        let changes = Workout.unskip(data, item: skipped, catalog: catalog, today: "2026-11-30") { counter += 1; return "n\(counter)" }
        data = apply(changes, to: data)
        let item = try XCTUnwrap(data.active("session_items").first { $0.id == "i1" })
        XCTAssertEqual(item.string("status"), "pending")
        XCTAssertEqual(item.fields["skip_reason"], .null)
        let sets = Workout.sets(data, "i1")
        XCTAssertEqual(sets.count, 5)
        XCTAssertEqual(sets.suffix(3).map { $0.string("kind") }, ["work", "work", "work"])
        XCTAssertEqual(sets.suffix(3).map { Int($0.number("position") ?? -1) }, [2, 3, 4])
        XCTAssertEqual(Workout.next(Workout.items(data, "s1"), sets: data.active("sets"))?.string("item_id"), "i1")
        // Only a skipped exercise of a workout in progress comes back.
        XCTAssertTrue(Workout.unskip(data, item: item, catalog: catalog, today: "2026-11-30").isEmpty)
    }

    func testAddAndRemoveSet() throws {
        var data = workout()
        var item = try XCTUnwrap(data.active("session_items").first { $0.id == "i1" })
        data = apply(Workout.addSet(data, item: item) { "extra" }, to: data)
        let extra = try XCTUnwrap(data.active("sets").first { $0.id == "extra" })
        XCTAssertEqual(extra.string("kind"), "work")
        XCTAssertEqual(extra.number("position"), 4)
        XCTAssertEqual(extra.number("load_kg"), 40)
        XCTAssertEqual(extra.number("reps"), 10)
        XCTAssertNil(extra.number("completed_at"))
        item = try XCTUnwrap(data.active("session_items").first { $0.id == "i1" })
        XCTAssertEqual(item.number("planned_sets"), 4)

        data = apply(Workout.removePendingSet(data, item: item), to: data)
        XCTAssertNil(data.active("sets").first { $0.id == "extra" }, "the last pending set goes")
        item = try XCTUnwrap(data.active("session_items").first { $0.id == "i1" })
        XCTAssertEqual(item.number("planned_sets"), 3)
        for _ in 0..<2 { data = apply(Workout.removePendingSet(data, item: item), to: data); item = data.active("session_items").first { $0.id == "i1" }! }
        XCTAssertEqual(Workout.sets(data, "i1").map(\.id), ["w1", "a1"], "done sets are never removed")
        XCTAssertTrue(Workout.removePendingSet(data, item: item).isEmpty)

        let capped = item.changing(["planned_sets": .number(12)])
        XCTAssertEqual(Workout.addSet(data, item: capped).last?.row.number("planned_sets"), 12)
    }

    // MARK: Warm-up goes with the first exercise done

    private func fresh() -> ReadData {
        let session = ReadRow(fields: ["id": .string("s1"), "status": .string("active"), "title": .string("Ficha A"),
                                       "local_date": .string("2026-11-30"), "started_at": .number(0)])
        func item(_ id: String, _ exercise: String, _ position: Int, warm: Int) -> ReadRow {
            ReadRow(fields: ["id": .string(id), "session_id": .string("s1"), "position": .number(Double(position)), "exercise_id": .string(exercise),
                             "status": .string("pending"), "planned_sets": .number(2), "target_min": .number(8), "target_max": .number(12),
                             "rest_sec": .number(90), "warmup_sets": .number(Double(warm))])
        }
        let sets = [
            set("w1", item: "i1", exercise: "supino", position: 0, kind: "warmup", load: 20, reps: 6),
            set("w2", item: "i1", exercise: "supino", position: 1, kind: "warmup", load: 30, reps: 6),
            set("a1", item: "i1", exercise: "supino", position: 2, load: 40, reps: 10),
            set("a2", item: "i1", exercise: "supino", position: 3, load: 40, reps: 10),
            set("p1", item: "i2", exercise: "prancha", position: 0, seconds: 45),
            set("r1", item: "i3", exercise: "remada", position: 0, load: 50, reps: 10),
            set("r2", item: "i3", exercise: "remada", position: 1, load: 50, reps: 10),
        ]
        return ReadData(tables: ["sessions": [session], "sets": sets,
                                 "session_items": [item("i1", "supino", 0, warm: 2), item("i2", "prancha", 1, warm: 0), item("i3", "remada", 2, warm: 0)],
                                 "profiles": [ReadRow(fields: ["id": .string("u"), "unit": .string("kg")])]])
    }
    private var withRow: [ReadRow] {
        catalog + [ReadRow(fields: ["id": .string("remada"), "name": .string("Remada baixa"), "measure": .string("weight_reps"), "increment_kg": .number(2.5)])]
    }

    func testWarmupMovesWithDoNow() throws {
        var data = fresh()
        let row = try XCTUnwrap(data.active("session_items").first { $0.id == "i3" })
        var n = 0
        let changes = Workout.withWarmup(data, Workout.move(data, item: row, end: false), catalog: withRow, today: "2026-11-30") { n += 1; return "wu\(n)" }
        data = apply(changes, to: data)
        XCTAssertEqual(Workout.items(data, "s1").first?.id, "i3")
        let rowing = Workout.sets(data, "i3")
        XCTAssertEqual(rowing.map { $0.string("kind") }, ["warmup", "warmup", "work", "work"], "two warm-ups, as the first exercise had")
        XCTAssertEqual(rowing.map { Int($0.number("position") ?? -1) }, [0, 1, 2, 3])
        XCTAssertEqual(data.active("session_items").first { $0.id == "i3" }?.number("warmup_sets"), 2)
        XCTAssertTrue(Workout.sets(data, "i1").allSatisfy { $0.string("kind") == "work" }, "the bench gives up its warm-up")
        XCTAssertEqual(data.active("session_items").first { $0.id == "i1" }?.number("warmup_sets"), 0)
        let next = Workout.next(Workout.items(data, "s1"), sets: data.active("sets"))
        XCTAssertEqual(next?.string("kind"), "warmup")
        XCTAssertEqual(next?.string("item_id"), "i3")
    }

    func testWarmupMovesWhenTheFirstIsSkippedOrLeftForTheEnd() throws {
        var data = fresh()
        let bench = try XCTUnwrap(data.active("session_items").first { $0.id == "i1" })
        data = apply(Workout.withWarmup(data, Workout.move(data, item: bench, end: true), catalog: withRow, today: "2026-11-30"), to: data)
        // The plank (no load) is now first; the warm-up goes to the rowing, the first with load.
        XCTAssertEqual(Workout.sets(data, "i3").filter { $0.string("kind") == "warmup" }.count, 2)
        XCTAssertTrue(Workout.sets(data, "i2").allSatisfy { $0.string("kind") == "work" })
        XCTAssertTrue(Workout.sets(data, "i1").allSatisfy { $0.string("kind") == "work" })

        var other = fresh()
        let first = try XCTUnwrap(other.active("session_items").first { $0.id == "i1" })
        other = apply(Workout.withWarmup(other, Workout.skip(other, item: first), catalog: withRow, today: "2026-11-30"), to: other)
        XCTAssertEqual(Workout.sets(other, "i3").filter { $0.string("kind") == "warmup" }.count, 2)
    }

    func testWarmupStaysOnceASetIsDone() throws {
        var data = fresh()
        let first = try XCTUnwrap(data.active("sets").first { $0.id == "w1" })
        data = apply(Workout.complete(data, set: first, now: 1000), to: data)
        let row = try XCTUnwrap(data.active("session_items").first { $0.id == "i3" })
        let move = Workout.move(data, item: row, end: false)
        XCTAssertEqual(Workout.withWarmup(data, move, catalog: withRow, today: "2026-11-30"), move)
        // Nothing changes either when the first exercise stays first.
        let start = fresh()
        let bench = try XCTUnwrap(start.active("session_items").first { $0.id == "i1" })
        let noop = Workout.move(start, item: bench, end: false)
        XCTAssertEqual(Workout.withWarmup(start, noop, catalog: withRow, today: "2026-11-30"), noop)
    }

    // MARK: "Série feita" from the lock screen

    func testCompleteFromLockScreenUsesTheShownValues() throws {
        let data = workout(rest: true)
        let snap = try XCTUnwrap(LiveWorkout.snapshot(data, catalog: catalog))
        XCTAssertEqual(snap.setID, "a2")
        let changes = LiveWorkout.complete(data, catalog: catalog, setID: "a2", draft: nil, now: 200_000)
        let done = try XCTUnwrap(changes.first { $0.table == "sets" }?.row)
        XCTAssertEqual(done.id, "a2")
        XCTAssertEqual(done.number("load_kg"), 40)
        XCTAssertEqual(done.number("reps"), 10)
        XCTAssertEqual(done.number("completed_at"), 200_000)
        XCTAssertEqual(changes.last?.row.number("rest_started_at"), 200_000, "a new rest starts")
        // A saved draft wins, as in the focus screen.
        let draft = try XCTUnwrap(data.active("sets").first { $0.id == "a2" }).changing(["load_kg": .number(42.5), "reps": .number(8)])
        let edited = LiveWorkout.complete(data, catalog: catalog, setID: "a2", draft: draft, now: 200_000).first?.row
        XCTAssertEqual(edited?.number("load_kg"), 42.5)
        XCTAssertEqual(edited?.number("reps"), 8)
        // Already done, or without values: nothing (the app has to be opened).
        XCTAssertTrue(LiveWorkout.complete(data, catalog: catalog, setID: "a1", draft: nil, now: 1).isEmpty)
        var empty = data
        empty.tables["sets"] = data.tables["sets"]?.map { ["a1", "a2"].contains($0.id) ? $0.changing(["reps": .null]) : $0 }
        XCTAssertTrue(LiveWorkout.complete(empty, catalog: catalog, setID: "a2", draft: nil, now: 1).isEmpty)
    }

    func testReminderOnAGymDayWithoutSplit() throws {
        var data = planData()
        var plan = try XCTUnwrap(data.tables["plans"]?.first)
        if case .array(var days) = plan.fields["days"], case .object(var monday) = days[0] {
            monday["split_key"] = .null
            days[0] = .object(monday)
            plan.fields["days"] = .array(days)
        }
        data.tables["plans"] = [plan]
        XCTAssertEqual(TrainingReminders.upcoming(data, today: "2026-11-30", minutesNow: 0).first?.body, "Hoje tem treino às 18:00.")
    }

    // MARK: Local training reminders (send-reminders on the iPhone)

    private func planData(enabled: Bool = true, extra: [String: [ReadRow]] = [:]) -> ReadData {
        func day(_ weekday: Int, _ kind: String, _ split: String? = nil, _ time: String? = nil) -> JSONValue {
            .object(["weekday": .number(Double(weekday)), "kind": .string(kind), "split_key": split.map(JSONValue.string) ?? .null,
                     "run_type": kind == "run" ? .string("leve") : .null, "time": time.map(JSONValue.string) ?? .null])
        }
        let plan = ReadRow(fields: ["id": .string("p1"), "active_from": .string("2026-11-01"), "updated_at": .number(1),
            "days": .array([day(0, "gym", "costas_biceps", "18:00"), day(1, "run", nil, "06:30"), day(2, "gym", "peito_triceps", "18:00"),
                            day(3, "rest"), day(4, "rest"), day(5, "run", nil, "07:00"), day(6, "rest")]),
            "rules": .object(["no_legs_before_run": .bool(false), "rotation": .null])])
        let profile = ReadRow(fields: ["id": .string("u"), "reminders": .object(["enabled": .bool(enabled), "gym_time": .string("05:30"), "run_eve_time": .string("21:00")])])
        let routine = ReadRow(fields: ["id": .string("r1"), "name": .string("Ficha A"), "split_key": .string("costas_biceps"), "origin": .string("plano"), "position": .number(0)])
        var tables: [String: [ReadRow]] = ["plans": [plan], "profiles": [profile], "routines": [routine]]
        for (k, v) in extra { tables[k] = v }
        return ReadData(tables: tables)
    }

    func testRemindersFollowThePlanAtMostOneADay() {
        // 2026-11-30 is a Monday.
        let list = TrainingReminders.upcoming(planData(), today: "2026-11-30", minutesNow: 0)
        XCTAssertEqual(list.map(\.date), ["2026-11-30", "2026-12-02", "2026-12-04", "2026-12-07", "2026-12-09", "2026-12-11"])
        XCTAssertEqual(list[0], TrainingReminder(id: "anilha-lembrete-2026-11-30", date: "2026-11-30", hour: 5, minute: 30,
                                                 kind: "treino", title: "Treino de hoje", body: "Hoje tem Ficha A às 18:00."))
        XCTAssertEqual(list[1].body, "Hoje tem peito e tríceps às 18:00.")
        XCTAssertEqual(list[2].kind, "vespera_corrida")
        XCTAssertEqual(list[2].hour, 21)
        XCTAssertEqual(list[2].body, "Amanhã tem corrida às 07:00. Deixe a roupa separada.")
        XCTAssertTrue(list.allSatisfy { $0.id.hasPrefix(TrainingReminders.prefix) })
    }

    func testRemindersSkipPastDoneRestAndDisabled() {
        // Past 05:30 today: today's workout reminder is gone, and a gym day gives no run-eve reminder.
        XCTAssertEqual(TrainingReminders.upcoming(planData(), today: "2026-11-30", minutesNow: 6 * 60).first?.date, "2026-12-02")
        // Workout done today: the slot goes to tomorrow's run, as in claim_due_reminders.
        let done = ReadRow(fields: ["id": .string("s0"), "status": .string("done"), "local_date": .string("2026-11-30"), "split_key": .string("costas_biceps")])
        let afterDone = TrainingReminders.upcoming(planData(extra: ["sessions": [done]]), today: "2026-11-30", minutesNow: 6 * 60)
        XCTAssertEqual(afterDone.first?.kind, "vespera_corrida")
        XCTAssertEqual(afterDone.first?.body, "Amanhã tem corrida às 06:30. Deixe a roupa separada.")
        // A workout in progress today: no reminder for today.
        let active = ReadRow(fields: ["id": .string("s1"), "status": .string("active"), "local_date": .string("2026-11-30")])
        XCTAssertEqual(TrainingReminders.upcoming(planData(extra: ["sessions": [active]]), today: "2026-11-30", minutesNow: 0).first?.date, "2026-12-02")
        // Rest marked on Wednesday: neither Wednesday's workout nor a run-eve on Tuesday.
        let rest = ReadRow(fields: ["id": .string("o1"), "local_date": .string("2026-12-02"), "action": .string("rest")])
        let withRest = TrainingReminders.upcoming(planData(extra: ["day_overrides": [rest]]), today: "2026-11-30", minutesNow: 0)
        XCTAssertFalse(withRest.contains { $0.date == "2026-12-02" || $0.date == "2026-12-01" })
        // Turned off, or without a plan: nothing.
        XCTAssertTrue(TrainingReminders.upcoming(planData(enabled: false), today: "2026-11-30", minutesNow: 0).isEmpty)
        XCTAssertTrue(TrainingReminders.upcoming(planData(extra: ["plans": []]), today: "2026-11-30", minutesNow: 0).isEmpty)
        XCTAssertEqual(TrainingReminders.clock("7:05")?.0, 7)
        XCTAssertNil(TrainingReminders.clock("25:00"))
    }
}
