# projects/valen-french.md — BELLA 助手

状态：2026-12-06 活跃开发；iOS 0.9.4 build 9 已装机，小程序与 iOS 双端同步推进。

## 目标

一个给 Valen 自己用的背诵助手：法语（En Avant / 简明法语）+ 生物 7/8 年级 + 化学 8 年级；记忆曲线排卡、默写、自测、变位/公式、复习计划。

## 结构真源

| 层 | 真源 | 生成物 / 禁止 |
| --- | --- | --- |
| 词库 / 科学数据 | `miniprogram/core/words.js`、`science.js` | `ios/ValenFrench/Resources/Data.json` 由脚本导出，禁止手改 |
| 学习内核 | `miniprogram/core/*.js` ↔ `ios/ValenFrench/Core/*.swift` | 两端算法等价，改一端要同步另一端 |
| 样式 | `Theme.swift`、`learning.wxss` | 历史 HTML 原型只作参考 |
| 工程文件 | 文件树 + `tools/gen-xcodeproj.py` | `project.pbxproj` 禁止手改 |
| 小程序配置 | 仓库根 `project.config.json` | `miniprogram/` 下不放配置 |

## 已落地

- iOS 纯 SwiftUI；小程序单页；两端同源数据、四模块记忆档案隔离。
- SRS 阶段 1/2/4/7/15/30/60 天，答错归零；断更热身；今日方案与 Hy4 分析。
- HIG / Dynamic Type / WCAG AA / Reduce Motion 约束。
- 卡片 3D 翻转 + 正反面同时建模 + 知识切换标签。
- 云端构建 unsigned ipa，本机 `install_iphone.sh` 签名安装。

## 当前风险

- 真机上的语音质量、VoiceOver 与 Reduce Motion 行为只能装机验证，本地 typecheck 证明不了。
- 小程序预览是 Chrome headless 近似，不等于微信开发者工具渲染。
- 模型 Key 只在 `ios/Tools/.coach-key`（gitignore）与小程序内存里；任何仓库写入都是事故。

## 下一步候选

- 卡片翻转装机对照（iOS 0.9.5）。
- 把「双端 UI 改动」流程跑进 eval，验证 skill 是否真的可复用。
- ~~清理 `.gitignore` 与 README 对 `project.private.config.json` 的表述差异。~~ 2026-12-06 已核实：`.gitignore:17` 已包含，README 描述正确，无需处理。
