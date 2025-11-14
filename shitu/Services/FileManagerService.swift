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
    
    /// 移动文件到指定目录
    /// - Parameters:
    ///   - sourceURL: 源文件URL
    ///   - destinationDirectory: 目标目录URL
    /// - Returns: 移动结果
    func moveFile(from sourceURL: URL, to destinationDirectory: URL) -> FileOperationResult {
        guard fileManager.fileExists(atPath: sourceURL.path) else {
            return FileOperationResult(success: false, message: "源文件不存在: \(sourceURL.lastPathComponent)")
        }
        
        // 检查目标目录是否存在，如果不存在则创建
        if !fileManager.fileExists(atPath: destinationDirectory.path) {
            do {
                try fileManager.createDirectory(at: destinationDirectory, withIntermediateDirectories: true)
            } catch {
                return FileOperationResult(
                    success: false,
                    message: "无法创建目标目录: \(error.localizedDescription)",
                    originalURL: sourceURL
                )
            }
        }
        
        let destinationURL = destinationDirectory.appendingPathComponent(sourceURL.lastPathComponent)
        
        // 如果目标文件已存在，添加时间戳避免冲突
        var finalDestinationURL = destinationURL
        if fileManager.fileExists(atPath: destinationURL.path) {
            let fileName = sourceURL.deletingPathExtension().lastPathComponent
            let fileExtension = sourceURL.pathExtension
            let timestamp = Date().timeIntervalSince1970
            let newFileName = "\(fileName)_\(Int(timestamp)).\(fileExtension)"
            finalDestinationURL = destinationDirectory.appendingPathComponent(newFileName)
        }
        
        do {
            try fileManager.moveItem(at: sourceURL, to: finalDestinationURL)
            return FileOperationResult(
                success: true,
                message: "文件已移动到: \(finalDestinationURL.lastPathComponent)",
                originalURL: sourceURL,
                trashURL: finalDestinationURL
            )
        } catch {
            return FileOperationResult(
                success: false,
                message: "移动失败: \(error.localizedDescription)",
                originalURL: sourceURL
            )
        }
    }
    
    /// 批量移动文件到指定目录
    /// - Parameters:
    ///   - fileURLs: 要移动的文件URL数组
    ///   - destinationDirectory: 目标目录URL
    /// - Returns: 批量移动结果
    func moveMultipleFiles(fileURLs: [URL], destinationDirectory: URL) -> BatchFileOperationResult {
        var successCount = 0
        var failedCount = 0
        var failedFiles: [String] = []
        
        for fileURL in fileURLs {
            let result = moveFile(from: fileURL, to: destinationDirectory)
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
            message: "批量移动完成: \(successCount) 个成功, \(failedCount) 个失败"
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
