//
//  ContentView.swift
//  shitu
//
//  Created by lei on 2025/11/13.
//

import SwiftUI
import Foundation

struct ContentView: View {
    @StateObject private var projectManager = ProjectManager()
    @StateObject private var imageScanner = ImageScanner()
    @StateObject private var fileManagerService = FileManagerService()
    
    // 删除确认状态
    @State private var isShowingDeleteConfirmation = false
    @State private var imageGroupToDelete: ImageGroup?
    @State private var deleteResult: FileOperationResult?
    
    @State private var selectedDirectories: [URL] = []
    @State private var isScanning = false
    @State private var projectName = "我的图片项目"
    @State private var selectedTab = 0
    
    // 全屏预览状态
    @State private var isShowingFullScreen = false
    @State private var selectedImageGroup: ImageGroup?
    @State private var selectedDirectory: Directory?
    
    // 批量操作状态
    @State private var isShowingBatchOperation = false
    
    var body: some View {
        NavigationSplitView {
            // 侧边栏
            SidebarView(
                projectManager: projectManager,
                selectedTab: $selectedTab
            )
        } detail: {
            // 主内容区域
            Group {
                if selectedTab == 0 {
                    // 项目创建和目录选择
                    ProjectSetupView(
                        projectManager: projectManager,
                        imageScanner: imageScanner,
                        selectedDirectories: $selectedDirectories,
                        isScanning: $isScanning,
                        projectName: $projectName,
                        onProjectCreated: {
                            selectedTab = 1
                        }
                    )
                } else if selectedTab == 1, let project = projectManager.currentProject {
                    // 图片浏览
                    ImageBrowserView(
                        project: project,
                        onImageTap: { imageGroup, directory in
                            selectedImageGroup = imageGroup
                            selectedDirectory = directory
                            isShowingFullScreen = true
                        },
                        onImageRate: { imageGroup, rating in
                            rateImageGroup(imageGroup, rating: rating)
                        },
                        onImageDelete: { imageGroup in
                            deleteImageGroup(imageGroup)
                        },
                        onShowBatchOperation: {
                            isShowingBatchOperation = true
                        }
                    )
                } else {
                    // 欢迎页面
                    WelcomeView()
                }
            }
        }
        // 全屏图片预览 - 使用覆盖模式
        .overlay(
            Group {
                if isShowingFullScreen, let imageGroup = selectedImageGroup, let directory = selectedDirectory {
                    FullScreenImageView(
                        imageGroups: getAllImageGroups(),
                        directories: projectManager.currentProject?.directories ?? [],
                        initialImageGroup: imageGroup,
                        initialDirectory: directory,
                        isPresented: $isShowingFullScreen,
                        projectManager: projectManager
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black)
                    .transition(.opacity)
                }
            }
        )
        .animation(.easeInOut(duration: 0.3), value: isShowingFullScreen)
        // 删除确认对话框
        .alert("确认删除", isPresented: $isShowingDeleteConfirmation) {
            Button("取消", role: .cancel) {
                imageGroupToDelete = nil
                isShowingDeleteConfirmation = false
            }
            Button("删除", role: .destructive) {
                performImageGroupDeletion()
            }
        } message: {
            if let imageGroup = imageGroupToDelete {
                Text("您确定要删除图片组 \"\(imageGroup.baseName)\" 及其所有文件吗？文件将被移动到垃圾桶。")
            }
        }
        // 删除结果提示
        .alert("删除结果", isPresented: .constant(deleteResult != nil)) {
            Button("确定", role: .cancel) {
                deleteResult = nil
            }
        } message: {
            if let result = deleteResult {
                Text(result.message)
            }
        }
        .sheet(isPresented: $isShowingBatchOperation) {
            if let project = projectManager.currentProject {
                BatchOperationView(
                    project: project,
                    isPresented: $isShowingBatchOperation,
                    onOperationComplete: {
                        // 重新加载项目数据
                        if let currentProject = projectManager.currentProject {
                            projectManager.updateProject(currentProject)
                        }
                    }
                )
                .environmentObject(projectManager)
            }
        }
        .navigationTitle("识图 - 图片预览与处理")
    }
    
