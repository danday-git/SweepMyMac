import XCTest
@testable import SweepMyMac

final class ItemGroupTests: XCTestCase {

    private func item(_ name: String, _ category: CleanupCategory, _ status: ItemStatus, _ size: Int64, _ confidence: DetectionConfidence? = nil) -> ScanResultItem {
        ScanResultItem(name: name, path: URL(fileURLWithPath: "/tmp/\(name)"), size: size, category: category, status: status, confidence: confidence)
    }

    func testItemsAreGroupedByWhatTheUserCanDo() {
        let items = [
            item("unknown", .caches, .unknown, 900),
            item("npm", .developerData, .safeToDelete, 300, .high),
            item("maven", .developerData, .safeToDelete, 200, .medium),
            item("colima", .developerData, .protected, 5_000, .low),
            item("video", .largeFiles, .possibleCandidate, 2_000, .medium),
            item("cache", .caches, .knownCache, 100)
        ]

        let groups = ItemGroup.make(from: items)

        XCTAssertEqual(groups.map { $0.kind }, [.ready, .decide, .infoOnly])
        XCTAssertEqual(groups.map { $0.items.map { $0.name } }, [["npm", "cache"], ["maven"], ["unknown", "colima", "video"]])
        XCTAssertEqual(groups.map { $0.totalBytes }, [400, 200, 7_900])
    }

    func testEmptyGroupsAreLeftOut() {
        let groups = ItemGroup.make(from: [item("unknown", .caches, .unknown, 900)])

        XCTAssertEqual(groups.map { $0.kind }, [.infoOnly])
    }

    func testOnlyTheInfoGroupStartsCollapsed() {
        XCTAssertTrue(ItemGroup.Kind.ready.startsExpanded)
        XCTAssertTrue(ItemGroup.Kind.decide.startsExpanded)
        XCTAssertFalse(ItemGroup.Kind.infoOnly.startsExpanded)
    }
}
