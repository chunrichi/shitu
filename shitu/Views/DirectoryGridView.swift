import SwiftUI

struct DirectoryGridView: View {
    let directory: Directory
    let onImageTap: (ImageGroup, Directory) -> Void
    let onImageRate: (ImageGroup, Int) -> Void
    let onImageDelete: (ImageGroup) -> Void
    
    @State private var searchText = ""
    
    var filteredImageGroups: [ImageGroup] {
        if searchText.isEmpty {
            return directory.imageGroups
        } else {
            return directory.imageGroups.filter { $0.baseName.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 目录标题和统计信息
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "folder")
                            .foregroundColor(.blue)
                        
                        Text(directory.name)
                            .font(.title2)
                            .fontWeight(.semibold)
                    }
                    
                    Text("\(directory.imageGroups.count) 组图片 • \(directory.imageGroups.reduce(0) { $0 + $1.files.count }) 个文件")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // 搜索框
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    
                    TextField("搜索图片...", text: $searchText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .frame(width: 200)
                }
            }
            .padding(.horizontal)
            
            // 图片网格
            if filteredImageGroups.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    
                    Text(searchText.isEmpty ? "此目录中没有图片" : "没有找到匹配的图片")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            } else {
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.adaptive(minimum: 200, maximum: 250), spacing: 16)
                    ], spacing: 16) {
                        ForEach(filteredImageGroups) { imageGroup in
                            ImageCardView(
                                imageGroup: imageGroup,
                                onTap: {
                                    onImageTap(imageGroup, directory)
                                },
                                onRate: { rating in
                                    onImageRate(imageGroup, rating)
                                },
                                onDelete: {
                                    onImageDelete(imageGroup)
                                }
                            )
                        }
                    }
                    .padding()
                }
            }
        }
        .background(Color(.windowBackgroundColor))
    }
}

#Preview {
    let sampleFiles1 = [
        ImageFile(name: "landscape.jpg", path: "/path/to/landscape.jpg", format: "jpg"),
        ImageFile(name: "landscape.raw", path: "/path/to/landscape.raw", format: "raw")
    ]
    let sampleFiles2 = [
        ImageFile(name: "portrait.jpg", path: "/path/to/portrait.jpg", format: "jpg")
    ]
    let sampleFiles3 = [
        ImageFile(name: "nature.png", path: "/path/to/nature.png", format: "png")
    ]
    
    let sampleGroups = [
        ImageGroup(baseName: "landscape_photo", files: sampleFiles1),
        ImageGroup(baseName: "portrait_shot", files: sampleFiles2),
        ImageGroup(baseName: "nature_scene", files: sampleFiles3)
    ]
    
    let sampleDirectory = Directory(name: "摄影作品", path: "/path/to/photos", imageGroups: sampleGroups)
    
    return DirectoryGridView(
        directory: sampleDirectory,
        onImageTap: { group, directory in
            print("Tapped \(group.baseName) in \(directory.name)")
        },
        onImageRate: { group, rating in
            print("Rated \(group.baseName): \(rating)")
        },
        onImageDelete: { group in
            print("Delete \(group.baseName)")
        }
    )
    .frame(height: 600)
}
