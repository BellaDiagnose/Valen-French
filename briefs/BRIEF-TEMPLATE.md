# Brief template

复制本文件到 `briefs/today/` 或 `briefs/backlog/`，再填写。写完先读一遍：把一个没有上下文的实习生放进来，他能不能只靠这页做对？

```text
Goal: [要什么，为什么重要]
Context: [给谁用，已有代码/文件，先读哪些文件]
Done looks like: [精确产物、格式、长度、验证命令]
Avoid: [已经试过但失败的做法；用户否决过的方案]
Check your work: [提交前跑什么测试、看什么预览、怎么判定通过]
Before you start, ask me up to five questions about anything unclear.
```

## 填写示例

```text
Goal: 把卡片翻转做成两端一致的 3D 动效，并显示当前知识面；pstack 只作为工程原则来源。
Context: iOS 看 Core/LearningStore.swift 与 UI/CardPaneView.swift；小程序看 core/app.js 与 pages/learning/learning.{wxml,wxss,wxss}。先读 brain/taste.md、brain/decisions.md。
Done looks like: 两端正反两面同时建模；360ms 翻转；Reduce Motion 降级；卡头显示知识面；文档与测试更新。
Avoid: WebView / 内置 HTML；照搬 pstack 色值；if flip 切子树导致动画中重建；只改一端。
Check your work: node --test tests/*.test.cjs；./tools/test-core.sh；Swift typecheck；生成小程序预览截图。
Before you start, ask me up to five questions about anything unclear.
```

> 大任务追加一句：先给计划，我确认后再改代码。
