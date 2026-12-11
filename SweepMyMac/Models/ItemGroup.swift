import Foundation

/// Items grouped by what the user can do with them. Order inside a group is kept.
struct ItemGroup: Identifiable, Equatable {
    enum Kind: CaseIterable, Equatable {
        /// Selected automatically and cleaned in one go.
        case ready
        /// Cleanable, but only if the user ticks it.
        case decide
        /// Shown for information; the app never cleans these.
        case infoOnly

        var startsExpanded: Bool { self != .infoOnly }

        func title(for language: AppLanguage) -> String {
            let isID = language == .indonesian
            switch self {
            case .ready: return isID ? "Siap dibersihkan" : "Ready to clean"
            case .decide: return isID ? "Perlu keputusan Anda" : "Needs your decision"
            case .infoOnly: return isID ? "Hanya info, tidak dibersihkan" : "Info only, not cleaned"
            }
        }

        func subtitle(for language: AppLanguage) -> String {
            let isID = language == .indonesian
            switch self {
            case .ready: return isID ? "Dibuat ulang otomatis oleh aplikasinya." : "Recreated automatically by their apps."
            case .decide: return isID ? "Bisa dibersihkan, tapi centang sendiri yang tidak Anda perlukan." : "Cleanable, but tick only what you do not need."
            case .infoOnly: return isID ? "Dilindungi, tidak dikenali, atau milik Anda. Kelola sendiri lewat Finder bila perlu." : "Protected, unrecognized or your own. Manage them in Finder if needed."
            }
        }
    }

    let kind: Kind
    let items: [ScanResultItem]

    var id: Kind { kind }

    var totalBytes: Int64 { items.reduce(0) { $0 + $1.size } }

    static func kind(of item: ScanResultItem) -> Kind {
        switch item.safetyLevel {
        case .recommended: return .ready
        case .needsReview: return .decide
        case .protected, .unverified, .personalFile: return .infoOnly
        }
    }

    static func make(from items: [ScanResultItem]) -> [ItemGroup] {
        Kind.allCases.compactMap { kind in
            let members = items.filter { Self.kind(of: $0) == kind }
            return members.isEmpty ? nil : ItemGroup(kind: kind, items: members)
        }
    }
}
