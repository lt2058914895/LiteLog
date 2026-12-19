import SwiftUI
import WidgetKit

struct GoalProgressEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

struct GoalProgressProvider: TimelineProvider {
    func placeholder(in context: Context) -> GoalProgressEntry {
        GoalProgressEntry(date: Date(), snapshot: WidgetPreviewData.snapshot)
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (GoalProgressEntry) -> Void
    ) {
        let snapshot = WidgetSnapshotStore.load()
            ?? (context.isPreview ? WidgetPreviewData.snapshot : nil)
        completion(GoalProgressEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<GoalProgressEntry>) -> Void
    ) {
        let dates = WidgetTimelineDates()
        let snapshot = WidgetSnapshotStore.load()
        let entries = [
            GoalProgressEntry(date: dates.now, snapshot: snapshot),
            GoalProgressEntry(date: dates.nextMidnight, snapshot: snapshot)
        ]
        completion(Timeline(entries: entries, policy: .after(dates.nextMidnight)))
    }
}

struct GoalProgressWidget: Widget {
    let kind = LiteLogWidgetKind.goalProgress

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: GoalProgressProvider()) { entry in
            GoalProgressWidgetView(entry: entry)
        }
        .configurationDisplayName(NSLocalizedString("widget.goal.name", comment: ""))
        .description(NSLocalizedString("widget.goal.description", comment: ""))
        .supportedFamilies([.systemSmall])
    }
}
