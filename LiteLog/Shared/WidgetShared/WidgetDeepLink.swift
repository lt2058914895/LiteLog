import Foundation

enum WidgetDeepLink: Equatable, Sendable {
    case home
    case recordNew
    case goal

    static let scheme = "litelog"

    var url: URL {
        switch self {
        case .home:
            return URL(string: "\(Self.scheme)://home")!
        case .recordNew:
            return URL(string: "\(Self.scheme)://record/new")!
        case .goal:
            return URL(string: "\(Self.scheme)://goal")!
        }
    }

    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme,
              let host = url.host?.lowercased() else {
            return nil
        }

        let pathComponents = url.pathComponents
            .filter { $0 != "/" }
            .map { $0.lowercased() }
        let route = ([host] + pathComponents).joined(separator: "/")

        switch route {
        case "home":
            self = .home
        case "record", "record/new":
            self = .recordNew
        case "goal":
            self = .goal
        default:
            return nil
        }
    }
}
