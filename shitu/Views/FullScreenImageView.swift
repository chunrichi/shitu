import SwiftUI
import AppKit

struct FullScreenImageView: View {
    @FocusState private var isFocused: Bool
    @State private var keyMonitor: Any? = nil
    let imageGroups: [ImageGroup]
    let directories: [Directory]
    let initialImageGroup: ImageGroup
    let initialDirectory: Directory
    
    @Binding var isPresented: Bool
    @ObservedObject var projectManager: ProjectManager
    
    @State private var currentImageIndex: Int = 0
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var isLoading: Bool = true
    @State private var currentImage: NSImage? = nil
    @State private var preloadedImages: [Int: NSImage] = [:]
    @State private var imageCache: [String: NSImage] = [:]
    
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
    
    // 异步加载图片
    private func loadImageAsync(for imageFile: ImageFile, completion: @escaping (NSImage?) -> Void) {
        let fileURL = URL(fileURLWithPath: imageFile.path)
        
        // 检查缓存
        if let cachedImage = imageCache[imageFile.path] {
            completion(cachedImage)
            return
        }
        
        DispatchQueue.global(qos: .userInitiated).async {
            // 尝试开始安全范围资源访问
            let accessGranted = fileURL.startAccessingSecurityScopedResource()
            defer {
                if accessGranted {
                    fileURL.stopAccessingSecurityScopedResource()
                }
            }
            
            var loadedImage: NSImage?
            
            // 尝试直接加载
            if let image = NSImage(contentsOf: fileURL) {
                loadedImage = image
            } else {
                // 如果直接加载失败，尝试使用CGImageSource（特别是对于RAW格式）
                if let imageSource = CGImageSourceCreateWithURL(fileURL as CFURL, nil) {
                    let options = [
                        kCGImageSourceCreateThumbnailFromImageIfAbsent: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 4096
                    ] as CFDictionary
                    
                    if let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options) {
                        loadedImage = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
                    }
                }
            }
            
            // 缓存图片
            if let image = loadedImage {
                DispatchQueue.main.async {
                    self.imageCache[imageFile.path] = image
                }
            }
            
            DispatchQueue.main.async {
                completion(loadedImage)
            }
        }
    }
    
    // 预加载相邻图片
    private func preloadAdjacentImages() {
        let indicesToPreload = [
            currentImageIndex - 1, // 前一张
            currentImageIndex + 1, // 后一张
            currentImageIndex - 2, // 前两张
            currentImageIndex + 2  // 后两张
        ].filter { $0 >= 0 && $0 < allImageGroups.count }
        
        for index in indicesToPreload {
            if preloadedImages[index] == nil {
                if let imageFile = getImageFile(at: index) {
                    loadImageAsync(for: imageFile) { image in
                        if let image = image {
                            self.preloadedImages[index] = image
                        }
                    }
                }
            }
        }
    }
    
    // 获取指定索引的图片文件
    private func getImageFile(at index: Int) -> ImageFile? {
        guard index >= 0 && index < allImageGroups.count else { return nil }
        let imageGroup = allImageGroups[index].0
        let jpgFile = imageGroup.files.first { $0.format.lowercased() == "jpg" || $0.format.lowercased() == "jpeg" }
        return jpgFile ?? imageGroup.files.first
    }
    
    // 加载当前图片
    private func loadCurrentImage() {
        guard let imageFile = currentImageFile else {
            isLoading = false
            currentImage = nil
            return
        }
        
        // 检查预加载缓存
        if let preloadedImage = preloadedImages[currentImageIndex] {
            currentImage = preloadedImage
            isLoading = false
            return
        }
        
        // 检查全局缓存
        if let cachedImage = imageCache[imageFile.path] {
            currentImage = cachedImage
            isLoading = false
            return
        }
        
        // 异步加载
        isLoading = true
        loadImageAsync(for: imageFile) { image in
            self.currentImage = image
            self.isLoading = false
        }
    }
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            // 图片显示区域
            ZStack {
                if let currentImage = currentImage, !isLoading {
                    // 图片显示
                    GeometryReader { geometry in
                        Image(nsImage: currentImage)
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
                    .transition(.opacity.combined(with: .scale(0.95)))
                } else {
                    // 加载状态
                    VStack {
                        ProgressView()
                            .scaleEffect(1.5)
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        Text("加载中...")
                            .foregroundColor(.white)
                            .padding(.top, 16)
                    }
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: isLoading)
            .animation(.easeInOut(duration: 0.3), value: currentImageIndex)
            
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
                            
                            // 显示所有可用格式，当前显示的格式用蓝色突出显示
                            ForEach(currentImageGroup.formats, id: \.self) { format in
                                let isCurrentFormat = format.lowercased() == currentImageFile?.format.lowercased()
                                Text(format)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(isCurrentFormat ? Color.blue.opacity(0.8) : Color.black.opacity(0.7))
                                    .cornerRadius(4)
                            }
                        }
                    }
                    
                    Spacer()
                    
                    // 评分显示
                    HStack(spacing: 12) {
                        RatingStarsView(
                            rating: getCurrentImageRating(),
                            onRatingTap: { rating in
                                handleRatingTap(rating)
                            },
                            size: 20
                        )
                        
                        Text("\(currentImageIndex + 1)/\(allImageGroups.count)")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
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
            
            // 加载当前图片
            loadCurrentImage()
            
            // 预加载相邻图片
            preloadAdjacentImages()
            
            // 添加全局键盘事件监听器
            setupKeyboardMonitor()
        }
        .onChange(of: currentImageIndex) {
            // 切换图片时重置缩放和加载新图片
            resetZoom()
            loadCurrentImage()
            preloadAdjacentImages()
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
        // 数字键 1-5 评分
        .onKeyPress(KeyEquivalent("1")) {
            handleRatingTap(1)
            return .handled
        }
        .onKeyPress(KeyEquivalent("2")) {
            handleRatingTap(2)
            return .handled
        }
        .onKeyPress(KeyEquivalent("3")) {
            handleRatingTap(3)
            return .handled
        }
        .onKeyPress(KeyEquivalent("4")) {
            handleRatingTap(4)
            return .handled
        }
        .onKeyPress(KeyEquivalent("5")) {
            handleRatingTap(5)
            return .handled
        }
        // 焦点管理 - 确保视图能够接收键盘事件
        .focusable()
        .focused($isFocused)
        .onAppear {
            // 视图出现时自动获取焦点
            DispatchQueue.main.async {
                isFocused = true
            }
        }
        .onDisappear {
            // 视图消失时释放焦点并清理键盘监听器
            isFocused = false
            removeKeyboardMonitor()
        }
    }
    
    private func previousImage() {
        guard currentImageIndex > 0 else { return }
        currentImageIndex -= 1
    }
    
    private func nextImage() {
        guard currentImageIndex < allImageGroups.count - 1 else { return }
        currentImageIndex += 1
    }
    
    private func resetZoom() {
        withAnimation(.spring()) {
            scale = 1.0
            offset = .zero
            lastOffset = .zero
        }
    }
    
    // 处理评分点击
    private func handleRatingTap(_ rating: Int) {
        guard currentImageFile != nil else { return }
        
        // 获取当前图片的实际评分（从项目数据中获取）
        let currentRating = getCurrentImageRating()
        
        // 如果点击相同的评分，则删除评分；否则设置新评分
        let newRating = currentRating == rating ? nil : rating
        
        // 更新项目中的评分
        updateImageRating(newRating)
    }
    
    // 获取当前图片的实际评分
    private func getCurrentImageRating() -> Int? {
        guard let project = projectManager.currentProject else { return nil }
        
        // 查找当前图片在项目数据中的实际评分
        for directory in project.directories {
            for imageGroup in directory.imageGroups {
                if imageGroup.id == currentImageGroup.id {
                    if let imageFile = imageGroup.files.first(where: { $0.id == currentImageFile?.id }) {
                        return imageFile.rating
                    }
                }
            }
        }
        
        return nil
    }
    
    // 更新图片评分
    private func updateImageRating(_ rating: Int?) {
        guard var project = projectManager.currentProject else { return }
        
        // 更新所有同名图片的评分
        for directoryIndex in project.directories.indices {
            for groupIndex in project.directories[directoryIndex].imageGroups.indices {
                if project.directories[directoryIndex].imageGroups[groupIndex].id == currentImageGroup.id {
                    for fileIndex in project.directories[directoryIndex].imageGroups[groupIndex].files.indices {
                        project.directories[directoryIndex].imageGroups[groupIndex].files[fileIndex].rating = rating
                    }
                }
            }
        }
        
        // 保存到项目
        projectManager.updateProject(project)
    }
    
    
    // 设置键盘事件监听器
    private func setupKeyboardMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { event in
            handleKeyEvent(event)
            return event
        }
    }
    
    // 处理键盘事件
    private func handleKeyEvent(_ event: NSEvent) {
        guard !isLoading else { return }
        
        switch event.keyCode {
        case 123: // 左箭头
            previousImage()
        case 124: // 右箭头
            nextImage()
        case 53: // ESC键
            isPresented = false
        case 18: // 数字键1
            handleRatingTap(1)
        case 19: // 数字键2
            handleRatingTap(2)
        case 20: // 数字键3
            handleRatingTap(3)
        case 21: // 数字键4
            handleRatingTap(4)
        case 23: // 数字键5
            handleRatingTap(5)
        default:
            break
        }
    }
    
    // 清理键盘监听器
    private func removeKeyboardMonitor() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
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
    
    let projectManager = ProjectManager()
    let project = Project(name: "测试项目", directories: [sampleDirectory])
    projectManager.currentProject = project
    
    return FullScreenImageView(
        imageGroups: sampleGroups,
        directories: [sampleDirectory],
        initialImageGroup: sampleGroups[0],
        initialDirectory: sampleDirectory,
        isPresented: .constant(true),
        projectManager: projectManager
    )
    .frame(width: 800, height: 600)
}
