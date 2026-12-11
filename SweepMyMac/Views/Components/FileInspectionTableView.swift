import SwiftUI

struct FileInspectionTableView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @ObservedObject var selection: CleanupSelectionViewModel
    @ObservedObject private var languageManager = LanguageManager.shared
    var onSelectionChanged: (() -> Void)? = nil
    
    @State private var hoveredItemId: UUID? = nil
    @State private var explainedItem: ScanResultItem? = nil
    @State private var expandedGroups: Set<ItemGroup.Kind> = Set(ItemGroup.Kind.allCases.filter { $0.startsExpanded })
    
    /// While searching or showing one category, every group is open so nothing is hidden.
    private var isFiltering: Bool {
        viewModel.selectedCategoryFilter != nil || !viewModel.searchText.isEmpty
    }
    
    // Items filtered and sorted from the viewModel
    private var allDisplayItems: [ScanResultItem] {
        if let category = viewModel.selectedCategoryFilter {
            return viewModel.filteredAndSortedItems(for: category)
        } else {
            var items: [ScanResultItem] = []
            for cat in CleanupCategory.allCases {
                items.append(contentsOf: viewModel.filteredAndSortedItems(for: cat))
            }
            
            // Re-apply sort across the merged categories
            switch viewModel.selectedSort {
            case .largestFirst:
                items.sort(by: { $0.size > $1.size })
            case .smallestFirst:
                items.sort(by: { $0.size < $1.size })
            case .category:
                items.sort(by: { $0.category.rawValue < $1.category.rawValue })
            case .name:
                items.sort(by: { $0.name.localizedStandardCompare($1.name) == .orderedAscending })
            case .confidence:
                items.sort(by: { (a: ScanResultItem, b: ScanResultItem) -> Bool in
                    let rA = confidenceRank(for: a)
                    let rB = confidenceRank(for: b)
                    if rA != rB {
                        return rA > rB
                    }
                    return a.size > b.size
                })
            }
            return items
        }
    }
    
    private func confidenceRank(for item: ScanResultItem) -> Int {
        switch item.confidence {
        case .high: return 3
        case .medium: return 2
        case .low: return 1
        case nil: return 0
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // MARK: - Toolbar Header
            ViewThatFits(in: .horizontal) {
                // Wide
                HStack(alignment: .center, spacing: 12) {
                    headerTitles
                    Spacer()
                    toolbarControls
                }
                
                // Compact
                VStack(alignment: .leading, spacing: 10) {
                    headerTitles
                    toolbarControls
                }
            }
            .padding(.bottom, 6)
            .overlay(
                Divider().background(Color.mcOutlineVariant.opacity(0.2)),
                alignment: .bottom
            )
            
            // MARK: - Grouped list
            VStack(spacing: 0) {
                if allDisplayItems.isEmpty {
                    emptyItemsPlaceholder
                } else {
                    let groups = ItemGroup.make(from: allDisplayItems)
                    ForEach(groups) { group in
                        groupSection(group)
                        if group.kind != groups.last?.kind {
                            Divider().background(Color.mcOutlineVariant.opacity(0.3))
                        }
                    }
                }
            }
            .background(Color.mcSurfaceLowest.opacity(0.55))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.mcOutlineVariant.opacity(0.25), lineWidth: 1)
            )
            .cornerRadius(12)
        }
        .padding(18)
        .background(Color.mcSurfaceContainer.opacity(0.75))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.mcOutlineVariant.opacity(0.25), lineWidth: 1)
        )
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.2), radius: 14, x: 0, y: 4)
        .sheet(item: $explainedItem) { item in
            ItemExplanationSheet(
                item: item,
                onRevealInFinder: { viewModel.revealInFinder(url: item.path) },
                onDismiss: { explainedItem = nil }
            )
        }
    }
    
    // MARK: - Header Titles
    private var headerTitles: some View {
        let isID = languageManager.language == .indonesian
        return VStack(alignment: .leading, spacing: 2) {
            Text(isID ? "Item yang Ditemukan" : "Found Items")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color.mcOnSurface)
            Text(isID ? "Tutup aplikasinya dulu sebelum membersihkan cache-nya." : "Quit an app before cleaning its cache.")
                .font(.system(size: 12))
                .foregroundColor(Color.mcOnSurfaceVariant)
            if isFiltering {
                Button(action: {
                    viewModel.selectedCategoryFilter = nil
                    viewModel.searchText = ""
                }) {
                    Label(isID ? "Hapus filter" : "Clear filter", systemImage: "xmark.circle.fill")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Color.mcCyan)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
    }
    
    // MARK: - Toolbar Controls
    private var toolbarControls: some View {
        let isID = languageManager.language == .indonesian
        return HStack(spacing: 8) {
            // Pilih Rekomendasi / Batal Pilih Action
            Button(action: {
                let isAllRecommendedSelected = selection.isAllRecommendedSelected(from: viewModel.categoryItems)
                if isAllRecommendedSelected {
                    selection.clearSelection()
                } else {
                    selection.selectRecommended(in: viewModel.categoryItems)
                }
                onSelectionChanged?()
            }) {
                let selectLabel = selection.isAllRecommendedSelected(from: viewModel.categoryItems) ? (isID ? "Batal Pilih" : "Deselect") : (isID ? "Pilih Rekomendasi" : "Select Recommended")
                Text(selectLabel)
                    .font(.system(size: 11, weight: .medium))
                    .fixedSize()
                    .foregroundColor(Color.mcOnSurface)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.mcSurfaceHigh.opacity(0.8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.mcCyan.opacity(0.4), lineWidth: 1)
                    )
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
            
            // Search Input
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13))
                    .foregroundColor(Color.mcOutline)
                
                TextField(isID ? "Filter berkas..." : "Filter files...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundColor(Color.mcOnSurface)
                    .frame(width: 130)
                
                if !viewModel.searchText.isEmpty {
                    Button(action: { viewModel.searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundColor(Color.mcOutline)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Color.mcSurfaceHigh.opacity(0.8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.mcOutlineVariant.opacity(0.3), lineWidth: 1)
            )
            .cornerRadius(8)
            
            // Category Filter Picker
            Menu {
                Button(isID ? "Semua Kategori" : "All Categories") {
                    viewModel.selectedCategoryFilter = nil
                }
                Divider()
                ForEach(CleanupCategory.allCases) { cat in
                    Button(cat.displayName(for: languageManager.language)) {
                        viewModel.selectedCategoryFilter = cat
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 11))
                    Text(viewModel.selectedCategoryFilter?.displayName(for: languageManager.language) ?? (isID ? "Semua Kategori" : "All Categories"))
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(Color.mcOnSurface)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color.mcSurfaceHigh.opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.mcOutlineVariant.opacity(0.25), lineWidth: 1)
                )
                .cornerRadius(8)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            
            // Sort Picker
            Menu {
                ForEach(SortOption.allCases) { sort in
                    Button(sort.displayName(for: languageManager.language)) {
                        viewModel.selectedSort = sort
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 11))
                    Text(viewModel.selectedSort.displayName(for: languageManager.language))
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(Color.mcOnSurface)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color.mcSurfaceHigh.opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.mcOutlineVariant.opacity(0.25), lineWidth: 1)
                )
                .cornerRadius(8)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
    }
    
    // MARK: - Group Section
    private func groupSection(_ group: ItemGroup) -> some View {
        let language = languageManager.language
        let isOpen = isFiltering || expandedGroups.contains(group.kind)
        let accent: Color = group.kind == .ready ? Color.mcEmerald : (group.kind == .decide ? Color.mcViolet : Color.mcOutline)
        
        return VStack(spacing: 0) {
            Button(action: {
                guard !isFiltering else { return }
                withAnimation(.easeInOut(duration: 0.2)) {
                    if expandedGroups.contains(group.kind) { expandedGroups.remove(group.kind) } else { expandedGroups.insert(group.kind) }
                }
            }) {
                HStack(spacing: 10) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.mcOnSurfaceVariant)
                        .rotationEffect(.degrees(isOpen ? 90 : 0))
                        .opacity(isFiltering ? 0 : 1)
                    Circle().fill(accent).frame(width: 8, height: 8)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(group.kind.title(for: language)) (\(group.items.count))")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.mcOnSurface)
                        Text(group.kind.subtitle(for: language))
                            .font(.system(size: 11))
                            .foregroundColor(Color.mcOnSurfaceVariant)
                    }
                    Spacer()
                    Text(ByteFormatter.string(from: group.totalBytes))
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundColor(Color.mcOnSurface)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.mcSurfaceHigh.opacity(0.35))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            
            if isOpen {
                LazyVStack(spacing: 0) {
                    ForEach(group.items) { item in
                        tableRow(for: item)
                        Divider().background(Color.mcOutlineVariant.opacity(0.15))
                    }
                }
            }
        }
    }
    
    // MARK: - Table Row View (one line; details on hover and behind ⓘ)
    private func tableRow(for item: ScanResultItem) -> some View {
        let isSelected = selection.isSelected(item)
        let isHovered = hoveredItemId == item.id
        let isID = languageManager.language == .indonesian
        
        return HStack(spacing: 10) {
            Button(action: {
                selection.toggle(item)
                onSelectionChanged?()
            }) {
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(isSelected ? Color.mcCyan : Color.mcSurfaceHigh)
                        .frame(width: 16, height: 16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(isSelected ? Color.mcCyan : Color.mcOutline.opacity(0.6), lineWidth: 1)
                        )
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(Color.mcSurfaceLowest)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isID ? "Pilih \(item.name)" : "Select \(item.name)")
            .disabled(!item.isEligibleForCleanup)
            .opacity(item.isEligibleForCleanup ? 1 : 0)
            .frame(width: 22)
            
            Image(systemName: iconForItem(item))
                .font(.system(size: 13))
                .foregroundColor(colorForItem(item))
                .frame(width: 20)
            
            HStack(spacing: 10) {
                Text(item.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.mcOnSurface)
                    .lineLimit(1)
                    .layoutPriority(1)
                Text(abbreviatedPath(item.path.path))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(Color.mcOnSurfaceVariant)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            securityBadge(for: item)
                .frame(width: 140, alignment: .leading)
            
            Text(ByteFormatter.string(from: item.size))
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(Color.mcOnSurface)
                .frame(width: 80, alignment: .trailing)
            
            HStack(spacing: 2) {
                Button(action: { explainedItem = item }) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 13))
                        .foregroundColor(Color.mcCyan)
                        .padding(4)
                }
                .buttonStyle(.plain)
                .help(isID ? "Apa ini?" : "What is this?")
                .accessibilityLabel(isID ? "Penjelasan \(item.name)" : "About \(item.name)")
                
                Button(action: { viewModel.revealInFinder(url: item.path) }) {
                    Image(systemName: "arrow.up.forward.app")
                        .font(.system(size: 13))
                        .foregroundColor(Color.mcOnSurfaceVariant)
                        .padding(4)
                }
                .buttonStyle(.plain)
                .help(isID ? "Buka di Finder" : "Reveal in Finder")
                .accessibilityLabel(isID ? "Buka \(item.name) di Finder" : "Reveal \(item.name) in Finder")
            }
            .frame(width: 56)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(isSelected ? Color.mcCyan.opacity(0.06) : (isHovered ? Color.mcSurfaceHigh.opacity(0.3) : Color.clear))
        .contentShape(Rectangle())
        .onHover { hovering in
            hoveredItemId = hovering ? item.id : nil
        }
    }
    
    // MARK: - Security Badge Subview
    private func securityBadge(for item: ScanResultItem) -> some View {
        let level = item.safetyLevel
        let color: Color
        switch level {
        case .recommended: color = Color.mcEmerald
        case .needsReview: color = Color.mcViolet
        case .protected: color = Color.mcCoral
        case .unverified, .personalFile: color = Color.mcOutline
        }
        return HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(level.label(for: languageManager.language))
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(color)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(color.opacity(0.12))
        .cornerRadius(10)
    }
    
    // MARK: - Helpers
    private func iconForItem(_ item: ScanResultItem) -> String {
        switch item.category {
        case .appLeftovers: return "trash.circle.fill"
        case .caches: return "bolt.shield.fill"
        case .developerData: return "hammer.circle.fill"
        case .largeFiles: return "doc.badge.gearshape.fill"
        }
    }
    
    private func colorForItem(_ item: ScanResultItem) -> Color {
        switch item.category {
        case .appLeftovers: return Color.mcCyanGlow
        case .caches: return Color.mcViolet
        case .developerData: return Color.mcCyan
        case .largeFiles: return Color.mcCoral
        }
    }
    
    private func abbreviatedPath(_ path: String) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
    
    private var emptyItemsPlaceholder: some View {
        let isID = languageManager.language == .indonesian
        let icon: String
        let title: String
        if viewModel.scanSummary == nil {
            icon = "magnifyingglass"
            title = isID ? "Belum dipindai" : "Not scanned yet"
        } else if !viewModel.searchText.isEmpty || viewModel.selectedCategoryFilter != nil {
            icon = "line.3.horizontal.decrease.circle"
            title = isID ? "Tidak ada item yang cocok dengan filter" : "No items match this filter"
        } else {
            icon = "tray"
            title = isID ? "Pemindaian tidak menemukan item" : "The scan found no items"
        }
        return VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundColor(Color.mcOutline)
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.mcOnSurface)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
        .padding(20)
    }
}
