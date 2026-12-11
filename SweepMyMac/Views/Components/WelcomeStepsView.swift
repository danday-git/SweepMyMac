import SwiftUI

/// Shown before the first scan: what the app does, in three steps.
struct WelcomeStepsView: View {
    @ObservedObject private var languageManager = LanguageManager.shared
    
    private var isID: Bool { languageManager.language == .indonesian }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(isID ? "Cari tahu apa yang memenuhi disk Anda" : "Find out what is filling your disk")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Color.mcOnSurface)
                Text(isID ? "Pemindaian hanya membaca. Tidak ada file yang diubah sampai Anda menyetujuinya." : "Scanning only reads. Nothing changes until you approve it.")
                    .font(.system(size: 12))
                    .foregroundColor(Color.mcOnSurfaceVariant)
            }
            
            HStack(alignment: .top, spacing: 14) {
                step(1, icon: "magnifyingglass",
                     title: isID ? "Pindai" : "Scan",
                     text: isID ? "Mengukur cache, data developer, dan file besar. Sekitar satu menit." : "Measures caches, developer data and large files. About a minute.")
                step(2, icon: "checklist",
                     title: isID ? "Tinjau" : "Review",
                     text: isID ? "Hanya yang aman tercentang otomatis. Tiap item punya penjelasan ⓘ." : "Only safe items are pre-selected. Every item has an ⓘ explanation.")
                step(3, icon: "trash",
                     title: isID ? "Pindahkan ke Tempat Sampah" : "Move to Trash",
                     text: isID ? "Bisa dipulihkan selama Tempat Sampah belum dikosongkan." : "Restorable until you empty the Trash.")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .mcCard(isSelected: true)
    }
    
    private func step(_ number: Int, icon: String, title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("\(number)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(Color.mcCyan)
                    .frame(width: 22, height: 22)
                    .background(Color.mcCyan.opacity(0.15))
                    .clipShape(Circle())
                Image(systemName: icon)
                    .foregroundColor(Color.mcOnSurfaceVariant)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color.mcOnSurface)
            }
            Text(text)
                .font(.system(size: 11))
                .foregroundColor(Color.mcOnSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.mcSurfaceHigh.opacity(0.5))
        .cornerRadius(10)
    }
}
