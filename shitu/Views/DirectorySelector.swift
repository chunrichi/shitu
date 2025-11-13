import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct DirectorySelector: View {
    @Binding var selectedDirectories: [URL]
    @State private var isShowingPicker = false
    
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
                                
                                Text(url.lastPathComponent)
                                    .lineLimit(1)
                                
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
                // 过滤掉已存在的目录
                let newUrls = urls.filter { !selectedDirectories.contains($0) }
                selectedDirectories.append(contentsOf: newUrls)
            case .failure(let error):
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
