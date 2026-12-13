# cfc iOS App 项目简报

## 用户明确的方向

按用户指定的 [sz3/cfc v0.6.8](https://github.com/sz3/cfc/tree/v0.6.8) 将 Android 应用 CameraFileCopy 移植到 iOS。接收目标是用相机从另一块屏幕上的动态 cimbar 码还原文件。具体行为见[产品规则](productContext.md)，已验证的范围见[进度](progress.md)。

用户指定 Swift 6，并在初始化时专门补充「使用 Xcode project 管理项目」。新增目标、依赖或构建设置时，以原生 `cfc.xcodeproj` 为工程入口。项目沟通、内部文档和界面源文案使用简体中文。用户要求多语言 Markdown 兼容 GitHub，根目录的 [README.md](../README.md) 为英文入口，[README.zh-CN.md](../README.zh-CN.md) 为简体中文译本，两份文档通过相对链接互相跳转。

## 长期协作偏好

- 严格按需求改动。优先复用现有界面与交互，保留无关布局、样式和文案。设计建议先在对话中提出。
- 用户要求参考相邻 Hasami 的方式建立[任务台账](../docs/tasks/README.md)。任务文件保留编号、范围、状态和逐次验收证据。Memory Bank 记录跨任务结论、决策原因和接续工作所需的背景。
- 按[维护规范](../AGENTS.md#memory-bank)更新已有内容。先核对源码、Git 和实测记录，再修正过时结论。一次性的任务限制只在对应任务内生效。

## 会话入口

接着读[当前上下文](activeContext.md)。继续未完成的工作时再读[进度与问题](progress.md)及相关任务。技术选择见[架构与决策](systemPatterns.md)，环境差异和失败经验见[技术上下文](techContext.md)。
