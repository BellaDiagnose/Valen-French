# handoff.md — 会话交接

> 换会话前更新，控制在 1 页。新会话先读这里，再看 `AGENTS.md`。

## 2026-12-06 当前交接

**已决定**

- 卡片翻转：正反面同时建模，3D 翻转 360ms；两端同构；Reduce Motion 直接换面。
- pstack 只作为工程原则来源，不提供视觉 token。
- 源码零注释：规则固化在 `LINT.md` + `tools/lint.py`，例外只能登记到 `LINT.md`，不能写在代码行间。
- 本次新增 agent 体系：根 `AGENTS.md` + `brain/` + `skills/` + `evals/` + `briefs/` + `docs/AGENT-ARCHITECTURE.md`。

**已完成**

- 卡片翻转相关代码与文档已改；Swift typecheck、Swift 115 项断言、Node 12 项断言、WXML/WXSS 配平检查均通过。
- `/tmp/mp/flip-preview.png` 已生成并检查。
- 2026-12-06 agent 体系文件校验：24 个 Markdown 文件链接 0 broken；`node --test tests/*.test.cjs` 12/12；`./tools/test-core.sh` 通过；当前 39 个文件变更/新增均未 commit。
- 2026-12-06 `plugins/pstack/` 已 vendored：643 个上游文件 + `README.local.md` 原样入库，固定 commit `ab87fbc` / 0.15.51 / MIT；`diff -rq` 与上游 0 差异；26 个本地 Markdown 链接 0 broken；测试仍全绿。
- 2026-12-06 新增 `LINT.md` 与 `tools/lint.py`，扫描 78 个文件，删除 297 处源码注释（34 个文件含注释）；`lint --swift`、Node 12/12、Swift 115 项断言均通过；CI 已加 lint step。
- 2026-12-06 08ce3b1 已提交（719 files changed），工作区当时 clean。
- 2026-12-06 原则速查（subtract-before-you-add / minimize-reader-load / prove-it-works）：`Screen.card` 从 4 个 card 字段中的冗余存储字段改为计算属性 `{ flip ? cardBack : cardFront }`，删掉 `rebuild()` 同步赋值，UI 与 3 个消费者零改动；`tools/lint.py --swift` 从 `-frontend -parse` 升级为 `-parse-as-library -typecheck`（排除 Tests），并用临时类型错误文件证明门禁真的会失败。回归：lint 0 issue、Swift typecheck 0 issue、Node 12/12、Swift 62+53 项、数据同源、26 链接 0 broken。
- 2026-12-06 iOS UI 测试：Playwright 官方无法控制原生 SwiftUI，选 Astur（Playwright Test API + XCUITest，免 Appium），走 CI 云端模拟器路线（本机无 Xcode）。新增 `e2e/ios/` 6 个用例、`playwright.config.mjs`、`package.json`、`ios-ui-tests.yml`；`.mjs` 保持 ESM 且不污染 CommonJS 的 `.js`（`package.json` 不能写 `type: module`，否则 miniprogram/server 的 require 全挂）。本机 `astur test --list` 收集 6/6；真实交互待首次 CI 跑通确认。

**未完成 / 下一步**

- 原则速查改动已提交：4803bfb（5 files），commit 后重跑 lint/typecheck/Node/Swift/数据/链接全绿；main 领先 origin/main 1 commit，未 push。
- iOS UI 测试 12 个文件改动未 commit；首次 push/PR 触发 `ios-ui-tests.yml` 后需看 CI 结果，locator 可能按真实 XCUITest 树微调。
- 装机对照尚未做；若用户要求，走 `ios-v0.9.5` tag → Actions → `./ios/Tools/install_iphone.sh`。
- `brain/me.md` / `facts.md` 中标「待确认」的条目需要用户校正。

**关键文件**

- `ios/ValenFrench/Core/LearningStore.swift`（`cardFront` / `cardBack` / `cardFaceLabel`）
- `ios/ValenFrench/UI/CardPaneView.swift`（翻转动画）
- `miniprogram/core/app.js`、`pages/learning/learning.{wxml,wxss}`
- `docs/AGENT-ARCHITECTURE.md`（agent 架构总览）

**试过但失败**

- `WebFetch` 直取 x.com 与全文镜像失败（本地 fallback 被禁用）；改用 `curl` 下载镜像 HTML 后离线解析出全文。
- `cdn.syndication.twimg.com/tweet-result?id=...` 返回 `{}`，无法取到推文原文。
