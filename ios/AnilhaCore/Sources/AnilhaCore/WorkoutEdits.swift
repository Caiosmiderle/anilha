import Foundation

/// Ações do treino em andamento que o site já tinha (ops.ts) e o iPhone não: treino em branco,
/// adicionar exercício, digitar séries, dor, notas, desfazer série e trocar o tipo da série.
extension Workout {
    /// types.ts Joint; o banco só aceita estas.
    public static let joints = ["ombro", "cotovelo", "joelho", "lombar", "punho"]
    /// Session.tsx SKIP_REASONS e SWAP_REASONS.
    public static let skipReasons = ["Já feito ontem", "Sem tempo", "Aparelho ocupado", "Dor ou desconforto"]
    public static let swapReasons = ["Aparelho ocupado", "Sem o equipamento", "Desconforto", "Preferência"]

    static func activeSession(_ data: ReadData, _ id: String?) -> ReadRow? {
        data.active("sessions").first { $0.id == id && $0.string("status") == "active" }
    }

    /// Texto livre do motivo: vazio vira nulo, no máximo 200 caracteres (limite do banco).
    public static func reason(_ text: String?) -> JSONValue {
        let clean = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? .null : .string(String(clean.prefix(200)))
    }

    /// StartSheet "Treino em branco": sessão sem ficha, os exercícios entram durante o treino.
    public static func startBlank(_ data: ReadData, today: String, now: Double, newID: () -> String = id) -> [PushChange] {
        guard !data.active("sessions").contains(where: { $0.string("status") == "active" }) else { return [] }
        let monday = LocalDay.add(today, -LocalDay.weekday(today))
        let deload = data.active("profiles").first?.string("deload_week") == monday
        return [PushChange("sessions", ReadRow(fields: ["id": .string(newID()), "deleted": .bool(false),
            "local_date": .string(today), "started_at": .number(floor(now)), "ended_at": .null, "status": .string("active"),
            "split_key": .string("livre"), "title": .string("Treino livre"), "routine_id": .null, "source": .string("blank"),
            "note": .null, "detail": .string("full"), "rest_started_at": .null, "rest_duration_sec": .null,
            "adjustments": .array(deload ? [.string("Semana leve: metade das séries e 10% menos carga.")] : []),
            "deload": deload ? .bool(true) : .null]))]
    }

    /// ops.ts addExercise: entra no fim, com 3 séries e a faixa e o descanso padrão do gerador.
    public static func addExercise(_ data: ReadData, session: String, exercise: ReadRow, today: String,
                                   newID: () -> String = id) -> [PushChange] {
        guard activeSession(data, session) != nil else { return [] }
        let onboarding = data.active("profiles").first?.object("onboarding") ?? ReadRow(fields: [:])
        let plan = RoutineEditing.added(exercise, params: onboarding)
        let position = (items(data, session).compactMap { $0.number("position") }.max() ?? -1) + 1
        let item = newID()
        let row = ReadRow(fields: ["id": .string(item), "deleted": .bool(false), "session_id": .string(session),
            "position": .number(position), "exercise_id": .string(exercise.id), "original_exercise_id": .null,
            "substitution_reason": .null, "status": .string("pending"), "skip_reason": .null, "planned_sets": .number(3),
            "target_min": plan.fields["target_min"] ?? .number(8), "target_max": plan.fields["target_max"] ?? .number(12),
            "rest_sec": plan.fields["rest_sec"] ?? .number(90), "warmup_sets": .number(0), "note": .null,
            "pain_joint": .null, "added": .bool(true), "superset": .null])
        return [PushChange("session_items", row)] +
            plannedSets(data, exercise: exercise, plan: row.changing(["sets": .number(3)]), session: session, item: item,
                        today: today, simple: false, newID: newID).map { PushChange("sets", $0) }
    }