    private func getAllImageGroups() -> [ImageGroup] {
        guard let project = projectManager.currentProject else { return [] }
        return project.directories.flatMap { $0.imageGroups }
    }
    
    private func rateImageGroup(_ imageGroup: ImageGroup, rating: Int) {
        guard var project = projectManager.currentProject else { return }
        
        // 更新所有同名图片的评分
        for directoryIndex in project.directories.indices {
            for groupIndex in project.directories[directoryIndex].imageGroups.indices {
                if project.directories[directoryIndex].imageGroups[groupIndex].id == imageGroup.id {
                    for fileIndex in project.directories[directoryIndex].imageGroups[groupIndex].files.indices {
                        project.directories[directoryIndex].imageGroups[groupIndex].files[fileIndex].rating = rating
                    }
                }
            }
        }
        
        projectManager.updateProject(project)
    }
    
    private func deleteImageGroup(_ imageGroup: ImageGroup) {
        imageGroupToDelete = imageGroup
        isShowingDeleteConfirmation = true
    }
    
    private func performImageGroupDeletion() {
        guard let imageGroup = imageGroupToDelete,
              var project = projectManager.currentProject else { return }
        
        // 收集要删除的所有文件URL
        var filesToDelete: [URL] = []
        for directory in project.directories {
            if let group = directory.imageGroups.first(where: { $0.id == imageGroup.id }) {
                for file in group.files {
                    let fileURL = URL(fileURLWithPath: file.path)
                    filesToDelete.append(fileURL)
                }
            }
        }
        
        // 执行文件删除
        let batchResult = fileManagerService.moveMultipleToTrash(fileURLs: filesToDelete)
        
        if batchResult.failedCount == 0 {
            // 所有文件删除成功，从项目中移除图片组
            for directoryIndex in project.directories.indices {
                project.directories[directoryIndex].imageGroups.removeAll { $0.id == imageGroup.id }
            }
            projectManager.updateProject(project)
            
            // 记录删除操作
            projectManager.addProcessedOperation(
                operationType: .delete,
                fileCount: batchResult.successCount,
                description: "删除图片组: \(imageGroup.baseName)"
            )
            
            deleteResult = FileOperationResult(
                success: true,
                message: "已删除 \(batchResult.successCount) 个文件到垃圾桶"
            )
        } else {
            // 部分文件删除失败
            deleteResult = FileOperationResult(
                success: false,
                message: "删除完成: \(batchResult.successCount) 个成功, \(batchResult.failedCount) 个失败"
            )
        }
        
        // 重置状态
        imageGroupToDelete = nil
        isShowingDeleteConfirmation = false
    }
}

// 侧边栏视图
struct SidebarView: View {
    @ObservedObject var projectManager: ProjectManager
    @Binding var selectedTab: Int
    
    var body: some View {
        List(selection: $selectedTab) {
            Section("导航") {
                NavigationRow(
                    title: "项目设置",
                    icon: "gear",
                    tag: 0,
                    selectedTab: $selectedTab
                )
                
                if projectManager.currentProject != nil {
                    NavigationRow(
                        title: "图片浏览",
                        icon: "photo.on.rectangle",
                        tag: 1,
                        selectedTab: $selectedTab
                    )
                }
            }
            
            if !projectManager.projects.isEmpty {
                Section("项目") {
                    ForEach(projectManager.projects) { project in
                        HStack {
                            Image(systemName: "folder")
                            Text(project.name)
                            Spacer()
                            if projectManager.currentProject?.id == project.id {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                            
                            Button(action: {
                                deleteProject(project)
                            }) {
                                Image(systemName: "trash")
                                    .foregroundColor(.red)
                            }
                            .buttonStyle(.borderless)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            projectManager.setCurrentProject(project)
                            selectedTab = 1
                        }
                    }
                }
            }
        }
        .listStyle(SidebarListStyle())
    }
    
    private func deleteProject(_ project: Project) {
        projectManager.deleteProject(project)
        // 如果删除的是当前项目，切换到项目设置页面
        if projectManager.currentProject == nil {
            selectedTab = 0
        }
    }
}

struct NavigationRow: View {
    let title: String
    let icon: String
    let tag: Int
    @Binding var selectedTab: Int
    
