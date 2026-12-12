# 进度与问题

## 验证基线

2026-12-13 从 Git 导出 `038b75b` 到独立目录复核，版本为 0.1.0（1），不含本地 Android 参考工程。下列结果仅对应本次复核的代码和[验证环境](techContext.md#受限环境中的验证经验)。

| 范围 | 已验证 | 尚未覆盖 |
| --- | --- | --- |
| [工程初始化](../docs/tasks/archive/BUILD-001-project-initialization.md) | 模拟器 Debug 测试构建和未签名 iPhone Release 构建通过。 | 签名安装、模拟器内执行测试。 |
| [相机与取景框](../docs/tasks/active/FEAT-002-camera-preview.md) | 在 Mac 单独编译取景框及[原测试](../cfcTests/ScanGuideTests.swift)，两项 Swift Testing 测试通过，居中与比例测试覆盖三组尺寸。 | 相机权限、预览方向和会话恢复待真机验收。 |

## 协作文档

[仓库指南](../docs/tasks/archive/DOCS-003-repository-guidelines.md)先定义了 Memory Bank 规则，[DOCS-005](../docs/tasks/archive/DOCS-005-initialize-memory-bank.md) 在此基础上初始化六个核心文件。[任务台账](../docs/tasks/README.md)独立维护状态和验收历史。[文档导航](../docs/tasks/archive/DOCS-004-task-management.md)只用于工程浏览，复核的应用和测试包中未发现 Markdown 或补丁。

## 尚未移植

- **接收**　已具备相机预览基础，尚未接入图像帧解码、模式探测与锁定、传输进度、文件还原及导出。尚无[离线接收与文件一致性](productContext.md#接收成功的判据)的端到端证据。
- **发送**　文件选择、编码和动态码展示尚未接入。参考副本缺少发送页面资源，详见[依赖核查](techContext.md#本地参考副本)。

上述缺口来自移植目标对照，尚未排期。开始具体工作前按验收目标查重建档。
