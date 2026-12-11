import SwiftUI

/// Answers "what should I delete to free space?" with at most three choices.
struct SpaceOpportunitiesView: View {
    let opportunities: [SpaceOpportunity]
    let onSelect: (SpaceOpportunity) -> Void

    @ObservedObject private var languageManager = LanguageManager.shared

    private var isID: Bool { languageManager.language == .indonesian }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(isID ? "Cara Melegakan Ruang" : "Ways to Free Up Space")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color.mcOnSurface)

            ForEach(Array(opportunities.enumerated()), id: \.element.id) { index, opportunity in
                row(number: index + 1, opportunity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .mcCard(isSelected: true)
    }

    private func row(number: Int, _ opportunity: SpaceOpportunity) -> some View {
        let text = text(for: opportunity)
        return HStack(spacing: 12) {
            Text("\(number)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(text.color)
                .frame(width: 26, height: 26)
                .background(text.color.opacity(0.15))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(text.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color.mcOnSurface)
                Text(text.explanation)
                    .font(.system(size: 11))
                    .foregroundColor(Color.mcOnSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Text(ByteFormatter.string(from: opportunity.bytes))
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(Color.mcOnSurface)

            if opportunity.kind == .safeCleanup {
                Button(action: { onSelect(opportunity) }) {
                    Text(text.button)
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 110)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.mcEmerald)
            } else {
                Button(action: { onSelect(opportunity) }) {
                    Text(text.button)
                        .font(.system(size: 11, weight: .medium))
                        .frame(width: 110)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(10)
        .background(Color.mcSurfaceHigh.opacity(0.5))
        .cornerRadius(8)
    }

    private func text(for opportunity: SpaceOpportunity) -> (title: String, explanation: String, button: String, color: Color) {
        let count = opportunity.count
        switch opportunity.kind {
        case .safeCleanup:
            return (
                isID ? "Bersihkan yang sudah aman" : "Clean what is already safe",
                isID ? "\(count) item yang dibuat ulang otomatis. Ruang bebas setelah Tempat Sampah dikosongkan." : "\(count) item(s) that are recreated automatically. Space is freed once you empty the Trash.",
                isID ? "Tinjau" : "Review",
                Color.mcEmerald
            )
        case .stoppedColima:
            return (
                isID ? "Profil Colima yang tidak berjalan" : "Colima profiles that are not running",
                isID ? "\(count) profil. Cek isinya dulu: menghapusnya permanen, termasuk database." : "\(count) profile(s). Check what is inside first: deleting is permanent, databases included.",
                isID ? "Lihat Profil" : "Show Profiles",
                Color.mcViolet
            )
        case .needsReview(let category):
            return (
                isID ? "Cache yang perlu Anda putuskan" : "Caches that need your decision",
                isID ? "\(count) item di \(category.displayName(for: .indonesian)). Bisa diunduh ulang, tapi butuh waktu." : "\(count) item(s) in \(category.displayName(for: .english)). Can be downloaded again, but it takes time.",
                isID ? "Lihat" : "Show",
                Color.mcViolet
            )
        case .leftoverData:
            return (
                isID ? "Data dari aplikasi yang sudah dihapus" : "Data from removed apps",
                isID ? "\(count) item. Bisa berisi data atau pengaturan Anda, dan tidak bisa diunduh ulang." : "\(count) item(s). May hold your data or settings, and cannot be downloaded again.",
                isID ? "Lihat" : "Show",
                Color.mcViolet
            )
        case .unrecognizedCaches:
            return (
                isID ? "Cache yang belum dikenali" : "Unrecognized caches",
                isID ? "\(count) folder. SweepMyMac tidak tahu isinya, jadi Anda cek dan hapus sendiri lewat Finder." : "\(count) folder(s). SweepMyMac cannot vouch for them, so check and delete them yourself in Finder.",
                isID ? "Lihat" : "Show",
                Color.mcCyan
            )
        case .largeFiles:
            return (
                isID ? "Berkas besar milik Anda" : "Your large files",
                isID ? "\(count) item berukuran 1 GB ke atas. Pindahkan atau hapus sendiri yang tidak dipakai." : "\(count) item(s) of 1 GB or more. Move or delete the ones you no longer need.",
                isID ? "Lihat" : "Show",
                Color.mcCyan
            )
        }
    }
}
