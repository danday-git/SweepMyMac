import SwiftUI

struct CleanupResultView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Binding var isPresented: Bool
    @ObservedObject private var languageManager = LanguageManager.shared
    
    var body: some View {
        let isID = languageManager.language == .indonesian
        let results = viewModel.cleanupResults
        let successCount = results.filter { $0.status == .moved }.count
        let failureCount = results.filter { $0.status != .moved }.count
        let bytesMoved = results.filter { $0.status == .moved }.reduce(0) { $0 + $1.sourceItem.size }
        let beforeAfter = viewModel.latestCleanupResult
        
        VStack(spacing: 16) {
            // 1. Success / Status Icon & Title
            VStack(spacing: 6) {
                Image(systemName: failureCount == 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 44))
                    .foregroundColor(failureCount == 0 ? Color.mcEmerald : Color.mcCoral)
                    .padding(.top, 4)
                
                Text(failureCount == 0 ? (isID ? "Pembersihan Berhasil" : "Cleanup Successful") : (isID ? "Pembersihan Sebagian Selesai" : "Cleanup Partially Completed"))
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(Color.mcOnSurface)
                
                Text(isID ? "\(ByteFormatter.string(from: bytesMoved)) dipindahkan ke Tempat Sampah" : "\(ByteFormatter.string(from: bytesMoved)) moved to macOS Trash")
                    .font(.headline)
                    .foregroundColor(Color.mcPrimary)
                
                let cleanedText = isID ?
                    "\(successCount) item dipindahkan\(failureCount > 0 ? " • \(failureCount) item dilewati" : "")." :
                    "\(successCount) item\(successCount == 1 ? "" : "s") moved\(failureCount > 0 ? " • \(failureCount) item(s) skipped" : "")."
                Text(cleanedText)
                    .font(.subheadline)
                    .foregroundColor(Color.mcOnSurfaceVariant)
            }
            
            // 2. Measured storage state. Nothing here is projected.
            if let ba = beforeAfter {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(isID ? "Ruang bebas saat ini" : "Free space now")
                            .font(.caption)
                            .foregroundColor(Color.mcOnSurfaceVariant)
                        Spacer()
                        Text(ByteFormatter.string(from: ba.afterFreeBytes))
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(Color.mcOnSurface)
                    }
                    
                    if ba.freeSpaceGain > 0 {
                        HStack {
                            Text(isID ? "Bertambah sejak sebelum pembersihan" : "Gained since before cleanup")
                                .font(.caption)
                                .foregroundColor(Color.mcOnSurfaceVariant)
                            Spacer()
                            Text("+\(ByteFormatter.string(from: ba.freeSpaceGain))")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(Color.mcEmerald)
                        }
                    }
                    
                    if !ba.categoryStats.isEmpty {
                        Divider()
                        HStack(spacing: 8) {
                            ForEach(ba.categoryStats) { stat in
                                HStack(spacing: 4) {
                                    Text(stat.category.displayName(for: languageManager.language))
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundColor(Color.mcOutline)
                                    Text(ByteFormatter.string(from: stat.bytes))
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(Color.mcOnSurface)
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.mcSurfaceHighest)
                                .cornerRadius(4)
                            }
                            Spacer()
                        }
                    }
                }
                .padding(14)
                .background(Color.mcSurfaceHigh)
                .cornerRadius(10)
            }
            
            // 3. Failures List (if any)
            if failureCount > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    Text(isID ? "Kendala yang dihadapi saat pembersihan:" : "Issues encountered during cleanup:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(Color.mcCoral)
                    
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(results.filter { $0.status != .moved }, id: \.sourceItem.id) { result in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(result.sourceItem.path.path)
                                        .font(.caption2)
                                        .fontWeight(.semibold)
                                        .lineLimit(1)
                                    Text(failureReason(result.status, isID: isID))
                                        .font(.system(size: 9))
                                        .foregroundColor(Color.mcOutline)
                                }
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.mcCoral.opacity(0.1))
                                .cornerRadius(6)
                            }
                        }
                    }
                    .frame(maxHeight: 90)
                }
                .padding(.horizontal, 4)
            }
            
            // 4. macOS Trash Reassurance Note
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "trash.fill")
                    .foregroundColor(Color.mcCoral)
                    .font(.caption)
                    .padding(.top, 1)
                
                Text(isID ? "File ada di Tempat Sampah dan bisa dipulihkan. Ruang disk baru bertambah setelah Tempat Sampah dikosongkan di Finder." : "Files are in the Trash and can be restored. Disk space is freed only after you empty the Trash in Finder.")
                    .font(.caption2)
                    .foregroundColor(Color.mcOnSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer()
            }
            .padding(10)
            .background(Color.mcSurfaceHigh.opacity(0.6))
            .cornerRadius(8)
            
            // 5. Actions
            HStack(spacing: 14) {
                Button(action: {
                    viewModel.openTrashInFinder()
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "folder")
                        Text(isID ? "Buka Tempat Sampah di Finder" : "Open Trash in Finder")
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                
                Button(isID ? "Selesai" : "Done") {
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.mcCyan)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 4)
        }
        .padding(24)
        .frame(width: 480)
    }
    
    private func failureReason(_ status: TrashOperationStatus, isID: Bool) -> String {
        switch status {
        case .moved: return isID ? "Dipindahkan" : "Moved"
        case .failed: return isID ? "macOS gagal memindahkan item ini (cek izin akses)." : "macOS could not move this item (check permissions)."
        case .disappeared: return isID ? "Item sudah tidak ada." : "The item no longer exists."
        case .rejected: return isID ? "Dilewati demi keamanan." : "Skipped for safety."
        }
    }
}
