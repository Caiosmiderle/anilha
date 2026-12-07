import Foundation

/// Cardio na tabela `runs`, como o site faz (engine/cardio.ts, RunSheet.tsx e ops.ts saveRun,
/// deleteRun e recomputeRunRecords): corrida, caminhada, bike, elíptico, natação, remo, escada e
/// outro. Corrida tem tipo e distância obrigatória; os outros guardam tempo e esforço, e distância
/// onde a pessoa sabe (bike, caminhada, natação, remo). As corridas que vêm do CRUNNING
/// (`source` "crunning") são dele: o iPhone não edita nem apaga, igual ao site.
public enum Cardio {
    public struct Kind: Sendable, Hashable, Identifiable {
        public let id: String
        public let label: String
        public let noun: String
        public let fem: Bool
        /// Unidade em que a distância é digitada, ou nil quando não se pergunta.
        public let distance: String?
        public let symbol: String
    }

    public static let kinds: [Kind] = [
        Kind(id: "corrida", label: "Corrida", noun: "corrida", fem: true, distance: "km", symbol: "figure.run"),
        Kind(id: "caminhada", label: "Caminhada", noun: "caminhada", fem: true, distance: "km", symbol: "figure.walk"),
        Kind(id: "bike", label: "Bike", noun: "bike", fem: true, distance: "km", symbol: "figure.outdoor.cycle"),
        Kind(id: "eliptico", label: "Elíptico", noun: "elíptico", fem: false, distance: nil, symbol: "figure.elliptical"),
        Kind(id: "natacao", label: "Natação", noun: "natação", fem: true, distance: "m", symbol: "figure.pool.swim"),
        Kind(id: "remo", label: "Remo", noun: "remo", fem: false, distance: "m", symbol: "figure.rower"),
        Kind(id: "escada", label: "Escada", noun: "escada", fem: true, distance: nil, symbol: "figure.stair.stepper"),
        Kind(id: "outro", label: "Outro cardio", noun: "cardio", fem: false, distance: nil, symbol: "heart.circle"),
    ]
    public static let runTypes = [("leve", "Leve"), ("longo", "Longo"), ("intervalado", "Qualidade")]

    public static func kind(_ id: String?) -> Kind { kinds.first { $0.id == (id ?? "corrida") } ?? kinds[0] }
    /// Linhas antigas sem `activity` são corrida.
    public static func activity(_ row: ReadRow) -> String { row.string("activity") ?? "corrida" }

    /// "Corrida leve", "Bike".
    public static func name(_ row: ReadRow) -> String {
        let k = activity(row)
        guard k == "corrida" else { return kind(k).label }
        switch row.string("run_type") { case "longo": return "Corrida longa"; case "intervalado": return "Corrida de qualidade"; default: return "Corrida leve" }
    }

    /// "5 km", "1.500 m"; nil sem distância.
    public static func distanceText(_ row: ReadRow) -> String? {
        guard let km = row.number("distance_km"), km > 0 else { return nil }
        if kind(activity(row)).distance == "m" {
            return "\(Int((km * 1000).rounded()).formatted(.number.locale(Locale(identifier: "pt_BR")))) m"
        }
        return "\(km.formatted(.number.precision(.fractionLength(0...2)).locale(Locale(identifier: "pt_BR")))) km"
    }

    /// "Corrida leve de 5 km", "Elíptico de 30 min".
    public static func title(_ row: ReadRow) -> String {
        "\(name(row)) de \(distanceText(row) ?? "\(Int(((row.number("duration_sec") ?? 0) / 60).rounded())) min")"
    }

    /// RunSheet parseDuration: "45" (min), "45:30", "1:05:00"; e "1h05" como 1 hora e 5 minutos.
    public static func parseDuration(_ text: String) -> Int? {
        var t = text.trimmingCharacters(in: .whitespaces).lowercased().replacingOccurrences(of: "min", with: "")
        // "1h05" e "1h" são horas e minutos. (O site troca o h por ":" e lê 1:05 como minuto e segundo.)
        if let h = t.range(of: "h") {
            let horas = Double(t[..<h.lowerBound].trimmingCharacters(in: .whitespaces))
            let resto = t[h.upperBound...].trimmingCharacters(in: .whitespaces)
            let minutos = resto.isEmpty ? 0 : Double(resto)
            guard let horas, let minutos, horas >= 0, minutos >= 0 else { return nil }
            let total = (horas * 3600 + minutos * 60).rounded()
            return total > 0 && total <= 172_800 ? Int(total) : nil
        }
        guard !t.isEmpty else { return nil }
        let parts = t.split(separator: ":", omittingEmptySubsequences: false).map { Double($0.trimmingCharacters(in: .whitespaces)) }
        guard parts.allSatisfy({ $0 != nil && $0! >= 0 && $0!.isFinite }) else { return nil }
        let p = parts.map { $0! }
        let total: Double
        switch p.count {
        case 1: total = (p[0] * 60).rounded()
        case 2: total = p[0] * 60 + p[1]
        case 3: total = p[0] * 3600 + p[1] * 60 + p[2]
        default: return nil
        }
        return total > 0 && total <= 172_800 ? Int(total) : nil
    }

