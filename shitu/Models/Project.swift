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
        return files.map { $0.format.uppercased() }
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
