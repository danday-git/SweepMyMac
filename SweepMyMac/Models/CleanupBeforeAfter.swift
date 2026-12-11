import Foundation

struct CategoryCleanupStat: Equatable, Sendable, Identifiable {
    var id: String { category.rawValue }
    let category: CleanupCategory
    let count: Int
    let bytes: Int64
    
    init(category: CleanupCategory, count: Int, bytes: Int64) {
        self.category = category
        self.count = count
        self.bytes = bytes
    }
}

struct CleanupBeforeAfter: Equatable, Sendable {
    let timestamp: Date
    let beforeFreeBytes: Int64
    let afterFreeBytes: Int64
    let beforeUsedBytes: Int64
    let afterUsedBytes: Int64
    let beforeReclaimableBytes: Int64
    let afterReclaimableBytes: Int64
    let bytesMoved: Int64
    let itemsMovedCount: Int
    let itemsFailedCount: Int
    let categoryStats: [CategoryCleanupStat]
    
    init(
        timestamp: Date = Date(),
        beforeFreeBytes: Int64,
        afterFreeBytes: Int64,
        beforeUsedBytes: Int64,
        afterUsedBytes: Int64,
        beforeReclaimableBytes: Int64,
        afterReclaimableBytes: Int64,
        bytesMoved: Int64,
        itemsMovedCount: Int,
        itemsFailedCount: Int,
        categoryStats: [CategoryCleanupStat] = []
    ) {
        self.timestamp = timestamp
        self.beforeFreeBytes = beforeFreeBytes
        self.afterFreeBytes = afterFreeBytes
        self.beforeUsedBytes = beforeUsedBytes
        self.afterUsedBytes = afterUsedBytes
        self.beforeReclaimableBytes = beforeReclaimableBytes
        self.afterReclaimableBytes = afterReclaimableBytes
        self.bytesMoved = bytesMoved
        self.itemsMovedCount = itemsMovedCount
        self.itemsFailedCount = itemsFailedCount
        self.categoryStats = categoryStats
    }
    
    /// Space actually freed on the volume, as measured. Moving files to the Trash usually
    /// frees nothing until the Trash is emptied, so this is never projected from `bytesMoved`.
    var freeSpaceGain: Int64 {
        max(0, afterFreeBytes - beforeFreeBytes)
    }
    
    /// Reclaimable reduction (how much candidate backlog was cleaned).
    var reclaimableReduction: Int64 {
        max(0, beforeReclaimableBytes - afterReclaimableBytes)
    }
}
