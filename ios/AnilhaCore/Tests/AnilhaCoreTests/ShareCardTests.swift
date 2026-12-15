import XCTest
@testable import AnilhaCore

/// O cartão do treino com os mesmos casos de src/lib/__tests__/shareCard.test.ts. Dados fictícios.
final class ShareCardTests: XCTestCase {
    private let start = 1_792_400_400_000.0
    private func row(_ f: [String: JSONValue]) -> ReadRow { ReadRow(fields: f.merging(["deleted": .bool(false)]) { a, _ in a }) }
    private let catalog: [ReadRow] = [
        ReadRow(fields: ["id": .string("supino"), "name": .string("Supino reto com barra"), "measure": .string("weight_reps"), "bodyweight": .bool(false)]),
        ReadRow(fields: ["id": .string("flexao"), "name": .string("Flexão de braços"), "measure": .string("reps"), "bodyweight": .bool(true)]),
        ReadRow(fields: ["id": .string("prancha"), "name": .string("Prancha"), "measure": .string("time"), "bodyweight": .bool(true)]),
        ReadRow(fields: ["id": .string("crucifixo"), "name": .string("Crucifixo"), "measure": .string("weight_reps"), "bodyweight": .bool(false)]),
    ]
    private func item(_ id: String, _ ex: String, _ pos: Double, _ status: String = "done") -> ReadRow {
        row(["id": .string(id), "session_id": .string("s1"), "exercise_id": .string(ex), "position": .number(pos), "status": .string(status)])
    }
    private var n = 0
    private func set(_ item: String, _ load: Double?, _ reps: Double?, _ sec: Double? = nil, kind: String = "work", done: Bool = true) -> ReadRow {
        n += 1
        return row(["id": .string("set\(n)"), "item_id": .string(item), "kind": .string(kind), "position": .number(Double(n)),
                    "load_kg": load.map(JSONValue.number) ?? .null, "reps": reps.map(JSONValue.number) ?? .null,
                    "seconds": sec.map(JSONValue.number) ?? .null, "completed_at": done ? .number(start + 1000) : .null])
    }
    private func session(ended: Bool = true) -> ReadRow {
        row(["id": .string("s1"), "title": .string("Peito e tríceps"), "local_date": .string("2026-10-19"), "status": .string("done"),
             "started_at": .number(start), "ended_at": ended ? .number(start + 52 * 60_000) : .null])
    }
    private func data(items: [ReadRow], sets: [ReadRow], records: [ReadRow] = [], lb: Bool = false, ended: Bool = true) -> ReadData {
        ReadData(tables: ["sessions": [session(ended: ended)], "session_items": items, "sets": sets, "records": records,
                          "profiles": [row(["id": .string("p"), "unit": .string(lb ? "lb" : "kg")])]])
    }
    private func full(lb: Bool = false) -> ReadData {
        n = 0
        let items = [item("i2", "flexao", 1), item("i1", "supino", 0), item("i3", "prancha", 2), item("i4", "crucifixo", 3, "skipped")]
        let sets = [set("i1", 20, 10, kind: "warmup"), set("i1", 60, 10), set("i1", 62.5, 8), set("i1", 60, 9),
                    set("i2", nil, 15), set("i2", nil, 20), set("i3", nil, nil, 45), set("i3", nil, nil, 60),
                    set("i1", 100, 1, done: false)]
        let records = [
            row(["id": .string("r1"), "session_id": .string("s1"), "exercise_name": .string("Supino reto com barra"), "kind": .string("carga"), "value": .number(62.5), "unit": .string("kg")]),
            row(["id": .string("r2"), "session_id": .string("s1"), "exercise_name": .string("Supino reto com barra"), "kind": .string("e1rm"), "value": .number(78.3), "unit": .string("kg")]),
            row(["id": .string("r3"), "session_id": .string("s1"), "exercise_name": .string("Flexão de braços"), "kind": .string("repeticoes"), "value": .number(20), "unit": .string("reps")]),
            row(["id": .string("r4"), "session_id": .string("outra"), "exercise_name": .string("Outro"), "kind": .string("carga"), "value": .number(1), "unit": .string("kg")]),
        ]
        return data(items: items, sets: sets, records: records, lb: lb)
    }

    func testTitleDateDurationSetsVolumeBestSetAndRecords() throws {
        let card = try XCTUnwrap(ShareCard.make(full(), sessionID: "s1", catalog: catalog))
        XCTAssertEqual(card.title, "Peito e tríceps")
        XCTAssertEqual(card.date, "Segunda, 19/10")
        XCTAssertEqual(card.duration, "52 min")
        XCTAssertEqual(card.workSets, 7)
        XCTAssertEqual(card.volume, "1.640 kg", "só as séries de trabalho com peso: 600 + 500 + 540")
        XCTAssertEqual(card.exercises, [.init(name: "Supino reto com barra", best: "62,5 kg × 8"),
                                        .init(name: "Flexão de braços", best: "20 reps"),
                                        .init(name: "Prancha", best: "60 s")])
        XCTAssertEqual(card.more, 0)
        XCTAssertEqual(card.records, ["Supino reto com barra: 62,5 kg", "Supino reto com barra: 78,5 kg de 1RM estimado", "Flexão de braços: 20 reps"])
    }

    func testPoundsNoEndAndNoLoadLeaveThingsOut() throws {
        XCTAssertEqual(ShareCard.make(full(lb: true), sessionID: "s1", catalog: catalog)?.volume, "3.616 lb")
        n = 0
        let bare = try XCTUnwrap(ShareCard.make(data(items: [item("i2", "flexao", 0)], sets: [set("i2", nil, 12)], ended: false), sessionID: "s1", catalog: catalog))
        XCTAssertNil(bare.duration)
        XCTAssertNil(bare.volume)
        XCTAssertEqual(bare.records, [])
    }

    func testShowsAtMostSixExercisesAndCountsTheRest() throws {
        n = 0
        let many = (0..<8).map { item("x\($0)", "supino", Double($0)) }
        let card = try XCTUnwrap(ShareCard.make(data(items: many, sets: many.map { set($0.id, 40, 10) }), sessionID: "s1", catalog: catalog))
        XCTAssertEqual(card.exercises.count, ShareCard.maxExercises)
        XCTAssertEqual(card.more, 2)
    }

    func testDurationFormats() {
        XCTAssertEqual(ShareCard.duration(45), "45 s")
        XCTAssertEqual(ShareCard.duration(3900), "1h05")
        XCTAssertEqual(ShareCard.thousands(1234567), "1.234.567")
    }
}
