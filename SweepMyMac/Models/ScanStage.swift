import Foundation

enum ScanStage: String, CaseIterable, Identifiable, Sendable {
    case applications = "Applications"
    case leftovers = "Application leftovers"
    case caches = "Caches"
    case developerData = "Developer data"
    case largeFiles = "Large files"
    case storageBreakdown = "Storage breakdown"
    
    var id: String { rawValue }
    
    func displayName(for language: AppLanguage) -> String {
        let isID = language == .indonesian
        switch self {
        case .applications: return isID ? "Daftar aplikasi terpasang" : "Installed applications"
        case .leftovers: return isID ? "Sisa aplikasi" : "App leftovers"
        case .caches: return isID ? "Cache aplikasi" : "App caches"
        case .developerData: return isID ? "Data pengembang" : "Developer data"
        case .largeFiles: return isID ? "Berkas besar" : "Large files"
        case .storageBreakdown: return isID ? "Rincian pemakaian disk" : "Storage breakdown"
        }
    }
    
    var iconName: String {
        switch self {
        case .applications: return "app.badge.fill"
        case .leftovers: return "trash.circle.fill"
        case .caches: return "bolt.shield.fill"
        case .developerData: return "hammer.circle.fill"
        case .largeFiles: return "doc.badge.gearshape.fill"
        case .storageBreakdown: return "chart.pie.fill"
        }
    }
}

enum ScanStageStatus: Equatable, Sendable {
    case pending
    case inProgress
    case completed
    case skipped
    case failed
}
