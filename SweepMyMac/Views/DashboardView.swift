import SwiftUI

struct DashboardView: View {
    @StateObject private var viewModel: DashboardViewModel
    @StateObject private var languageManager = LanguageManager.shared
    @AppStorage("isDarkMode") private var isDarkMode: Bool = true
    @State private var showingDirectReview = false
    @State private var showColimaDetails = false
    
    @MainActor
    init(viewModel: DashboardViewModel? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? DashboardViewModel())
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Dark Obsidian Canvas Background
            Color.mcBackground.ignoresSafeArea()
            
            // Subtle ambient backdrop glows
            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(Color.mcSurfaceVariant.opacity(0.35))
                        .frame(width: 500, height: 350)
                        .blur(radius: 80)
                        .offset(x: geo.size.width * 0.15, y: -40)
                    
                    Circle()
                        .fill(Color.mcSurfaceHigh.opacity(0.25))
                        .frame(width: 450, height: 350)
                        .blur(radius: 70)
                        .offset(x: geo.size.width * 0.65, y: 90)
                }
            }
            .allowsHitTesting(false)
            
            // Main Content Area
            VStack(spacing: 0) {
                topHeaderBar
                
                Divider()
                    .background(Color.mcOutlineVariant.opacity(0.25))
                
                ScrollViewReader { scroller in
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 18) {
                        commonBanners
                        
                        if viewModel.isScanning {
                            ScanProgressView(viewModel: viewModel)
                        }
                        
                        if let summary = viewModel.summary {
                            // 1. Hero Storage Visualizer Card
                            StorageHeroHeaderView(
                                summary: summary,
                                breakdown: viewModel.storageBreakdown,
                                isScanning: viewModel.isScanning
                            )
                            
                            if viewModel.scanSummary != nil && !viewModel.isScanning {
                                let opportunities = SpaceOpportunity.find(items: viewModel.categoryItems, colima: viewModel.colimaProfiles)
                                if !opportunities.isEmpty {
                                    SpaceOpportunitiesView(opportunities: opportunities) { opportunity in
                                        open(opportunity, scroller: scroller)
                                    }
                                }
                            }
                            
                            if viewModel.scanSummary == nil {
                                // Before the first scan there is nothing to list yet.
                                if !viewModel.isScanning {
                                    WelcomeStepsView()
                                }
                            } else {
                                if !viewModel.colimaProfiles.isEmpty {
                                    ColimaProfilesView(profiles: viewModel.colimaProfiles, isExpanded: $showColimaDetails)
                                        .scrollAnchor(ScrollTarget.colima)
                                }
                                
                                categoryCardsGrid
                                    .scrollAnchor(ScrollTarget.items)
                                
                                FileInspectionTableView(
                                    viewModel: viewModel,
                                    selection: viewModel.selection,
                                    onSelectionChanged: {
                                        viewModel.recalculateReclaimable()
                                    }
                                )
                            }
                        } else {
                            loadingStoragePlaceholder
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 110) // Ample clearance for floating action dock
                    .frame(maxWidth: 1200)
                    .frame(maxWidth: .infinity)
                }
                }
            }
            
            // Pinned Floating Bottom Action Dock
            floatingBottomActionDock
                .padding(.horizontal, 24)
                .padding(.bottom, 18)
        }
        .frame(minWidth: 700, minHeight: 520)
        .preferredColorScheme(isDarkMode ? .dark : .light)
        .onAppear {
            NSApp.appearance = NSAppearance(named: isDarkMode ? .darkAqua : .aqua)
        }
        .sheet(isPresented: $showingDirectReview) {
            ReviewCleanupView(
                viewModel: viewModel,
                selection: viewModel.selection,
                isPresented: $showingDirectReview
            )
        }
    }
    
    private enum ScrollTarget { case colima, items }
    
    /// Lands a section a little below the top edge instead of flush against the header.
    private static let belowTopEdge = UnitPoint(x: 0.5, y: 0.03)
    
    
    private func open(_ opportunity: SpaceOpportunity, scroller: ScrollViewProxy) {
        func show(_ category: CleanupCategory) {
            viewModel.searchText = ""
            viewModel.selectedCategoryFilter = category
            withAnimation { scroller.scrollTo(ScrollTarget.items, anchor: Self.belowTopEdge) }
        }
        switch opportunity.kind {
        case .safeCleanup:
            viewModel.selection.selectRecommended(in: viewModel.categoryItems)
            viewModel.recalculateReclaimable()
            showingDirectReview = true
        case .stoppedColima:
            showColimaDetails = true
            withAnimation { scroller.scrollTo(ScrollTarget.colima, anchor: Self.belowTopEdge) }
        case .needsReview(let category):
            show(category)
        case .leftoverData:
            show(.appLeftovers)
        case .unrecognizedCaches:
            show(.caches)
        case .largeFiles:
            show(.largeFiles)
        }
    }
    
    // MARK: - Top Header Bar (Native macOS Style)
    private var topHeaderBar: some View {
        HStack(alignment: .center, spacing: 14) {
            // Left: Brand Identity & APFS Tag
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.mcSurfaceHigh)
                        .frame(width: 28, height: 28)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.mcOutlineVariant.opacity(0.25), lineWidth: 1)
                        )
                    Image(systemName: "internaldrive.fill")
                        .font(.system(size: 14))
                        .foregroundColor(Color.mcOnSurface)
                }
                
                Text("SweepMyMac")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Color.mcOnSurface)
                
                Text(languageManager.language == .indonesian ? "Pembersih penyimpanan Mac" : "Mac storage cleaner")
                    .font(.system(size: 12))
                    .foregroundColor(Color.mcOutline)
                
            }
            
            Spacer()
            
            // Right: Multi-Language Switcher, Light/Dark Mode Toggle
            HStack(spacing: 8) {
                // Multi-Language Switcher Button
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        languageManager.toggle()
                    }
                }) {
                    HStack(spacing: 5) {
                        Image(systemName: "globe")
                            .font(.system(size: 12))
                            .foregroundColor(Color.mcCyan)
                        Text(languageManager.language.shortLabel)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Color.mcOnSurface)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5.5)
                    .background(Color.mcSurfaceHigh.opacity(0.8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.mcOutlineVariant.opacity(0.25), lineWidth: 1)
                    )
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
                .help(languageManager.language == .indonesian ? "Beralih ke English" : "Switch to Bahasa Indonesia")
                .contextMenu {
                    Button("Bahasa Indonesia (ID)") {
                        languageManager.language = .indonesian
                    }
                    Button("English (EN)") {
                        languageManager.language = .english
                    }
                }
                
                // Light / Dark Mode Toggle Button
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isDarkMode.toggle()
                        NSApp.appearance = NSAppearance(named: isDarkMode ? .darkAqua : .aqua)
                    }
                }) {
                    HStack(spacing: 5) {
                        Image(systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill")
                            .font(.system(size: 12))
                            .foregroundColor(isDarkMode ? Color.mcViolet : Color.mcCyan)
                        Text(isDarkMode ? (languageManager.language == .indonesian ? "Gelap" : "Dark") : (languageManager.language == .indonesian ? "Terang" : "Light"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Color.mcOnSurface)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5.5)
                    .background(Color.mcSurfaceHigh.opacity(0.8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.mcOutlineVariant.opacity(0.25), lineWidth: 1)
                    )
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
                .help(isDarkMode ? (languageManager.language == .indonesian ? "Beralih ke Mode Terang" : "Switch to Light Mode") : (languageManager.language == .indonesian ? "Beralih ke Mode Gelap" : "Switch to Dark Mode"))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Color.mcSurfaceLowest.opacity(0.85))
    }
    
    // MARK: - 4-Column Category Cards Grid
    private var categoryCardsGrid: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: 4),
            spacing: 14
        ) {
            ForEach(CleanupCategory.allCases) { cat in
                BentoCategoryCard(
                    category: cat,
                    items: viewModel.categoryItems[cat] ?? [],
                    isFilterActive: viewModel.selectedCategoryFilter == cat,
                    onFilterSelected: {
                        if viewModel.selectedCategoryFilter == cat {
                            viewModel.selectedCategoryFilter = nil
                        } else {
                            viewModel.selectedCategoryFilter = cat
                        }
                    }
                )
            }
        }
    }
    
    // MARK: - Floating Bottom Action Dock (Unified Primary Action)
    private var floatingBottomActionDock: some View {
        let isID = languageManager.language == .indonesian
        let selectedCount = viewModel.selection.selectedItems.count
        let selectedBytes = viewModel.selection.selectedSize(from: viewModel.categoryItems)
        let totalEligible = viewModel.totalPotentialReclaimable
        let hasScanned = viewModel.scanSummary != nil
        
        let statusIcon: String = {
            if viewModel.isScanning {
                return "arrow.triangle.2.circlepath"
            } else if hasScanned {
                return "shield.fill"
            } else {
                return "magnifyingglass"
            }
        }()
        
        return HStack(alignment: .center, spacing: 16) {
            // Left: Status Icon & Dynamic Status Description
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.mcSurfaceHighest)
                        .frame(width: 40, height: 40)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.mcOutlineVariant.opacity(0.3), lineWidth: 1)
                        )
                    Image(systemName: statusIcon)
                        .font(.system(size: 18))
                        .foregroundColor(Color.mcCyan)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    if viewModel.isScanning {
                        HStack(spacing: 6) {
                            Text(isID ? "Memindai Penyimpanan..." : "Scanning Storage...")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Color.mcOnSurface)
                            
                            Text("•")
                                .foregroundColor(Color.mcOutline)
                            
                            Text(viewModel.localizedScanningStatus(for: languageManager.language))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Color.mcCyan)
                                .lineLimit(1)
                        }
                        
                        Text(isID ? "Hanya membaca, tidak ada file yang diubah" : "Read-only, nothing is changed")
                            .font(.system(size: 11))
                            .foregroundColor(Color.mcOnSurfaceVariant)
                    } else if !hasScanned {
                        HStack(spacing: 6) {
                            Text(isID ? "Pindai Sistem Siap Dilakukan" : "System Scan Ready")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Color.mcOnSurface)
                        }
                        
                        Text(isID ? "Hanya membaca, tidak mengubah atau menghapus file Anda" : "Read-only: nothing is modified or deleted")
                            .font(.system(size: 11))
                            .foregroundColor(Color.mcOnSurfaceVariant)
                    } else {
                        HStack(spacing: 6) {
                            Text(selectedCount == 0 ? (isID ? "0 item dipilih" : "0 items selected") : (isID ? "\(selectedCount) item dipilih" : "\(selectedCount) items selected"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Color.mcOnSurface)
                            
                            Text("•")
                                .foregroundColor(Color.mcOutline)
                            
                            Text(selectedCount == 0 ? (isID ? "centang item di daftar" : "tick items in the list") : (isID ? "\(ByteFormatter.string(from: selectedBytes))" : "\(ByteFormatter.string(from: selectedBytes))"))
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(Color.mcPrimary)
                        }
                        
                        let duration = DurationFormatter.string(from: viewModel.scanSummary?.scanDuration ?? 0)
                        Text(isID ? "Dipindai dalam \(duration) · Item masuk Tempat Sampah, bisa dipulihkan" : "Scanned in \(duration) · Items go to the Trash and can be restored")
                            .font(.system(size: 11))
                            .lineLimit(1)
                            .foregroundColor(Color.mcOnSurfaceVariant)
                    }
                }
            }
            
            Spacer()
            
            // Right: Unified CTA Action Controls
            HStack(spacing: 10) {
                if viewModel.isScanning {
                    // Scanning State Controls
                    HStack(spacing: 10) {
                        ProgressView()
                            .scaleEffect(0.7)
                        
                        Button(action: {
                            viewModel.cancelScan()
                        }) {
                            Text(isID ? "Batal" : "Cancel")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Color.mcCoral)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color.mcSurfaceHighest)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.mcCoral.opacity(0.4), lineWidth: 1)
                                )
                                .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                } else if !hasScanned {
                    // Pre-Scan State: Pindai Cepat is the Primary CTA!
                    Button(action: {
                        viewModel.scan()
                    }) {
                        HStack(spacing: 7) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 13, weight: .bold))
                            Text(isID ? "Mulai Pindai" : "Start Scan")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(Color.mcOnPrimaryCTA)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 9)
                        .background(LinearGradient.mcPrimaryCTA)
                        .cornerRadius(10)
                        .shadow(color: Color.mcCyanGlow.opacity(0.4), radius: 10, x: 0, y: 3)
                    }
                    .buttonStyle(.plain)
                } else {
                    // Post-Scan State: Pindai Ulang + Bersihkan Sekarang
                    Button(action: {
                        viewModel.scan()
                    }) {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 12))
                            Text(isID ? "Pindai Ulang" : "Rescan")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundColor(Color.mcOnSurface)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.mcSurfaceHigh)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.mcOutlineVariant.opacity(0.3), lineWidth: 1)
                        )
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    .help(isID ? "Pindai ulang sistem penyimpanan" : "Rescan storage system")
                    
                    // Gradient Prominent Button: Bersihkan Sekarang
                    Button(action: {
                        showingDirectReview = true
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "broom.fill")
                                .font(.system(size: 13))
                            let cleanTitle = isID ? "Bersihkan Sekarang" : "Clean Now"
                            Text(selectedCount > 0 ? "\(cleanTitle) (\(ByteFormatter.string(from: selectedBytes)))" : cleanTitle)
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(selectedCount > 0 ? Color.mcOnPrimaryCTA : Color.mcOutline)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(selectedCount > 0 ? AnyView(LinearGradient.mcPrimaryCTA) : AnyView(Color.mcSurfaceHigh))
                        .cornerRadius(10)
                        .shadow(color: selectedCount > 0 ? Color.mcCyanGlow.opacity(0.35) : Color.clear, radius: 10, x: 0, y: 3)
                    }
                    .buttonStyle(.plain)
                    .disabled(selectedCount == 0)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Color.mcSurfaceHigh.opacity(0.92))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.mcOutlineVariant.opacity(0.35), lineWidth: 1)
        )
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.4), radius: 24, x: 0, y: 10)
        .frame(maxWidth: 960)
    }
    
    // MARK: - Banners
    @ViewBuilder
    private var commonBanners: some View {
        if let result = viewModel.latestCleanupResult, viewModel.showCleanupSuccessBanner {
            cleanupSuccessBanner(result: result)
        }
        
        if !viewModel.scanWarnings.isEmpty {
            scanWarningBanner
        }
    }
    
    private func cleanupSuccessBanner(result: CleanupBeforeAfter) -> some View {
        let isID = languageManager.language == .indonesian
        return HStack(alignment: .top, spacing: 14) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 26))
                .foregroundColor(Color.mcEmerald)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    let title = isID ? "\(result.itemsMovedCount) item (\(ByteFormatter.string(from: result.bytesMoved))) dipindahkan ke Tempat Sampah" : "Moved \(result.itemsMovedCount) items (\(ByteFormatter.string(from: result.bytesMoved))) to Trash"
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(Color.mcOnSurface)
                    
                    Spacer()
                    
                    Button(action: {
                        viewModel.dismissCleanupBanner()
                    }) {
                        Image(systemName: "xmark")
                            .font(.caption2)
                            .foregroundColor(Color.mcOutline)
                            .padding(4)
                    }
                    .buttonStyle(.plain)
                    .help(isID ? "Tutup notifikasi" : "Dismiss notification")
                }
                
                Text(isID ? "Ruang bebas saat ini: \(ByteFormatter.string(from: result.afterFreeBytes))" : "Free space now: \(ByteFormatter.string(from: result.afterFreeBytes))")
                    .font(.caption)
                    .foregroundColor(Color.mcOnSurfaceVariant)
                
                HStack(spacing: 12) {
                    let noteText = isID ? "Ruang disk baru bertambah setelah Tempat Sampah dikosongkan." : "Disk space is freed only after you empty the Trash."
                    Text(noteText)
                        .font(.caption2)
                        .foregroundColor(Color.mcOutline)
                    
                    Spacer()
                    
                    Button(action: {
                        viewModel.openTrashInFinder()
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "folder")
                                .font(.caption2)
                            Text(isID ? "Buka Tempat Sampah" : "Open Trash")
                                .font(.caption2)
                                .fontWeight(.medium)
                        }
                        .foregroundColor(Color.mcCyan)
                    }
                    .buttonStyle(.link)
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.mcEmerald.opacity(0.1))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.mcEmerald.opacity(0.3), lineWidth: 1)
        )
        .cornerRadius(10)
    }
    
    private var scanWarningBanner: some View {
        let isID = languageManager.language == .indonesian
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(Color.mcCoral)
                Text(isID ? "Beberapa folder dilewati saat pemindaian" : "Some folders were skipped during scanning")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(Color.mcOnSurface)
            }
            
            Text(isID ? "macOS membatasi akses pada beberapa folder sistem. SweepMyMac melewatinya dengan aman dan tetap menampilkan hasil dari area yang dapat diakses." : "macOS restricts access to certain system folders. SweepMyMac safely skips them and shows results from accessible areas.")
                .font(.caption)
                .foregroundColor(Color.mcOnSurfaceVariant)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.mcCoral.opacity(0.12))
        .cornerRadius(8)
    }
    
    private var loadingStoragePlaceholder: some View {
        let isID = languageManager.language == .indonesian
        return VStack(spacing: 12) {
            ProgressView()
            Text(isID ? "Membaca informasi penyimpanan macOS..." : "Reading macOS storage telemetry...")
                .font(.callout)
                .foregroundColor(Color.mcOutline)
        }
        .frame(maxWidth: .infinity, minHeight: 250)
    }
}

private extension View {
    /// Scroll target sitting a little above the view, so scrolling to it does not clip the view under the header.
    /// Being an overlay, it adds no extra space to the layout.
    func scrollAnchor<ID: Hashable>(_ id: ID) -> some View {
        overlay(alignment: .top) {
            Color.clear.frame(height: 1).id(id)
        }
    }
}
