import Foundation

struct Project: Codable, Identifiable {
    let id: UUID
    var name: String
    var directories: [Directory]
    var createdAt: Date
    
    init(name: String, directories: [Directory] = []) {
        self.id = UUID()
        self.name = name
        self.directories = directories
        self.createdAt = Date()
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
