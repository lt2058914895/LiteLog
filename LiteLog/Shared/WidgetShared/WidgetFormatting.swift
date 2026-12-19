import Foundation

enum WidgetFormatting {
    static func convertFromKilograms(_ kilograms: Double, unit: String) -> Double {
        switch unit.lowercased() {
        case "lb", "lbs":
            return kilograms * 2.2046226218
        default:
            return kilograms
        }
    }

    static func unitSymbol(for code: String) -> String {
        switch code.lowercased() {
        case "lb", "lbs":
            return "lb"
        default:
            return "kg"
        }
    }

    static func weight(_ kilograms: Double, unit: String) -> String {
        smart(convertFromKilograms(kilograms, unit: unit))
    }

    static func smart(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        if rounded == rounded.rounded() {
            return String(format: "%.0f", rounded)
        }
        if (rounded * 10).rounded() / 10 == rounded {
            return String(format: "%.1f", rounded)
        }
        return String(format: "%.2f", rounded)
    }

    static func signedChange(_ kilograms: Double?, unit: String) -> String? {
        guard let kilograms else { return nil }
        let converted = convertFromKilograms(kilograms, unit: unit)
        guard abs(converted) >= 0.005 else {
            return "0 \(unitSymbol(for: unit))"
        }
        let sign = converted > 0 ? "+" : "-"
        return "\(sign)\(smart(abs(converted))) \(unitSymbol(for: unit))"
    }

    static func percent(_ progress: Double) -> String {
        let clamped = min(max(progress, 0), 1)
        let formatter = NumberFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.numberStyle = .percent
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: clamped)) ?? "\(Int((clamped * 100).rounded()))%"
    }
}
