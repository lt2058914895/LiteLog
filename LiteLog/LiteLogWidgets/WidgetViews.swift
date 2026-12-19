import Charts
import SwiftUI
import WidgetKit

enum WidgetColors {
    static let primaryBlue = Color(red: 74.0 / 255.0, green: 144.0 / 255.0, blue: 226.0 / 255.0)
    static let teal = Color(red: 79.0 / 255.0, green: 182.0 / 255.0, blue: 168.0 / 255.0)
    static let changeUp = Color(red: 229.0 / 255.0, green: 136.0 / 255.0, blue: 62.0 / 255.0)
}

private struct WidgetBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        LinearGradient(
            colors: colorScheme == .dark ? darkColors : lightColors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var lightColors: [Color] {
        [
            Color(red: 0.965, green: 0.984, blue: 1.0),
            Color(red: 0.910, green: 0.957, blue: 1.0),
            Color(red: 0.867, green: 0.957, blue: 0.925),
        ]
    }

    private var darkColors: [Color] {
        [
            Color(red: 0.071, green: 0.133, blue: 0.133),
            Color(red: 0.075, green: 0.153, blue: 0.196),
            Color(red: 0.09, green: 0.208, blue: 0.184),
        ]
    }
}

enum WidgetWeightText {
    static func value(_ kilograms: Double, unit: String) -> String {
        "\(WidgetFormatting.weight(kilograms, unit: unit)) \(WidgetFormatting.unitSymbol(for: unit))"
    }
}

struct WidgetTimelineDates {
    let now: Date
    let nextMidnight: Date

    init(now: Date = Date(), calendar: Calendar = .current) {
        self.now = now
        let today = calendar.startOfDay(for: now)
        nextMidnight = calendar.date(byAdding: .day, value: 1, to: today)
            ?? now.addingTimeInterval(86_400)
    }
}

enum WidgetPreviewData {
    static var snapshot: WidgetSnapshot {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let sampleWeights = [71.2, 70.8, 70.5, 69.9, 69.4, 68.9, 68.4]
        let dailyWeights = sampleWeights.enumerated().map { index, weight in
            WidgetDailyWeight(
                date: calendar.date(byAdding: .day, value: index - 6, to: today) ?? today,
                weight: weight
            )
        }
        return WidgetSnapshot(
            schemaVersion: WidgetSnapshot.currentSchemaVersion,
            generatedAt: Date(),
            weightUnit: "kg",
            latestWeight: 68.4,
            latestRecordDate: Date(),
            dailyWeights: dailyWeights,
            earliestWeight: 74.0,
            goalWeight: 65.0
        )
    }
}

enum WidgetGoalDirection: Equatable {
    case decrease
    case increase

    private static let tolerance = 0.005

    static func infer(target: Double, baseline: Double?, current: Double) -> WidgetGoalDirection {
        let reference = baseline ?? current
        if target < reference - tolerance {
            return .decrease
        }
        if target > reference + tolerance {
            return .increase
        }
        return current >= target ? .decrease : .increase
    }

    func isAchieved(current: Double, target: Double) -> Bool {
        switch self {
        case .decrease:
            return current <= target + Self.tolerance
        case .increase:
            return current >= target - Self.tolerance
        }
    }

    func remaining(current: Double, target: Double) -> Double {
        switch self {
        case .decrease:
            return max(current - target, 0)
        case .increase:
            return max(target - current, 0)
        }
    }

    func totalDistance(from baseline: Double, to target: Double) -> Double {
        switch self {
        case .decrease:
            return max(baseline - target, 0)
        case .increase:
            return max(target - baseline, 0)
        }
    }

    func distanceMoved(from baseline: Double, to current: Double) -> Double {
        switch self {
        case .decrease:
            return baseline - current
        case .increase:
            return current - baseline
        }
    }
}

struct WidgetGoalMetrics: Equatable {
    let currentWeight: Double
    let targetWeight: Double
    let direction: WidgetGoalDirection
    let isAchieved: Bool
    let progress: Double
    let remaining: Double

    static func make(snapshot: WidgetSnapshot) -> WidgetGoalMetrics? {
        guard let target = snapshot.goalWeight, target > 0,
              let current = snapshot.latestWeight else {
            return nil
        }

        let direction = WidgetGoalDirection.infer(
            target: target,
            baseline: snapshot.earliestWeight,
            current: current
        )
        let isAchieved = direction.isAchieved(current: current, target: target)
        let remaining = isAchieved ? 0 : direction.remaining(current: current, target: target)

        var progress: Double
        if isAchieved {
            progress = 1
        } else if let baseline = snapshot.earliestWeight {
            let total = direction.totalDistance(from: baseline, to: target)
            progress = total > 0.005
                ? min(max(direction.distanceMoved(from: baseline, to: current) / total, 0), 1)
                : 0
        } else {
            progress = 0
        }

        return WidgetGoalMetrics(
            currentWeight: current,
            targetWeight: target,
            direction: direction,
            isAchieved: isAchieved,
            progress: progress,
            remaining: remaining
        )
    }
}

