# 拾图 (ShiTu)

一个强大的 macOS 图片预览与管理应用，专为摄影师和图片爱好者设计。

## 项目简介

**拾图** 是一个现代化的 macOS 应用，帮助用户高效地浏览、管理和处理图片文件。它支持多种图片格式，包括常见的 JPEG、PNG 以及专业的 RAW 格式（如 CR2、NEF、ARW 等）。

## 主要功能

### 🖼️ 智能图片扫描
- 自动扫描指定目录中的所有图片文件
- 支持多种图片格式：JPG、JPEG、PNG、HEIC、TIFF、RAW 等
- 按文件名智能分组，自动识别同一图片的不同格式版本

### 📁 项目管理
- 创建和管理多个图片项目
- 支持同时扫描多个目录
- 项目数据持久化存储

### ⭐ 图片评分系统
- 为图片组添加 1-5 星评分
- 批量评分操作
- 按评分筛选图片

### 🔍 高级浏览体验
- 网格视图浏览图片
- 全屏图片预览模式
- 支持多目录标签页浏览
- 缩略图自动生成

### 🛠️ 批量操作
- 批量删除图片文件
- 按评分筛选批量操作
- 安全删除（移动到垃圾桶）
- 操作结果统计

### 🎯 专业特性
- 支持 RAW 格式图片预览
- 智能缩略图生成
- 文件权限安全处理
- 优雅的错误处理

## 技术架构

### 开发技术
- **平台**: macOS
- **语言**: Swift
- **框架**: SwiftUI
- **最低支持**: macOS 12.0+

### 项目结构
```
shitu/
├── Models/              # 数据模型
│   ├── Project.swift    # 项目模型
│   └── ...
├── Services/            # 服务层
│   ├── ImageScanner.swift    # 图片扫描服务
│   ├── ProjectManager.swift  # 项目管理服务
│   └── FileManagerService.swift # 文件管理服务
├── Views/               # 视图层
│   ├── ContentView.swift     # 主视图
│   ├── DirectoryGridView.swift # 目录网格视图
│   ├── FullScreenImageView.swift # 全屏预览视图
│   ├── BatchOperationView.swift # 批量操作视图
│   └── ...
└── shituApp.swift       # 应用入口
```

### 核心组件

#### 数据模型
- `Project`: 项目模型，包含名称、目录列表和创建时间
- `Directory`: 目录模型，包含路径和图片组列表
- `ImageGroup`: 图片组模型，按文件名分组管理不同格式的图片
- `ImageFile`: 图片文件模型，包含文件信息和评分

#### 服务层
- `ImageScanner`: 负责扫描目录和图片文件处理
- `ProjectManager`: 管理项目创建、加载和保存
- `FileManagerService`: 处理文件操作（删除、移动等）

#### 视图层
- `ContentView`: 主应用界面，包含侧边栏和内容区域
- `DirectoryGridView`: 图片网格浏览视图
- `FullScreenImageView`: 全屏图片预览
- `BatchOperationView`: 批量操作界面

## 安装与运行

### 系统要求
- macOS 12.0 或更高版本
- Xcode 14.0 或更高版本（开发环境）

### 开发环境设置
1. 克隆项目到本地
2. 使用 Xcode 打开 `shitu.xcodeproj` 文件
3. 选择目标设备或模拟器
4. 点击运行按钮 (⌘R) 编译并运行应用

### 构建发布版本
1. 在 Xcode 中选择 Product → Archive
2. 在 Organizer 中选择要导出的版本
3. 导出为 macOS 应用

## 使用指南

### 首次使用
1. 启动应用后，在侧边栏选择"项目设置"
2. 输入项目名称
3. 选择一个或多个包含图片的目录
4. 点击"创建项目并扫描"开始扫描图片

### 图片浏览
- 在侧边栏选择"图片浏览"查看扫描结果
- 点击图片缩略图进入全屏预览模式
- 使用键盘左右箭头切换图片
- 点击评分星星为图片组评分

### 批量操作
1. 在图片浏览界面点击"批量操作"按钮
2. 选择要操作的评分范围（0星表示全部）
3. 选择操作类型（删除）
4. 确认执行操作

### 项目管理
- 在侧边栏可以切换不同的项目
- 可以删除不再需要的项目
- 项目数据自动保存

## 开发说明

### 代码规范
- 使用 Swift 现代语法特性
- 遵循 SwiftUI 最佳实践
- 采用 MVVM 架构模式
- 使用 ObservableObject 进行状态管理

### 扩展开发
项目采用模块化设计，易于扩展新功能：

1. **添加新的图片格式支持**：在 `ImageScanner` 的 `supportedFormats` 数组中添加格式
2. **扩展批量操作**：在 `BatchOperationView` 中添加新的操作类型
3. **自定义视图**：创建新的 SwiftUI 视图并集成到主界面

### 测试
项目包含基础的单元测试和 UI 测试：
```bash
# 运行单元测试
xcodebuild test -scheme shitu -destination 'platform=macOS'

# 运行 UI 测试
xcodebuild test -scheme shituUITests -destination 'platform=macOS'
```

## 许可证

本项目采用 MIT 许可证。详见 [LICENSE](LICENSE) 文件。

## 贡献

欢迎提交 Issue 和 Pull Request 来改进这个项目。

## 更新日志

### v1.0.0 (2025-11-13)
- 初始版本发布
- 基础图片扫描和浏览功能
- 图片评分系统
- 批量删除操作
- 多项目管理

## 联系方式

如有问题或建议，请通过以下方式联系：
- 提交 GitHub Issue
- 发送邮件至项目维护者

---

**拾图** - 让图片管理变得更简单、更高效！ 📸
