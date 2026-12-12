# 技术上下文

## 基线与约束

Swift 6 语言模式和原生 Xcode Project 由用户指定。SwiftUI、AVFoundation、Swift Testing、iOS 17 起的横屏 iPhone 是当前工程选择。复核环境为 Apple Silicon、macOS 27.0.1、Xcode 27.1、Swift 6.4 编译器。该组合是实测环境，尚未验证最低 Xcode 版本。

常规入口见[构建与运行](../AGENTS.md#构建与运行)。真机前核对签名和 Bundle ID。`038b75b` 仍使用示例标识符，未签名构建不能证明可安装或相机可用。

## 受限环境中的验证经验

| 现象与条件 | 已验证的处理及边界 |
| --- | --- |
| 受限命令行环境中，Swift 宏插件启动时出现 `sandbox_apply: Operation not permitted`，随后报宏实现缺失。 | 在该环境的单次构建命令中为 Swift 编译器加 `-Xfrontend -disable-sandbox` 后构建通过。此参数未写入工程，普通 Xcode 构建无需照搬。 |
| `simctl` 无法连接 CoreSimulatorService。 | 通用模拟器目标仍可执行 `build-for-testing`。在 Mac 上独立运行取景框测试可验证几何逻辑，无法覆盖 iOS 生命周期、相机权限或实机预览。 |

## 本地参考副本

2026-12-13 核查 `external/cfc-0.6.8/` 时，`.gitmodules` 指向的 `app/src/main/assets/` 为空。Android 的 `app/build.gradle` 在构建前检查 `index.html` 和指定版本的 WASM 摘要。分析发送端时先核对 `cimbar-js-bits` 资源是否齐全。本次只核对了文件与配置，未执行 Android 构建。

OpenCV 和 libcimbar 属于参考版的解码依赖。若复用，先核实版本、iOS 构建方式及各组件的许可声明。Android 的 JNI 和动态库配置不能直接作为 iOS 构建方案。
