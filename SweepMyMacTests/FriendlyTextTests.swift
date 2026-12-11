import XCTest
@testable import SweepMyMac

final class FriendlyTextTests: XCTestCase {

    func testZeroIsWrittenAsANumber() {
        XCTAssertEqual(ByteFormatter.string(from: 0), "0 KB")
    }

    func testOneItemIsSingularInEnglish() {
        let item = ScanResultItem(name: "x", path: URL(fileURLWithPath: "/tmp/x"), size: 1, category: .largeFiles, status: .possibleCandidate)

        XCTAssertEqual(CategoryCardContent(category: .largeFiles, items: [item]).detail(for: .english), "1 item")
    }

    func testColimaSummaryCountsRunningProfiles() {
        let profiles = [
            ColimaProfile(name: "a", isRunning: true, sizeBytes: 2_000_000_000, lastActivity: nil),
            ColimaProfile(name: "b", isRunning: false, sizeBytes: 3_000_000_000, lastActivity: nil)
        ]

        XCTAssertEqual(ColimaProfile.summary(of: profiles, language: .indonesian), "2 profil · 5 GB · 1 sedang berjalan")
        XCTAssertEqual(ColimaProfile.summary(of: profiles, language: .english), "2 profiles · 5 GB · 1 running")
    }
}
