import SwiftUI

struct ImageCardView: View {
    let imageGroup: ImageGroup
    let onTap: () -> Void
    let onRate: (Int) -> Void
    let onDelete: () -> Void
    
    @State private var thumbnail: NSImage?
    @State private var isLoading = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 图片预览区域
            ZStack {
                if let thumbnail = thumbnail {
                    Image(nsImage: thumbnail)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(height: 150)
                        .cornerRadius(8)
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 150)
                        .cornerRadius(8)
                        .overlay(
                            Group {
                                if isLoading {
                                    ProgressView()
                                } else {
                                    Image(systemName: "photo")
                                }
                            }
                        )
                }
                
                // 格式标签
                VStack {
                    HStack {
                        ForEach(imageGroup.formats, id: \.self) { format in
                            Text(format)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.black.opacity(0.7))
                                .cornerRadius(4)
                        }
                        Spacer()
                    }
                    Spacer()
                }
                .padding(4)
            }
            .onTapGesture {
                onTap()
            }
            
            // 文件名和操作区域
            VStack(alignment: .leading, spacing: 4) {
                Text(imageGroup.baseName)
                    .font(.caption)
                    .lineLimit(1)
                    .foregroundColor(.primary)
                
                HStack {
                    // 评分区域
                    HStack(spacing: 2) {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: "star.fill")
                                .font(.system(size: 12))
                                .foregroundColor(getStarColor(for: star))
                                .onTapGesture {
                                    onRate(star)
                                }
                        }
                    }
                    
                    Spacer()
                    
                    // 删除按钮
                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .font(.system(size: 12))
                            .foregroundColor(.red)
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
        .padding(8)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(10)
        .onAppear {
            loadThumbnail()
        }
    }
    
    private func getStarColor(for star: Int) -> Color {
        // 获取最高评分
        let maxRating = imageGroup.files.compactMap { $0.rating }.max() ?? 0
        return star <= maxRating ? .yellow : .gray.opacity(0.3)
    }
    
    private func loadThumbnail() {
        isLoading = true
        
        // 优先使用JPG格式的图片作为缩略图
        let jpgFile = imageGroup.files.first { $0.format.lowercased() == "jpg" || $0.format.lowercased() == "jpeg" }
        let targetFile = jpgFile ?? imageGroup.files.first
        
        guard let file = targetFile else {
            isLoading = false
            return
        }
        
        DispatchQueue.global(qos: .userInitiated).async {
            let scanner = ImageScanner()
            let thumbnail = scanner.getThumbnail(for: file)
            
            DispatchQueue.main.async {
                self.thumbnail = thumbnail
                self.isLoading = false
                
                // 如果缩略图加载失败，记录调试信息
                if thumbnail == nil {
                    print("缩略图加载失败: \(file.name)")
                }
            }
        }
    }
}

#Preview {
    let sampleFiles = [
        ImageFile(name: "sample.jpg", path: "/path/to/sample.jpg", format: "jpg"),
        ImageFile(name: "sample.raw", path: "/path/to/sample.raw", format: "raw")
    ]
    let sampleGroup = ImageGroup(baseName: "sample_image", files: sampleFiles)
    
    return ImageCardView(
        imageGroup: sampleGroup,
        onTap: { print("Tapped") },
        onRate: { rating in print("Rated: \(rating)") },
        onDelete: { print("Deleted") }
    )
    .frame(width: 200)
    .padding()
}
