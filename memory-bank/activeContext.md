# 当前上下文

## 2026-12-13 交接

首版离线收发及固定正向竖屏已在 `461a465` 接入，协议以 [sz3/cfc v0.6.8](https://github.com/sz3/cfc/tree/v0.6.8) 随附的 libcimbar 为准。已按用户要求设置[应用图标和纯黑启动屏](../docs/tasks/archive/DESIGN-008-app-icon-launch-screen.md)。当前状态见[任务索引](../docs/tasks/README.md)和[进度](progress.md)。

已按用户提供的 Figma 稿重构接收页。后续用户要求暂停保持实时预览，关闭导出窗口后自动重收，并因误触暂时停用发送。[FEAT-009](../docs/tasks/active/FEAT-009-receiver-interface.md) 待真机验证取景、暂停续收、保存与取消后的同码重收，以及大字号滚动。

[FEAT-010](../docs/tasks/active/FEAT-010-slide-to-cancel.md) 已接入暂停后按住并右滑取消，使用 Figma 直接导出的关闭和右滑切图。用户反馈零距离拖动手势仍有延迟，现由取消按钮直接处理按下事件。主按钮宽度过渡与滑动条淡入淡出分别控制，待真机验证图文居中、首次触摸响应、松手复位和重新接收。

## 接续工作

[设置与应用语言](../docs/tasks/active/FEAT-011-settings.md)已接入。按用户反馈同步设置与模式按钮的禁用条件，补充侧滑阴影并取消语言切换时的文字淡入淡出。待真机复测入口状态、转场、偏好重启恢复及返回后重新扫描。

当前缺少 iPhone 和 Android 对端实测，以下验收仍待完成。设备可用后记录机型、系统、构建版本、权限和结果。

1. [FEAT-002](../docs/tasks/active/FEAT-002-camera-preview.md) 横置及倒置设备，确认接收界面和预览保持竖屏，再检查授权恢复和前后台切换。
2. [FEAT-006](../docs/tasks/active/FEAT-006-receive-files.md) 在飞行模式下扫描已知文件，验证模式识别、进度、取消导出和重试，逐字节比对系统导出的文件。
3. [FEAT-007](../docs/tasks/active/FEAT-007-send-files.md) 当前仅保留发送实现和回环测试，待用户要求恢复入口后再做跨端发送验收。

## 命名

「cfc iOS App」是项目名称。当前应用显示名为 `cfc`。
