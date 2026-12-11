import Foundation

enum ByteFormatter {
    static let shared: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useGB, .useMB, .useKB]
        formatter.countStyle = .file
        return formatter
    }()
    
    static func string(from bytes: Int64) -> String {
        if bytes == 0 { return "0 KB" } // ByteCountFormatter writes "Zero KB"
        return shared.string(fromByteCount: bytes)
    }
}
