import Foundation

/// One Colima virtual machine, as found on disk.
struct ColimaProfile: Identifiable, Equatable, Sendable {
    let name: String
    let isRunning: Bool
    let sizeBytes: Int64
    /// Last time the virtual disks or the VM log were written.
    let lastActivity: Date?

    var id: String { name }

    /// One line for the collapsed section, e.g. "3 profil · 35 GB · 1 sedang berjalan".
    static func summary(of profiles: [ColimaProfile], language: AppLanguage) -> String {
        let isID = language == .indonesian
        let size = ByteFormatter.string(from: profiles.reduce(0) { $0 + $1.sizeBytes })
        let running = profiles.filter { $0.isRunning }.count
        let count = isID ? "\(profiles.count) profil" : "\(profiles.count) profile\(profiles.count == 1 ? "" : "s")"
        let state = isID ? "\(running) sedang berjalan" : "\(running) running"
        return "\(count) · \(size) · \(state)"
    }

    /// Commands are only built for plain names, so a folder name can never inject shell syntax.
    private var hasSafeName: Bool {
        name.range(of: "^[A-Za-z0-9._][A-Za-z0-9._-]*$", options: .regularExpression) != nil
    }

    private var dockerContext: String {
        name == "default" ? "colima" : "colima-\(name)"
    }

    /// Starts the profile and lists what is inside it.
    var inspectCommand: String? {
        guard hasSafeName else { return nil }
        return "colima start \(name) && docker --context \(dockerContext) ps -a && docker --context \(dockerContext) volume ls"
    }

    /// Permanently removes the profile including its data. Never offered while it is running.
    var deleteCommand: String? {
        guard hasSafeName, !isRunning else { return nil }
        return "colima delete \(name) --data"
    }

    func activityDescription(for language: AppLanguage, now: Date = Date(), calendar: Calendar = .current) -> String {
        let isID = language == .indonesian
        if isRunning { return isID ? "Sedang berjalan" : "Running now" }
        guard let lastActivity else {
            return isID ? "Aktivitas terakhir tidak diketahui" : "Last activity unknown"
        }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: lastActivity), to: calendar.startOfDay(for: now)).day ?? 0
        switch days {
        case ..<1: return isID ? "Terakhir aktif hari ini" : "Last active today"
        case 1: return isID ? "Terakhir aktif kemarin" : "Last active yesterday"
        default: return isID ? "Terakhir aktif \(days) hari lalu" : "Last active \(days) days ago"
        }
    }
}

/// Reads Colima's folders. It never runs Colima and never changes anything.
actor ColimaInspector {
    private let limaDirectory: URL
    private let sizeCalculator: FileSizeCalculating

    init(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        sizeCalculator: FileSizeCalculating = DefaultFileSizeCalculator()
    ) {
        self.limaDirectory = homeDirectory.appendingPathComponent(".colima/_lima")
        self.sizeCalculator = sizeCalculator
    }

    func profiles() async -> [ColimaProfile] {
        let disksDirectory = limaDirectory.appendingPathComponent("_disks")
        // A data disk can outlive its VM (`colima delete` without --data), so look in both places.
        let folders = Set(folderNames(in: limaDirectory) + folderNames(in: disksDirectory))
            .filter { $0 == "colima" || $0.hasPrefix("colima-") }

        var result: [ColimaProfile] = []
        for folder in folders {
            let instance = limaDirectory.appendingPathComponent(folder)
            let disk = disksDirectory.appendingPathComponent(folder)
            let size = await sizeCalculator.size(of: instance) + sizeCalculator.size(of: disk)
            let activityFiles = [
                instance.appendingPathComponent("disk"),
                instance.appendingPathComponent("ha.stderr.log"),
                disk.appendingPathComponent("datadisk")
            ]

            result.append(ColimaProfile(
                name: folder == "colima" ? "default" : String(folder.dropFirst("colima-".count)),
                isRunning: isProcessAlive(pidFile: instance.appendingPathComponent("ha.pid")),
                sizeBytes: size,
                lastActivity: activityFiles.compactMap(modificationDate).max()
            ))
        }
        return result.sorted { $0.sizeBytes > $1.sizeBytes }
    }

    private func folderNames(in directory: URL) -> [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
    }

    private func modificationDate(of url: URL) -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
    }

    private func isProcessAlive(pidFile: URL) -> Bool {
        guard let text = try? String(contentsOf: pidFile, encoding: .utf8),
              let pid = pid_t(text.trimmingCharacters(in: .whitespacesAndNewlines)),
              pid > 0 else { return false }
        // Signal 0 only checks existence. EPERM means it exists but belongs to someone else.
        return kill(pid, 0) == 0 || errno == EPERM
    }
}
