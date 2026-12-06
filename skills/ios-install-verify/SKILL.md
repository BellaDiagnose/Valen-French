---
name: ios-install-verify
description: 打 iOS tag、云端构建 unsigned ipa、本机签名装机并核对版本。当用户说「装机」「build 9 / 0.9.5」「tag 一下」「没有 Xcode 怎么编译」时使用。
---

# iOS 构建与装机验证

## 何时用

- iOS 代码改动后需要在真机对照。
- 用户要求打版本 tag、触发 Actions、把包装到 iPhone。
- **不适用**：只做本地 Swift typecheck 或内核断言（跑 `./tools/test-core.sh` 即可）。

## 步骤

1. 读 `ios/AGENTS.md`。确认改动文件是否需要重跑 `python3 tools/gen-xcodeproj.py`；需要时先更新脚本顶部 `MARKETING_VERSION` / `BUILD_NUMBER`。
2. 本地验证：
   ```bash
   node --test tests/*.test.cjs
   ./tools/test-core.sh
   WORK="${TMPDIR:-/tmp}/valen-swift-root"
   xcrun swiftc -resource-dir "$WORK/usr/lib/swift" -parse-as-library -typecheck \
     ios/ValenFrench/Core/*.swift ios/ValenFrench/Services/*.swift \
     ios/ValenFrench/UI/*.swift ios/ValenFrench/App/*.swift
   ```
3. 把验证结果给用户看。**打 tag / push / 触发 Release / 装机前先得到明确确认**。
4. 确认后打 `ios-vX.Y.Z` tag 并 push；`.github/workflows/ios-ipa.yml` 自动产出 unsigned ipa 并挂到 Release。
5. 等在 Actions 里看到构建成功，再跑 `./ios/Tools/install_iphone.sh`（可传 UDID）。脚本从 git tag 直连下载，避免 GitHub API 限流。
6. 装机后在 iPhone 上确认版本号与本次改动点；把结果写进 `brain/handoff.md`。

## 完成前检查

- tag 与 `tools/gen-xcodeproj.py` 的版本号一致；`install_iphone.sh` 打印的版本与 tag 一致。
- 下载失败时不要静默复用旧包：脚本已用 `curl -sSLf` 并在下载前 `rm -f`，若仍失败要报错而不是继续安装。
- 本机需已 `xtool auth login`；免费 Apple ID 签名 7 天有效、最多 3 个应用，过期重跑脚本即可，不必重新编译。
- 用户没确认过就不要 push tag，也不要在回复里把「已经装机」写成已完成。

## 用户纠正过的错误

- 早期 `curl` 没有 `-f`，下载失败仍拿旧 ipa 安装，用户装到的还是旧版本。
- GitHub releases API 匿名 60 次/小时被打满 → 改为从 git tag 直连 Release 素材地址。
