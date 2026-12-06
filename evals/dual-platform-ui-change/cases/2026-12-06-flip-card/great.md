# 参考结果：2026-12-06 卡片翻转

> 状态：2026-12-06  provisional golden。来自本次已实现并验证的结果，用户尚未正式确认；确认后把本行改成 confirmed。

## 模型层

- `LearningStore.Screen` 新增 `cardFront / cardBack / cardFaceLabel`；正反两面同时建模，翻转只改朝向。`card` 仍指向当前可见面，兼容原状态机。
- 小程序 `core/app.js` 同步输出同样三个字段。
- 标签：法语 `词汇 · 记忆` ↔ `例句 · 用法`；科学 `知识点 · 记忆` ↔ `英文 · 补充`。

## 表现层

- iOS：3D `rotation3DEffect`、360ms ease-in-out、perspective 0.7；`accessibilityReduceMotion` 开启时直接换面；隐藏面 `allowsHitTesting(false)` + `accessibilityHidden(true)`。
- 小程序：`flip-scene + rotateY + backface-visibility`；隐藏面 `pointer-events:none`；`prefers-reduced-motion` 下取消动画。
- 模块切换重置翻转状态，两端一致。

## 文档与验证

- 更新 `README.md` / `ios/README.md` / `docs/IMPLEMENTATION.md`，明确 pstack 只提供工程原则，不提供视觉 token。
- Swift typecheck 通过；Swift 115/115；Node 12/12；WXML/WXSS 配平通过。
- 预览：`/tmp/mp/flip-preview.png`。
- 交付说明里明确「尚未 commit」「装机对照待做」。