    public struct Input: Sendable, Equatable {
        public var id: String?
        public var localDate: String
        public var activity: String
        public var distanceKm: Double?
        public var durationSec: Int
        public var runType: String
        public var rpe: Int?
        public var note: String?
        /// Atividade de fora (Strava): o mesmo id não entra duas vezes.
        public var externalID: String?
        public var stravaID: String?
        public var startedAt: Double?
        public init(id: String? = nil, localDate: String, activity: String, distanceKm: Double?, durationSec: Int,
                    runType: String = "leve", rpe: Int? = nil, note: String? = nil, externalID: String? = nil,
                    stravaID: String? = nil, startedAt: Double? = nil) {
            self.id = id; self.localDate = localDate; self.activity = activity; self.distanceKm = distanceKm
            self.durationSec = durationSec; self.runType = runType; self.rpe = rpe; self.note = note
            self.externalID = externalID; self.stravaID = stravaID; self.startedAt = startedAt
        }
    }

    public enum Problem: Error, Equatable, LocalizedError {
        case duration, distance, date, notYours
        public var errorDescription: String? {
            switch self {
            case .duration: "Informe o tempo, por exemplo 45 ou 45:30."
            case .distance: "Informe a distância (até 300 km)."
            case .date: "A data não pode ser no futuro."
            case .notYours: "Esta corrida veio do CRUNNING: edite por lá."
            }
        }
    }

    /// As mesmas regras do banco (runs): o cache confere de novo antes de gravar.
    public static func validate(_ row: ReadRow, today: String = LocalDay.today()) throws {
        guard !row.deleted else { return }
        let act = row.string("activity")
        guard act == nil || kinds.dropFirst().contains(where: { $0.id == act }) else { throw Problem.distance }
        guard let date = row.string("local_date"), validDay(date), date <= today else { throw Problem.date }
        guard let sec = row.number("duration_sec"), sec > 0, sec <= 172_800, sec == sec.rounded() else { throw Problem.duration }
        if let km = row.number("distance_km") {
            guard km > 0, km <= 300 else { throw Problem.distance }
        } else if act == nil { throw Problem.distance }
        guard ["leve", "longo", "intervalado"].contains(row.string("run_type") ?? "") else { throw Problem.distance }
        if let rpe = row.number("rpe") { guard rpe >= 1, rpe <= 10, rpe == rpe.rounded() else { throw Problem.duration } }
        guard ["manual", "import"].contains(row.string("source") ?? "") else { throw Problem.notYours }
    }

    static func validDay(_ day: String) -> Bool {
        let parts = day.split(separator: "-")
        guard day.count == 10, parts.count == 3, let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
              (1...12).contains(m), d >= 1 else { return false }
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let first = c.date(from: DateComponents(year: y, month: m, day: 1)),
              let days = c.range(of: .day, in: .month, for: first)?.count else { return false }
        return d <= days
    }

