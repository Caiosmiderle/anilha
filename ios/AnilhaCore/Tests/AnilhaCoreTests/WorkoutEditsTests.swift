import Foundation
import XCTest
@testable import AnilhaCore

/// Paridade do treino no iPhone com o site: digitar séries (os mesmos exemplos de
/// signals.test.ts), treino em branco, adicionar exercício, dor, notas, desfazer série e motivos.
/// Dados fictícios.
final class WorkoutEditsTests: XCTestCase {
    private let lateral = ReadRow(fields: ["id": .string("elevacao-lateral"), "name": .string("Elevação lateral com halteres"),
                                           "measure": .string("weight_reps"), "increment_kg": .number(1), "primary_group": .string("ombros")])
    private let prancha = ReadRow(fields: ["id": .string("prancha"), "name": .string("Prancha"), "measure": .string("time"),
                                           "primary_group": .string("core"), "pattern": .string("core_frontal")])
    private let supino = ReadRow(fields: ["id": .string("supino"), "name": .string("Supino reto"), "measure": .string("weight_reps"),
                                          "increment_kg": .number(2.5), "compound": .bool(true), "primary_group": .string("peito")])

    private func sequence() -> () -> String {
        var n = 0
        return { n += 1; return "id\(n)" }
    }

    private func workout() -> ReadData {
        let session = ReadRow(fields: ["id": .string("s1"), "deleted": .bool(false), "status": .string("active"), "title": .string("Ficha A"),
                                       "local_date": .string("2026-12-06"), "started_at": .number(0)])
        let item = ReadRow(fields: ["id": .string("i1"), "deleted": .bool(false), "session_id": .string("s1"), "position": .number(0),
                                    "exercise_id": .string("supino"), "status": .string("pending"), "planned_sets": .number(2),
                                    "target_min": .number(8), "target_max": .number(12), "rest_sec": .number(120)])
        func set(_ id: String, _ position: Int, done: Bool = false) -> ReadRow {
            ReadRow(fields: ["id": .string(id), "deleted": .bool(false), "session_id": .string("s1"), "item_id": .string("i1"),
                             "exercise_id": .string("supino"), "position": .number(Double(position)), "kind": .string("work"),
                             "load_kg": .number(40), "reps": .number(10), "seconds": .null, "rir": .null, "note": .null,
                             "completed_at": done ? .number(1000) : .null])
        }
        return ReadData(tables: ["sessions": [session], "session_items": [item], "sets": [set("a1", 0, done: true), set("a2", 1)],
                                 "profiles": [ReadRow(fields: ["id": .string("u"), "unit": .string("kg"),
                                                               "onboarding": .object(["goal": .string("hipertrofia"), "level": .string("intermediario")])])]])
    }

    // MARK: Digitar séries

    func testQuickEntryReadsLoadRepsAndEffort() {
        let r = QuickEntry.parse("6kg 15 15 15 pesado", current: lateral)
        XCTAssertTrue(r.ok)
        XCTAssertEqual(r.sets, [
            .init(kind: "work", load_kg: 6, reps: 15, seconds: nil, rir: nil),
            .init(kind: "work", load_kg: 6, reps: 15, seconds: nil, rir: nil),
            .init(kind: "work", load_kg: 6, reps: 15, seconds: nil, rir: 1),
        ])
        XCTAssertEqual(r.preview, "Elevação lateral com halteres: 3 séries de trabalho, 6 kg × 15. Última: pesado.")
    }

    func testQuickEntryFindsExerciseByName() {
        let r = QuickEntry.parse("prancha 40s 3x", current: lateral, candidates: [supino, prancha])
        XCTAssertTrue(r.ok)
        XCTAssertEqual(r.exerciseID, "prancha")
        XCTAssertEqual(r.sets.map(\.seconds), [40, 40, 40])
    }

    func testQuickEntryDecimalCommaWarmupAndEffortPerSet() {
        let a = QuickEntry.parse("12,5 kg 3x10", current: lateral)
        XCTAssertEqual(a.sets.count, 3)
        XCTAssertEqual(a.sets.first?.load_kg, 12.5)
        let w = QuickEntry.parse("4kg 2x15 aquecimento", current: lateral)
        XCTAssertTrue(w.sets.allSatisfy { $0.kind == "warmup" && $0.rir == nil })
        let e = QuickEntry.parse("20kg 15 fácil 15 ok 15 no limite", current: lateral)
        XCTAssertEqual(e.sets.map(\.rir), [3, 2, 0])
    }

    func testQuickEntryRefusesWhatItDoesNotUnderstand() {
        let r = QuickEntry.parse("6kg quinze quinze", current: lateral)
        XCTAssertFalse(r.ok)
        XCTAssertFalse(r.unknown.isEmpty)
        XCTAssertEqual(r.text, "6kg quinze quinze")
        XCTAssertFalse(QuickEntry.parse("", current: lateral).ok)
        XCTAssertFalse(QuickEntry.parse("6kg 999", current: lateral).ok)
    }

