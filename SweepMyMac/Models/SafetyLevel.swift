import Foundation

/// What the app will actually do with an item. Drives the badge in the table.
enum SafetyLevel: Equatable, Sendable {
    /// Selectable and selected by default.
    case recommended
    /// Selectable, but only if the user ticks it.
    case needsReview
    /// Never cleaned by the app.
    case protected
    /// No rule recognises it, so the app will not touch it.
    case unverified
    /// A user's own large file. Shown for information only.
    case personalFile

    func label(for language: AppLanguage) -> String {
        let isID = language == .indonesian
        switch self {
        case .recommended: return isID ? "Aman (Rekomendasi)" : "Safe (Recommended)"
        case .needsReview: return isID ? "Perlu Ditinjau" : "Needs Review"
        case .protected: return isID ? "Dilindungi" : "Protected"
        case .unverified: return isID ? "Tidak Dikenal" : "Unrecognized"
        case .personalFile: return isID ? "Hanya Dilihat" : "View Only"
        }
    }
}

extension ScanResultItem {
    var safetyLevel: SafetyLevel {
        if category == .largeFiles || status == .possibleCandidate || status == .notJunk {
            return .personalFile
        }
        if status == .unknown { return .unverified }
        if status == .protected || confidence == .low { return .protected }
        return confidence == .medium ? .needsReview : .recommended
    }
}
