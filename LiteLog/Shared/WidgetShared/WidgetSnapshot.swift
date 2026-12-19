import Foundation

enum LiteLogWidgetKind {
    static let weightOverview = "WeightOverviewWidget"
    static let goalProgress = "GoalProgressWidget"
}

struct WidgetSnapshot: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    let schemaVersion: Int
    let generatedAt: Date
    let weightUnit: String
    let latestWeight: Double?
    let latestRecordDate: Date?
    let dailyWeights: [WidgetDailyWeight]
    let earliestWeight: Double?
    let goalWeight: Double?

    func hasSameContent(as other: WidgetSnapshot) -> Bool {
        schemaVersion == other.schemaVersion &&
        weightUnit == other.weightUnit &&
        latestWeight == other.latestWeight &&
        datesMatch(latestRecordDate, other.latestRecordDate) &&
        dailyWeights.count == other.dailyWeights.count &&
        zip(dailyWeights, other.dailyWeights).allSatisfy { lhs, rhs in
            lhs.weight == rhs.weight && datesMatch(lhs.date, rhs.date)
        } &&
        earliestWeight == other.earliestWeight &&
        goalWeight == other.goalWeight
    }

    private func datesMatch(_ lhs: Date?, _ rhs: Date?) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil):
            return true
        case let (lhs?, rhs?):
            return abs(lhs.timeIntervalSince(rhs)) < 0.001
        default:
            return false
        }
    }
}

struct WidgetDailyWeight: Codable, Equatable, Identifiable, Sendable {
    let date: Date
    let weight: Double

    var id: Date { date }
}
