# 进度与问题

## 2026-12-13 验证基线

首版离线收发已接入 0.1.0（1）。下列验证对应本轮工作树，环境限制见[技术上下文](techContext.md#受限环境中的验证经验)。

| 范围 | 已验证 | 尚未覆盖 |
| --- | --- | --- |
| [工程](../docs/tasks/archive/BUILD-001-project-initialization.md) | 模拟器 Debug 测试构建、未签名 iPhone Release 构建均独立通过。 | 签名安装、iOS 上运行测试。 |
| [相机与取景框](../docs/tasks/active/FEAT-002-camera-preview.md) | Debug 和 Release 产物均只声明正向竖屏。Mac 上取景框几何测试通过。 | 真机授权、横置和倒置时的竖屏显示、会话启停。 |
| [接收页交互](../docs/tasks/active/FEAT-009-receiver-interface.md) | 三种状态的深浅色布局已在 Mac 对照，暂停续收和导出关闭后同码重收测试通过。 | iPhone 实时取景、暂停与恢复、导出面板回调、动态字体和空闲误触。 |
| [右滑取消](../docs/tasks/active/FEAT-010-slide-to-cancel.md) | Figma 切图、深浅色布局、阈值和接收状态检查通过。Mac 模拟触摸验证了静止按下、松手复位及中断清理。 | 真机首次触摸响应、连续右滑、后台中断和重新识别。 |
| [设置与语言](../docs/tasks/active/FEAT-011-settings.md) | 28 种语言及切图已核对。Mac 上检查了偏好读写、入口禁用、侧滑阴影与文案切换。 | iPhone 边缘转场、重启恢复、返回后扫描和多语言人工校对。 |
| [接收](../docs/tasks/active/FEAT-006-receive-files.md) | 上游样本还原、拍摄样本分块、四种模式多帧重组和损坏输入验证通过。 | 真机飞行模式接收、保存及重试。 |
| [发送](../docs/tasks/active/FEAT-007-send-files.md) | 本地文件经显示帧还原。B 模式码字经参考版重组与解压后字节一致。 | 发送入口已按用户要求暂时停用，跨端联测搁置。 |

自动化测试在 Mac 独立编译运行。跨端验收按[文件一致性标准](productContext.md#接收成功的判据)执行。首版一次处理一个文件，发送固定为 B 模式。当前内存与协议限制见[技术上下文](techContext.md#编解码经验与限制)。

## 协作文档

[仓库指南](../docs/tasks/archive/DOCS-003-repository-guidelines.md)定义 Memory Bank 规则，[DOCS-005](../docs/tasks/archive/DOCS-005-initialize-memory-bank.md) 初始化六个核心文件。[任务台账](../docs/tasks/README.md)维护状态与验收历史。[文档导航](../docs/tasks/archive/DOCS-004-task-management.md)只用于工程浏览。[DOCS-012](../docs/tasks/archive/DOCS-012-bilingual-readme.md) 统一移植来源并补充中英文 README 和应用截图。
