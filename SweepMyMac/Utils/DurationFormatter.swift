import Foundation

enum DurationFormatter {
    /// Minutes and seconds, e.g. "2:05".
    static func string(from seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
