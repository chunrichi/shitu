import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct DirectorySelector: View {
    @Binding var selectedDirectories: [URL]
    @State private var isShowingPicker = false
    @State private var errorMessage: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("选择目录")
                    .font(.headline)
                
                Spacer()
                
                Button("选择目录") {
                    isShowingPicker = true
                }
                .buttonStyle(.borderedProminent)
            }
            
            if let errorMessage = errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundColor(.orange)
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.orange)
                }
                .padding(8)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(6)
            }
            
            if selectedDirectories.isEmpty {
                Text("未选择任何目录")
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(selectedDirectories, id: \.self) { url in
                            HStack {
                                Image(systemName: "folder")
                                    .foregroundColor(.blue)
                                
                                VStack(alignment: .leading) {
                                    Text(url.lastPathComponent)
                                        .lineLimit(1)
                                    Text(url.path)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                                
                                Spacer()
                                
                                Button("移除") {
                                    removeDirectory(url)
                                }
                                .buttonStyle(.borderless)
                                .foregroundColor(.red)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(6)
                        }
                    }
                }
                .frame(maxHeight: 150)
            }
            
            Text("已选择 \(selectedDirectories.count) 个目录")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(10)
        .fileImporter(
            isPresented: $isShowingPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                errorMessage = nil
                // 过滤掉已存在的目录
                let newUrls = urls.filter { !selectedDirectories.contains($0) }
                
                // 尝试所有目录，即使没有权限也添加到列表中
                // 让扫描器在扫描时处理权限问题
                selectedDirectories.append(contentsOf: newUrls)
                
                // 检查哪些目录可能没有权限，但只是警告，不阻止添加
                let fileManager = FileManager.default
                let inaccessibleUrls = newUrls.filter { !fileManager.isReadableFile(atPath: $0.path) }
                
                if !inaccessibleUrls.isEmpty {
                    let inaccessibleNames = inaccessibleUrls.map { $0.lastPathComponent }.joined(separator: ", ")
                    errorMessage = "部分目录可能没有访问权限: \(inaccessibleNames)。扫描时可能会跳过这些目录中的文件。"
                }
            case .failure(let error):
                errorMessage = "选择目录失败: \(error.localizedDescription)"
                print("选择目录失败: \(error)")
            }
        }
    }
    
    private func removeDirectory(_ url: URL) {
        selectedDirectories.removeAll { $0 == url }
    }
}

#Preview {
    DirectorySelector(selectedDirectories: .constant([]))
        .padding()
}
