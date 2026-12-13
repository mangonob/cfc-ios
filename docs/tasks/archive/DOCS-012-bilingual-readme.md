# DOCS-012：统一上游来源并编写中英文 README

- 类型：常规
- 状态：已完成
- 优先级：P1
- 负责人：Codex
- 创建日期：2026-12-13
- 更新日期：2026-12-13
- 需求来源：用户指定 sz3/cfc v0.6.8 为移植来源，提供中英文接收页截图并要求编写双语 README
- 关联提交 / PR：未记录

## 目标与范围

统一仓库文档中的移植来源，向用户介绍如何接收文件，向开发者说明构建入口。保留既有验证结论，不改动应用逻辑。

## 验收标准

- [x] 移植说明指向 [sz3/cfc v0.6.8](https://github.com/sz3/cfc/tree/v0.6.8)，不再引用本地参考路径。
- [x] 两份 README 可互相跳转，分别展示对应语言的原始截图，引用 sz3/cfc 和 sz3/libcimbar。
- [x] 相对链接、图片和构建说明经过核对，应用、测试及工程配置保持不变。

## 实施记录

- 2026-12-13 核对上游版本、工程配置、当前接收流程和用户提供的截图。
- 2026-12-13 更新仓库指南、任务记录和 Memory Bank 中的来源说明。按用户补充的 GitHub 兼容要求，选择 [README.md](../../../README.md) 作为英文入口，[README.zh-CN.md](../../../README.zh-CN.md) 作为简体中文译本，采用[相对链接和图片路径](https://docs.github.com/zh/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-readmes)。

## 验证记录

- 2026-12-13 核对上游标签的 [versionName](https://github.com/sz3/cfc/blob/v0.6.8/app/build.gradle) 为 0.6.8。检查 Markdown 链接、标题锚点和旧路径，使用 cmark-gfm 渲染两份 README，确认语言互链、上游链接和图片路径正确。两张[截图](../../screenshots/)与原图逐字节一致。
- 2026-12-13 对照共享方案、部署目标和源码核对构建与接收说明。Git 差异检查通过，应用、测试、工程配置和忽略规则无变化。本次未重新构建、运行单元测试或进行真机验收。

## 阻塞与依赖

无。

## 归档记录

2026-12-13 双语文档与移植来源核对完成，归档。

## 临时任务撤销方案

不适用。
