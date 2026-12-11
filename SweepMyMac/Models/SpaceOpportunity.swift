import Foundation

/// One concrete way to free up space, shown at the top of the results.
struct SpaceOpportunity: Identifiable, Equatable {
    enum Kind: Equatable {
        /// Already verified safe; one click to review and clean.
        case safeCleanup
        /// Colima profiles that are not running. Deleting them is permanent.
        case stoppedColima
        /// Cleanable caches the user has to decide about; they can be downloaded again.
        case needsReview(CleanupCategory)
        /// Data and settings of removed apps. It cannot be downloaded again.
        case leftoverData
        /// Caches no rule recognises; only the user can judge them.
        case unrecognizedCaches
        /// The user's own large files.
        case largeFiles
    }

    let kind: Kind
    let bytes: Int64
    let count: Int

    var id: String { "\(kind)" }

    /// Anything smaller is not worth the user's attention.
    static let minimumBytes: Int64 = 100_000_000

    /// The safe option first (it is the easiest), then the largest of the rest.
    static func find(items: [CleanupCategory: [ScanResultItem]], colima: [ColimaProfile], limit: Int = 3) -> [SpaceOpportunity] {
        let all = items.values.flatMap { $0 }

        func opportunity(_ kind: Kind, _ sizes: [Int64]) -> SpaceOpportunity? {
            let total = sizes.reduce(0, +)
            return total >= minimumBytes ? SpaceOpportunity(kind: kind, bytes: total, count: sizes.count) : nil
        }

        let safe = opportunity(.safeCleanup, all.filter { $0.safetyLevel == .recommended }.map { $0.size })

        let undecided = all.filter { $0.safetyLevel == .needsReview }
        let review = undecided.filter { $0.category != .appLeftovers }
        let leftovers = undecided.filter { $0.category == .appLeftovers }
        let reviewCategory = review.max { $0.size < $1.size }?.category ?? .developerData

        let others = [
            opportunity(.stoppedColima, colima.filter { !$0.isRunning }.map { $0.sizeBytes }),
            opportunity(.needsReview(reviewCategory), review.map { $0.size }),
            opportunity(.leftoverData, leftovers.map { $0.size }),
            opportunity(.unrecognizedCaches, all.filter { $0.category == .caches && $0.safetyLevel == .unverified }.map { $0.size }),
            opportunity(.largeFiles, all.filter { $0.category == .largeFiles && !$0.isApplicationData }.map { $0.size })
        ]
        .compactMap { $0 }
        .sorted { $0.bytes > $1.bytes }

        return Array(([safe].compactMap { $0 } + others).prefix(limit))
    }
}