    /// ops.ts saveRun, com os recordes de corrida recalculados no mesmo lote.
    public static func save(_ data: ReadData, _ input: Input, today: String = LocalDay.today(),
                            newID: () -> String = Workout.id) throws -> [PushChange] {
        let existing = input.id.flatMap { id in data.active("runs").first { $0.id == id } }
        if let existing, existing.string("source") == "crunning" { throw Problem.notYours }
        guard input.durationSec > 0, input.durationSec <= 172_800 else { throw Problem.duration }
        let k = kind(input.activity)
        var km = input.distanceKm.flatMap { $0 > 0 ? ($0 * 100).rounded() / 100 : nil }
        if k.distance == nil { km = nil }
        if k.id == "corrida", km == nil { throw Problem.distance }
        if let km, km > 300 { throw Problem.distance }
        let note = (input.note ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        // Um campo por linha: o dicionário literal inteiro estourava o tempo do verificador de tipos.
        var fields: [String: JSONValue] = existing?.fields ?? [:]
        let corrida = k.id == "corrida"
        let runType = corrida && ["leve", "longo", "intervalado"].contains(input.runType) ? input.runType : "leve"
        let source = existing?.string("source") ?? (input.externalID == nil ? "manual" : "import")
        fields["id"] = .string(input.id ?? newID())
        fields["deleted"] = .bool(false)
        fields["local_date"] = .string(input.localDate)
        fields["distance_km"] = km.map { JSONValue.number($0) } ?? JSONValue.null
        fields["activity"] = corrida ? JSONValue.null : JSONValue.string(k.id)
        fields["duration_sec"] = .number(Double(input.durationSec))
        fields["run_type"] = .string(runType)
        if let rpe = input.rpe { fields["rpe"] = .number(Double(min(10, max(1, rpe)))) } else { fields["rpe"] = .null }
        fields["note"] = note.isEmpty ? JSONValue.null : JSONValue.string(String(note.prefix(500)))
        fields["source"] = .string(source)
        if let external = input.externalID { fields["external_id"] = .string(String(external.prefix(120))) }
        else if fields["external_id"] == nil { fields["external_id"] = .null }
        if let s = input.stravaID { fields["strava_id"] = .string(s) }
        if fields["started_at"] == nil || fields["started_at"] == JSONValue.null {
            if let started = input.startedAt { fields["started_at"] = .number(started) } else { fields["started_at"] = .null }
        }
        let row = ReadRow(fields: fields)
        try validate(row, today: today)
        var after = data
        after.tables["runs"] = (data.tables["runs"] ?? []).filter { $0.id != row.id } + [row]
        return [PushChange("runs", row)] + runRecords(after, before: data)
    }

    /// ops.ts deleteRun: some do histórico e os recordes são recalculados.
    public static func delete(_ data: ReadData, run: ReadRow) throws -> [PushChange] {
        guard run.string("source") != "crunning" else { throw Problem.notYours }
        let gone = run.changing(["deleted": .bool(true)])
        var after = data
        after.tables["runs"] = (data.tables["runs"] ?? []).filter { $0.id != run.id } + [gone]
        return [PushChange("runs", gone)] + runRecords(after, before: data)
    }

    /// records.ts runMilestones: os marcos (10 km, meia, maratona) e a corrida mais longa.
    static let milestones: [(Double, String)] = [(10, "Primeira vez nos 10 km"), (21.0975, "Primeira meia maratona"), (42.195, "Primeira maratona")]

    static func runRecordRows(_ data: ReadData) -> [String: ReadRow] {
        let runs = data.active("runs").filter { activity($0) == "corrida" && $0.number("distance_km") != nil }
            .sorted { ($0.string("local_date") ?? "") < ($1.string("local_date") ?? "") }
        var out: [String: ReadRow] = [:]
        var longest: Double?
        var reached = Set<Double>()
        func add(_ kind: String, _ label: String, _ run: ReadRow, _ km: Double) {
            let id = "run:\(kind):\(label):\(run.id)"
            var f: [String: JSONValue] = ["id": .string(id), "deleted": .bool(false), "exercise_id": .null]
            f["exercise_name"] = .string(label)
            f["kind"] = .string(kind)
            f["value"] = .number((km * 100).rounded() / 100)
            f["unit"] = .string("km")
            f["local_date"] = run.fields["local_date"] ?? JSONValue.null
            f["session_id"] = .null
            f["run_id"] = .string(run.id)
            out[id] = ReadRow(fields: f)
        }
        for r in runs {
            let km = r.number("distance_km") ?? 0
            var milestone = false
            for (target, label) in milestones where !reached.contains(target) && km >= target - 0.05 {
                reached.insert(target); add("marco", label, r, km); milestone = true
            }
            if !milestone, let l = longest, km > l { add("distancia", "Corrida mais longa", r, km) }
            longest = max(longest ?? 0, km)
        }
        return out
    }

    /// ops.ts recomputeRunRecords: só o que mudou entre antes e depois.
    static func runRecords(_ after: ReadData, before: ReadData) -> [PushChange] {
        var wanted = runRecordRows(after)
        var changes: [PushChange] = []
        for r in (before.tables["records"] ?? []) where r.string("run_id") != nil {
            let w = wanted.removeValue(forKey: r.id)
            if w == nil, !r.deleted { changes.append(PushChange("records", r.changing(["deleted": .bool(true)]))) }
            if let w, r.deleted || r.number("value") != w.number("value") { changes.append(PushChange("records", w)) }
        }
        changes += wanted.keys.sorted().compactMap { wanted[$0].map { PushChange("records", $0) } }
        return changes
    }

    /// Strava sport_type para o tipo de cardio do Anilha (nil: não é cardio, como musculação ou ioga).
    public static func fromStrava(_ sport: String) -> String? {
        switch sport {
        case "Run", "TrailRun", "VirtualRun": "corrida"
        case "Walk", "Hike": "caminhada"
        case "Ride", "VirtualRide", "MountainBikeRide", "GravelRide", "EBikeRide", "EMountainBikeRide", "Velomobile", "Handcycle": "bike"
        case "Elliptical": "eliptico"
        case "Swim": "natacao"
        case "Rowing", "VirtualRow", "Canoeing", "Kayaking": "remo"
        case "StairStepper": "escada"
        case "HighIntensityIntervalTraining", "InlineSkate", "RollerSki", "NordicSki", "BackcountrySki", "Snowshoe",
             "IceSkate", "Skateboard", "StandUpPaddling", "Surfing", "Soccer", "Tennis", "Badminton", "Squash",
             "Pickleball", "Racquetball", "TableTennis", "Basketball", "Volleyball", "Crossfit": "outro"
        default: nil
        }
    }
}
