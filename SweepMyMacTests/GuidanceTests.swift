import XCTest
@testable import SweepMyMac

/// "What should I delete to free space?" and "why can't this be cleaned?"
final class GuidanceTests: XCTestCase {

    private let gb: Int64 = 1_000_000_000

    private func item(_ category: CleanupCategory, _ status: ItemStatus, _ size: Int64, _ confidence: DetectionConfidence? = nil) -> ScanResultItem {
        ScanResultItem(name: "x", path: URL(fileURLWithPath: "/tmp/\(UUID().uuidString)"), size: size, category: category, status: status, confidence: confidence)
    }

    private func profile(_ size: Int64, running: Bool = false) -> ColimaProfile {
        ColimaProfile(name: "p\(size)", isRunning: running, sizeBytes: size, lastActivity: nil)
    }

    func testSafeCleanupComesFirstThenTheBiggestOthers() {
        let items: [CleanupCategory: [ScanResultItem]] = [
            .developerData: [item(.developerData, .safeToDelete, gb / 2, .high), item(.developerData, .safeToDelete, 2 * gb, .medium)],
            .caches: [item(.caches, .unknown, 9 * gb)],
            .largeFiles: [item(.largeFiles, .possibleCandidate, 20 * gb)]
        ]

        let result = SpaceOpportunity.find(items: items, colima: [profile(30 * gb)])

        XCTAssertEqual(result.map { $0.kind }, [.safeCleanup, .stoppedColima, .largeFiles])
        XCTAssertEqual(result.map { $0.bytes }, [gb / 2, 30 * gb, 20 * gb])
    }

    func testRunningColimaAndProtectedDataAreNeverSuggested() {
        let items: [CleanupCategory: [ScanResultItem]] = [
            .developerData: [item(.developerData, .protected, 50 * gb, .low)]
        ]

        let result = SpaceOpportunity.find(items: items, colima: [profile(30 * gb, running: true)])

        XCTAssertTrue(result.isEmpty)
    }

    func testReviewAndUnrecognizedItemsAreSuggestedWithTheirOwnKind() {
        let items: [CleanupCategory: [ScanResultItem]] = [
            .developerData: [item(.developerData, .safeToDelete, 2 * gb, .medium)],
            .caches: [item(.caches, .unknown, 5 * gb), item(.caches, .unknown, 4 * gb)]
        ]

        let result = SpaceOpportunity.find(items: items, colima: [])

        XCTAssertEqual(result.map { $0.kind }, [.unrecognizedCaches, .needsReview(.developerData)])
        XCTAssertEqual(result.first?.bytes, 9 * gb)
        XCTAssertEqual(result.first?.count, 2)
    }

    func testTinyAmountsAreNotWorthSuggesting() {
        let result = SpaceOpportunity.find(items: [.caches: [item(.caches, .knownCache, 5_000_000)]], colima: [])

        XCTAssertTrue(result.isEmpty)
    }

    func testCardWithOnlyUnrecognizedItemsShowsTheirSizeAndSaysWhy() {
        let content = CategoryCardContent(category: .caches, items: [item(.caches, .unknown, 6 * gb), item(.caches, .unknown, 4 * gb)])

        XCTAssertEqual(content.bytes, 10 * gb, "Must not read as zero when 10 GB was found")
        XCTAssertEqual(content.detail(for: .indonesian), "2 belum dikenali")
        XCTAssertEqual(content.badge(for: .indonesian), "Cek")
    }

    func testCardWithCleanableItemsShowsOnlyTheCleanableSize() {
        let content = CategoryCardContent(category: .caches, items: [item(.caches, .knownCache, gb), item(.caches, .unknown, 4 * gb)])

        XCTAssertEqual(content.bytes, gb)
        XCTAssertEqual(content.detail(for: .english), "1 of 2 cleanable")
        XCTAssertEqual(content.badge(for: .english), "Ready")
    }

    func testCardWithOnlyProtectedItemsSaysProtected() {
        let content = CategoryCardContent(category: .developerData, items: [item(.developerData, .protected, 30 * gb, .low)])

        XCTAssertEqual(content.bytes, 30 * gb)
        XCTAssertEqual(content.detail(for: .english), "1 protected item(s)")
        XCTAssertEqual(content.badge(for: .english), "Protected")
    }

    func testUnrecognizedCacheIsNotDescribedAsSafelyRegenerated() {
        let text = item(.caches, .unknown, gb).humanExplanationText(for: .indonesian)

        XCTAssertTrue(text.contains("Belum dikenali"), text)
    }
}
