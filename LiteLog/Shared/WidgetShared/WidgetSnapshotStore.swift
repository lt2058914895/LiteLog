import Foundation
import os

enum WidgetSnapshotStore {
    static let appGroupIdentifier = "group.lt.LiteLog"
    static let fileName = "widget-snapshot.json"

    private static let logger = Logger(subsystem: "lt.LiteLog", category: "WidgetSnapshotStore")

    static func load() -> WidgetSnapshot? {
        guard let url = snapshotURL,
              FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }

        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .millisecondsSince1970
            let snapshot = try decoder.decode(WidgetSnapshot.self, from: data)
            guard snapshot.schemaVersion == WidgetSnapshot.currentSchemaVersion else {
                return nil
            }
            return snapshot
        } catch {
            logger.error("Failed to read widget snapshot: \(error.localizedDescription)")
            return nil
        }
    }

    @discardableResult
    static func save(_ snapshot: WidgetSnapshot) -> Bool {
        guard let url = snapshotURL else {
            logger.error("App Group container is unavailable for widget snapshot")
            return false
        }

        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .millisecondsSince1970
            let data = try encoder.encode(snapshot)
            try data.write(
                to: url,
                options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
            )
            return true
        } catch {
            logger.error("Failed to write widget snapshot: \(error.localizedDescription)")
            return false
        }
    }

    private static var snapshotURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)?
            .appendingPathComponent(fileName, isDirectory: false)
    }
}
