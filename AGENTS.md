# AGENTS.md — BELLA 助手 / Valen-French

这是本仓库给 coding agent 的入口文件。开始任何非平凡任务前，按这个顺序读取：

1. `brain/AGENTS.md`：通用工作规则、记忆读写与自治边界。
2. `brain/me.md`、`brain/voice.md`、`brain/facts.md`、`brain/taste.md`：用户偏好、表达风格、事实与审美标准。
3. `brain/projects/valen-french.md`：项目目标、当前状态、已否决方案。
4. 修改目录的本地规则：`ios/AGENTS.md` 或 `miniprogram/AGENTS.md`。
5. `LINT.md`：源码零注释与空白规范；所有代码改动前先读。
6. 若任务重复出现，先查 `skills/`，再查 `evals/`。
7. 涉及工程流程 / 原则时，查 [`plugins/pstack/README.local.md`](plugins/pstack/README.local.md)：这是 vendored 的 **工程流程与原则插件**，不是视觉设计规范。

## 项目一屏

- 产品：BELLA 助手，法语复习 + 七/八年级生物 + 八年级化学；面向用户本人日常背诵。
- 数据唯一真源：`miniprogram/core/words.js`、`science.js`。iOS 的 `Resources/Data.json` 是生成物，禁止手改；改动后跑 `node tools/export-data.cjs`。
- iOS：纯 SwiftUI，无 WKWebView / 无内置 HTML / 无 JS 运行时；`Core/` 是 Foundation-only Swift。
- 小程序：唯一注册页 `pages/learning/learning`；工程配置在仓库根，不在 `miniprogram/`。
- 两端视觉与交互对齐，但保留平台差异；样式真源是 `ios/ValenFrench/UI/Theme.swift` 和 `miniprogram/pages/learning/learning.wxss`，历史 HTML 原型只作参考。
- `plugins/pstack/` 是原样入库的 third-party 工程流程/原则插件（MIT，固定 commit `ab87fbc`）；本地 `AGENTS.md` / `brain/` 规则优先于它，它不提供视觉 token。
- 沟通语言：中文为主，技术术语、代码、路径保留英文。

## 任务简报格式

对用户给的模糊需求，先在心里补全这五项；信息缺口超过两项时，开始前最多问 5 个问题：

- **Goal**：要什么，为什么要。
- **Context**：给谁用，已有代码/文件是什么。
- **Done looks like**：具体产物、格式、验证方式。
- **Avoid**：用户已否决过的做法（见 `brain/decisions.md`、`brain/taste.md`）。
- **Check your work**：提交前跑什么测试、看什么预览。

大改动先给简短计划并等确认；用户说「分析 → 修改 → 设备上验证」时严格按阶段推进，不跳阶段。

## 常用命令

```bash
python3 tools/lint.py                  # 源码零注释 / 空白 / JS / Python 语法
python3 tools/lint.py --swift          # 追加 Swift 全量 typecheck
node --test tests/*.test.cjs           # 小程序内核 / 配置 / 行为
./tools/test-core.sh                   # Data.json 同源校验 + 115 项 Swift 断言
node tools/export-data.cjs --check     # 只校验数据是否同源
python3 tools/gen-xcodeproj.py         # 增删 Swift 文件后重新生成 pbxproj
npx astur-mobile test --config=playwright.config.mjs --list  # 列出 iOS UI 用例（无需 Xcode）
```

Swift 全量 typecheck 的精确命令见 `ios/AGENTS.md`。CI：push/PR 跑 `learning-checks.yml`，iOS 相关改动跑 `ios-ui-tests.yml`（macOS runner + Astur + 模拟器），`ios-v*` tag 触发 `ios-ipa.yml` 产出 unsigned ipa。Playwright 只驱动浏览器，原生 SwiftUI 控制由 Astur（Playwright Test API + XCUITest）完成；本机无 Xcode，UI 用例只能在 CI 跑。

## 自治边界

**可自主做**：读取仓库、在本地改文件、跑测试与预览、追加 `brain/inbox.md`、写 `handoff.md`、在改动前先做只读排查。

**必须先问**：`git commit` / `push` / 打 tag / 触发 Release、真机安装、改数据真源、删除文件、改凭据或 Key、任何不可逆或花钱的操作。

**禁止**：把 Key / Token 写进仓库或聊天；手改 `Data.json` / `project.pbxproj`；把 WebView 或兼容垫片重新引入；只改一端就宣称两端对齐。

## Definition of done

- `python3 tools/lint.py` 0 issue，源码无注释、空白规范统一。
- 相关测试全绿：`node --test tests/*.test.cjs`、涉及 Swift 时 `./tools/test-core.sh`。
- 涉及 UI：两端都改，附预览或真机对照说明；AX / Reduce Motion 不回退。
- 文档同步：`README.md` / `ios/README.md` / `docs/IMPLEMENTATION.md` 中与行为不符的句子要改。
- 结束时更新记忆：新决定写 `brain/decisions.md`，新事实写 `brain/facts.md`，未完成事项写 `brain/handoff.md`；每条带日期。

完整架构与角色分工见 `docs/AGENT-ARCHITECTURE.md`。
