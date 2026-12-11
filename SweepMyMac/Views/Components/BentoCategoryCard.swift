import SwiftUI

/// One category. Clicking it shows that category in the item list below; selection happens there.
struct BentoCategoryCard: View {
    let category: CleanupCategory
    let items: [ScanResultItem]
    var isFilterActive: Bool = false
    var onFilterSelected: (() -> Void)? = nil
    
    @ObservedObject private var languageManager = LanguageManager.shared
    @State private var isHovered = false
    
    private var isID: Bool { languageManager.language == .indonesian }
    
    private var content: CategoryCardContent {
        CategoryCardContent(category: category, items: items)
    }
    
    private var iconName: String {
        switch category {
        case .appLeftovers: return "trash.circle.fill"
        case .caches: return "bolt.shield.fill"
        case .developerData: return "hammer.circle.fill"
        case .largeFiles: return "doc.badge.gearshape.fill"
        }
    }
    
    private var subtitleText: String {
        switch category {
        case .appLeftovers: return isID ? "Data dari app yang sudah dihapus" : "Data from removed apps"
        case .caches: return isID ? "File sementara aplikasi" : "Temporary app files"
        case .developerData: return isID ? "Xcode, npm, Gradle, Homebrew" : "Xcode, npm, Gradle, Homebrew"
        case .largeFiles: return isID ? "Hanya dilihat, tidak dihapus" : "View only, never removed"
        }
    }
    
    private var badgeColor: Color {
        switch content.state {
        case .ready: return Color.mcEmerald
        case .review: return Color.mcViolet
        case .protected: return Color.mcCoral
        default: return Color.mcOutline
        }
    }
    
    var body: some View {
        Button(action: { onFilterSelected?() }) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: iconName)
                        .font(.system(size: 18))
                        .foregroundColor(isFilterActive ? Color.mcCyan : Color.mcOnSurfaceVariant)
                        .frame(width: 24, height: 24)
                    Spacer()
                    if content.state != .empty {
                    Text(content.badge(for: languageManager.language))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(badgeColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(badgeColor.opacity(0.14))
                        .cornerRadius(10)
                        .fixedSize()
                    }
                }
                .frame(height: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(category.displayName(for: languageManager.language))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color.mcOnSurface)
                        .lineLimit(1)
                    Text(subtitleText)
                        .font(.system(size: 11))
                        .foregroundColor(Color.mcOnSurfaceVariant)
                        .lineLimit(1)
                }
                
                Text(ByteFormatter.string(from: content.bytes))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(Color.mcOnSurface)
                    .lineLimit(1)
                    .fixedSize()
                
                HStack {
                    Text(content.detail(for: languageManager.language))
                        .font(.system(size: 11))
                        .foregroundColor(Color.mcOnSurfaceVariant)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if !items.isEmpty {
                        Text(isFilterActive ? (isID ? "Ditampilkan" : "Shown") : (isID ? "Lihat ›" : "Show ›"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Color.mcCyan)
                            .fixedSize()
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isFilterActive ? Color.mcCyan.opacity(0.08) : (isHovered ? Color.mcSurfaceHigh : Color.mcSurfaceContainer.opacity(0.75)))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isFilterActive ? Color.mcCyan : Color.mcOutlineVariant.opacity(0.4), lineWidth: isFilterActive ? 2 : 1)
            )
            .cornerRadius(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(items.isEmpty)
        .onHover { isHovered = $0 }
        .help(isID ? "Tampilkan item kategori ini di daftar" : "Show this category in the list")
    }
}
