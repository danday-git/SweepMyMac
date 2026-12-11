import SwiftUI
import AppKit

/// Explains what Colima is and shows each profile. The app only copies commands; the user runs them.
struct ColimaProfilesView: View {
    let profiles: [ColimaProfile]
    @Binding var isExpanded: Bool

    @ObservedObject private var languageManager = LanguageManager.shared
    @State private var copiedCommand: String?

    private var isID: Bool { languageManager.language == .indonesian }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: { withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() } }) {
                HStack(spacing: 10) {
                    Image(systemName: "shippingbox.fill")
                        .foregroundColor(Color.mcViolet)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isID ? "Profil Colima (Docker)" : "Colima Profiles (Docker)")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Color.mcOnSurface)
                        Text(ColimaProfile.summary(of: profiles, language: languageManager.language))
                            .font(.system(size: 12))
                            .foregroundColor(Color.mcOnSurfaceVariant)
                    }
                    Spacer()
                    Text(isExpanded ? (isID ? "Sembunyikan" : "Hide") : (isID ? "Lihat detail" : "Show details"))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Color.mcCyan)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.mcCyan)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            
            if isExpanded {
                Text(isID
                     ? "Colima menjalankan Docker di Mac. Tiap profil adalah komputer virtual berisi aplikasi dan database untuk proyek Anda."
                     : "Colima runs Docker on your Mac. Each profile is a virtual machine holding the apps and databases of your projects.")
                    .font(.system(size: 12))
                    .foregroundColor(Color.mcOnSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(profiles) { profileRow($0) }

                Text(isID
                 ? "SweepMyMac tidak menghapus profil. Tombol di atas hanya menyalin perintah untuk Anda jalankan di Terminal. Perintah hapus bersifat permanen, tidak lewat Tempat Sampah."
                 : "SweepMyMac does not delete profiles. The buttons only copy a command for you to run in Terminal. Deleting is permanent and does not go through the Trash.")
                .font(.system(size: 11))
                .foregroundColor(Color.mcOnSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .mcCard()
    }

    private func profileRow(_ profile: ColimaProfile) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(profile.isRunning ? Color.mcEmerald : Color.mcOutline)
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 2) {
                Text(profile.name)
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(Color.mcOnSurface)
                Text(activityText(profile))
                    .font(.system(size: 11))
                    .foregroundColor(profile.isRunning ? Color.mcEmerald : Color.mcOnSurfaceVariant)
            }

            Spacer()

            Text(ByteFormatter.string(from: profile.sizeBytes))
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(Color.mcOnSurface)

            if let command = profile.inspectCommand {
                copyButton(isID ? "Salin perintah cek isi" : "Copy inspect command", command: command)
            }
            if let command = profile.deleteCommand {
                copyButton(isID ? "Salin perintah hapus" : "Copy delete command", command: command, destructive: true)
            } else if profile.isRunning {
                Text(isID ? "Sedang dipakai" : "In use")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Color.mcEmerald)
                    .frame(width: 150)
            }
        }
        .padding(10)
        .background(Color.mcSurfaceHigh.opacity(0.5))
        .cornerRadius(8)
    }

    private func activityText(_ profile: ColimaProfile) -> String {
        let description = profile.activityDescription(for: languageManager.language)
        guard !profile.isRunning, let date = profile.lastActivity else { return description }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: isID ? "id_ID" : "en_US")
        formatter.dateStyle = .medium
        return "\(description) (\(formatter.string(from: date)))"
    }

    private func copyButton(_ title: String, command: String, destructive: Bool = false) -> some View {
        Button(action: {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(command, forType: .string)
            copiedCommand = command
        }) {
            Text(copiedCommand == command ? (isID ? "Tersalin ✓" : "Copied ✓") : title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(destructive ? Color.mcCoral : Color.mcOnSurface)
                .frame(width: 138)
        }
        .buttonStyle(.bordered)
        .help(command)
    }
}
