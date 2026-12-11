import XCTest
@testable import SweepMyMac

/// Regression tests: everything the UI reports must match what is really on disk.
final class AccuracyTests: XCTestCase {

    private var tempDir: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("SweepMyMacAccuracy_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDir)
        try super.tearDownWithError()
    }

    private func writeFile(_ relativePath: String, bytes: Int) throws {
        let url = tempDir.appendingPathComponent(relativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 1, count: bytes).write(to: url)
    }

    func testSizeIncludesContentsOfAppBundles() async throws {
        try writeFile("Apps/Foo.app/Contents/MacOS/binary", bytes: 1_000_000)

        let size = await DefaultFileSizeCalculator().size(of: tempDir.appendingPathComponent("Apps"))

        XCTAssertTrue(size >= 1_000_000, "App bundle contents must be counted, got \(size)")
    }

    func testDeveloperCacheWinsOverGenericCacheForSameFolder() async throws {
        try writeFile("Library/Caches/Homebrew/bottle", bytes: 10)
        let folder = tempDir.appendingPathComponent("Library/Caches/Homebrew")

        let generic = ScanResultItem(name: "Homebrew", path: folder, size: 10, category: .caches, status: .unknown)
        let developer = ScanResultItem(name: "Homebrew Cache", path: folder, size: 10, category: .developerData, status: .safeToDelete, confidence: .high)

        let result = await DefaultScanCoordinator().deduplicate(results: [.caches: [generic], .developerData: [developer]])

        XCTAssertEqual(result[.developerData]?.count ?? 0, 1, "Recognised developer cache must stay cleanable")
        XCTAssertEqual(result[.caches]?.count ?? 0, 0)
    }

    func testMovingToTrashIsNotReportedAsFreedSpace() {
        let result = CleanupBeforeAfter(
            beforeFreeBytes: 50_000, afterFreeBytes: 50_000,
            beforeUsedBytes: 200_000, afterUsedBytes: 200_000,
            beforeReclaimableBytes: 4_000, afterReclaimableBytes: 0,
            bytesMoved: 4_000, itemsMovedCount: 1, itemsFailedCount: 0
        )

        XCTAssertEqual(result.freeSpaceGain, 0, "Disk space is not freed until the Trash is emptied")
    }

    func testSafetyLevelDescribesWhatTheAppWillActuallyDo() {
        func item(_ category: CleanupCategory, _ status: ItemStatus, _ confidence: DetectionConfidence? = nil) -> ScanResultItem {
            ScanResultItem(name: "x", path: tempDir, size: 1, category: category, status: status, confidence: confidence)
        }

        XCTAssertEqual(item(.caches, .knownCache).safetyLevel, .recommended)
        XCTAssertEqual(item(.developerData, .safeToDelete, .high).safetyLevel, .recommended)
        XCTAssertEqual(item(.developerData, .safeToDelete, .medium).safetyLevel, .needsReview)
        XCTAssertEqual(item(.developerData, .protected, .low).safetyLevel, .protected)
        XCTAssertEqual(item(.caches, .unknown).safetyLevel, .unverified)
        XCTAssertEqual(item(.largeFiles, .possibleCandidate, .medium).safetyLevel, .personalFile)
    }

