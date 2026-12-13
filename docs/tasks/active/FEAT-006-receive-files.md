# FEAT-006：扫描动态码并导出接收文件

- 类型：常规
- 状态：阻塞
- 优先级：P1
- 负责人：Codex
- 创建日期：2026-12-13
- 更新日期：2026-12-13
- 需求来源：用户要求移植 [sz3/cfc v0.6.8](https://github.com/sz3/cfc/tree/v0.6.8)，提供 sz3/libcimbar 作为参考
- 关联提交 / PR：未记录

## 目标与范围

从相机帧识别模式并恢复本地文件。复用上游协议，接入 Swift 6 和原生 Xcode 工程，确保 iOS 端可以独立构建。

## 验收标准

- [x] 能识别上游样本，验证多帧重组、重复帧、损坏帧及待导出的文件名和字节。
- [ ] 相机支持自动探测、锁定和重置，显示实际进度，文件还原后才调用系统导出。
- [x] 仅使用本仓库的源码即可构建 iOS 工程。
- [ ] iPhone 飞行模式下接收外部发送端的已知文件，导出后逐字节一致。

## 实施记录

- 2026-12-13 以 Android 0.6.8 所附 [libcimbar](https://github.com/sz3/libcimbar) 为基准，提取所需协议代码、libcorrect、Wirehair 和 Zstandard。调整定位器、整型边界和初始化方式，保留[第三方声明](../../../cfc/ThirdPartyNotices.txt)。[图像读取器](../../../cfc/Codec/FrameReader.cpp)直接处理 BGRA，按定位点和格间暗线校正画面。
- [相机帧](../../../cfc/Camera/CameraFrames.swift)在独立串行队列处理。接入四模式识别、分块纠错与去重、进度、文件还原及[系统导出](../../../cfc/Scanner/ScannerView.swift)。与[发送任务](FEAT-007-send-files.md)共用原生编解码层。

## 验证记录

- 2026-12-13，0.1.0（1）工作树。Xcode 27.1 通用模拟器 Debug 测试构建通过。将 iOS 工程单独复制到独立目录后，未签名 iPhone Release 构建通过。模拟器服务不可用，未执行 iOS 测试。
- 在 Mac 独立运行 Swift Testing 的 [收发测试](../../../cfcTests/TransferCodecTests.swift)和取景框测试，9 项全部通过。覆盖四种模式、模式锁定、空文件、漏帧和重复帧、损坏输入、旋转与行填充、文件名及本地导出内容。
- 使用 [v0.6 样本](https://github.com/sz3/cimbar-samples/tree/v0.6)做本机验证。`b/4cecc30f.png` 还原出 7,538 字节 JPEG，长度与参考测试一致，SHA-256 为 `a0310e43fc6560dd6701fcb474d89244a0ce8b3730fb06dbd35e2566b250c3e5`。将码图缩放到 590 至 1,024 像素的七种尺寸并置入 1080p 帧，均可还原。
- 4C 的 `6bit/4color_ecc30_fountain_0.png`、`6bit/4_30_f0_627.jpg` 和 B 的 `b/ex2434.jpg` 分别读出 10/10、6/10 和 12/12 个分块。仅验证单帧，未据此判定整文件传输成功。
- 对图像读取、定位、接收和发送的 C++ 源文件启用 AddressSanitizer 和 UndefinedBehaviorSanitizer，运行上述样本和四模式收发比对，未报告错误。未对所有第三方库插桩。

## 阻塞与依赖

缺少可测的 iPhone，关联 [FEAT-002](FEAT-002-camera-preview.md)。记录机型、iOS、权限和构建版本。在飞行模式下从外部发送端接收已知文件，检查模式切换、进度、系统导出、取消及重试，再比对导出文件。

## 归档记录

未归档。

## 临时任务撤销方案

不适用。
