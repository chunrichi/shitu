import Foundation
import AppKit
import SwiftUI
import Combine

class ImageScanner: ObservableObject {
    private let fileManager = FileManager.default
    
    // 支持的图片格式
    let supportedFormats = ["jpg", "jpeg", "png", "heic", "tiff", "tif", "raw", "cr2", "nef", "arw", "dng"]
    
    func scanDirectory(at url: URL) -> Directory? {
        guard url.isFileURL else { return nil }
        
        let directoryName = url.lastPathComponent
        var imageGroups: [ImageGroup] = []
        var scannedFiles = 0
        var skippedFiles = 0
        
        do {
            // 尝试开始安全范围资源访问
            let accessGranted = url.startAccessingSecurityScopedResource()
            defer {
                if accessGranted {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            
            // 尝试获取目录内容，即使没有权限也继续
            let contents: [URL]
            do {
                contents = try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isRegularFileKey, .isReadableKey], options: [.skipsHiddenFiles])
            } catch {
                print("无法访问目录内容: \(error)")
                // 即使无法访问目录，也返回一个空的目录对象
                return Directory(name: directoryName, path: url.path, imageGroups: [])
            }
            
            // 按文件名分组
            var groupsDict: [String: [ImageFile]] = [:]
            
            for fileURL in contents {
                do {
                    // 尝试获取文件信息
                    let resourceValues = try fileURL.resourceValues(forKeys: [.isReadableKey, .isRegularFileKey])
                    
                    guard resourceValues.isReadable == true,
                          resourceValues.isRegularFile == true else {
                        skippedFiles += 1
                        continue
                    }
                    
                    let fileName = fileURL.lastPathComponent
                    let fileExtension = fileURL.pathExtension.lowercased()
                    
                    // 检查是否是支持的图片格式
                    guard supportedFormats.contains(fileExtension) else {
                        skippedFiles += 1
                        continue
                    }
                    
                    // 获取基本文件名（不含扩展名）
                    let baseName = (fileName as NSString).deletingPathExtension
                    
                    let imageFile = ImageFile(
                        name: fileName,
                        path: fileURL.path,
                        format: fileExtension
                    )
                    
                    if groupsDict[baseName] == nil {
                        groupsDict[baseName] = []
                    }
                    groupsDict[baseName]?.append(imageFile)
                    scannedFiles += 1
                    
                } catch {
                    // 单个文件访问失败，跳过继续处理其他文件
                    skippedFiles += 1
                    print("无法访问文件 \(fileURL.lastPathComponent): \(error)")
                    continue
                }
            }
            
            // 转换为ImageGroup数组
            for (baseName, files) in groupsDict {
                let imageGroup = ImageGroup(baseName: baseName, files: files)
                imageGroups.append(imageGroup)
            }
            
            // 按文件名排序
            imageGroups.sort { $0.baseName < $1.baseName }
            
            print("扫描完成: \(directoryName) - 成功扫描 \(scannedFiles) 个文件，跳过 \(skippedFiles) 个文件")
            
            return Directory(name: directoryName, path: url.path, imageGroups: imageGroups)
            
        } catch {
            print("扫描目录失败: \(error)")
            // 即使有错误也返回部分结果，而不是完全失败
            return Directory(name: directoryName, path: url.path, imageGroups: imageGroups)
        }
    }
    
    func scanMultipleDirectories(at urls: [URL]) -> [Directory] {
        var directories: [Directory] = []
        
        for url in urls {
            if let directory = scanDirectory(at: url) {
                directories.append(directory)
            }
        }
        
        return directories
    }
    
    // 获取图片的缩略图
    func getThumbnail(for imageFile: ImageFile, size: CGSize = CGSize(width: 200, height: 200)) -> NSImage? {
        let fileURL = URL(fileURLWithPath: imageFile.path)
        
        // 尝试开始安全范围资源访问
        let accessGranted = fileURL.startAccessingSecurityScopedResource()
        defer {
            if accessGranted {
                fileURL.stopAccessingSecurityScopedResource()
            }
        }
        
        // 尝试加载图片
        guard let image = loadImage(from: fileURL) else {
            print("无法加载图片: \(imageFile.name)")
            return nil
        }
        
        // 生成缩略图
        let thumbnail = NSImage(size: size)
        thumbnail.lockFocus()
        
        let aspectRatio = image.size.width / image.size.height
        var drawRect = NSRect.zero
        
        if aspectRatio > 1 {
            // 宽图
            let height = size.width / aspectRatio
            drawRect = NSRect(x: 0, y: (size.height - height) / 2, width: size.width, height: height)
        } else {
            // 高图
            let width = size.height * aspectRatio
            drawRect = NSRect(x: (size.width - width) / 2, y: 0, width: width, height: size.height)
        }
        
        image.draw(in: drawRect, from: NSRect.zero, operation: .copy, fraction: 1.0)
        thumbnail.unlockFocus()
        
        return thumbnail
    }
    
    // 加载图片的辅助方法
    private func loadImage(from url: URL) -> NSImage? {
        // 首先尝试直接加载
        if let image = NSImage(contentsOf: url) {
            return image
        }
        
        // 如果直接加载失败，尝试使用CGImageSource（特别是对于RAW格式）
        if let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) {
            let options = [
                kCGImageSourceCreateThumbnailFromImageIfAbsent: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 1024
            ] as CFDictionary
            
            if let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options) {
                return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
            }
        }
        
        return nil
    }
    
    // 删除图片文件
    func deleteImageFile(_ imageFile: ImageFile) -> Bool {
        do {
            try fileManager.removeItem(atPath: imageFile.path)
            return true
        } catch {
            print("删除文件失败: \(error)")
            return false
        }
    }
    
    // 移动图片文件
    func moveImageFile(_ imageFile: ImageFile, to destinationURL: URL) -> Bool {
        do {
            let destinationPath = destinationURL.appendingPathComponent(imageFile.name).path
            try fileManager.moveItem(atPath: imageFile.path, toPath: destinationPath)
            return true
        } catch {
            print("移动文件失败: \(error)")
            return false
        }
    }
}
