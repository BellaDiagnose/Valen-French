# ios/AGENTS.md — iOS 本地规则

适用目录：`ios/`。通用规则见仓库根 `AGENTS.md` 和 `brain/AGENTS.md`。

## 不可改

- `ValenFrench.xcodeproj/project.pbxproj` 是生成物；增删 Swift 文件后跑 `python3 tools/gen-xcodeproj.py`，不要手改。版本号在同脚本顶部 `MARKETING_VERSION` / `BUILD_NUMBER`。
- `ValenFrench/Resources/Data.json` 是导出物；改数据请改 `miniprogram/core/{words,science}.js` 后跑 `node tools/export-data.cjs`。
- `Tools/.coach-key` 是本机 Hy4 Key，已 gitignore；不进仓库、不进 CI、不进聊天。

## 验证

```bash
./tools/test-core.sh                  # 数据同源 + 115 项内核/状态机断言
WORK="${TMPDIR:-/tmp}/valen-swift-root"
xcrun swiftc -resource-dir "$WORK/usr/lib/swift" -parse-as-library -typecheck \
  ios/ValenFrench/Core/*.swift ios/ValenFrench/Services/*.swift \
  ios/ValenFrench/UI/*.swift ios/ValenFrench/App/*.swift
```

`$WORK` 由 `test-core.sh` 创建（去重 CommandLineTools 的 module map 冲突）；先跑一次再 typecheck。本机没有 `iphoneos` SDK，真正编译走 `.github/workflows/ios-ipa.yml`。

## UI 约束

- 只用 SwiftUI；禁止重新引入 WKWebView / 内置 HTML / JS 运行时。
- `body` 只读取 `LearningStore.screen` 快照，不在 View 内改状态。
- 控件点击区 ≥44pt；tab bar 49pt + 安全区；SF Symbols 优先。
- 支持 Dynamic Type 到 AX3、VoiceOver、`@Environment(\.accessibilityReduceMotion)`；隐藏卡片面禁用 hit-test 与 accessibility。
- 颜色 / 字号集中到 `UI/Theme.swift`，不要在 View 里写裸色值。

## 装机

改了 UI 或内核后：

1. 更新 `tools/gen-xcodeproj.py` 的版本号并重新生成工程。
2. 跑通上面的测试与 typecheck。
3. 问用户确认后打 `ios-vX.Y.Z` tag，等 Actions 产出 unsigned ipa。
4. `./ios/Tools/install_iphone.sh`（脚本从 tag 直连下载，避免 API 限流）；确认设备上的版本号。
