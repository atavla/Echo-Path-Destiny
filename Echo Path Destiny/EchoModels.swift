import Foundation

enum DecisionKind: String, Codable, CaseIterable, Identifiable {
    case past
    case future

    var id: String { rawValue }
}

enum DecisionVerdict: String, Codable, CaseIterable, Identifiable {
    case right
    case wrong
    case mixed
    case confirmed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .right: "Right Decision"
        case .wrong: "Wrong Decision"
        case .mixed: "Mixed Feelings"
        case .confirmed: "Confirmed Path"
        }
    }
}

enum LifeCategory: String, Codable, CaseIterable, Identifiable {
    case career = "Career"
    case relationship = "Relationship"
    case move = "Move"
    case loss = "Loss"
    case education = "Education"
    case health = "Health"

    var id: String { rawValue }
}

struct CirclePerson: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var role: String
    var photoData: Data?
    var accentHex: String

    var initials: String {
        let parts = name.split(separator: " ")
        let letters = parts.prefix(2).compactMap(\.first)
        let value = String(letters).uppercased()
        return value.isEmpty ? "?" : value
    }
}

struct PastReflection: Codable, Equatable {
    var beforeSelf: String
    var afterSelf: String
    var affectedPeople: [UUID]
    var ripple: String
    var verdict: DecisionVerdict
}

struct FutureCrossroads: Codable, Equatable {
    var pragmatic: String
    var emotion: String
    var ripple: String
    var backupPlan: String
    var coolingHours: Int
    var coolingStartedAt: Date
    var finalDecision: String?

    var coolingEndsAt: Date {
        coolingStartedAt.addingTimeInterval(TimeInterval(coolingHours) * AppConfiguration.secondsPerCoolingHour)
    }
}

struct DestinyDecision: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var kind: DecisionKind
    var title: String
    var category: LifeCategory?
    var createdAt: Date = Date()
    var year: Int
    var past: PastReflection?
    var future: FutureCrossroads?

    var displayVerdict: DecisionVerdict {
        if let finalDecision = future?.finalDecision, !finalDecision.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .confirmed
        }
        return past?.verdict ?? .mixed
    }
}

struct EchoNodePosition: Codable, Equatable {
    var x: Double
    var y: Double
}

struct EchoAppState: Codable, Equatable {
    var people: [CirclePerson] = []
    var decisions: [DestinyDecision] = []
    var nodePositions: [UUID: EchoNodePosition] = [:]
    var dismissedPathTip = false
}
