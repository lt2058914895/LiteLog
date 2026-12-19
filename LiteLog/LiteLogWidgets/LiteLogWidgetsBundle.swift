import SwiftUI
import WidgetKit

@main
struct LiteLogWidgetsBundle: WidgetBundle {
    @WidgetBundleBuilder
    var body: some Widget {
        WeightOverviewWidget()
        GoalProgressWidget()
    }
}
