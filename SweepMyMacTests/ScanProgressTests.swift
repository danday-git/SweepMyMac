import XCTest
@testable import SweepMyMac

final class ScanProgressTests: XCTestCase {

    func testDurationIsShownAsMinutesAndSeconds() {
        XCTAssertEqual(DurationFormatter.string(from: 0), "0:00")
        XCTAssertEqual(DurationFormatter.string(from: 7.9), "0:07")
        XCTAssertEqual(DurationFormatter.string(from: 125), "2:05")
    }

    func testEachStageIsReportedDoneAsSoonAsItFinishes() async {
        let log = EventLog()
        let coordinator = DefaultScanCoordinator(
            appScanner: NoApps(),
            leftoverDetector: NoLeftovers(),
            cacheScanner: NoCaches(),
            developerScanner: NoDeveloperData(),
            largeItemScanner: SlowLargeScanner(log: log)
        )

        _ = await coordinator.performScan(
            usedSpace: 0,
            threshold: .allLarge,
            progress: { _ in },
            stageProgress: { stage, status in
                if status == .completed { log.add("\(stage)") }
            }
        )

        let events = log.events
        let cachesDone = events.firstIndex(of: "caches") ?? Int.max
        let largeScanReturned = events.firstIndex(of: "large scan returned") ?? -1
        XCTAssertTrue(cachesDone < largeScanReturned, "Caches must not wait for the slow scanner: \(events)")
        XCTAssertTrue(events.contains("storageBreakdown"), "The breakdown step must be visible too: \(events)")
    }
}

private final class EventLog: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [String] = []
    var events: [String] { lock.lock(); defer { lock.unlock() }; return stored }
    func add(_ event: String) { lock.lock(); stored.append(event); lock.unlock() }
}

private struct NoApps: ApplicationScanner {
    func scanInstalledApplications() async throws -> [InstalledApplication] { [] }
}
private struct NoLeftovers: AppLeftoverDetecting {
    func detectLeftovers(installedApplications: [InstalledApplication]) async throws -> [ScanResultItem] { [] }
}
private struct NoCaches: CacheScanner {
    func scanCaches() async throws -> [ScanResultItem] { [] }
}
private struct NoDeveloperData: DeveloperDataScanning {
    func scanDeveloperData() async throws -> [ScanResultItem] { [] }
}
private struct SlowLargeScanner: LargeItemScanning {
    let log: EventLog
    func scanLargeItems(threshold: LargeItemThreshold) async throws -> [ScanResultItem] {
        try await Task.sleep(nanoseconds: 300_000_000)
        log.add("large scan returned")
        return []
    }
    func discoverStorageBreakdown(usedSpace: Int64) async -> (breakdown: StorageBreakdown, topConsumers: [TopSpaceConsumer]) {
        let empty = StorageBreakdown(applicationsBytes: 0, userFilesBytes: 0, appDataBytes: 0, cachesBytes: 0, developerDataBytes: 0, systemAndOtherBytes: 0, totalUsedBytes: 0)
        return (empty, [])
    }
}
