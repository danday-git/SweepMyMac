import Foundation

enum ItemStatus: String, Codable, Hashable, Sendable {
    case knownLeftover = "App Not Found (Leftover)"
    case possibleCandidate = "Possible Candidate"
    case unknown = "Unknown"
    case protected = "Protected"
    case knownCache = "Known Cache"
    case notJunk = "Not Junk"
    case safeToDelete = "Safe to Delete"
}

struct ScanResultItem: Identifiable, Equatable, Hashable, Sendable {
    let id: UUID
    let name: String
    let path: URL
    let size: Int64
    let category: CleanupCategory
    let status: ItemStatus
    var ownerApplication: String?
    let explanation: String?
    var developerType: DeveloperDataType?
    var confidence: DetectionConfidence?
    var isRegenerable: Bool
    var structuredExplanation: CleanupExplanation?
    var filesystemIdentity: FilesystemIdentity?

    /// A large folder inside ~/Library belongs to an app, not to the user.
    var isApplicationData: Bool {
        category == .largeFiles && path.path.contains("/Library/")
    }
    
    var identity: FilesystemIdentity {
        return filesystemIdentity ?? FilesystemIdentity(url: path)
    }

    var isEligibleForCleanup: Bool {
        guard status != .protected && status != .unknown && status != .notJunk && confidence != .low else {
            return false
        }
        return status == .knownCache || status == .knownLeftover || status == .safeToDelete
    }

    var confidenceTier: CleanupConfidenceTier {
        if developerType == .xcodeArchives || status == .protected || confidence == .low || status == .unknown || status == .notJunk {
            return .protected
        }
        if isEligibleForCleanup && confidence != .medium {
            return .safeToClean
        }
        return .needsReview
    }

    var whyDialogTitle: String {
        whyDialogTitle(for: .english)
    }

    func whyDialogTitle(for language: AppLanguage) -> String {
        let isID = language == .indonesian
        if status == .unknown {
            return isID ? "Mengapa item ini tidak dicentang?" : "Why is this item not selected?"
        }
        switch confidenceTier {
        case .safeToClean:
            return isID ? "Mengapa SweepMyMac dapat membersihkan ini?" : "Why can SweepMyMac clean this?"
        case .needsReview:
            return isID ? "Mengapa item ini memerlukan tinjauan?" : "Why does this require review?"
        case .protected:
            return isID ? "Mengapa item ini dilindungi?" : "Why is this item protected?"
        }
    }

    var humanExplanationText: String {
        humanExplanationText(for: .english)
    }

    func humanExplanationText(for language: AppLanguage) -> String {
        let isID = language == .indonesian
        // The structured text for large items is English only; use the localized text below.
        if let structured = structuredExplanation, category != .largeFiles {
            return structured.whatIsIt
        }
        if category == .appLeftovers, let app = ownerApplication {
            return isID ? "Data ini milik '\(app)', yang sudah tidak terpasang di Mac Anda." : "This data belongs to '\(app)', which is no longer installed on your Mac."
        }
        if category == .caches && status == .unknown {
            return isID ? "Belum dikenali SweepMyMac: folder cache yang aplikasi pemiliknya tidak diketahui." : "Not recognized by SweepMyMac: a cache folder whose owning app is unknown."
        }
        if category == .caches {
            return isID ? "Ini adalah data cache aplikasi sementara yang biasanya dapat dibuat ulang jika dibutuhkan." : "This is temporary application cache data that can normally be regenerated if needed."
        }
        if category == .developerData {
            if developerType == .xcodeArchives {
                return isID ? "Xcode Archives berisi arsip build rilis, simbol dSYM, dan riwayat distribusi." : "Xcode Archives contain release builds, dSYM symbols, and distribution history."
            }
            if developerType == .colimaData || developerType == .dockerCache {
                return isID ? "Disk virtual berisi container, image, dan volume Anda." : "Virtual disk holding your containers, images and volumes."
            }
            return isID ? "Ini adalah cache pengembang atau artefak build." : "This is developer cache or build artifact data."
        }
        if isApplicationData {
            return isID ? "Data aplikasi \(name). Dipakai oleh aplikasinya, bukan berkas pribadi Anda." : "App data of \(name). Used by that app; not one of your own files."
        }
        if category == .largeFiles {
            return isID ? "Ini adalah berkas atau folder besar yang ditemukan di Mac Anda. Memerlukan tinjauan sebelum tindakan diambil." : "This is a large file or folder discovered on your Mac. It requires personal review before taking action."
        }
        return explanation ?? (isID ? "Item penyimpanan yang ditemukan." : "Discovered storage item.")
    }

