import Foundation
import SwiftUI
import Combine

class ProjectManager: ObservableObject {
    @Published var currentProject: Project?
    @Published var projects: [Project] = []
    
    private let userDefaults = UserDefaults.standard
    private let projectsKey = "savedProjects"
    
    init() {
        loadProjects()
    }
    
    // 创建新项目
    func createProject(name: String, directories: [Directory] = []) -> Project {
        var project = Project(name: name, directories: directories)
        // 更新扫描后的总图片数量
        project.updateLastTotalImageCount()
        currentProject = project
        projects.append(project)
        saveProjects()
        return project
    }
    
    // 添加处理操作记录
    func addProcessedOperation(operationType: OperationType, fileCount: Int, description: String = "") {
        guard var project = currentProject else { return }
        let operation = ProcessedOperation(operationType: operationType, fileCount: fileCount, description: description)
        project.addProcessedOperation(operation)
        updateProject(project)
    }
    
    // 更新扫描后的统计数据
    func updateScanStatistics() {
        guard var project = currentProject else { return }
        project.updateLastTotalImageCount()
        updateProject(project)
    }
    
    // 添加目录到当前项目
    func addDirectoriesToCurrentProject(_ directories: [Directory]) {
        guard var project = currentProject else { return }
        project.directories.append(contentsOf: directories)
        currentProject = project
        updateProject(project)
    }
    
    // 更新项目
    func updateProject(_ project: Project) {
        if let index = projects.firstIndex(where: { $0.id == project.id }) {
            projects[index] = project
            if currentProject?.id == project.id {
                currentProject = project
            }
            saveProjects()
        }
    }
    
    // 删除项目
    func deleteProject(_ project: Project) {
        projects.removeAll { $0.id == project.id }
        if currentProject?.id == project.id {
            currentProject = nil
        }
        saveProjects()
    }
    
    // 设置当前项目
    func setCurrentProject(_ project: Project) {
        currentProject = project
    }
    
    // 保存项目到UserDefaults
    private func saveProjects() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(projects)
            userDefaults.set(data, forKey: projectsKey)
        } catch {
            print("保存项目失败: \(error)")
        }
    }
    
    // 从UserDefaults加载项目
    private func loadProjects() {
        guard let data = userDefaults.data(forKey: projectsKey) else { return }
        
        do {
            let decoder = JSONDecoder()
            var loadedProjects = try decoder.decode([Project].self, from: data)
            
            // 确保每个项目的数据一致性
            for i in loadedProjects.indices {
                loadedProjects[i].ensureDataConsistency()
            }
            
            projects = loadedProjects
        } catch {
            print("加载项目失败: \(error)")
        }
    }
    
    // 获取所有项目的名称
    var projectNames: [String] {
        return projects.map { $0.name }
    }
    
    // 根据名称查找项目
    func findProject(by name: String) -> Project? {
        return projects.first { $0.name == name }
    }
    
    // 获取当前项目的图片总数
    var currentProjectImageCount: Int {
        guard let project = currentProject else { return 0 }
        return project.directories.reduce(0) { $0 + $1.imageGroups.reduce(0) { $0 + $1.files.count } }
    }
    
    // 获取当前项目的目录数
    var currentProjectDirectoryCount: Int {
        return currentProject?.directories.count ?? 0
    }
}
