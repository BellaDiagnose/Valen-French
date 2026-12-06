---
name: dual-platform-ui-change
description: 同时修改 iOS 与微信小程序的 UI / 交互。当用户说「对齐更新小程序」「两端都改」「按 iOS 改小程序」「tab bar / 卡片 / 按钮样式修改」时使用。
---

# 双端 UI 改动

## 何时用

- 用户要求某个界面元素在 iOS 和小程序同时生效。
- 用户用一张截图指出 UI 问题，并要求「改掉」「对齐」。
- **不适用**：只改一端且明确说明不需要同步（例如纯 iOS 的真机 VoiceOver 验证）。

## 步骤

1. 读 `brain/taste.md`、`brain/decisions.md`，确认用户否决过的做法；再读本仓库 `AGENTS.md` 两端的本地规则。
2. 定位真源：iOS 看 `ios/ValenFrench/UI/Theme.swift`，小程序看 `miniprogram/pages/learning/learning.wxss` + `icons.wxss`。历史 HTML 原型只作参考，不改它。
3. 先写计划：列出两端各自要改的文件、交互映射、验证命令。跨文件改动等用户确认再动手。
4. 实现时保持语义一致，不复制平台实现：
   - iOS：SwiftUI 原生控件、44pt 点击区、SF Symbols、Dynamic Type / Reduce Motion / VoiceOver。
   - 小程序：`rpx` + `mask` 图标、`pointer-events` 控制隐藏面、`prefers-reduced-motion`。
5. 数据模型若新增字段（如 `cardFront/cardBack`），两端同源修改：`miniprogram/core/app.js` 与 `ios/ValenFrench/Core/LearningStore.swift`，并补两端断言。
6. 改完跑检查、生成预览、更新文档，最后在 `brain/decisions.md` 追加「为什么这样改、否决了什么」。

## 完成前检查

```bash
node --test tests/*.test.cjs
./tools/test-core.sh
node --check miniprogram/core/app.js
node --check miniprogram/pages/learning/learning.js
```

- Swift UI 改动额外做 `-parse-as-library -typecheck`（命令见 `ios/AGENTS.md`）。
- 小程序 UI 改动必须产出可见预览或截图对照；说明预览不等于微信真机。
- WXML 标签、WXSS 括号配平；新增图标必须在 `icons.wxss` 有对应 class。
- `README.md` / `ios/README.md` / `docs/IMPLEMENTATION.md` 中与之冲突的句子已改。

## 用户纠正过的错误

- WebView 套 HTML → 标题压状态栏、底部死区；用户明确要求全量 Swift，禁止复活。
- 小程序 tab bar 用旧胶囊、字符图标 → 改为贴底标准 tab + mask SVG 图标。
- 默写输入框被按钮压住 → `.recall-input` 固定高度、`flex-shrink:0`。
- 两端只改一端就宣称对齐 → 必须两端都有代码与验证。
- 修 bug 时加兼容垫片 → 用户要求干净实现，旧数据迁移是例外且只做一次。