    var consequenceExplanationText: String {
        consequenceExplanationText(for: .english)
    }

    func consequenceExplanationText(for language: AppLanguage) -> String {
        let isID = language == .indonesian
        // The structured text for large items is English only and assumes the app moves them; it does not.
        if let structured = structuredExplanation, let c = structured.consequence, category != .largeFiles {
            return c
        }
        if status == .unknown {
            return isID ? "SweepMyMac tidak mengenali isinya, jadi tidak bisa memastikan aman atau tidak. Periksa di Finder sebelum menghapusnya sendiri." : "SweepMyMac does not recognize this, so it cannot tell whether removing it is safe. Check it in Finder before deleting it yourself."
        }
        switch confidenceTier {
        case .safeToClean:
            return isID ? "Aman memindahkan item ini ke Tempat Sampah. SweepMyMac tidak menghapus berkas secara permanen, dan Anda dapat memulihkannya dari Tempat Sampah jika diperlukan." : "Moving this item to Trash is safe. SweepMyMac does not permanently delete files, and you can restore it from Trash if needed."
        case .needsReview:
            if category == .largeFiles {
                if isApplicationData {
                    return isID ? "SweepMyMac hanya menampilkan folder ini. Jangan hapus lewat Finder selama aplikasinya masih dipakai; kosongkan dari pengaturan aplikasinya, atau hapus aplikasinya dulu." : "SweepMyMac only shows this folder. Do not delete it in Finder while you still use the app; clear it from the app's own settings, or remove the app first."
                }
                return isID ? "SweepMyMac hanya menampilkan item ini dan tidak memindahkannya. Jika tidak dipakai lagi, pindahkan atau hapus sendiri lewat Finder." : "SweepMyMac only shows this item and never moves it. If you no longer need it, move or delete it yourself in Finder."
            }
            if category == .appLeftovers {
                return isID ? "Folder ini bisa berisi data atau pengaturan dari aplikasi yang sudah tidak ada. Pilih hanya jika Anda tidak akan memakai aplikasi itu lagi." : "This may contain data or settings from an app that is no longer installed. Select it only if you will not use that app again."
            }
            return isID ? "Menghapus cache ini mungkin membuat aplikasi atau alat mengunduh ulang dependensi saat dijalankan berikutnya." : "Removing this cache may cause the application or tool to redownload dependencies the next time it runs."
        case .protected:
            return isID ? "SweepMyMac menjaga data ini tetap terlindungi agar Anda tidak kehilangan arsip penting, keluaran build, atau status sistem yang kritis." : "SweepMyMac keeps this data protected to avoid losing important archives, build outputs, or critical system state."
        }
    }

    init(
        id: UUID = UUID(),
        name: String,
        path: URL,
        size: Int64,
        category: CleanupCategory,
        status: ItemStatus,
        ownerApplication: String? = nil,
        explanation: String? = nil,
        developerType: DeveloperDataType? = nil,
        confidence: DetectionConfidence? = nil,
        isRegenerable: Bool = true,
        structuredExplanation: CleanupExplanation? = nil,
        filesystemIdentity: FilesystemIdentity? = nil
    ) {
        self.id = id
        self.name = name
        self.path = path
        self.size = size
        self.category = category
        self.status = status
        self.ownerApplication = ownerApplication
        self.explanation = explanation
        self.developerType = developerType
        self.confidence = confidence
        self.isRegenerable = isRegenerable
        self.structuredExplanation = structuredExplanation
        self.filesystemIdentity = filesystemIdentity ?? FilesystemIdentity(url: path)
    }
}
