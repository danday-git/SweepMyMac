import XCTest
@testable import SweepMyMac

final class ColimaInspectorTests: XCTestCase {

    private var home: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        home = FileManager.default.temporaryDirectory.appendingPathComponent("SweepMyMacColima_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: home)
        try super.tearDownWithError()
    }

    @discardableResult
    private func write(_ relativePath: String, bytes: Int = 10, text: String? = nil, modified: Date? = nil) throws -> URL {
        let url = home.appendingPathComponent(".colima/_lima/\(relativePath)")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try (text.map { Data($0.utf8) } ?? Data(repeating: 1, count: bytes)).write(to: url)
        if let modified {
            try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: url.path)
        }
        return url
    }

    func testListsEveryProfileWithSizeStatusAndLastActivity() async throws {
        let old = Date(timeIntervalSince1970: 1_700_000_000)
        let newer = Date(timeIntervalSince1970: 1_750_000_000)
        try write("colima/disk", bytes: 100_000, modified: old)
        try write("_disks/colima/datadisk", bytes: 2_000_000, modified: newer)
        try write("colima-work/disk", bytes: 50_000)
        try write("colima-work/ha.pid", text: "\(ProcessInfo.processInfo.processIdentifier)\n")
        try write("_networks/user-v2/file")

        let profiles = await ColimaInspector(homeDirectory: home).profiles()

        XCTAssertEqual(profiles.map { $0.name }, ["default", "work"], "Largest first; _networks is not a profile")
        XCTAssertTrue(profiles[0].sizeBytes >= 2_100_000, "Instance and data disk both count")
        XCTAssertFalse(profiles[0].isRunning)
        XCTAssertEqual(profiles[0].lastActivity, newer)
        XCTAssertTrue(profiles[1].isRunning)
    }

    func testStalePidFileDoesNotMeanRunning() async throws {
        try write("colima/disk")
        try write("colima/ha.pid", text: "999999")

        let profiles = await ColimaInspector(homeDirectory: home).profiles()

        XCTAssertEqual(profiles.map { $0.isRunning }, [false])
    }

    func testNoColimaMeansNoProfiles() async {
        let profiles = await ColimaInspector(homeDirectory: home).profiles()

        XCTAssertTrue(profiles.isEmpty)
    }

    func testDeleteCommandIsOfferedOnlyForStoppedProfiles() {
        let stopped = ColimaProfile(name: "work", isRunning: false, sizeBytes: 1, lastActivity: nil)
        let running = ColimaProfile(name: "work", isRunning: true, sizeBytes: 1, lastActivity: nil)
        let unsafe = ColimaProfile(name: "x; rm -rf ~", isRunning: false, sizeBytes: 1, lastActivity: nil)

        XCTAssertEqual(stopped.deleteCommand, "colima delete work --data")
        XCTAssertNil(running.deleteCommand)
        XCTAssertNil(unsafe.deleteCommand, "A folder name must never turn into extra shell commands")
    }

    func testInspectCommandUsesTheProfilesDockerContext() {
        let main = ColimaProfile(name: "default", isRunning: false, sizeBytes: 1, lastActivity: nil)
        let other = ColimaProfile(name: "work", isRunning: false, sizeBytes: 1, lastActivity: nil)

        XCTAssertEqual(main.inspectCommand, "colima start default && docker --context colima ps -a && docker --context colima volume ls")
        XCTAssertEqual(other.inspectCommand, "colima start work && docker --context colima-work ps -a && docker --context colima-work volume ls")
    }

    func testLastActivityIsDescribedInPlainWords() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let now = Date(timeIntervalSince1970: 1_750_000_000)
        func profile(daysAgo: Double, running: Bool = false) -> ColimaProfile {
            ColimaProfile(name: "p", isRunning: running, sizeBytes: 1, lastActivity: now.addingTimeInterval(-daysAgo * 86_400))
        }

        XCTAssertEqual(profile(daysAgo: 0).activityDescription(for: .indonesian, now: now, calendar: calendar), "Terakhir aktif hari ini")
        XCTAssertEqual(profile(daysAgo: 1).activityDescription(for: .indonesian, now: now, calendar: calendar), "Terakhir aktif kemarin")
        XCTAssertEqual(profile(daysAgo: 14).activityDescription(for: .english, now: now, calendar: calendar), "Last active 14 days ago")
        XCTAssertEqual(profile(daysAgo: 14, running: true).activityDescription(for: .english, now: now, calendar: calendar), "Running now")
    }
}
