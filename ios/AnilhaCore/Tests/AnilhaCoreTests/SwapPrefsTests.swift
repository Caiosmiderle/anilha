@testable import AnilhaCore
import XCTest

final class SwapPrefsTests: XCTestCase {
    private func s(_ id: String, _ at: Double, routine: String = "A", status: String = "done") -> ReadRow {
        ReadRow(fields: ["id": .string(id), "routine_id": .string(routine), "status": .string(status),
                         "started_at": .number(at), "deleted": .bool(false)])
    }
    private func swap(_ session: String, _ from: String, _ to: String) -> ReadRow {
        ReadRow(fields: ["id": .string("\(session)-\(from)"), "session_id": .string(session), "exercise_id": .string(to),
                         "original_exercise_id": .string(from), "deleted": .bool(false)])
    }

    /// Mesmos casos de src/engine/__tests__/swapPrefs.test.ts.
    func testRepeatedSwapMatchesSite() {
        let sessions = [s("1", 1), s("2", 2), s("3", 3)]
        let items = [swap("2", "leg-press-45", "hack-squat"), swap("3", "leg-press-45", "hack-squat")]
        XCTAssertEqual(SwapPrefs.repeated(sessions: sessions, items: items, routineID: "A",
                                          routineExerciseIDs: ["leg-press-45", "cadeira-extensora"]),
                       [SwapPrefs.Habit(original: "leg-press-45", replacement: "hack-squat", times: 2)])
        let two = [s("1", 1), s("2", 2), s("9", 9, routine: "B")]
        XCTAssertEqual(SwapPrefs.repeated(sessions: two, items: [swap("2", "x", "y")], routineID: "A", routineExerciseIDs: ["x"]), [])
        XCTAssertEqual(SwapPrefs.repeated(sessions: two, items: [swap("1", "x", "y"), swap("2", "x", "z")], routineID: "A",
                                          routineExerciseIDs: ["x"]), [])
        let open = [s("1", 1), s("2", 2), s("3", 3, status: "active")]
        let both = [swap("1", "x", "y"), swap("2", "x", "y")]
        XCTAssertEqual(SwapPrefs.repeated(sessions: open, items: both, routineID: "A", routineExerciseIDs: ["x"]).count, 1)
        XCTAssertEqual(SwapPrefs.repeated(sessions: open, items: both, routineID: "A", routineExerciseIDs: ["x", "y"]), [])
    }
}
