# 技术上下文

## 基线与约束

用户指定 Swift 6、原生 Xcode Project 和固定正向竖屏。工程采用 SwiftUI、AVFoundation 和 Swift Testing，面向 iOS 17 及以上的 iPhone。复核环境为 Apple Silicon、macOS 27.0.1、Xcode 27.1、Swift 6.4 编译器。该组合是实测环境，尚未验证最低 Xcode 版本。

常规入口见[构建与运行](../AGENTS.md#构建与运行)。真机前核对签名和 Bundle ID。`038b75b` 仍使用示例标识符，未签名构建不能证明可安装或相机可用。

## 受限环境中的验证经验

| 现象与条件 | 已验证的处理及边界 |
| --- | --- |
| 受限命令行环境中，Swift 宏插件启动时出现 `sandbox_apply: Operation not permitted`，随后报宏实现缺失。 | 在该环境的单次构建命令中为 Swift 编译器加 `-Xfrontend -disable-sandbox` 后构建通过。此参数未写入工程，普通 Xcode 构建无需照搬。 |
| `simctl` 无法连接 CoreSimulatorService。 | 通用模拟器目标仍可执行 `build-for-testing`。在 Mac 单独编译编解码层、文件处理和取景框后可运行 Swift Testing，无法覆盖 iOS 生命周期、系统文件面板或实机相机。 |

## 上游版本与依赖

按用户要求，项目默认采用 [MIT 许可证](../LICENSE)。libcimbar 源文件及其修改仍适用 MPL 2.0，第三方组件沿用各自的许可证。范围见 [DOCS-013](../docs/tasks/archive/DOCS-013-mit-license.md)。

移植基准是 [sz3/cfc v0.6.8](https://github.com/sz3/cfc/tree/v0.6.8)。iOS 采用原生编解码，构建时无需 Android 工程、发送页的 WASM 资源、OpenCV 或 JNI。

[Vendor](../cfc/Codec/Vendor/) 选用该版本随附的 [libcimbar 源码](https://github.com/sz3/cfc/tree/v0.6.8/app/src/cpp/libcimbar/src)中 `lib` 和 `third_party_lib` 的部分文件，直接编译 C 和 C++17。对照 [sz3/libcimbar](https://github.com/sz3/libcimbar) 更新时，核对定位器、Wirehair 初始化、位宽和长度检查的本地修改，保留[第三方声明](../cfc/ThirdPartyNotices.txt)并复测已有样本。

## 编解码经验与限制

- 只做四角透视校正时，两张上游拍摄样本都无法还原完整分块。利用格间暗线校正局部偏移后可读出分块。小文件补齐产生的重复图案可能被误识别为第四个角，需结合标记大小和预测位置筛选。样本边界见 [FEAT-006](../docs/tasks/active/FEAT-006-receive-files.md)。
- 协议的长度字段为 25 位，压缩流连同文件名等元数据须小于 32 MiB。首版整文件在内存中处理，暂将原文件和解压结果限制为 64 MiB。此上限是当前实现选择，设备峰值内存和持续帧率尚未实测。
