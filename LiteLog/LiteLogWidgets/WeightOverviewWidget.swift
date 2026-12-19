import SwiftUI
import WidgetKit

struct WeightOverviewEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    let isTodayRecorded: Bool
    let recentWeights: [WidgetDailyWeight]
    let weekChange: Double?

    init(date: Date, snapshot: WidgetSnapshot?) {
        self.date = date
        self.snapshot = snapshot

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: date)
        let latestRecordDate = snapshot?.latestRecordDate
        isTodayRecorded = latestRecordDate.map {
            calendar.isDate($0, inSameDayAs: date)
        } ?? false

        let startDay = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        let endDay = calendar.date(byAdding: .day, value: 1, to: today) ?? date
        let points = snapshot?.dailyWeights
            .filter { $0.date >= startDay && $0.date < endDay }
            .sorted { $0.date < $1.date } ?? []
        recentWeights = points

        if points.count >= 2, let first = points.first, let last = points.last {
            weekChange = last.weight - first.weight
        } else {
            weekChange = nil
        }
    }
}

struct WeightOverviewProvider: TimelineProvider {
    func placeholder(in context: Context) -> WeightOverviewEntry {
        WeightOverviewEntry(date: Date(), snapshot: WidgetPreviewData.snapshot)
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (WeightOverviewEntry) -> Void
    ) {
        let snapshot = WidgetSnapshotStore.load()
            ?? (context.isPreview ? WidgetPreviewData.snapshot : nil)
        completion(WeightOverviewEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<WeightOverviewEntry>) -> Void
    ) {
        let dates = WidgetTimelineDates()
        let snapshot = WidgetSnapshotStore.load()
        let entries = [
            WeightOverviewEntry(date: dates.now, snapshot: snapshot),
            WeightOverviewEntry(date: dates.nextMidnight, snapshot: snapshot)
        ]
        completion(Timeline(entries: entries, policy: .after(dates.nextMidnight)))
    }
}

struct WeightOverviewWidget: Widget {
    let kind = LiteLogWidgetKind.weightOverview

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WeightOverviewProvider()) { entry in
            WeightOverviewWidgetView(entry: entry)
        }
        .configurationDisplayName(NSLocalizedString("widget.overview.name", comment: ""))
        .description(NSLocalizedString("widget.overview.description", comment: ""))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
