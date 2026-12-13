# 当前上下文

## 2026-12-13 交接

首版离线收发及固定正向竖屏已在 `461a465` 接入，协议以 Android 0.6.8 所附版本为准。已按用户要求设置[应用图标和纯黑启动屏](../docs/tasks/archive/DESIGN-008-app-icon-launch-screen.md)。仓库指南中的横屏描述和早期移植进度已过时，当前状态见[任务索引](../docs/tasks/README.md)和[进度](progress.md)。

## 接续工作

当前缺少 iPhone 和 Android 对端实测，以下验收仍待完成。设备可用后记录机型、系统、构建版本、权限和结果。

1. [FEAT-002](../docs/tasks/active/FEAT-002-camera-preview.md) 横置及倒置设备，确认收发界面和预览保持竖屏，再检查授权恢复和前后台切换。
2. [FEAT-006](../docs/tasks/active/FEAT-006-receive-files.md) 在飞行模式下扫描已知文件，验证模式识别、进度、取消导出和重试，逐字节比对系统导出的文件。
3. [FEAT-007](../docs/tasks/active/FEAT-007-send-files.md) 在 iPhone 上选取文件，使用 Android 参考端扫描并比对结果，再检查返回扫描和恢复采集。

## 命名

「cfc iOS App」是项目名称。当前应用显示名为 `cfc`。
