# decisions.md — 决定与否决日志

格式：`日期 · 决定 · 原因 · 替代方案/否决理由`。只追加，不删旧行。

- 2026-11-28 · iOS 全量 SwiftUI，去掉 JS/WebView · WebView 的 safe area / dvh 误差导致标题被压、底部死区，用户明确选择「全量 Swift，去掉 JS」 · 否决：继续修 CSS 补丁。
- 2026-11-28 · Core 保持 Foundation-only Swift · 可在 macOS 用 `swiftc` 编译测试，不依赖 UIKit / Keychain · 否决：把 Core 绑到 SwiftUI 生命周期。
- 2026-12-01 · 工程配置只在仓库根 · `miniprogramRoot: "miniprogram/"` 要求配置在根，移动后报 `app.json is not found` · 否决：在 `miniprogram/` 再放一份配置。
- 2026-12-01 · 首页/卡片采用 Apple HIG 控件尺寸 · 用户明确要求 · 否决：保留自定义小点击区。
- 2026-12-01 · 加固 Dynamic Type / 对比度 / 翻面入口 · 用户批准 ①②③ 一起做并装机对照 · 否决：只做理论审计不改代码。
- 2026-12-06 · `ios-v*` tag 触发云端构建，安装脚本从 tag 直连 Release 下载 · GitHub API 匿名限流导致静默复用旧包 · 否决：继续轮询 releases API。
- 2026-12-06 · 卡片正反面同时建模，翻转只改朝向 · 动画中途不重建内容，隐藏面可禁用 hit-test / VoiceOver · 否决：用 `if flip` 切换子树。
- 2026-12-06 · pstack 只取工程原则，不取视觉 token · `cursor/plugins/pstack` 没有色值/组件规范，照搬会破坏现有 HIG + WCAG 校准 · 否决：直接套用不存在的「pstack 设计系统」。
- 2026-12-06 · 把 pstack 作为 `plugins/pstack/` 原样 vendored 入库，固定 commit `ab87fbc` / 0.15.51 · 用户要求 codebase 增加这一套；纯文件入库跨工具可迁移、可审计，且不自动执行上游脚本 · 否决：git submodule（依赖外部仓库状态）或复制进 `skills/` 冒充本仓库自有 skill。
