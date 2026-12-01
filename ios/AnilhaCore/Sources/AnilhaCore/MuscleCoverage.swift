import Foundation

/// Músculos da ficha por região, a mesma conta de src/engine/coverage.ts: série em que o
/// músculo é principal vale 1, em que ele só ajuda vale meia. Só entram regiões com algum
/// músculo principal, para o músculo zerado dessa região aparecer.
public enum MuscleCoverage {
    public struct Region: Sendable, Equatable {
        public let id: String
        public let label: String
        public let muscles: [Share]
    }
    public struct Share: Sendable, Equatable {
        public let muscle: String
        public let sets: Double
        public let direct: Double
        public let helper: Double
    }

    public static let regions: [(id: String, label: String, muscles: [String])] = [
        ("peito", "Peito", ["peito"]),
        ("costas", "Costas", ["costas", "lombar"]),
        ("ombros", "Ombros", ["ombro_anterior", "ombro_lateral", "ombro_posterior", "trapezio"]),
        ("bracos", "Braços", ["biceps", "triceps", "antebraco"]),
        ("pernas", "Pernas", ["quadriceps", "posterior_coxa", "gluteos", "adutores", "panturrilha"]),
        ("core", "Abdômen", ["abdomen"]),
    ]

    public static let labels: [String: String] = [
        "costas": "Costas", "lombar": "Lombar", "trapezio": "Trapézio", "peito": "Peito",
        "ombro_anterior": "Ombro anterior", "ombro_lateral": "Ombro lateral", "ombro_posterior": "Ombro posterior",
        "biceps": "Bíceps", "triceps": "Tríceps", "antebraco": "Antebraço", "quadriceps": "Quadríceps",
        "posterior_coxa": "Posterior de coxa", "gluteos": "Glúteos", "adutores": "Adutores",
        "panturrilha": "Panturrilha", "abdomen": "Abdômen",
    ]

    /// - Parameter items: exercício e séries de cada item da ficha ou do treino.
    public static func of(_ items: [(exercise: String, sets: Double)], exercises: [String: ReadRow]) -> [Region] {
        var direct: [String: Double] = [:], helper: [String: Double] = [:]
        for item in items where item.sets > 0 {
            guard let e = exercises[item.exercise] else { continue }
            let main = AgentChat.strings(e, "muscles")
            for m in main { direct[m, default: 0] += item.sets }
            for m in AgentChat.strings(e, "secondary_muscles") where !main.contains(m) { helper[m, default: 0] += item.sets }
        }
        return regions.filter { r in r.muscles.contains { (direct[$0] ?? 0) > 0 } }.map { r in
            Region(id: r.id, label: r.label, muscles: r.muscles.map { m in
                let d = direct[m] ?? 0, h = helper[m] ?? 0
                return Share(muscle: m, sets: d + h / 2, direct: d, helper: h)
            })
        }
    }
}
