import Foundation

protocol LargeItemScanning: Sendable {
    func scanLargeItems(threshold: LargeItemThreshold) async throws -> [ScanResultItem]
    func discoverStorageBreakdown(usedSpace: Int64) async -> (breakdown: StorageBreakdown, topConsumers: [TopSpaceConsumer])
}

actor DefaultLargeItemScanner: LargeItemScanning {
    
    private let sizeCalculator: FileSizeCalculating
    private let fileManager = FileManager.default
    private let homeDirectory: URL
    private let applicationDirectories: [URL]
    
    init(
        sizeCalculator: FileSizeCalculating = DefaultFileSizeCalculator(),
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        applicationDirectories: [URL]? = nil
    ) {
        self.sizeCalculator = sizeCalculator
        self.homeDirectory = homeDirectory
        self.applicationDirectories = applicationDirectories ?? [
            URL(fileURLWithPath: "/Applications"),
            homeDirectory.appendingPathComponent("Applications")
        ]
    }
    
    func scanLargeItems(threshold: LargeItemThreshold) async throws -> [ScanResultItem] {
        var items: [ScanResultItem] = []
        let homeDir = homeDirectory
        let minBytes = threshold.minimumBytes
        
        let candidateDirs = [
            homeDir.appendingPathComponent("Downloads"),
            homeDir.appendingPathComponent("Movies"),
            homeDir.appendingPathComponent("Documents"),
            homeDir.appendingPathComponent("Desktop"),
            homeDir.appendingPathComponent("Pictures"),
            homeDir.appendingPathComponent("Music")
        ]
        
        // 1. Scan user directories with bounded depth (up to 3 levels deep)
        for dir in candidateDirs {
            try Task.checkCancellation()
            let foundInDir = try await scanDirectoryForLargeFiles(
                at: dir,
                currentDepth: 1,
                maxDepth: 3,
                minBytes: minBytes,
                thresholdName: threshold.rawValue
            )
            items.append(contentsOf: foundInDir)
        }
        
        // 2. Discover large app data folders (Application Support & Containers)
        let appDataParentDirs = [
            homeDir.appendingPathComponent("Library/Application Support"),
            homeDir.appendingPathComponent("Library/Containers")
        ]
        
        for parentDir in appDataParentDirs {
            try Task.checkCancellation()
            
            var isDir: ObjCBool = false
            guard fileManager.fileExists(atPath: parentDir.path, isDirectory: &isDir), isDir.boolValue else {
                continue
            }
            
            guard let subdirs = try? fileManager.contentsOfDirectory(
                at: parentDir,
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles]
            ) else { continue }
            
            for subdir in subdirs {
                try Task.checkCancellation()
                let values = try? subdir.resourceValues(forKeys: [.isSymbolicLinkKey, .isDirectoryKey])
                if values?.isSymbolicLink == true || values?.isDirectory != true { continue }
                
                let size = await sizeCalculator.size(of: subdir)
                if size >= minBytes {
                    let item = createLargeItem(
                        for: subdir,
                        size: size,
                        isDirectory: true,
                        thresholdName: threshold.rawValue
                    )
                    items.append(item)
                }
            }
        }
        
        return items.sorted { $0.size > $1.size }
    }
    
    private func scanDirectoryForLargeFiles(
        at url: URL,
        currentDepth: Int,
        maxDepth: Int,
        minBytes: Int64,
        thresholdName: String
    ) async throws -> [ScanResultItem] {
        guard currentDepth <= maxDepth else { return [] }
        try Task.checkCancellation()
        
        var found: [ScanResultItem] = []
        
        guard let contents = try? fileManager.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey, .isDirectoryKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .isPackageKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        
        for fileURL in contents {
            try Task.checkCancellation()
            
            let resValues = try? fileURL.resourceValues(forKeys: [
                .isSymbolicLinkKey,
                .isRegularFileKey,
                .isDirectoryKey,
                .totalFileAllocatedSizeKey,
                .isPackageKey
            ])
            
            // Skip symlinks
            if resValues?.isSymbolicLink == true { continue }
            
            // Skip packages (.app, etc.) from deep scanning; treat package as a unit if huge
            if resValues?.isPackage == true {
                let size = await sizeCalculator.size(of: fileURL)
                if size >= minBytes {
                    found.append(createLargeItem(for: fileURL, size: size, isDirectory: true, thresholdName: thresholdName))
                }
                continue
            }
            
            if resValues?.isRegularFile == true, let fileSize = resValues?.totalFileAllocatedSize {
                let size = Int64(fileSize)
                if size >= minBytes {
                    found.append(createLargeItem(for: fileURL, size: size, isDirectory: false, thresholdName: thresholdName))
                }
            } else if resValues?.isDirectory == true {
                let folderName = fileURL.lastPathComponent
                if folderName == "node_modules" || folderName == ".git" || folderName == "Caches" || folderName == ".Trash" {
                    continue
                }
                
                // Recurse into subdirectories if depth allows
                if currentDepth < maxDepth {
                    let subItems = try await scanDirectoryForLargeFiles(
                        at: fileURL,
                        currentDepth: currentDepth + 1,
                        maxDepth: maxDepth,
                        minBytes: minBytes,
                        thresholdName: thresholdName
                    )
                    found.append(contentsOf: subItems)
                }
                
                // If top-level user folder itself is huge and none of its sub-items were already added
                if currentDepth == 1 {
                    let folderSize = await sizeCalculator.size(of: fileURL)
                    if folderSize >= minBytes {
                        if !Self.contains(fileURL, anyOf: found.map { $0.path.path }) {
                            found.append(createLargeItem(for: fileURL, size: folderSize, isDirectory: true, thresholdName: thresholdName))
                        }
                    }
                }
            }
        }
        
        return found
    }
    
    /// True when one of `paths` lies inside `folder` (not merely shares its name prefix).
    static func contains(_ folder: URL, anyOf paths: [String]) -> Bool {
        paths.contains { $0.hasPrefix(folder.path + "/") }
    }
    
    private func createLargeItem(
        for url: URL,
        size: Int64,
        isDirectory: Bool,
        thresholdName: String
    ) -> ScanResultItem {
        let ext = url.pathExtension.lowercased()
        let typeDesc = describeFileType(ext: ext, isDirectory: isDirectory)
        
        return ScanResultItem(
            name: url.lastPathComponent,
            path: url,
            size: size,
            category: .largeFiles,
            status: .possibleCandidate,
            explanation: "\(typeDesc) (\(ByteFormatter.string(from: size))). Personal file. SweepMyMac does not recommend deleting this automatically.",
            confidence: .medium,
            isRegenerable: false,
            structuredExplanation: CleanupExplanation(
                whatIsIt: "\(typeDesc) on your Mac.",
                whyDetected: "Size exceeds the \(thresholdName) discovery threshold.",
                canRegenerate: false,
                consequence: "Moving this item to Trash will remove this personal file or media. Review carefully before taking action."
            ),
            filesystemIdentity: FilesystemIdentity(url: url)
        )
    }
    
    private func describeFileType(ext: String, isDirectory: Bool) -> String {
        if isDirectory { return "Large Directory" }
        switch ext {
        case "dmg", "iso", "pkg":
            return "Disk Image / Installer"
        case "zip", "tar", "gz", "rar", "7z", "bz2", "xz":
            return "Compressed Archive"
        case "mov", "mp4", "mkv", "avi", "m4v", "wmv":
            return "Video File"
        case "wav", "mp3", "flac", "aif", "m4a":
            return "Audio File"
        case "vmdk", "ova", "qcow2", "raw", "img":
            return "Virtual Machine Disk"
        case "pdf", "psd", "ai", "sketch", "prproj", "fcpx":
            return "Document / Project File"
        default:
            return "Large User File"
        }
    }
    
    /// Measures each group in full. Every byte is counted in at most one group; whatever
    /// cannot be measured (macOS itself, restricted folders) is the remainder.
    func discoverStorageBreakdown(usedSpace: Int64) async -> (breakdown: StorageBreakdown, topConsumers: [TopSpaceConsumer]) {
        let homeDir = homeDirectory
        var consumers: [TopSpaceConsumer] = []
        
        func measure(_ name: String, _ url: URL, _ group: String) async -> Int64 {
            let size = await sizeCalculator.size(of: url)
            if size > 500_000_000 {
                consumers.append(TopSpaceConsumer(name: name, path: url, size: size, categoryDescription: group))
            }
            return size
        }
        
        var appsBytes: Int64 = 0
        for dir in applicationDirectories {
            appsBytes += await sizeCalculator.size(of: dir)
        }
        
        var userFilesBytes: Int64 = 0
        for name in ["Downloads", "Documents", "Desktop", "Movies", "Pictures", "Music"] {
            userFilesBytes += await measure(name, homeDir.appendingPathComponent(name), "Your Files")
        }
        
        let googleCaches = homeDir.appendingPathComponent("Library/Caches/Google")
        let androidStudioCaches = ((try? fileManager.contentsOfDirectory(atPath: googleCaches.path)) ?? [])
            .filter { $0.hasPrefix("AndroidStudio") }
            .map { ("Android Studio Caches", "Library/Caches/Google/\($0)") }
        
        let devDirs = [
            ("Xcode DerivedData", "Library/Developer/Xcode/DerivedData"),
            ("Xcode Archives", "Library/Developer/Xcode/Archives"),
            ("Android SDK & Data", ".android"),
            ("Gradle Caches", ".gradle"),
            ("npm Cache", ".npm"),
            ("Docker Data", "Library/Containers/com.docker.docker"),
            ("Colima VM", ".colima")
        ] + androidStudioCaches
        var developerBytes: Int64 = 0
        var developerInsideCaches: Int64 = 0
        var developerInsideContainers: Int64 = 0
        for (name, relativePath) in devDirs {
            let size = await measure(name, homeDir.appendingPathComponent(relativePath), "Developer Data")
            developerBytes += size
            if relativePath.hasPrefix("Library/Caches/") { developerInsideCaches += size }
            if relativePath.hasPrefix("Library/Containers/") { developerInsideContainers += size }
        }
        
        let allCaches = await sizeCalculator.size(of: homeDir.appendingPathComponent("Library/Caches"))
        let cachesBytes = max(0, allCaches - developerInsideCaches)
        
        let appSupportBytes = await sizeCalculator.size(of: homeDir.appendingPathComponent("Library/Application Support"))
        let containersBytes = await sizeCalculator.size(of: homeDir.appendingPathComponent("Library/Containers"))
        let appDataBytes = appSupportBytes + max(0, containersBytes - developerInsideContainers)
        
        let accountedFor = appsBytes + userFilesBytes + appDataBytes + cachesBytes + developerBytes
        
        let breakdown = StorageBreakdown(
            applicationsBytes: appsBytes,
            userFilesBytes: userFilesBytes,
            appDataBytes: appDataBytes,
            cachesBytes: cachesBytes,
            developerDataBytes: developerBytes,
            systemAndOtherBytes: max(0, usedSpace - accountedFor),
            totalUsedBytes: usedSpace
        )
        
        return (breakdown, Array(consumers.sorted { $0.size > $1.size }.prefix(8)))
    }
}
