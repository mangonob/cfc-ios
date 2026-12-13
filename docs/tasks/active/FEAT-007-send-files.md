# FEAT-007：离线选择文件并展示动态码

- 类型：常规
- 状态：阻塞
- 优先级：P1
- 负责人：Codex
- 创建日期：2026-12-13
- 更新日期：2026-12-13
- 需求来源：移植 [sz3/cfc v0.6.8](https://github.com/sz3/cfc/tree/v0.6.8) 的发送功能
- 关联提交 / PR：未记录

## 目标与范围

沿用纵向滑动切换，使用系统文件选择器和本地编码器发送文件。

## 验收标准

- [ ] 选择文件后生成可持续播放的模式 B 动态码，取消选择或退出发送可恢复扫描。
- [x] 用已知二进制数据验证多帧收发、文件名和字节一致性。
- [ ] 在真机上用 Android 参考端接收 iOS 展示的动态码并比对文件。

## 实施记录

- 2026-12-13 复用 [FEAT-006](FEAT-006-receive-files.md) 的原生协议实现，避免依赖缺失的网页资源。
- [扫描页](../../../cfc/Scanner/ScannerView.swift)上下滑动打开文件选择器，再次纵向滑动退出发送。[发送端](../../../cfc/Transfer/FileTransfer.swift)在后台读取单个文件并生成 B 模式画面，目标每秒 10 帧。进入非活跃状态时暂停。
- 2026-12-13 用户反馈空闲时误触发送窗口，要求暂时仅保留接收。由 [FEAT-009](FEAT-009-receiver-interface.md) 移除发送入口，保留本地编码器与发送组件。

## 验证记录

- 2026-12-13，0.1.0（1）工作树。Debug 测试包和 Release 构建通过，环境和限制见 [FEAT-006](FEAT-006-receive-files.md)。
- Mac 上的 [Swift Testing](../../../cfcTests/TransferCodecTests.swift) 从本地临时文件生成 CGImage，解码后比对文件名和扩展名，通过 FileWrapper 写入新文件并比对数据。另验证超过 64 MiB 的文件在编码前被拒绝。四种模式的本机多帧回环测试均通过。
- 另用本机临时程序将 B 模式画面读出的码字交给上游 v0.6.8 随附的 Reed–Solomon 封装、`fountain_decoder_stream`、`zstd_header_check` 和 `zstd_decompressor`。每四帧跳过一帧，0、3、55,000 和 384,000 字节的文件名及内容均一致。此验证使用 iOS 侧的图像读取器，未运行 Android App。

## 阻塞与依赖

按用户要求暂时停用。用户决定恢复后，需用 iPhone 和 Android 参考端验证文件选择、播放、返回扫描和文件一致性。

## 归档记录

未归档。

## 临时任务撤销方案

不适用。
