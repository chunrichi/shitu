import SwiftUI
import AppKit

struct FullScreenImageView: View {
    let imageGroups: [ImageGroup]
    let directories: [Directory]
    let initialImageGroup: ImageGroup
    let initialDirectory: Directory
    
    @Binding var isPresented: Bool
    @State private var currentImageIndex: Int = 0
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var isLoading: Bool = true
    
    // 获取所有图片组的扁平化数组
    private var allImageGroups: [(ImageGroup, Directory)] {
        var result: [(ImageGroup, Directory)] = []
        for directory in directories {
            for imageGroup in directory.imageGroups {
                result.append((imageGroup, directory))
            }
        }
        return result
    }
    
    // 当前显示的图片组和目录
    private var currentImageGroup: ImageGroup {
        return allImageGroups[currentImageIndex].0
    }
    
    private var currentDirectory: Directory {
        return allImageGroups[currentImageIndex].1
    }
    
    // 当前显示的图片（优先显示JPG）
    private var currentImageFile: ImageFile? {
        let jpgFile = currentImageGroup.files.first { $0.format.lowercased() == "jpg" || $0.format.lowercased() == "jpeg" }
        return jpgFile ?? currentImageGroup.files.first
    }
    
    // 当前显示的图片（使用ImageScanner加载）
    private var currentNSImage: NSImage? {
        guard let imageFile = currentImageFile else { return nil }
        
        let fileURL = URL(fileURLWithPath: imageFile.path)
        
        // 尝试开始安全范围资源访问
        let accessGranted = fileURL.startAccessingSecurityScopedResource()
        defer {
            if accessGranted {
                fileURL.stopAccessingSecurityScopedResource()
            }
        }
        
        // 尝试直接加载
        if let image = NSImage(contentsOf: fileURL) {
            return image
        }
        
        // 如果直接加载失败，尝试使用CGImageSource（特别是对于RAW格式）
        if let imageSource = CGImageSourceCreateWithURL(fileURL as CFURL, nil) {
            let options = [
                kCGImageSourceCreateThumbnailFromImageIfAbsent: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 4096
            ] as CFDictionary
            
            if let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options) {
                return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
            }
        }
        
        print("无法加载全屏图片: \(imageFile.name)")
        return nil
    }
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            if isLoading {
                // 加载状态
                VStack {
                    ProgressView()
                        .scaleEffect(1.5)
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text("加载中...")
                        .foregroundColor(.white)
                        .padding(.top, 16)
                }
            } else if let nsImage = currentNSImage {
                // 图片显示
                GeometryReader { geometry in
                    Image(nsImage: nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .scaleEffect(scale)
                        .offset(offset)
                        .gesture(
                            MagnificationGesture()
                                .onChanged { value in
                                    let delta = value / lastScale
                                    lastScale = value
                                    scale = min(max(scale * delta, 1.0), 5.0)
                                }
                                .onEnded { _ in
                                    lastScale = 1.0
                                }
                        )
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    offset = CGSize(
                                        width: lastOffset.width + value.translation.width,
                                        height: lastOffset.height + value.translation.height
                                    )
                                }
                                .onEnded { _ in
                                    lastOffset = offset
                                }
                        )
                        .gesture(
                            TapGesture(count: 2)
                                .onEnded {
                                    withAnimation(.spring()) {
                                        if scale > 1.0 {
                                            scale = 1.0
                                            offset = .zero
                                            lastOffset = .zero
                                        } else {
                                            scale = 2.0
                                        }
                                    }
                                }
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                // 加载失败状态
                VStack {
                    Image(systemName: "photo")
                        .font(.system(size: 48))
                        .foregroundColor(.white.opacity(0.5))
                    Text("无法加载图片")
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            
            // 顶部信息栏
            VStack {
                HStack {
                    Button("关闭") {
                        isPresented = false
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.white)
                    
                    Spacer()
                    
                    VStack(spacing: 4) {
                        Text(currentImageGroup.baseName)
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        HStack(spacing: 8) {
                            Text(currentDirectory.name)
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.8))
                            
                            ForEach(currentImageGroup.formats, id: \.self) { format in
                                Text(format)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.black.opacity(0.7))
                                    .cornerRadius(4)
                            }
                        }
                    }
                    
                    Spacer()
                    
                    Text("\(currentImageIndex + 1)/\(allImageGroups.count)")
                        .font(.headline)
                        .foregroundColor(.white)
                }
                .padding()
                .background(Color.black.opacity(0.7))
                
                Spacer()
                
                // 底部导航栏
                HStack {
                    Button {
                        previousImage()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                    .disabled(currentImageIndex == 0)
                    
                    Spacer()
                    
                    Button {
                        nextImage()
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                    .disabled(currentImageIndex == allImageGroups.count - 1)
                }
                .padding()
                .background(Color.black.opacity(0.7))
            }
        }
        .onAppear {
            // 设置初始索引
            if let initialIndex = allImageGroups.firstIndex(where: { $0.0.id == initialImageGroup.id && $0.1.id == initialDirectory.id }) {
                currentImageIndex = initialIndex
            }
            
            // 模拟图片加载延迟，确保图片完全加载
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                isLoading = false
            }
        }
        .onChange(of: currentImageIndex) {
            // 切换图片时显示加载状态
            isLoading = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                isLoading = false
            }
        }
        .onKeyPress(.leftArrow) {
            previousImage()
            return .handled
        }
        .onKeyPress(.rightArrow) {
            nextImage()
            return .handled
        }
        .onKeyPress(.escape) {
            isPresented = false
            return .handled
        }
    }
    
    private func previousImage() {
        guard currentImageIndex > 0 else { return }
        currentImageIndex -= 1
        resetZoom()
    }
    
    private func nextImage() {
        guard currentImageIndex < allImageGroups.count - 1 else { return }
        currentImageIndex += 1
        resetZoom()
    }
    
    private func resetZoom() {
        withAnimation(.spring()) {
            scale = 1.0
            offset = .zero
            lastOffset = .zero
        }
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
    
    let sampleGroups = [
        ImageGroup(baseName: "landscape_photo", files: sampleFiles1),
        ImageGroup(baseName: "portrait_shot", files: sampleFiles2)
    ]
    
    let sampleDirectory = Directory(name: "摄影作品", path: "/path/to/photos", imageGroups: sampleGroups)
    
    return FullScreenImageView(
        imageGroups: sampleGroups,
        directories: [sampleDirectory],
        initialImageGroup: sampleGroups[0],
        initialDirectory: sampleDirectory,
        isPresented: .constant(true)
    )
    .frame(width: 800, height: 600)
}