    func testApplyParsedFillsPendingThenAddsAndStartsRest() throws {
        let data = workout()
        let item = try XCTUnwrap(data.active("session_items").first)
        let parsed = QuickEntry.parse("42,5kg 9 8 pesado", current: supino).sets
        let changes = Workout.applyParsed(data, item: item, sets: parsed, now: 5000, newID: sequence())
        let sets = changes.filter { $0.table == "sets" }.map(\.row)
        XCTAssertEqual(sets.map(\.id), ["a2", "id1"])
        XCTAssertEqual(sets.map { $0.number("reps") }, [9, 8])
        XCTAssertEqual(sets.map { $0.number("completed_at") }, [5000, 5001])
        XCTAssertEqual(sets.last?.number("rir"), 1)
        XCTAssertEqual(sets.last?.number("position"), 2)
        let session = try XCTUnwrap(changes.first { $0.table == "sessions" }?.row)
        XCTAssertEqual(session.number("rest_duration_sec"), 120)
        XCTAssertEqual(changes.first { $0.table == "session_items" }?.row.string("status"), "done")
    }

    // MARK: Começar do zero e adicionar

    func testBlankWorkoutStartsWithoutRoutine() throws {
        let none = ReadData(tables: [:])
        let changes = Workout.startBlank(none, today: "2026-12-06", now: 10, newID: sequence())
        let row = try XCTUnwrap(changes.first?.row)
        XCTAssertEqual(row.string("source"), "blank")
        XCTAssertEqual(row.string("split_key"), "livre")
        XCTAssertEqual(row.string("title"), "Treino livre")
        XCTAssertNil(row.string("routine_id"))
        XCTAssertEqual(Workout.startBlank(workout(), today: "2026-12-06", now: 10), [], "só um treino aberto por vez")
    }

    func testAddExerciseGoesLastWithThreeSets() throws {
        let data = workout()
        let changes = Workout.addExercise(data, session: "s1", exercise: lateral, today: "2026-12-06", newID: sequence())
        let item = try XCTUnwrap(changes.first { $0.table == "session_items" }?.row)
        XCTAssertEqual(item.number("position"), 1)
        XCTAssertEqual(item.bool("added"), true)
        XCTAssertEqual(item.number("planned_sets"), 3)
        XCTAssertEqual(item.number("target_min"), 10)
        XCTAssertEqual(item.number("target_max"), 15)
        XCTAssertEqual(changes.filter { $0.table == "sets" }.count, 3)
        XCTAssertTrue(changes.filter { $0.table == "sets" }.allSatisfy { $0.row.string("item_id") == item.id && $0.row.string("kind") == "work" })
        XCTAssertEqual(Workout.addExercise(data, session: "outra", exercise: lateral, today: "2026-12-06"), [])
    }

    // MARK: Dor, notas, desfazer, tipo e motivos

    func testMarkPainWritesItemAndReport() throws {
        let data = workout()
        let item = try XCTUnwrap(data.active("session_items").first)
        let changes = Workout.markPain(data, item: item, joint: "ombro", today: "2026-12-06", newID: sequence())
        XCTAssertEqual(changes.map(\.table), ["session_items", "pain_reports"])
        XCTAssertEqual(changes[0].row.string("pain_joint"), "ombro")
        XCTAssertEqual(changes[1].row.string("exercise_id"), "supino")
        XCTAssertEqual(changes[1].row.string("session_id"), "s1")
        XCTAssertEqual(Workout.markPain(data, item: item, joint: "quadril", today: "2026-12-06"), [])
    }

    func testNotesTrimAndClear() throws {
        let data = workout()
        let session = try XCTUnwrap(data.active("sessions").first)
        XCTAssertEqual(Workout.note("sessions", session, text: "  banco no 4  ").first?.row.string("note"), "banco no 4")
        XCTAssertEqual(Workout.note("sessions", session, text: "   "), [], "nota vazia sobre nota vazia não grava")
        let long = String(repeating: "a", count: 900)
        XCTAssertEqual(Workout.note("session_items", session, text: long).first?.row.string("note")?.count, 500)
    }

    func testUncompleteAndToggleKind() throws {
        let data = workout()
        let done = try XCTUnwrap(data.active("sets").first { $0.id == "a1" })
        let undo = Workout.uncomplete(data, set: done)
        XCTAssertEqual(undo.first?.row.fields["completed_at"], .null)
        let pending = try XCTUnwrap(data.active("sets").first { $0.id == "a2" })
        XCTAssertEqual(Workout.uncomplete(data, set: pending), [])
        let toggled = Workout.toggleKind(data, set: done.changing(["rir": .number(2)]))
        XCTAssertEqual(toggled.first?.row.string("kind"), "warmup")
        XCTAssertEqual(toggled.first?.row.fields["rir"], .null)
    }

    func testSkipAndSwapKeepTheReason() throws {
        let data = workout()
        let item = try XCTUnwrap(data.active("session_items").first)
        XCTAssertEqual(Workout.skip(data, item: item, reason: "Sem tempo").first?.row.string("skip_reason"), "Sem tempo")
        XCTAssertEqual(Workout.skip(data, item: item).first?.row.fields["skip_reason"], .null)
        let swap = Workout.substitute(data, item: item, exercise: lateral, catalog: [supino, lateral], today: "2026-12-06",
                                      reason: "Aparelho ocupado", newID: sequence())
        let added = try XCTUnwrap(swap.last { $0.table == "session_items" && $0.row.string("exercise_id") == "elevacao-lateral" }?.row)
        XCTAssertEqual(added.string("substitution_reason"), "Aparelho ocupado")
    }
}
