import SwiftUI

/// Live panel shown while scanning: elapsed time, overall progress and the state of each step.
struct ScanProgressView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @ObservedObject private var languageManager = LanguageManager.shared

    private var isID: Bool { languageManager.language == .indonesian }

    private var finishedCount: Int {
        ScanStage.allCases.filter {
            switch viewModel.scanStages[$0] {
            case .completed, .skipped, .failed: return true
            default: return false
            }
        }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ProgressView()
                    .controlSize(.small)
                Text(isID ? "Memindai penyimpanan..." : "Scanning storage...")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color.mcOnSurface)
                Spacer()
                Image(systemName: "clock")
                    .foregroundColor(Color.mcOnSurfaceVariant)
                Text(DurationFormatter.string(from: viewModel.scanElapsedTime))
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.mcOnSurface)
            }

            ProgressView(value: Double(finishedCount), total: Double(ScanStage.allCases.count))
                .tint(Color.mcCyan)
                .animation(.easeInOut(duration: 0.4), value: finishedCount)

            Text(isID ? "\(finishedCount) dari \(ScanStage.allCases.count) tahap selesai" : "\(finishedCount) of \(ScanStage.allCases.count) steps done")
                .font(.system(size: 11))
                .foregroundColor(Color.mcOnSurfaceVariant)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(ScanStage.allCases) { stage in
                    stageRow(stage, status: viewModel.scanStages[stage] ?? .pending)
                }
            }
        }
        .padding(20)
        .mcCard(isSelected: true)
    }

    private func stageRow(_ stage: ScanStage, status: ScanStageStatus) -> some View {
        HStack(spacing: 8) {
            Group {
                switch status {
                case .inProgress:
                    ProgressView().controlSize(.mini)
                case .completed:
                    Image(systemName: "checkmark.circle.fill").foregroundColor(Color.mcEmerald)
                case .failed:
                    Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Color.mcCoral)
                case .skipped:
                    Image(systemName: "minus.circle").foregroundColor(Color.mcOutline)
                case .pending:
                    Image(systemName: "circle").foregroundColor(Color.mcOutline)
                }
            }
            .frame(width: 18, height: 18)

            Text(stage.displayName(for: languageManager.language))
                .font(.system(size: 12))
                .foregroundColor(status == .pending ? Color.mcOutline : Color.mcOnSurface)
        }
    }
}
