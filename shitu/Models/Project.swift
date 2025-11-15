import Foundation

struct Project: Codable, Identifiable {
    let id: UUID
    var name: String
    var directories: [Directory]
    var createdAt: Date
    var lastTotalImageCount: Int
    var totalProcessedCount: Int
    var processedOperations: [ProcessedOperation]
    
    init(name: String, directories: [Directory] = []) {
        self.id = UUID()
        self.name = name
        self.directories = directories
        self.createdAt = Date()
        self.lastTotalImageCount = 0
        self.totalProcessedCount = 0
        self.processedOperations = []
    }
    
    // 计算当前总图片数量
    var totalImageCount: Int {
        return directories.reduce(0) { $0 + $1.imageGroups.reduce(0) { $0 + $1.files.count } }
    }
    
    // 计算总处理张数（删除+移动）
    var calculatedTotalProcessedCount: Int {
        return processedOperations.reduce(0) { $0 + $1.fileCount }
    }
    
    // 添加处理操作记录
    mutating func addProcessedOperation(_ operation: ProcessedOperation) {
        processedOperations.append(operation)
        totalProcessedCount = calculatedTotalProcessedCount
    }
    
    // 确保数据一致性 - 在加载后重新计算处理总数
    mutating func ensureDataConsistency() {
        totalProcessedCount = calculatedTotalProcessedCount
    }
    
    // 更新扫描后的总图片数量
    mutating func updateLastTotalImageCount() {
        lastTotalImageCount = totalImageCount
    }
}

struct Directory: Codable, Identifiable {
    let id: UUID
    var name: String
    var path: String
    var imageGroups: [ImageGroup]
    
    init(name: String, path: String, imageGroups: [ImageGroup] = []) {
        self.id = UUID()
        self.name = name
        self.path = path
        self.imageGroups = imageGroups
    }
}

struct ImageGroup: Codable, Identifiable {
    let id: UUID
    var baseName: String
    var files: [ImageFile]
    
    init(baseName: String, files: [ImageFile] = []) {
        self.id = UUID()
        self.baseName = baseName
        self.files = files
    }
    
    var formats: [String] {
        let formatOrder = ["JPG", "JPEG", "PNG", "HEIC", "TIFF", "TIF", "RAW", "CR2", "NEF", "ARW", "DNG"]
        let fileFormats = files.map { $0.format.uppercased() }
        
        // 按预定义的顺序排序格式
        return fileFormats.sorted { format1, format2 in
            let index1 = formatOrder.firstIndex(of: format1) ?? Int.max
            let index2 = formatOrder.firstIndex(of: format2) ?? Int.max
            return index1 < index2
        }
    }
}

struct ImageFile: Codable, Identifiable {
    let id: UUID
    var name: String
    var path: String
    var format: String
    var rating: Int?
    var isSelected: Bool = false
    
    init(name: String, path: String, format: String) {
        self.id = UUID()
        self.name = name
        self.path = path
        self.format = format
    }
}

struct ProcessedOperation: Codable, Identifiable {
    let id: UUID
    let operationType: OperationType
    let fileCount: Int
    let timestamp: Date
    let description: String
    
    init(operationType: OperationType, fileCount: Int, description: String = "") {
        self.id = UUID()
        self.operationType = operationType
        self.fileCount = fileCount
        self.timestamp = Date()
        self.description = description
    }
}

enum OperationType: String, Codable {
    case delete = "删除"
    case move = "移动"
    case scan = "扫描"
}
