# cfc iOS App 仓库指南

## 项目目标

本项目移植自 Android 应用 CameraFileCopy（[sz3/cfc v0.6.8](https://github.com/sz3/cfc/tree/v0.6.8)）。接收端通过相机读取动态 cimbar 码，在本地还原文件，飞行模式下也应能工作。开发沟通、内部文档和界面源文案使用简体中文。同步维护[英文 README](README.md) 和[简体中文 README](README.zh-CN.md)。

当前 iPhone 应用固定竖屏，支持自动识别模式、解码和导出文件。发送入口暂时停用。

## 任务台账

开发前查阅[任务索引](docs/tasks/README.md)，接续工作时先读对应任务的验收标准和验证记录。已有任务在原文件跟进。新任务按[模板](docs/tasks/TEMPLATE.md)在 `docs/tasks/active/` 建档，按主要交付选择[编号前缀](docs/tasks/README.md#编号前缀)。所有前缀共用全局流水号，文件名采用 `PREFIX-NNN-英文短名.md`。

按[工作流程](docs/tasks/README.md#工作流程)同步任务和索引。分别记录构建、自动化测试和真机验收，保留未验证项。结项后移入 `archive/`，重开时沿用编号和文件名。台账维护任务范围、状态与验收历史，Memory Bank 只摘要进展并引用任务。

- `task:` 查询、创建或更新台账，不自动实施功能。
- `temp:` 按[临时任务规则](docs/tasks/README.md#临时任务)先登记基线和撤销方案，再实施与验证。等待用户决定保留或撤销。

以上前缀仅在请求开头生效，忽略大小写，支持中英文冒号。引用、示例和代码块不触发指令。前缀不授权提交、推送或发布。

## Memory Bank

本项目采用基于 Cline Memory Bank 的持久化项目记忆体系，存储于 `memory-bank/` 目录。

### 核心文件

- `projectbrief.md`：项目目标、范围、核心需求。
- `productContext.md`：产品背景、业务规则、用户体验目标。
- `systemPatterns.md`：系统架构、设计模式、关键技术决策。
- `techContext.md`：技术栈、开发环境、依赖及技术约束。
- `activeContext.md`：当前工作、近期修改、重要发现及下一步计划。
- `progress.md`：已完成工作、剩余任务、已知问题。

### 上下文恢复

- 开始新会话时，读取 `projectbrief.md` 和 `activeContext.md`。
- 根据当前任务按需读取其他 Memory Bank 文件。
- 继续未完成任务时，额外读取 `progress.md`。
- 以当前代码、Git 状态及验证结果为事实依据。
- 当记忆与实际代码不一致时，验证并修正过时信息。

### 记忆更新

在以下情况下更新相关 Memory Bank 文件：

- 项目需求或业务规则发生变化。
- 作出重要的架构或技术决策。
- 发现难以通过代码直接获得的知识。
- 用户明确纠正了重要的开发行为。
- 完成重要功能、复杂问题修复或阶段性任务。
- 用户要求更新 Memory Bank 或准备迁移会话。

### 维护原则

- 保存具有长期价值的信息，而不是完整会话记录。
- 记录重要决策的原因，而不只是最终结果。
- 区分已验证事实、用户决策和待验证假设。
- 优先更新已有内容，避免重复和无限追加。
- 删除或标记失效信息。
- 不记录密钥、凭据及无意义的执行日志。
- 不因普通代码修改而创建冗余文档。
- 不将临时任务要求自动提升为永久项目规则。

### 操作指令

- `initialize memory bank`：分析项目并初始化记忆文件。
- `update memory bank`：整合当前会话与项目状态，更新相关记忆。
- `restore memory bank`：读取相关记忆，恢复项目上下文。
- `audit memory bank`：检查并清理过时、重复和冲突的记忆。

## 工程结构

使用 Swift 6、SwiftUI 和 AVFoundation，面向 iOS 17 及以上的 iPhone。通过原生 `cfc.xcodeproj` 管理目标、构建设置和共享 Scheme。Xcode 自动同步以下源码目录。

- `cfc/CFCApp.swift` 是应用入口。
- `cfc/Camera/` 管理相机权限、采集会话和预览方向。
- `cfc/Scanner/` 负责扫描界面和取景框绘制。
- `cfcTests/` 存放 Swift Testing 单元测试。

`docs/` 通过 Xcode 文件系统同步组显示。任务文档与撤销材料均不加入应用或测试目标。

## 移植参考

对照 [sz3/cfc](https://github.com/sz3/cfc) 的固定版本核查行为。以下路径相对于 [v0.6.8 的 app/src/](https://github.com/sz3/cfc/tree/v0.6.8/app/src)。构建 iOS 工程无需下载 Android 工程。

- `main/java/org/cimbar/camerafilecopy/` 中的 `MainActivity.java` 处理接收和保存，`WebViewActivity.java` 负责发送。
- `cpp/cfc-cpp/jni.cpp` 处理帧输入、取景框和进度。`MultiThreadedDecoder.h` 定义自动探测顺序，依次为 4C、Bu、Bm、B，对应 4、66、67、68。
- `cpp/libcimbar/` 包含该版本随附的 [libcimbar](https://github.com/sz3/libcimbar) 编解码实现。更新 [iOS 采用的源码子集](cfc/Codec/Vendor/)时核对依赖和许可证，保留[第三方声明](cfc/ThirdPartyNotices.txt)。

## 构建与运行

在仓库根目录执行以下命令，分别打开工程和编译模拟器版本。

```sh
open cfc.xcodeproj
xcodebuild -project cfc.xcodeproj -scheme cfc -destination 'generic/platform=iOS Simulator' build
```

在 Xcode 选择 `cfc` Scheme，用 `⌘B` 构建、`⌘R` 运行、`⌘U` 测试。真机运行前，在 Signing & Capabilities 中选择开发团队，并将占位标识符 `com.example.cfc` 改为可用的 Bundle ID。

## 编码与界面

- 用 4 个空格缩进。类型使用 `UpperCamelCase`，方法和属性使用 `lowerCamelCase`，文件与主要类型同名。
- 界面状态由主线程更新。通过 `CameraSession` 串行配置和启停相机，避免在主线程处理耗时解码。
- 严格限定改动范围，复用现有组件、布局与交互。保留无关样式和文案，额外设计建议在讨论中提出。
- 提交前移除未要求的说明、提示、装饰和重复控件。保留必要的表单标签、错误反馈、无障碍信息和安全提示。

## 测试与提交

用 `@Test` 和 `#expect` 验证行为，测试名描述预期结果，如 `guideScalesWithPreview`。相机改动需在真机检查首次授权、拒绝后恢复、竖屏锁定和前后台切换。解码改动需在飞行模式下接收已知文件，逐字节比对结果。

每次提交聚焦一个改动，用简短动宾短语概括，例如“修复横屏预览方向”。合并请求说明改动、关联问题和验证结果，界面改动附截图。
