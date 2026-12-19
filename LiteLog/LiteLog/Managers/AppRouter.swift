import Combine
import Foundation

enum AppDestination: Equatable {
    case recordWeight
    case goal
}

@MainActor
final class AppRouter: ObservableObject {
    @Published var selectedTab = 0
    @Published private(set) var pendingDestination: AppDestination?
    @Published private(set) var homeNavigationResetToken = UUID()

    func open(_ url: URL) {
        guard let deepLink = WidgetDeepLink(url: url) else { return }

        switch deepLink {
        case .home:
            selectedTab = 0
            pendingDestination = nil
            homeNavigationResetToken = UUID()
        case .recordNew:
            selectedTab = 2
            pendingDestination = .recordWeight
        case .goal:
            selectedTab = 3
            pendingDestination = .goal
        }
    }

    func consume(_ destination: AppDestination) {
        guard pendingDestination == destination else { return }
        pendingDestination = nil
    }
}
