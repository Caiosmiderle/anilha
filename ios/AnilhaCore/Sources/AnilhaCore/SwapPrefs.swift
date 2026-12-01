import Foundation

/// Troca repetida vira padrão, a mesma regra de src/engine/swapPrefs.ts: o mesmo exercício da
/// ficha trocado pelo mesmo substituto nos últimos 2 treinos concluídos dessa ficha.
public enum SwapPrefs {
    public struct Habit: Sendable, Equatable {
        public let original: String
        public let replacement: String
        public let times: Int
    }

    public static let habit = 2

    public static func repeated(sessions: [ReadRow], items: [ReadRow], routineID: String,
                                routineExerciseIDs: [String], need: Int = habit) -> [Habit] {
        let last = sessions
            .filter { !$0.deleted && $0.string("status") == "done" && $0.string("routine_id") == routineID }
            .sorted { ($0.number("started_at") ?? 0) > ($1.number("started_at") ?? 0) }
            .prefix(need)
        guard last.count == need else { return [] }
        var seen = Set<String>(), out: [Habit] = []
        for original in routineExerciseIDs where seen.insert(original).inserted {
            var replacement: String?, ok = true
            for session in last {
                let swapped = items.first {
                    !$0.deleted && $0.string("session_id") == session.id
                        && $0.string("original_exercise_id") == original && $0.string("exercise_id") != original
                }
                guard let swapped, let to = swapped.string("exercise_id"), replacement == nil || replacement == to
                else { ok = false; break }
                replacement = to
            }
            if ok, let replacement, !routineExerciseIDs.contains(replacement) {
                out.append(Habit(original: original, replacement: replacement, times: need))
            }
        }
        return out
    }

    /// A ficha recebe o substituto no mesmo lugar (séries, aquecimento e posição ficam;
    /// repetições e descanso seguem o exercício) e o perfil guarda a preferência para os
    /// próximos planos. O item do treino aberto que ainda não começou troca na hora.
    public static func changes(_ data: ReadData, routineID: String, original: String, replacement: ReadRow,
                               catalog: [ReadRow], today: String, sessionID: String?) -> [PushChange] {
        let profile = data.active("profiles").first
        let params = profile?.object("onboarding") ?? ReadRow(fields: [:])
        let defaults = RoutineEditing.added(replacement, params: params)
        var out = data.active("routine_items")
            .filter { $0.string("routine_id") == routineID && $0.string("exercise_id") == original }
            .map { PushChange("routine_items", $0.changing([
                "exercise_id": .string(replacement.id), "target_min": defaults.fields["target_min"] ?? .null,
                "target_max": defaults.fields["target_max"] ?? .null, "rest_sec": defaults.fields["rest_sec"] ?? .null,
            ])) }
        if let profile, case .object(var onboarding) = profile.fields["onboarding"] {
            var prefs: [String: JSONValue] = [:]
            if case .object(let current) = onboarding["swap_prefs"] { prefs = current }
            prefs[original] = .string(replacement.id)
            onboarding["swap_prefs"] = .object(prefs)
            out.append(PushChange("profiles", profile.changing(["onboarding": .object(onboarding)])))
        }
        if let sessionID,
           let open = data.active("session_items").first(where: {
               $0.string("session_id") == sessionID && $0.string("status") == "pending" && $0.string("exercise_id") == original
           }),
           !data.active("sets").contains(where: { $0.string("item_id") == open.id && $0.number("completed_at") != nil }) {
            out += Workout.substitute(data, item: open, exercise: replacement, catalog: catalog, today: today)
        }
        return out
    }
}
