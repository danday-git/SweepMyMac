import Foundation

enum CleanupWarning: Equatable, Sendable {
    case protectedPath
    case unknownItem
    case pathOutsideHomeDirectory
    case itemDisappeared
    case permissionDenied
    case symbolicLinkDetected
    case pathTraversalDetected
    case notRegularFileOrDirectory
}

struct SkippedCleanupItem: Sendable, Identifiable {
    let item: ScanResultItem
    let reason: CleanupWarning
    var id: UUID { item.id }
}

struct CleanupPlan: Sendable {
    let items: [ScanResultItem]
    let totalSize: Int64
    let warnings: [CleanupWarning]
    var skipped: [SkippedCleanupItem] = []

    /// Splits the selection into what can be cleaned and what must be left alone, with the reason.
    static func make(from selected: [ScanResultItem], validator: CleanupValidating = DefaultCleanupValidator()) -> CleanupPlan {
        var valid: [ScanResultItem] = []
        var skipped: [SkippedCleanupItem] = []
        var warnings: [CleanupWarning] = []

        for item in selected {
            switch validator.validate(item) {
            case .valid:
                valid.append(item)
            case .invalid(let reason):
                skipped.append(SkippedCleanupItem(item: item, reason: reason))
                if !warnings.contains(reason) { warnings.append(reason) }
            }
        }

        return CleanupPlan(items: valid, totalSize: valid.reduce(0) { $0 + $1.size }, warnings: warnings, skipped: skipped)
    }
}