    var body: some View {
        HStack {
            Image(systemName: icon)
            Text(title)
        }
        .tag(tag)
    }
}

// 项目设置视图
struct ProjectSetupView: View {
    @ObservedObject var projectManager: ProjectManager
    @ObservedObject var imageScanner: ImageScanner
    @Binding var selectedDirectories: [URL]
    @Binding var isScanning: Bool
    @Binding var projectName: String
    let onProjectCreated: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 标题
                VStack(spacing: 8) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 48))
                        .foregroundColor(.blue)
                    
                    Text("识图 - 图片预览与处理")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text("选择目录，扫描图片，进行预览和处理")
                        .font(.body)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)
                
                // 项目名称
                VStack(alignment: .leading, spacing: 12) {
                    Text("项目名称")
                        .font(.headline)
                    
                    TextField("输入项目名称", text: $projectName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                .padding(.horizontal)
                
                // 目录选择器
                DirectorySelector(selectedDirectories: $selectedDirectories)
                    .padding(.horizontal)
                
                // 操作按钮
                VStack(spacing: 12) {
                    if isScanning {
                        ProgressView("正在扫描图片...")
                            .padding()
                    }
                    
                    Button("创建项目并扫描") {
                        createProjectAndScan()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(selectedDirectories.isEmpty || projectName.isEmpty || isScanning)
                }
                .padding(.horizontal)
                
                        // 现有项目
                        if !projectManager.projects.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("现有项目")
                                    .font(.headline)
                                
                                ForEach(projectManager.projects) { project in
                                    HStack {
                                        VStack(alignment: .leading) {
                                            Text(project.name)
                                                .font(.body)
                                            Text("\(project.directories.count) 个目录 • 上次总张数: \(project.lastTotalImageCount)")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                            Text("总处理张数: \(project.totalProcessedCount)")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                        
                                        Spacer()
                                        
                                        Image(systemName: "chevron.right")
                                            .foregroundColor(.secondary)
                                            .font(.caption)
                                    }
                                    .padding()
                                    .background(Color.gray.opacity(0.05))
                                    .cornerRadius(8)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        projectManager.setCurrentProject(project)
                                        onProjectCreated()
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
            }
            .padding(.bottom, 40)
        }
    }
    
    private func createProjectAndScan() {
        isScanning = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            let directories = imageScanner.scanMultipleDirectories(at: selectedDirectories)
            
            DispatchQueue.main.async {
                _ = projectManager.createProject(name: projectName, directories: directories)
                isScanning = false
                // 清空已选择的目录，允许重新扫描
                selectedDirectories.removeAll()
                onProjectCreated()
            }
        }
    }
}

// 图片浏览视图
struct ImageBrowserView: View {
    let project: Project
    let onImageTap: (ImageGroup, Directory) -> Void
    let onImageRate: (ImageGroup, Int) -> Void
    let onImageDelete: (ImageGroup) -> Void
    let onShowBatchOperation: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 顶部工具栏
            HStack {
                Text(project.name)
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(project.directories.count) 个目录 • \(getTotalImageCount()) 张图片")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Button("批量操作") {
                    onShowBatchOperation()
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .background(Color(.windowBackgroundColor))
            
            // 目录标签页
            if project.directories.count > 1 {
                TabView {
                    ForEach(project.directories) { directory in
                        DirectoryGridView(
                            directory: directory,
                            onImageTap: onImageTap,
                            onImageRate: onImageRate,
                            onImageDelete: onImageDelete
                        )
                        .tabItem {
                            Label(directory.name, systemImage: "folder")
                        }
                        .tag(directory.id)
                    }
                }
            } else if let directory = project.directories.first {
                DirectoryGridView(
                    directory: directory,
                    onImageTap: onImageTap,
                    onImageRate: onImageRate,
                    onImageDelete: onImageDelete
                )
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    
                    Text("没有找到图片")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    
    private func getTotalImageCount() -> Int {
        return project.directories.reduce(0) { $0 + $1.imageGroups.reduce(0) { $0 + $1.files.count } }
    }
}

// 欢迎视图
struct WelcomeView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 64))
                .foregroundColor(.blue)
            
            Text("欢迎使用识图")
                .font(.title)
                .fontWeight(.bold)
            
            Text("请从侧边栏选择\"项目设置\"开始使用")
                .font(.body)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ContentView()
}
