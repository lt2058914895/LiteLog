import CoreData
import Foundation
import WidgetKit
import os

@MainActor
final class WidgetSnapshotPublisher {
    static let shared = WidgetSnapshotPublisher()

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "lt.LiteLog",
        category: "WidgetSnapshotPublisher"
    )

    private weak var context: NSManagedObjectContext?
    private weak var settingsManager: SettingsManager?
    private var observedContext: NSManagedObjectContext?
    private var saveObserver: NSObjectProtocol?

    private init() {}

    func start(
        context: NSManagedObjectContext,
        settingsManager: SettingsManager
    ) {
        if observedContext !== context {
            if let saveObserver {
                NotificationCenter.default.removeObserver(saveObserver)
            }
            saveObserver = NotificationCenter.default.addObserver(
                forName: .NSManagedObjectContextDidSave,
                object: context,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.publishIfNeeded()
                }
            }
            observedContext = context
        }

        self.context = context
        self.settingsManager = settingsManager
        publishIfNeeded()
    }

    func refresh() {
        publishIfNeeded()
    }

    private func publishIfNeeded() {
        guard let context, let settingsManager else { return }

        do {
            let snapshot = try makeSnapshot(
                context: context,
                weightUnit: settingsManager.weightUnit
            )
            if let existing = WidgetSnapshotStore.load(),
               existing.hasSameContent(as: snapshot) {
                return
            }

            guard WidgetSnapshotStore.save(snapshot) else { return }
            WidgetCenter.shared.reloadTimelines(ofKind: LiteLogWidgetKind.weightOverview)
            WidgetCenter.shared.reloadTimelines(ofKind: LiteLogWidgetKind.goalProgress)
        } catch {
            Self.logger.error("Failed to create widget snapshot: \(error.localizedDescription)")
        }
    }

    private func makeSnapshot(
        context: NSManagedObjectContext,
        weightUnit: WeightUnit
    ) throws -> WidgetSnapshot {
        let recordRequest = WeightRecord.fetchRequest()
        recordRequest.sortDescriptors = [
            NSSortDescriptor(keyPath: \WeightRecord.date, ascending: true),
            NSSortDescriptor(keyPath: \WeightRecord.createdAt, ascending: true)
        ]
        let records = try context.fetch(recordRequest)

        let calendar = Calendar.current
        var recordByDay: [Date: WeightRecord] = [:]
        for record in records {
            let day = calendar.startOfDay(for: record.date)
            if let existing = recordByDay[day] {
                if isLater(record, than: existing) {
                    recordByDay[day] = record
                }
            } else {
                recordByDay[day] = record
            }
        }

        let sortedDays = recordByDay.keys.sorted()
        let dailyWeights = sortedDays.suffix(30).compactMap { day -> WidgetDailyWeight? in
            guard let record = recordByDay[day] else { return nil }
            return WidgetDailyWeight(date: day, weight: record.weight)
        }

        let latestRecord = records.reduce(nil as WeightRecord?) { current, record in
            guard let current else { return record }
            return isLater(record, than: current) ? record : current
        }

        let profileRequest = UserProfile.fetchRequest()
        profileRequest.sortDescriptors = [
            NSSortDescriptor(keyPath: \UserProfile.id, ascending: true)
        ]
        profileRequest.fetchLimit = 1
        let goalWeight = try context.fetch(profileRequest).first?.goalWeightValue
        let earliestWeight = sortedDays.first.flatMap { recordByDay[$0]?.weight }

        return WidgetSnapshot(
            schemaVersion: WidgetSnapshot.currentSchemaVersion,
            generatedAt: Date(),
            weightUnit: weightUnit.rawValue,
            latestWeight: latestRecord?.weight,
            latestRecordDate: latestRecord?.date,
            dailyWeights: dailyWeights,
            earliestWeight: earliestWeight,
            goalWeight: goalWeight
        )
    }

    private func isLater(_ lhs: WeightRecord, than rhs: WeightRecord) -> Bool {
        if lhs.date != rhs.date {
            return lhs.date > rhs.date
        }
        if lhs.createdAt != rhs.createdAt {
            return lhs.createdAt > rhs.createdAt
        }
        return lhs.id.uuidString > rhs.id.uuidString
    }
}
