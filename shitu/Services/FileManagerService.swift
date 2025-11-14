import Foundation
import SwiftUI
import Combine

class FileManagerService: ObservableObject {
    @Published var operationInProgress = false
    @Published var lastOperationResult: FileOperationResult?
    private let fileManager = FileManager.default
    
    /// 将文件移动到垃圾桶
    /// - Parameter fileURL: 要删除的文件URL
    /// - Returns: 删除结果，包含成功/失败信息
    func moveToTrash(fileURL: URL) -> FileOperationResult {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return FileOperationResult(success: false, message: "文件不存在: \(fileURL.lastPathComponent)")
        }
        
        do {
            // 使用 macOS 的垃圾桶功能
            var resultingURL: NSURL?
            try fileManager.trashItem(at: fileURL, resultingItemURL: &resultingURL)
            
            return FileOperationResult(
                success: true,
                message: "文件已移动到垃圾桶: \(fileURL.lastPathComponent)",
                originalURL: fileURL,
                trashURL: resultingURL as URL?
            )
        } catch {
            return FileOperationResult(
                success: false,
                message: "删除失败: \(error.localizedDescription)",
                originalURL: fileURL
            )
        }
    }
    
    /// 批量将文件移动到垃圾桶
    /// - Parameter fileURLs: 要删除的文件URL数组
    /// - Returns: 批量删除结果
    func moveMultipleToTrash(fileURLs: [URL]) -> BatchFileOperationResult {
        var successCount = 0
        var failedCount = 0
        var failedFiles: [String] = []
        
        for fileURL in fileURLs {
            let result = moveToTrash(fileURL: fileURL)
            if result.success {
                successCount += 1
            } else {
                failedCount += 1
                failedFiles.append("\(fileURL.lastPathComponent): \(result.message)")
            }
        }
        
        return BatchFileOperationResult(
            successCount: successCount,
            failedCount: failedCount,
            failedFiles: failedFiles,
            message: "批量删除完成: \(successCount) 个成功, \(failedCount) 个失败"
        )
    }
    
    /// 检查文件是否存在
    func fileExists(at url: URL) -> Bool {
        return fileManager.fileExists(atPath: url.path)
    }
}

/// 单个文件操作结果
struct FileOperationResult {
    let success: Bool
    let message: String
    let originalURL: URL?
    let trashURL: URL?
    
    init(success: Bool, message: String, originalURL: URL? = nil, trashURL: URL? = nil) {
        self.success = success
        self.message = message
        self.originalURL = originalURL
        self.trashURL = trashURL
    }
}

/// 批量文件操作结果
struct BatchFileOperationResult {
    let successCount: Int
    let failedCount: Int
    let failedFiles: [String]
    let message: String
    
    var totalCount: Int {
        return successCount + failedCount
    }
    
    var successRate: Double {
        guard totalCount > 0 else { return 0.0 }
        return Double(successCount) / Double(totalCount)
    }
}
