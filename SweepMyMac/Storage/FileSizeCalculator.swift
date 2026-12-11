import Foundation

protocol FileSizeCalculating: Sendable {
    func size(of url: URL) async -> Int64
}

actor DefaultFileSizeCalculator: FileSizeCalculating {
    
    func size(of url: URL) async -> Int64 {
        let fileManager = FileManager.default
        
        // Single file check first
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            return 0
        }
        
        if !isDirectory.boolValue {
            do {
                let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey])
                if values.isSymbolicLink == true { return 0 }
                return Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0)
            } catch {
                return 0
            }
        }
        
        // Directory recursive calculation
        // No file-count cap and no package skipping: the number shown to the user must be the real one.
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .linkCountKey, .fileResourceIdentifierKey]
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: Array(keys),
            options: []
        ) else { return 0 }
        
        var totalSize: Int64 = 0
        // Hard-linked files share one copy on disk, so each is counted once.
        var seenLinkedFiles = Set<NSObject>()
        
        while let fileURL = enumerator.nextObject() as? URL {
            // Check for cancellation periodically
            if Task.isCancelled { return totalSize }
            
            do {
                let values = try fileURL.resourceValues(forKeys: keys)
                if values.isSymbolicLink == true { continue }
                if values.isRegularFile == true {
                    if (values.linkCount ?? 1) > 1,
                       let identifier = values.fileResourceIdentifier as? NSObject,
                       !seenLinkedFiles.insert(identifier).inserted {
                        continue
                    }
                    let size = values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0
                    totalSize += Int64(size)
                }
            } catch {
                // Ignore inaccessible files and continue
                continue
            }
        }
        
        return totalSize
    }
}
