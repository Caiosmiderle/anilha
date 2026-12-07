import XCTest
@testable import AnilhaCore

/// Cardio no iPhone com as regras do site (RunSheet e ops.ts saveRun/deleteRun). Dados fictícios.
final class CardioTests: XCTestCase {
    private func sequence() -> () -> String {
        var n = 0
        return { n += 1; return "c\(n)" }
    }

    private func run(_ id: String, _ day: String, km: Double, source: String = "manual") -> ReadRow {
        ReadRow(fields: ["id": .string(id), "deleted": .bool(false), "local_date": .string(day), "distance_km": .number(km),
                         "activity": .null, "duration_sec": .number(km * 360), "run_type": .string("leve"), "source": .string(source)])
    }

    func testDurationAcceptsMinutesClockAndHours() {
        XCTAssertEqual(Cardio.parseDuration("45"), 2700)
        XCTAssertEqual(Cardio.parseDuration("45:30"), 2730)
        XCTAssertEqual(Cardio.parseDuration("1:05:00"), 3900)
        XCTAssertEqual(Cardio.parseDuration("1h05"), 3900)
        XCTAssertEqual(Cardio.parseDuration("1h"), 3600)
        XCTAssertEqual(Cardio.parseDuration("30min"), 1800)
        XCTAssertNil(Cardio.parseDuration(""))
        XCTAssertNil(Cardio.parseDuration("meia hora"))
        XCTAssertNil(Cardio.parseDuration("0"))
    }

    func testEllipticalHasNoDistanceAndKeepsEffort() throws {
        let changes = try Cardio.save(ReadData(tables: [:]), .init(localDate: "2026-12-05", activity: "eliptico", distanceKm: 4,
                                                                   durationSec: 1800, rpe: 7, note: "  depois do treino "),
                                      today: "2026-12-06", newID: sequence())
        XCTAssertEqual(changes.count, 1)
        let row = changes[0].row
        XCTAssertEqual(changes[0].table, "runs")
        XCTAssertEqual(row.string("activity"), "eliptico")
        XCTAssertEqual(row.fields["distance_km"], .null, "elíptico não pergunta distância")
        XCTAssertEqual(row.number("rpe"), 7)
        XCTAssertEqual(row.string("note"), "depois do treino")
        XCTAssertEqual(row.string("source"), "manual")
        XCTAssertEqual(Cardio.title(row), "Elíptico de 30 min")
    }

    func testRunNeedsDistanceAndFutureIsRefused() {
        XCTAssertThrowsError(try Cardio.save(ReadData(tables: [:]), .init(localDate: "2026-12-06", activity: "corrida", distanceKm: nil, durationSec: 1800),
                                             today: "2026-12-06")) { XCTAssertEqual($0 as? Cardio.Problem, .distance) }
        XCTAssertThrowsError(try Cardio.save(ReadData(tables: [:]), .init(localDate: "2026-12-07", activity: "bike", distanceKm: 20, durationSec: 3600),
                                             today: "2026-12-06")) { XCTAssertEqual($0 as? Cardio.Problem, .date) }
        XCTAssertThrowsError(try Cardio.save(ReadData(tables: [:]), .init(localDate: "2026-12-06", activity: "bike", distanceKm: 20, durationSec: 0),
                                             today: "2026-12-06"))
    }

    func testFirstTenKilometersBecomesAMilestone() throws {
        let data = ReadData(tables: ["runs": [run("r1", "2026-11-01", km: 8)], "records": []])
        let changes = try Cardio.save(data, .init(localDate: "2026-12-06", activity: "corrida", distanceKm: 10.02, durationSec: 3300),
                                      today: "2026-12-06", newID: sequence())
        let records = changes.filter { $0.table == "records" }.map(\.row)
        XCTAssertEqual(records.map { $0.string("exercise_name") }, ["Primeira vez nos 10 km"])
        XCTAssertEqual(records.first?.string("run_id"), "c1")
        XCTAssertEqual(records.first?.number("value"), 10.02)
    }

    func testDeletingTheRunTakesItsRecordAway() throws {
        let r = run("r1", "2026-11-01", km: 10)
        let record = ReadRow(fields: ["id": .string("run:marco:Primeira vez nos 10 km:r1"), "deleted": .bool(false), "run_id": .string("r1"),
                                      "value": .number(10), "kind": .string("marco")])
        let changes = try Cardio.delete(ReadData(tables: ["runs": [r], "records": [record]]), run: r)
        XCTAssertEqual(changes.map(\.table), ["runs", "records"])
        XCTAssertTrue(changes.allSatisfy(\.row.deleted))
    }

    func testCrunningRunsStayWithCrunning() {
        let r = run("cr", "2026-12-01", km: 5, source: "crunning")
        let data = ReadData(tables: ["runs": [r]])
        XCTAssertThrowsError(try Cardio.delete(data, run: r))
        XCTAssertThrowsError(try Cardio.save(data, .init(id: "cr", localDate: "2026-12-01", activity: "corrida", distanceKm: 6, durationSec: 1800),
                                             today: "2026-12-06"))
    }

    func testStravaActivityIsAnImportWithItsId() throws {
        let changes = try Cardio.save(ReadData(tables: [:]), .init(localDate: "2026-12-04", activity: Cardio.fromStrava("Ride") ?? "", distanceKm: 21.456,
                                                                   durationSec: 3000, externalID: "strava:123", stravaID: "123", startedAt: 1000),
                                      today: "2026-12-06", newID: sequence())
        let row = try XCTUnwrap(changes.first?.row)
        XCTAssertEqual(row.string("activity"), "bike")
        XCTAssertEqual(row.number("distance_km"), 21.46)
        XCTAssertEqual(row.string("source"), "import")
        XCTAssertEqual(row.string("external_id"), "strava:123")
        XCTAssertEqual(row.string("strava_id"), "123")
        XCTAssertNil(Cardio.fromStrava("WeightTraining"), "musculação fica com o treino do Anilha")
        XCTAssertNil(Cardio.fromStrava("Yoga"))
    }
}
