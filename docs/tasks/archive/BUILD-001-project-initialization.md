# BUILD-001：初始化 Swift 6 与 Xcode 工程

- 类型：常规
- 状态：已完成
- 优先级：未记录
- 负责人：Codex
- 创建日期：2026-12-13
- 更新日期：2026-12-13
- 需求来源：用户要求使用 Swift 6 和原生 Xcode Project 初始化 cfc iOS App
- 关联提交 / PR：未记录

## 目标与范围

建立可独立构建的 iPhone 工程和测试目标。相机运行效果由 [FEAT-002](../active/FEAT-002-camera-preview.md) 跟进。

## 验收标准

- [x] Xcode 可识别 `cfc`、`cfcTests` 两个目标及共享的 `cfc` Scheme。
- [x] Debug、Release 均使用 Swift 6，移除本地参考目录后仍可构建应用和测试包。

## 实施记录

- 2026-12-13 创建 [Xcode 工程](../../../cfc.xcodeproj/project.pbxproj)、[共享 Scheme](../../../cfc.xcodeproj/xcshareddata/xcschemes/cfc.xcscheme) 和 [SwiftUI 入口](../../../cfc/CFCApp.swift)。部署目标为 iOS 17。

## 验证记录

- 2026-12-13 初始化时使用 Xcode 27.1。在不含 `external/` 的副本中，模拟器 Debug 的 `build-for-testing` 与未签名 iPhone Release 构建均通过。受限环境下仅为验证命令添加 Swift 宏编译参数，未写入工程。未运行真机。

## 阻塞与依赖

无。

## 归档记录

2026-12-13 工程初始化验收完成。相机真机检查待补，见 FEAT-002。

## 临时任务撤销方案

不适用。
