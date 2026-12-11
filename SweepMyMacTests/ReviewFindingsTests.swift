import XCTest
@testable import SweepMyMac

/// Bugs found in the second review: wrong labels and sizes that did not match the disk.
final class ReviewFindingsTests: XCTestCase {

    private var home: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        home = FileManager.default.temporaryDirectory.appendingPathComponent("SweepMyMacReview_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: home)
        try super.tearDownWithError()
    }

    @discardableResult
    private func write(_ relativePath: String, bytes: Int) throws -> URL {
        let url = home.appendingPathComponent(relativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 1, count: bytes).write(to: url)
        return url
    }

    // MARK: - Chrome is not Android Studio

    func testAndroidStudioCacheCoversOnlyAndroidStudioFolders() async throws {
        try write("Library/Caches/Google/AndroidStudio2025.3/index", bytes: 5_000)
        try write("Library/Caches/Google/AndroidStudio2026.1/index", bytes: 5_000)
        try write("Library/Caches/Google/Chrome/data", bytes: 5_000)

        let items = try await DefaultDeveloperDataScanner(homeDirectory: home).scanDeveloperData()
        let android = items.filter { $0.developerType == .androidBuildCache }

        XCTAssertEqual(android.map { $0.path.lastPathComponent }.sorted(), ["AndroidStudio2025.3", "AndroidStudio2026.1"])
        XCTAssertEqual(Set(android.map { $0.name }).count, 2, "Each version needs a name of its own")
    }

    func testOtherGoogleCachesAreListedSeparatelyAsUnrecognized() async throws {
        try write("Library/Caches/Google/AndroidStudio2026.1/index", bytes: 2_000_000)
        try write("Library/Caches/Google/Chrome/data", bytes: 2_000_000)

        let items = try await DefaultCacheScanner(homeDirectory: home).scanCaches()

        XCTAssertEqual(items.map { $0.name }, ["Google/Chrome"])
        XCTAssertEqual(items.first?.status, .unknown)
    }

    func testBreakdownDoesNotCountChromeAsDeveloperData() async throws {
        try write("Library/Caches/Google/AndroidStudio2026.1/index", bytes: 1_000_000)
        try write("Library/Caches/Google/Chrome/data", bytes: 3_000_000)
        let scanner = DefaultLargeItemScanner(homeDirectory: home, applicationDirectories: [])

        let (breakdown, _) = await scanner.discoverStorageBreakdown(usedSpace: 100_000_000)

        XCTAssertTrue(breakdown.developerDataBytes >= 1_000_000 && breakdown.developerDataBytes < 3_000_000, "developer \(breakdown.developerDataBytes)")
        XCTAssertTrue(breakdown.cachesBytes >= 3_000_000 && breakdown.cachesBytes < 4_000_000, "caches \(breakdown.cachesBytes)")
    }

    // MARK: - Wording

    func testLeftoverAppDataIsNotCalledADownloadableCache() {
        let leftover = ScanResultItem(name: "App", path: home, size: 2_000_000_000, category: .appLeftovers, status: .knownLeftover, confidence: .medium)
        let developer = ScanResultItem(name: "Maven", path: home.appendingPathComponent("m2"), size: 1_000_000_000, category: .developerData, status: .safeToDelete, confidence: .medium)

        let result = SpaceOpportunity.find(items: [.appLeftovers: [leftover], .developerData: [developer]], colima: [])

        XCTAssertEqual(result.map { $0.kind }, [.leftoverData, .needsReview(.developerData)])
    }

    func testUnrecognizedItemIsNotExplainedAsProtected() {
        let item = ScanResultItem(name: "x", path: home, size: 1, category: .caches, status: .unknown)

        XCTAssertEqual(item.whyDialogTitle(for: .indonesian), "Mengapa item ini tidak dicentang?")
        XCTAssertTrue(item.consequenceExplanationText(for: .indonesian).contains("tidak mengenali"))
        XCTAssertFalse(item.consequenceExplanationText(for: .indonesian).contains("terlindungi"))
    }

    // MARK: - Sizes