    /// ops.ts markPain: a articulação fica no exercício do treino e vira um relato (dado de saúde:
    /// a tela só oferece com a permissão de saúde ligada, e o cache confere de novo).
    public static func markPain(_ data: ReadData, item: ReadRow, joint: String, today: String,
                                newID: () -> String = id) -> [PushChange] {
        guard joints.contains(joint), activeSession(data, item.string("session_id")) != nil,
              let exercise = item.string("exercise_id") else { return [] }
        return [PushChange("session_items", item.changing(["pain_joint": .string(joint)])),
                PushChange("pain_reports", ReadRow(fields: ["id": .string(newID()), "deleted": .bool(false),
                    "local_date": .string(today), "exercise_id": .string(exercise),
                    "session_id": item.fields["session_id"] ?? .null, "joint": .string(joint)]))]
    }

    /// ops.ts setItemNote / setSessionNote: vazio apaga; limites do banco (500 e 1000).
    public static func note(_ table: String, _ row: ReadRow, text: String) -> [PushChange] {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let limit = table == "sessions" ? 1000 : table == "sets" ? 300 : 500
        let value: JSONValue = clean.isEmpty ? .null : .string(String(clean.prefix(limit)))
        return (row.fields["note"] ?? .null) == value ? [] : [PushChange(table, row.changing(["note": value]))]
    }

    /// ops.ts uncompleteSet: a série marcada por engano volta a ficar por fazer (só no treino aberto).
    /// O descanso que ela começou também para (no site ele seguia contando).
    public static func uncomplete(_ data: ReadData, set: ReadRow) -> [PushChange] {
        guard let session = activeSession(data, set.string("session_id")),
              let live = data.active("sets").first(where: { $0.id == set.id }), let done = live.number("completed_at") else { return [] }
        var changes = [PushChange("sets", live.changing(["completed_at": .null]))]
        if session.number("rest_started_at") == floor(done) {
            changes.append(PushChange("sessions", session.changing(["rest_started_at": .null, "rest_duration_sec": .null])))
        }
        return changes
    }

    /// ops.ts toggleKind: aquecimento <-> trabalho; aquecimento não tem esforço.
    public static func toggleKind(_ data: ReadData, set: ReadRow) -> [PushChange] {
        guard activeSession(data, set.string("session_id")) != nil,
              let live = data.active("sets").first(where: { $0.id == set.id }) else { return [] }
        let kind = live.string("kind") == "work" ? "warmup" : "work"
        return [PushChange("sets", live.changing(["kind": .string(kind), "rir": kind == "warmup" ? .null : live.fields["rir"] ?? .null]))]
    }

    /// ops.ts applyParsedSets: preenche as séries pendentes do mesmo tipo, cria as que faltarem e
    /// começa o descanso da última.
    public static func applyParsed(_ data: ReadData, item: ReadRow, sets parsed: [QuickEntry.ParsedSet], now: Double,
                                   newID: () -> String = id) -> [PushChange] {
        guard let first = parsed.first, let session = activeSession(data, item.string("session_id")),
              item.string("status") != "skipped" else { return [] }
        let all = sets(data, item.id)
        let pending = all.filter { $0.number("completed_at") == nil && $0.string("kind") == first.kind }
        var position = Int(all.last?.number("position") ?? -1) + 1
        var changes: [PushChange] = []
        for (index, p) in parsed.enumerated() {
            let values: [String: JSONValue] = ["kind": .string(p.kind), "load_kg": jsonNumber(p.load_kg), "reps": jsonNumber(p.reps),
                "seconds": jsonNumber(p.seconds), "rir": jsonNumber(p.rir), "completed_at": .number(floor(now) + Double(index))]
            if index < pending.count {
                changes.append(PushChange("sets", pending[index].changing(values)))
            } else {
                changes.append(PushChange("sets", ReadRow(fields: ["id": .string(newID()), "deleted": .bool(false),
                    "session_id": item.fields["session_id"] ?? .null, "item_id": .string(item.id),
                    "exercise_id": item.fields["exercise_id"] ?? .null, "position": .number(Double(position)), "note": .null])
                    .changing(values)))
                position += 1
            }
        }
        changes.append(PushChange("session_items", item.changing(["status": .string("done")])))
        let duration = parsed.last?.kind == "warmup" ? 60 : item.number("rest_sec") ?? data.active("profiles").first?.number("rest_sec") ?? 90
        changes.append(PushChange("sessions", session.changing(["rest_started_at": duration > 0 ? .number(floor(now)) : .null,
                                                                "rest_duration_sec": duration > 0 ? .number(duration) : .null])))
        return changes
    }
}
