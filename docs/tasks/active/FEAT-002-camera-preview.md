# FEAT-002：相机授权、横屏预览与取景框

- 类型：常规
- 状态：阻塞
- 优先级：P1
- 负责人：Codex
- 创建日期：2026-12-13
- 更新日期：2026-12-13
- 需求来源：cfc iOS App 初始化阶段已实现的相机功能，见 [BUILD-001](../archive/BUILD-001-project-initialization.md)
- 关联提交 / PR：未记录

## 目标与范围

验证扫描页上的后置相机、取景框和相机会话生命周期。此项不覆盖 cimbar 解码或文件保存。

## 验收标准

- [x] 不同屏幕尺寸下取景框居中、保持正方形，中央区域无遮挡。
- [ ] 首次允许相机访问后出现实时预览。拒绝后能打开设置，授权返回后恢复预览。
- [ ] 在 iPhone 两个横屏方向切换时画面方向正确，取景框始终居中。
- [ ] 进入后台停止采集，返回前台后恢复实时预览。

## 实施记录

- 2026-12-13 [CameraSession](../../../cfc/Camera/CameraSession.swift) 管理权限与采集，[CameraPreview](../../../cfc/Camera/CameraPreview.swift) 校正预览方向，[ScannerView](../../../cfc/Scanner/ScannerView.swift) 按应用状态启停相机并显示[取景框](../../../cfc/Scanner/ScanGuide.swift)。

## 验证记录

- 2026-12-13 初始化版本的 [ScanGuideTests](../../../cfcTests/ScanGuideTests.swift) 在 macOS 主机上运行，两项通过，其中居中测试覆盖三组尺寸。iOS 测试包编译通过，未在模拟器或真机执行。尚无真机相机验收记录。

## 阻塞与依赖

需可安装当前构建的 iPhone。具备真机环境后按未勾选项复测，记录设备型号、iOS 版本、构建版本、授权状态和结果。

## 归档记录

未归档。

## 临时任务撤销方案

不适用。
