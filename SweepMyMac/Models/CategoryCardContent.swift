import Foundation

/// The numbers and wording of a category card.
struct CategoryCardContent {
    enum State: Equatable {
        case empty
        case viewOnly
        case ready
        case review
        /// Items exist but none is recognised, so the user has to check them.
        case manualCheck
        case protected
    }

    let category: CleanupCategory
    let items: [ScanResultItem]

    private var cleanable: [ScanResultItem] {
        items.filter { $0.isEligibleForCleanup }
    }

    var state: State {
        if category == .largeFiles { return .viewOnly }
        if items.isEmpty { return .empty }
        if items.contains(where: { $0.safetyLevel == .recommended }) { return .ready }
        if !cleanable.isEmpty { return .review }
        return items.contains { $0.safetyLevel == .unverified } ? .manualCheck : .protected
    }

    /// Cleanable size when there is any; otherwise everything found, so the card never reads as zero.
    var bytes: Int64 {
        let counted = (category == .largeFiles || cleanable.isEmpty) ? items : cleanable
        return counted.reduce(0) { $0 + $1.size }
    }

    func detail(for language: AppLanguage) -> String {
        let isID = language == .indonesian
        switch state {
        case .empty:
            return isID ? "Tidak ada item" : "Nothing found"
        case .viewOnly:
            return isID ? "\(items.count) item" : "\(items.count) item\(items.count == 1 ? "" : "s")"
        case .ready, .review:
            return isID ? "\(cleanable.count) dari \(items.count) bisa dibersihkan" : "\(cleanable.count) of \(items.count) cleanable"
        case .manualCheck:
            return isID ? "\(items.count) belum dikenali" : "\(items.count) unrecognized"
        case .protected:
            return isID ? "\(items.count) item dilindungi" : "\(items.count) protected item(s)"
        }
    }

    func badge(for language: AppLanguage) -> String {
        let isID = language == .indonesian
        switch state {
        case .empty: return "—"
        case .viewOnly: return LargeItemThreshold.allLarge.rawValue
        case .ready: return isID ? "Siap" : "Ready"
        case .review: return isID ? "Periksa" : "Review"
        case .manualCheck: return isID ? "Cek" : "Check"
        case .protected: return isID ? "Dilindungi" : "Protected"
        }
    }
}