    @MainActor
    func testLeftoverUserDataIsNotAutoSelected() async throws {
        try writeFile("Library/Application Support/Gone App/data.db", bytes: 5_000)
        try writeFile("Library/Caches/com.example.gone/blob", bytes: 5_000)
        let detector = DefaultAppLeftoverDetector(registry: GoneAppRegistry(), homeDirectory: tempDir)

        let items = try await detector.detectLeftovers(installedApplications: [])
        let selection = CleanupSelectionViewModel()
        selection.selectRecommended(in: items)

        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items.filter { selection.isSelected($0) }.map { $0.name }, ["com.example.gone"])
    }

    func testOneInvalidItemDoesNotBlockTheRestOfTheCleanup() throws {
        try writeFile("Library/Caches/good/file", bytes: 10)
        let good = ScanResultItem(name: "good", path: tempDir.appendingPathComponent("Library/Caches/good"), size: 10, category: .caches, status: .knownCache)
        let gone = ScanResultItem(name: "gone", path: tempDir.appendingPathComponent("Library/Caches/gone"), size: 99, category: .caches, status: .knownCache)

        let plan = CleanupPlan.make(from: [good, gone], validator: DefaultCleanupValidator(homeDirectory: tempDir))

        XCTAssertEqual(plan.items.map { $0.name }, ["good"])
        XCTAssertEqual(plan.totalSize, 10)
        XCTAssertEqual(plan.skipped.map { $0.item.name }, ["gone"])
        XCTAssertEqual(plan.skipped.map { $0.reason }, [.itemDisappeared])
    }

    func testStorageBreakdownCountsEveryFileExactlyOnce() async throws {
        for index in 0..<300 {
            try writeFile("Downloads/file\(index)", bytes: 4_096)
        }
        try writeFile("Library/Caches/Google/AndroidStudio2026.1/index", bytes: 1_000_000)
        let scanner = DefaultLargeItemScanner(homeDirectory: tempDir, applicationDirectories: [])

        let (breakdown, _) = await scanner.discoverStorageBreakdown(usedSpace: 100_000_000)

        XCTAssertTrue(breakdown.userFilesBytes >= 300 * 4_096, "All files must be counted, got \(breakdown.userFilesBytes)")
        XCTAssertTrue(breakdown.developerDataBytes >= 1_000_000)
        XCTAssertEqual(breakdown.cachesBytes, 0, "Android Studio cache is already counted as developer data")
        XCTAssertEqual(breakdown.accountedForBytes + breakdown.systemAndOtherBytes, 100_000_000)
    }

    func testProtectedRuntimeDataIsNotDescribedAsCache() {
        let colima = ScanResultItem(name: "Colima Data", path: tempDir, size: 1, category: .developerData, status: .protected, developerType: .colimaData, confidence: .low)

        XCTAssertFalse(colima.humanExplanationText(for: .english).lowercased().contains("cache"))
        XCTAssertFalse(colima.humanExplanationText(for: .indonesian).lowercased().contains("cache"))
    }

    func testLargeItemExplanationFollowsTheChosenLanguage() {
        let large = ScanResultItem(
            name: "video", path: tempDir, size: 1, category: .largeFiles, status: .possibleCandidate,
            structuredExplanation: CleanupExplanation(whatIsIt: "Large Directory on your Mac.", whyDetected: "", canRegenerate: false, consequence: "x")
        )

        XCTAssertTrue(large.humanExplanationText(for: .indonesian).hasPrefix("Ini adalah"))
    }

    @MainActor
    func testCancelledScanDoesNotStopTheNextScan() async throws {
        let viewModel = DashboardViewModel(scanner: MockScanner(), scanCoordinator: SlowCoordinator())

        viewModel.scan()
        try await Task.sleep(nanoseconds: 50_000_000)
        viewModel.cancelScan()
        viewModel.scan()
        // Long enough for the cancelled scan to return, short enough that the second one is still running.
        try await Task.sleep(nanoseconds: 500_000_000)

        XCTAssertTrue(viewModel.isScanning, "The second scan is still running")
        viewModel.cancelScan()
    }
}

private struct SlowCoordinator: ScanCoordinating {
    func performScan(
        usedSpace: Int64,
        threshold: LargeItemThreshold,
        progress: @escaping @Sendable (String) -> Void,
        stageProgress: (@Sendable (ScanStage, ScanStageStatus) -> Void)?
    ) async -> (summary: ScanSummary, items: [CleanupCategory: [ScanResultItem]], warnings: [ScanWarning]) {
        try? await Task.sleep(nanoseconds: 3_000_000_000)
        let summary = ScanSummary(
            totalScannedBytes: 0, reclaimableBytes: 0, selectedBytes: 0, categorySummaries: [],
            scanDuration: 0, warnings: [], isPartial: false, storageBreakdown: nil, topConsumers: []
        )
        return (summary, [:], [])
    }
}

private struct GoneAppRegistry: AppCleanupRegistering {
    func allRules() -> [AppCleanupRule] {
        [AppCleanupRule(
            bundleIdentifier: "com.example.gone",
            applicationName: "Gone App",
            knownPaths: [
                .applicationSupport(relativePath: "Gone App"),
                .caches(relativePath: "com.example.gone")
            ]
        )]
    }
}