    func testSparseFileIsMeasuredByTheSpaceItReallyUses() async throws {
        let url = try write("Downloads/vm.raw", bytes: 0)
        let handle = try FileHandle(forWritingTo: url)
        try handle.truncate(atOffset: 3_000_000_000)
        try handle.close()

        let items = try await DefaultLargeItemScanner(homeDirectory: home).scanLargeItems(threshold: .allLarge)

        XCTAssertTrue(items.isEmpty, "An empty 3 GB sparse file uses no space: \(items.map { $0.size })")
    }

    func testHardLinkedFileIsCountedOnce() async throws {
        let original = try write("store/one", bytes: 10_000_000)
        for index in 0..<4 {
            try FileManager.default.linkItem(at: original, to: home.appendingPathComponent("store/link\(index)"))
        }

        let size = await DefaultFileSizeCalculator().size(of: home.appendingPathComponent("store"))

        XCTAssertTrue(size >= 10_000_000 && size < 11_000_000, "got \(size)")
    }

    func testSiblingWithSamePrefixDoesNotHideAFolder() {
        let folder = URL(fileURLWithPath: "/Users/x/Downloads/proj")

        XCTAssertFalse(DefaultLargeItemScanner.contains(folder, anyOf: ["/Users/x/Downloads/proj-old/huge"]))
        XCTAssertTrue(DefaultLargeItemScanner.contains(folder, anyOf: ["/Users/x/Downloads/proj/huge"]))
    }

    // MARK: - After cleanup

    @MainActor
    func testBreakdownIsDroppedAfterCleanupBecauseItIsOutOfDate() async {
        let viewModel = DashboardViewModel(scanner: MockScanner())
        let item = ScanResultItem(name: "x", path: home, size: 100, category: .caches, status: .knownCache)
        viewModel.categoryItems = [.caches: [item]]
        viewModel.storageBreakdown = StorageBreakdown(applicationsBytes: 1, userFilesBytes: 1, appDataBytes: 1, cachesBytes: 100, developerDataBytes: 1, systemAndOtherBytes: 1, totalUsedBytes: 105)

        await viewModel.performCleanup(plan: CleanupPlan(items: [item], totalSize: 100, warnings: []), trashManager: AlwaysMoves())

        XCTAssertNil(viewModel.storageBreakdown)
    }
}

private struct AlwaysMoves: TrashManaging {
    func moveToTrash(items: [ScanResultItem], progress: @escaping @Sendable (Int, Int) -> Void) async -> [TrashOperationResult] {
        items.map { TrashOperationResult(sourceItem: $0, status: .moved, error: nil) }
    }
}

/// Found while checking the rendered screens.
final class RenderedScreenFindingsTests: XCTestCase {

    private func large(_ path: String) -> ScanResultItem {
        ScanResultItem(
            name: (path as NSString).lastPathComponent, path: URL(fileURLWithPath: path), size: 5_000_000_000,
            category: .largeFiles, status: .possibleCandidate, confidence: .medium,
            structuredExplanation: CleanupExplanation(whatIsIt: "Large Directory on your Mac.", whyDetected: "", canRegenerate: false, consequence: "Moving this item to Trash will remove this personal file or media.")
        )
    }

    func testLargeItemDetailsFollowTheChosenLanguage() {
        let item = large("/Users/x/Downloads/project")

        XCTAssertFalse(item.consequenceExplanationText(for: .indonesian).contains("Moving this item"))
    }

    func testAppDataIsNotCalledTheUsersOwnFile() {
        let appData = large("/Users/x/Library/Application Support/Claude")

        XCTAssertTrue(appData.isApplicationData)
        XCTAssertTrue(appData.humanExplanationText(for: .indonesian).contains("Data aplikasi"), appData.humanExplanationText(for: .indonesian))
        XCTAssertFalse(large("/Users/x/Downloads/project").isApplicationData)
    }

    func testAppDataIsNotSuggestedAsYourLargeFiles() {
        let items: [CleanupCategory: [ScanResultItem]] = [.largeFiles: [large("/Users/x/Library/Application Support/Claude"), large("/Users/x/Documents/video")]]

        let result = SpaceOpportunity.find(items: items, colima: [])

        XCTAssertEqual(result.map { $0.kind }, [.largeFiles])
        XCTAssertEqual(result.first?.bytes, 5_000_000_000)
        XCTAssertEqual(result.first?.count, 1)
    }
}
