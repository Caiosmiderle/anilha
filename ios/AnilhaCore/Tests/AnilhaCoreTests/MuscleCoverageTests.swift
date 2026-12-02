@testable import AnilhaCore
import Foundation
import XCTest

final class MuscleCoverageTests: XCTestCase {
    private func catalog() throws -> [String: ReadRow] {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "chat", withExtension: "json", subdirectory: "Fixtures"))
        let rows = try JSONDecoder().decode(ReadRow.self, from: Data(contentsOf: url)).array("catalog")
        return Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })
    }

    /// Mesmos casos de src/engine/__tests__/coverage.test.ts.
    func testCoverageMatchesSite() throws {
        let ex = try catalog()
        let ombro = MuscleCoverage.of([("desenvolvimento-halteres-sentado", 3), ("elevacao-lateral", 3)], exercises: ex)
        XCTAssertEqual(ombro.map(\.id), ["ombros"])
        let shares = Dictionary(uniqueKeysWithValues: ombro[0].muscles.map { ($0.muscle, $0.sets) })
        XCTAssertEqual(shares["ombro_lateral"], 6)
        XCTAssertEqual(shares["ombro_anterior"], 3)
        XCTAssertEqual(shares["ombro_posterior"], 0)

        let peito = MuscleCoverage.of([("supino-reto-barra", 4), ("triceps-polia", 3)], exercises: ex)
        XCTAssertEqual(peito.map(\.id), ["peito", "bracos"])
        XCTAssertEqual(peito[1].muscles.first { $0.muscle == "triceps" },
                       MuscleCoverage.Share(muscle: "triceps", sets: 5, direct: 3, helper: 4))
        XCTAssertEqual(peito[1].muscles.first { $0.muscle == "biceps" }?.sets, 0)
    }
}
