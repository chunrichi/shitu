import SwiftUI
import Foundation
import UniformTypeIdentifiers

struct BatchOperationView: View {
    let project: Project
    @Binding var isPresented: Bool
    let onOperationComplete: () -> Void
    
    @StateObject private var fileManagerService = FileManagerService()
    @EnvironmentObject private var projectManager: ProjectManager
    
    @State private var selectedRating: Int = 0
    @State private var operationType: OperationType = .delete
    @State private var isConfirming = false
    @State private var operationInProgress = false
    @State private var operationResult: OperationResult?
    @State private var destinationDirectory: URL?
    @State private var isShowingDirectoryPicker = false
    
    enum OperationType: String, CaseIterable {
        case delete = "删除"
        case move = "移动"
        
        var description: String {
            return self.rawValue
        }
    }
    
    struct OperationResult {
        let successCount: Int
        let failedCount: Int
        let message: String
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // 标题
            HStack {
                Text("批量操作")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button("关闭") {
                    isPresented = false
                }
                .buttonStyle(.bordered)
            }
            
            // 统计信息
            VStack(alignment: .leading, spacing: 8) {
                Text("项目统计")
                    .font(.headline)
                
                HStack {
                    VStack(alignment: .leading) {
                        Text("目录数量")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(project.directories.count)")
                            .font(.title3)
                            .fontWeight(.semibold)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .leading) {
                        Text("图片组数")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(project.directories.reduce(0) { $0 + $1.imageGroups.count })")
                            .font(.title3)
                            .fontWeight(.semibold)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .leading) {
                        Text("文件总数")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(project.directories.reduce(0) { $0 + $1.imageGroups.reduce(0) { $0 + $1.files.count } })")
                            .font(.title3)
                            .fontWeight(.semibold)
                    }
                }
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
            
            // 操作配置
            VStack(alignment: .leading, spacing: 16) {
                Text("操作配置")
                    .font(.headline)
                
                // 评分筛选
                VStack(alignment: .leading, spacing: 8) {
                    Text("选择评分")
                        .font(.subheadline)
                    
                    HStack {
                        ForEach(0...5, id: \.self) { rating in
                            Button(action: {
                                selectedRating = rating
                            }) {
                                Text(rating == 0 ? "全部" : "\(rating)星")
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(selectedRating == rating ? Color.blue : Color.gray.opacity(0.2))
                                    .foregroundColor(selectedRating == rating ? .white : .primary)
                                    .cornerRadius(6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                
                // 操作类型
                VStack(alignment: .leading, spacing: 8) {
                    Text("操作类型")
                        .font(.subheadline)
                    
                    HStack(spacing: 0) {
                        ForEach(OperationType.allCases, id: \.self) { type in
                            Button(action: {
                                operationType = type
                            }) {
                                Text(type.description)
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(operationType == type ? Color.blue : Color.gray.opacity(0.2))
                                    .foregroundColor(operationType == type ? .white : .primary)
                                    .cornerRadius(6)
                            }
                            .buttonStyle(.plain)
                            
                            if type != OperationType.allCases.last {
                                Spacer().frame(width: 8)
                            }
                        }
                        
                        Spacer()
                    }
                }
                
                // 受影响文件统计
                VStack(alignment: .leading, spacing: 8) {
                    Text("受影响文件")
                        .font(.subheadline)
                    
                    let affectedCount = getAffectedFilesCount()
                    Text("将影响 \(affectedCount) 个文件")
                        .font(.body)
                        .foregroundColor(affectedCount > 0 ? .primary : .secondary)
                }
                
                // 目标目录选择（仅移动操作时显示）
                if operationType == .move {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("目标目录")
                            .font(.subheadline)
                        
                        HStack {
                            if let destination = destinationDirectory {
                                Text(destination.lastPathComponent)
                                    .font(.caption)
                                    .foregroundColor(.primary)
                            } else {
                                Text("未选择目录")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Button("选择目录") {
                                isShowingDirectoryPicker = true
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
            }
            .padding()
            .background(Color.gray.opacity(0.05))
            .cornerRadius(10)
            
            // 操作按钮
            VStack(spacing: 12) {
                if operationInProgress {
                    ProgressView("正在执行操作...")
                        .padding()
                } else if let result = operationResult {
                    VStack(spacing: 8) {
                        Image(systemName: result.failedCount == 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(.title)
                            .foregroundColor(result.failedCount == 0 ? .green : .orange)
                        
                        Text(result.message)
                            .font(.body)
                            .multilineTextAlignment(.center)
                        
                        if result.failedCount > 0 {
                            Text("\(result.successCount) 个成功，\(result.failedCount) 个失败")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)
                }
                
                HStack {
                    Button("取消") {
                        isPresented = false
                    }
                    .buttonStyle(.bordered)
                    
                    Spacer()
                    
                    Button(getAffectedFilesCount() > 0 ? "执行操作" : "无文件可操作") {
                        isConfirming = true
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(getAffectedFilesCount() == 0 || operationInProgress)
                }
            }
        }
        .padding()
        .frame(width: 500)
        .alert("确认操作", isPresented: $isConfirming) {
            Button("取消", role: .cancel) { }
            Button("确认", role: .destructive) {
                performBatchOperation()
            }
        } message: {
            if operationType == .move && destinationDirectory == nil {
                Text("请先选择目标目录")
            } else {
                Text("您确定要\(operationType.description) \(getAffectedFilesCount()) 个文件吗？此操作不可撤销。")
            }
        }
        .fileImporter(
            isPresented: $isShowingDirectoryPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    destinationDirectory = url
                }
            case .failure(let error):
                print("目录选择失败: \(error.localizedDescription)")
            }
        }
    }
    
    private func getAffectedFilesCount() -> Int {
        var count = 0
        
        for directory in project.directories {
            for imageGroup in directory.imageGroups {
                for file in imageGroup.files {
                    if selectedRating == 0 || file.rating == selectedRating {
                        count += 1
                    }
                }
            }
        }
        
        return count
    }
    
    private func performBatchOperation() {
        operationInProgress = true
        operationResult = nil
        
        DispatchQueue.global(qos: .userInitiated).async {
            // 收集要操作的文件URL
            var filesToProcess: [URL] = []
            
            for directory in project.directories {
                for imageGroup in directory.imageGroups {
                    for file in imageGroup.files {
                        if selectedRating == 0 || file.rating == selectedRating {
                            let fileURL = URL(fileURLWithPath: file.path)
                            filesToProcess.append(fileURL)
                        }
                    }
                }
            }
            
            var operationResult: OperationResult?
            
            switch operationType {
            case .delete:
                let batchResult = fileManagerService.moveMultipleToTrash(fileURLs: filesToProcess)
                operationResult = OperationResult(
                    successCount: batchResult.successCount,
                    failedCount: batchResult.failedCount,
                    message: "批量删除完成: \(batchResult.successCount) 个成功, \(batchResult.failedCount) 个失败"
                )
                
                // 如果删除成功，从项目中移除对应的文件
                if batchResult.successCount > 0 {
                    DispatchQueue.main.async {
                        removeDeletedFilesFromProject(filesToProcess: filesToProcess, successCount: batchResult.successCount)
                    }
                }
                
            case .move:
                if let destinationDirectory = destinationDirectory {
                    let batchResult = fileManagerService.moveMultipleFiles(fileURLs: filesToProcess, destinationDirectory: destinationDirectory)
                    operationResult = OperationResult(
                        successCount: batchResult.successCount,
                        failedCount: batchResult.failedCount,
                        message: "批量移动完成: \(batchResult.successCount) 个成功, \(batchResult.failedCount) 个失败"
                    )
                    
                    // 如果移动成功，更新项目中文件路径
                    if batchResult.successCount > 0 {
                        DispatchQueue.main.async {
                            updateMovedFilesInProject(filesToProcess: filesToProcess, destinationDirectory: destinationDirectory, successCount: batchResult.successCount)
                        }
                    }
                } else {
                    operationResult = OperationResult(
                        successCount: 0,
                        failedCount: filesToProcess.count,
                        message: "移动失败: 未选择目标目录"
                    )
                }
            }
            
            DispatchQueue.main.async {
                self.operationInProgress = false
                self.operationResult = operationResult
                
                // 通知父视图更新
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    onOperationComplete()
                }
            }
        }
    }
    
    private func removeDeletedFilesFromProject(filesToProcess: [URL], successCount: Int) {
        guard var project = projectManager.currentProject else { return }
        
        // 创建一个集合来存储成功删除的文件路径，便于快速查找
        let deletedFilePaths = Set(filesToProcess.map { $0.path })
        
        // 遍历所有目录和图片组，移除已删除的文件
        for directoryIndex in project.directories.indices {
            for groupIndex in project.directories[directoryIndex].imageGroups.indices {
                project.directories[directoryIndex].imageGroups[groupIndex].files.removeAll { file in
                    deletedFilePaths.contains(file.path)
                }
            }
            
            // 移除空的图片组
            project.directories[directoryIndex].imageGroups.removeAll { $0.files.isEmpty }
        }
        
        // 移除空的目录
        project.directories.removeAll { $0.imageGroups.isEmpty }
        
        projectManager.updateProject(project)
    }
    
    private func updateMovedFilesInProject(filesToProcess: [URL], destinationDirectory: URL, successCount: Int) {
        guard var project = projectManager.currentProject else { return }
        
        // 创建一个映射来存储原始文件路径到新文件路径的对应关系
        var movedFilePaths: [String: String] = [:]
        
        for fileURL in filesToProcess {
            let newFileName = fileURL.lastPathComponent
            let newFilePath = destinationDirectory.appendingPathComponent(newFileName).path
            movedFilePaths[fileURL.path] = newFilePath
        }
        
        // 遍历所有目录和图片组，更新已移动文件的路径
        for directoryIndex in project.directories.indices {
            for groupIndex in project.directories[directoryIndex].imageGroups.indices {
                for fileIndex in project.directories[directoryIndex].imageGroups[groupIndex].files.indices {
                    let file = project.directories[directoryIndex].imageGroups[groupIndex].files[fileIndex]
                    if let newPath = movedFilePaths[file.path] {
                        project.directories[directoryIndex].imageGroups[groupIndex].files[fileIndex].path = newPath
                        project.directories[directoryIndex].imageGroups[groupIndex].files[fileIndex].name = URL(fileURLWithPath: newPath).lastPathComponent
                    }
                }
            }
        }
        
        projectManager.updateProject(project)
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
    let sampleProject = Project(name: "测试项目", directories: [sampleDirectory])
    
    return BatchOperationView(
        project: sampleProject,
        isPresented: .constant(true),
        onOperationComplete: { print("操作完成") }
    )
    .padding()
}
