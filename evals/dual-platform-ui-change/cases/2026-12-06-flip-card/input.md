# Case: 2026-12-06 卡片翻转 + 知识切换

## 用户原话

> 卡片翻转需要一个动态效果，显示知识切换，然后根据 https://github.com/cursor/plugins/tree/main/pstack 来更新设计

## 上下文

- 当前仓库：`Valen-French`，iOS 0.9.4 build 9 已装机，小程序与 iOS 双端同步。
- iOS 卡面在 `ios/ValenFrench/UI/CardPaneView.swift`，模型在 `Core/LearningStore.swift`。
- 小程序卡面在 `miniprogram/pages/learning/learning.{wxml,wxss}`，模型在 `core/app.js`。
- `pstack` 是 Cursor 的工程原则插件，不含视觉设计 token。

## 任务边界

- 两端都要有翻转动效与当前知识面标识。
- 尊重 Reduce Motion，隐藏面不能被误触或被 VoiceOver 重复朗读。
- 更新相关文档与测试，给出验证结果。

## 输入文件

- `README.md`、`ios/README.md`、`docs/IMPLEMENTATION.md`
- `brain/taste.md`、`brain/decisions.md`