extension View {
    @ViewBuilder
    func widgetBackground() -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            containerBackground(for: .widget) {
                WidgetBackground()
            }
        } else {
            background(WidgetBackground())
        }
    }
}

struct WeightOverviewWidgetView: View {
    let entry: WeightOverviewEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .systemMedium {
                mediumContent
            } else {
                smallContent
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .widgetBackground()
        .widgetURL(WidgetDeepLink.home.url)
    }

    private var hasData: Bool {
        entry.snapshot?.latestWeight != nil
    }

    private var smallContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            smallHeader

            Spacer(minLength: 6)

            if let snapshot = entry.snapshot, let latestWeight = snapshot.latestWeight {
                weightText(latestWeight, unit: snapshot.weightUnit, fontSize: 30)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Spacer(minLength: 6)

                weekTrend(change: entry.weekChange, unit: snapshot.weightUnit)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "scalemass")
                        .font(.subheadline)
                        .foregroundStyle(WidgetColors.primaryBlue.opacity(0.65))
                    Text(NSLocalizedString("widget.overview.no_data", comment: ""))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.82)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 6)
            recordLink(fillsWidth: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var smallHeader: some View {
        HStack(spacing: 5) {
            Image(systemName: headerSymbol)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(headerColor)
            Text(headerTitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(headerColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
    }

    private var mediumContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            smallHeader

            Spacer(minLength: 6)

            HStack(alignment: .center, spacing: 30) {
                Group {
                    if let snapshot = entry.snapshot, let latestWeight = snapshot.latestWeight {
                        VStack(alignment: .leading, spacing: 6) {
                            weightText(latestWeight, unit: snapshot.weightUnit, fontSize: 28)
                            weekTrend(change: entry.weekChange, unit: snapshot.weightUnit)
                        }
                    } else {
                        HStack(spacing: 6) {
                            Image(systemName: "scalemass")
                                .font(.subheadline)
                                .foregroundStyle(WidgetColors.primaryBlue.opacity(0.65))
                            Text(NSLocalizedString("widget.overview.no_data", comment: ""))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.82)
                        }
                    }
                }
                .layoutPriority(1)

                WeeklyWeightChart(
                    points: entry.recentWeights,
                    unit: entry.snapshot?.weightUnit ?? "kg"
                )
                .frame(minWidth: 124, maxWidth: .infinity)
                .frame(height: 56)
            }

            Spacer(minLength: 6)

            Divider()
                .opacity(0.45)

            Spacer(minLength: 6)

            HStack(spacing: 8) {
                goalSummary
                    .frame(maxWidth: .infinity, alignment: .leading)
                recordLink(fillsWidth: false)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var headerTitle: String {
        if !hasData {
            return NSLocalizedString("widget.overview.title", comment: "")
        }
        if entry.isTodayRecorded {
            return NSLocalizedString("widget.overview.today", comment: "")
        }
        if let date = entry.snapshot?.latestRecordDate {
            return String(
                format: NSLocalizedString("widget.overview.last", comment: ""),
                WidgetDateText.short(date)
            )
        }
        return NSLocalizedString("widget.overview.not_recorded", comment: "")
    }

    private var headerSymbol: String {
        if !hasData {
            return "scalemass.fill"
        }
        return entry.isTodayRecorded ? "checkmark.circle.fill" : "clock.fill"
    }

    private var headerColor: Color {
        if !hasData {
            return WidgetColors.primaryBlue.opacity(0.85)
        }
        return entry.isTodayRecorded ? WidgetColors.teal : WidgetColors.primaryBlue
    }

    private func weightText(_ kilograms: Double, unit: String, fontSize: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(WidgetFormatting.weight(kilograms, unit: unit))
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.62)
                .layoutPriority(1)
            Text(WidgetFormatting.unitSymbol(for: unit))
                .font(.system(size: max(fontSize * 0.42, 11), weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private func weekTrend(change: Double?, unit: String) -> some View {
        HStack(spacing: 4) {
            Text(NSLocalizedString("widget.week.label", comment: ""))
                .foregroundStyle(.secondary)

            if let change, let changeText = WidgetFormatting.signedChange(change, unit: unit) {
                HStack(spacing: 2) {
                    Image(systemName: changeSymbol(change))
                    Text(changeText)
                }
                .foregroundStyle(changeColor(change))
                .fontWeight(.semibold)
            } else {
                Text(NSLocalizedString("widget.week.insufficient", comment: ""))
                    .foregroundStyle(.tertiary)
            }
        }
        .font(.subheadline)
        .lineLimit(1)
        .minimumScaleFactor(0.76)
    }

    private func changeSymbol(_ change: Double) -> String {
        if change > 0.005 {
            return "arrow.up.right"
        }
        if change < -0.005 {
            return "arrow.down.right"
        }
        return "minus"
    }

    private func changeColor(_ change: Double) -> Color {
        if change > 0.005 {
            return WidgetColors.changeUp
        }
        if change < -0.005 {
            return WidgetColors.teal
        }
        return .secondary
    }

    private func recordLink(fillsWidth: Bool) -> some View {
        Link(destination: WidgetDeepLink.recordNew.url) {
            HStack(spacing: 4) {
                Image(systemName: "plus")
                Text(NSLocalizedString("widget.log.weight", comment: ""))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .background(WidgetColors.primaryBlue)
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var goalSummary: some View {
        if let snapshot = entry.snapshot,
           let target = snapshot.goalWeight,
           target > 0 {
            let unit = snapshot.weightUnit
            let targetText = WidgetWeightText.value(target, unit: unit)

            if let metrics = WidgetGoalMetrics.make(snapshot: snapshot) {
                if metrics.isAchieved {
                    summaryLabel(
                        symbol: "checkmark.circle.fill",
                        text: String(
                            format: NSLocalizedString("widget.goal.summary.achieved", comment: ""),
                            targetText
                        ),
                        color: WidgetColors.teal
                    )
                } else {
                    summaryLabel(
                        symbol: "target",
                        text: String(
                            format: NSLocalizedString("widget.goal.summary.remaining", comment: ""),
                            targetText,
                            WidgetWeightText.value(metrics.remaining, unit: unit)
                        ),
                        color: .secondary
                    )
                }
            } else {
                summaryLabel(
                    symbol: "target",
                    text: String(
                        format: NSLocalizedString("widget.goal.target", comment: ""),
                        targetText
                    ),
                    color: .secondary
                )
            }
        } else {
            summaryLabel(
                symbol: "target",
                text: NSLocalizedString("widget.goal.none", comment: ""),
                color: .secondary
            )
        }
    }

    private func summaryLabel(symbol: String, text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .foregroundStyle(color == .secondary ? WidgetColors.primaryBlue.opacity(0.8) : color)
            Text(text)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .font(.caption2.weight(.medium))
    }
}

struct GoalProgressWidgetView: View {
    let entry: GoalProgressEntry

    var body: some View {
        Group {
            if let snapshot = entry.snapshot,
               let target = snapshot.goalWeight,
               target > 0 {
                if let metrics = WidgetGoalMetrics.make(snapshot: snapshot) {
                    if metrics.isAchieved {
                        achievedContent(metrics, unit: snapshot.weightUnit)
                    } else {
                        progressContent(metrics, unit: snapshot.weightUnit)
                    }
                } else {
                    noWeightContent(target: target, unit: snapshot.weightUnit)
                }
            } else {
                noGoalContent
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .widgetBackground()
        .widgetURL(WidgetDeepLink.home.url)
    }

    private var header: some View {
        HStack(spacing: 5) {
            Image(systemName: "target")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(WidgetColors.primaryBlue)
            Text(NSLocalizedString("widget.goal.title", comment: ""))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
    }

    private func progressContent(_ metrics: WidgetGoalMetrics, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            Spacer(minLength: 6)

            HStack(alignment: .center, spacing: 8) {
                ZStack {
                    Circle()
                        .stroke(WidgetColors.primaryBlue.opacity(0.14), lineWidth: 6.5)
                    Circle()
                        .trim(from: 0, to: metrics.progress)
                        .stroke(
                            WidgetColors.primaryBlue,
                            style: StrokeStyle(lineWidth: 6.5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    Text(WidgetFormatting.percent(metrics.progress))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(width: 60, height: 60)

                VStack(alignment: .leading, spacing: 2) {
                    Text(NSLocalizedString("widget.goal.remaining_label", comment: ""))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(WidgetWeightText.value(metrics.remaining, unit: unit))
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 6)

            targetAndCurrentRow(metrics, unit: unit)
        }
    }

    private func achievedContent(_ metrics: WidgetGoalMetrics, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            Spacer(minLength: 6)

            HStack(alignment: .center, spacing: 9) {
                ZStack {
                    Circle()
                        .stroke(WidgetColors.teal.opacity(0.18), lineWidth: 6.5)
                    Circle()
                        .stroke(WidgetColors.teal, lineWidth: 6.5)
                    Image(systemName: "checkmark")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(WidgetColors.teal)
                }
                .frame(width: 60, height: 60)

                VStack(alignment: .leading, spacing: 2) {
                    Text(NSLocalizedString("widget.goal.achieved", comment: ""))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(WidgetColors.teal)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 6)

            targetAndCurrentRow(metrics, unit: unit)
        }
    }

    private func targetAndCurrentRow(_ metrics: WidgetGoalMetrics, unit: String) -> some View {
        HStack(spacing: 6) {
            goalMetricText(
                String(
                    format: NSLocalizedString("widget.goal.target", comment: ""),
                    WidgetWeightText.value(metrics.targetWeight, unit: unit)
                )
            )
            goalMetricText(
                String(
                    format: NSLocalizedString("widget.goal.current", comment: ""),
                    WidgetWeightText.value(metrics.currentWeight, unit: unit)
                )
            )
        }
    }

    private func goalMetricText(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    private var noGoalContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            Spacer(minLength: 6)

            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "target")
                    .font(.title2)
                    .foregroundStyle(WidgetColors.primaryBlue.opacity(0.72))
                Text(NSLocalizedString("widget.goal.none", comment: ""))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }

            Spacer(minLength: 6)

            Link(destination: WidgetDeepLink.goal.url) {
                HStack(spacing: 3) {
                    Text(NSLocalizedString("widget.goal.set", comment: ""))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .bold))
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(WidgetColors.primaryBlue)
                .padding(.vertical, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func noWeightContent(target: Double, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            Spacer(minLength: 6)

            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "scalemass")
                    .font(.title2)
                    .foregroundStyle(WidgetColors.primaryBlue.opacity(0.72))
                Text(NSLocalizedString("widget.goal.no_weight", comment: ""))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }

            Spacer(minLength: 6)

            Text(
                String(
                    format: NSLocalizedString("widget.goal.target", comment: ""),
                    WidgetWeightText.value(target, unit: unit)
                )
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
    }
}

enum WidgetDateText {
    static func short(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.setLocalizedDateFormatFromTemplate("MMMd")
        return formatter.string(from: date)
    }
}

private struct WeeklyChartPoint: Identifiable {
    let id: Date
    let date: Date
    let weight: Double
}

private struct WeeklyWeightChart: View {
    let points: [WidgetDailyWeight]
    let unit: String

    private var chartPoints: [WeeklyChartPoint] {
        points.map { point in
            WeeklyChartPoint(
                id: point.date,
                date: point.date,
                weight: WidgetFormatting.convertFromKilograms(point.weight, unit: unit)
            )
        }
    }

    private var yDomain: ClosedRange<Double> {
        let values = chartPoints.map(\.weight)
        guard let minimum = values.min(), let maximum = values.max() else {
            return 0...1
        }
        let span = max(maximum - minimum, 1)
        return (minimum - span * 0.18)...(maximum + span * 0.18)
    }

    var body: some View {
        Group {
            if chartPoints.count >= 2 {
                Chart {
                    ForEach(chartPoints) { point in
                        AreaMark(
                            x: .value("Date", point.date),
                            yStart: .value("Base", yDomain.lowerBound),
                            yEnd: .value("Weight", point.weight)
                        )
                        .foregroundStyle(WidgetColors.primaryBlue.opacity(0.12))
                        .interpolationMethod(.catmullRom)

                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Weight", point.weight)
                        )
                        .foregroundStyle(WidgetColors.primaryBlue)
                        .lineStyle(
                            StrokeStyle(
                                lineWidth: 2.2,
                                lineCap: .round,
                                lineJoin: .round
                            )
                        )
                        .interpolationMethod(.catmullRom)
                    }

                    if let last = chartPoints.last {
                        PointMark(
                            x: .value("Date", last.date),
                            y: .value("Weight", last.weight)
                        )
                        .foregroundStyle(WidgetColors.primaryBlue)
                        .symbolSize(20)
                    }
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .chartYScale(domain: yDomain)
            } else if let point = chartPoints.first {
                Chart {
                    PointMark(
                        x: .value("Date", point.date),
                        y: .value("Weight", point.weight)
                    )
                    .foregroundStyle(WidgetColors.primaryBlue)
                    .symbolSize(32)
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .chartYScale(domain: yDomain)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(WidgetColors.primaryBlue.opacity(0.06))
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.title3)
                        .foregroundStyle(WidgetColors.primaryBlue.opacity(0.52))
                }
            }
        }
    }
}
