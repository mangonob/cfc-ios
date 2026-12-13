# cfc iOS App

[English](README.md) · **简体中文**

用 iPhone 相机扫描另一块屏幕上的动态 cimbar 彩码，即可离线接收文件。cfc 在手机上解码并还原文件，传输过程无需联网、蓝牙或设备配对。

本项目移植自 Android 应用 CameraFileCopy（[sz3/cfc v0.6.8](https://github.com/sz3/cfc/tree/v0.6.8)）。当前 iOS 版仅开放文件接收。

<p align="center">
  <img src="docs/screenshots/receive-zh.png" width="280" alt="cfc 中文接收页正在扫描 B 模式动态码，显示接收进度、速度和预计完成时间">
</p>

## 接收文件

1. 在电脑或另一台设备上打开 [cimbar.org](https://cimbar.org/)，选择文件并保持动态码播放。
2. 在 iPhone 上打开 cfc，允许访问相机。竖持手机，让动态码的四个角标都进入取景框。应用会自动识别 `4C`、`Bu`、`Bm` 或 `B` 模式。
3. 保持对准，直到系统弹出保存窗口。此时先停止播放动态码，避免重复接收，再选择文件的保存位置。

点按「暂停接收」会保留进度和实时预览。点按「继续接收」即可恢复。要放弃本次接收，暂停后按住「×」，滑到最右端再松手。

### 文件大小限制

压缩数据连同文件名等元数据须小于 32 MiB，还原后的文件不能超过 64 MiB。进度条显示的是压缩后的传输量。

## 构建与测试

项目使用 Swift 6、SwiftUI 和 AVFoundation，支持运行 iOS 17 或更高版本的 iPhone。仓库已包含编解码所需的源码。

```sh
open cfc.xcodeproj
```

在 Xcode 中选择 `cfc` 方案。按 `⌘U` 运行单元测试。要测试相机接收，请在 **Signing & Capabilities** 中选择开发团队，设置可用的 Bundle ID，选择已连接的 iPhone 后按 `⌘R`。

## 上游项目

- [sz3/cfc](https://github.com/sz3/cfc) 提供了 Android 版 CameraFileCopy，是本项目的移植来源。
- [sz3/libcimbar](https://github.com/sz3/libcimbar) 实现了 cimbar 彩码的编解码和文件传输协议。iOS 版采用了 cfc v0.6.8 随附的部分源码。

## 开源许可

除另有声明外，本项目采用 [MIT 许可证](LICENSE)。libcimbar 源文件及其修改仍适用 MPL 2.0，其他第三方组件沿用各自的许可证。详见[第三方声明](cfc/ThirdPartyNotices.txt)。
