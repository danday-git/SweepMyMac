import SwiftUI

struct StorageHeroHeaderView: View {
    let summary: StorageSummary
    let breakdown: StorageBreakdown?
    var isScanning: Bool = false
    
    @ObservedObject private var languageManager = LanguageManager.shared
    
    private struct Segment: Identifiable {
        let title: String
        let bytes: Int64
        let color: Color
        var id: String { title }
    }
    
    private var isID: Bool { languageManager.language == .indonesian }
    
    /// Before a scan only used and free space are known, so only those are drawn.
    private var segments: [Segment] {
        let free = Segment(title: isID ? "Bebas" : "Free", bytes: summary.freeSpace, color: Color.mcSurfaceVariant)
        guard let b = breakdown else {
            return [Segment(title: isID ? "Terpakai" : "Used", bytes: summary.usedSpace, color: Color.mcCyan), free]
        }
        return [
            Segment(title: isID ? "Aplikasi" : "Applications", bytes: b.applicationsBytes, color: Color.mcCyanGlow),
            Segment(title: isID ? "Berkas Anda" : "Your Files", bytes: b.userFilesBytes, color: Color.mcEmerald),
            Segment(title: isID ? "Data Aplikasi" : "App Data", bytes: b.appDataBytes, color: Color.mcAmber),
            Segment(title: isID ? "Data Pengembang" : "Developer Data", bytes: b.developerDataBytes, color: Color.mcViolet),
            Segment(title: "Cache", bytes: b.cachesBytes, color: Color.mcCoral),
            Segment(title: isID ? "Sistem & Lainnya" : "System & Other", bytes: b.systemAndOtherBytes, color: Color.mcOutline),
            free
        ]
    }
    
    private var usedPercentage: Double {
        Double(summary.usedSpace) / Double(max(1, summary.totalSpace)) * 100
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 14) {
                    driveIdentityView
                    Spacer()
                    capacityBadgesView
                }
                VStack(alignment: .leading, spacing: 12) {
                    driveIdentityView
                    capacityBadgesView
                }
            }
            
            segmentedStorageBar
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 12, alignment: .leading)], alignment: .leading, spacing: 8) {
                ForEach(segments) { legendItem($0) }
            }
            
            if breakdown != nil {
                Text(isID ? "Sistem & Lainnya: macOS, snapshot lokal, ruang yang bisa dilepas otomatis oleh macOS, dan folder yang tidak dipindai atau tidak bisa dibaca." : "System & Other: macOS, local snapshots, space macOS can free on its own, and folders that were not scanned or could not be read.")
                    .font(.system(size: 11))
                    .foregroundColor(Color.mcOnSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            if breakdown == nil && !isScanning {
                Text(isID ? "Jalankan pemindaian untuk melihat rincian pemakaian." : "Run a scan to see what is using your storage.")
                    .font(.system(size: 11))
                    .foregroundColor(Color.mcOnSurfaceVariant)
            }
        }
        .padding(20)
        .background(Color.mcSurfaceContainer.opacity(0.8))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.mcOutlineVariant.opacity(0.3), lineWidth: 1)
        )
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.25), radius: 16, x: 0, y: 4)
    }
    
    private var driveIdentityView: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.mcSurfaceHigh)
                    .frame(width: 42, height: 42)
                Image(systemName: "internaldrive.fill")
                    .font(.system(size: 20))
                    .foregroundColor(Color.mcCyan)
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text(summary.volumeName ?? (isID ? "Disk Utama" : "Startup Disk"))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Color.mcOnSurface)
                Text(isID ? "Kapasitas \(ByteFormatter.string(from: summary.totalSpace))" : "\(ByteFormatter.string(from: summary.totalSpace)) capacity")
                    .font(.system(size: 12))
                    .foregroundColor(Color.mcOnSurfaceVariant)
            }
        }
    }
    
    private var capacityBadgesView: some View {
        HStack(spacing: 8) {
            HStack(spacing: 4) {
                Text(isID ? "TERPAKAI:" : "USED:")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.mcOutline)
                Text(ByteFormatter.string(from: summary.usedSpace))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.mcOnSurface)
                Text("(\(String(format: "%.1f", usedPercentage))%)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(Color.mcOnSurfaceVariant)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.mcSurfaceLowest.opacity(0.8))
            .cornerRadius(10)
            
            Text(isID ? "\(ByteFormatter.string(from: summary.freeSpace)) Bebas" : "\(ByteFormatter.string(from: summary.freeSpace)) Free")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(Color.mcEmerald)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Color.mcEmerald.opacity(0.12))
                .cornerRadius(10)
        }
    }
    
    private var segmentedStorageBar: some View {
        GeometryReader { geo in
            let visible = segments.filter { $0.bytes > 0 }
            let total = Double(max(1, visible.reduce(0) { $0 + $1.bytes }))
            let width = max(0, geo.size.width - CGFloat(max(0, visible.count - 1)) * 2)
            
            HStack(spacing: 2) {
                ForEach(visible) { segment in
                    Rectangle()
                        .fill(segment.color)
                        .frame(width: width * CGFloat(Double(segment.bytes) / total))
                        .help("\(segment.title): \(ByteFormatter.string(from: segment.bytes))")
                }
            }
            .clipShape(Capsule())
        }
        .frame(height: 14)
    }
    
    private func legendItem(_ segment: Segment) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(segment.color)
                .frame(width: 8, height: 8)
            Text(segment.title)
                .font(.system(size: 11))
                .foregroundColor(Color.mcOnSurfaceVariant)
            Text(ByteFormatter.string(from: segment.bytes))
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(Color.mcOnSurface)
        }
    }
}
