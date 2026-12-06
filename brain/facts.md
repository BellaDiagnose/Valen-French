# facts.md — 可复述的事实

> 只写确定为真的事。每条带日期；过期条目用新条目修正，不删旧行。

## 项目事实

- 2026-12-06 本仓库是 BELLA 助手 / Valen-French：法语复习 + 生物 7/8 年级 + 化学 8 年级。
- 2026-12-06 数据唯一真源是 `miniprogram/core/words.js` 与 `science.js`；`ios/ValenFrench/Resources/Data.json` 由 `node tools/export-data.cjs` 导出，不可手改。
- 2026-12-06 iOS 端是纯 SwiftUI + Foundation-only Swift Core，没有 WKWebView、内置 HTML 或 JS 运行时。
- 2026-12-06 小程序只注册 `pages/learning/learning` 一个页面；工程配置在仓库根目录 `project.config.json`，`miniprogramRoot` 指向 `miniprogram/`。
- 2026-12-06 两端颜色/字号真源：`ios/ValenFrench/UI/Theme.swift`、`miniprogram/pages/learning/learning.wxss`；`docs/Bella_Valen_Full_App_Prototype.html` 只是历史视觉参考。
- 2026-12-06 本地没有完整 Xcode，只有 Command Line Tools；`iphoneos` 编译走 GitHub Actions，产物是 unsigned ipa，再由 `ios/Tools/install_iphone.sh` 本机签名安装。
- 2026-12-06 免费 Apple ID 侧载签名 7 天过期、最多 3 个应用；续期只需重跑安装脚本。
- 2026-12-06 测试命令：`node --test tests/*.test.cjs`、`./tools/test-core.sh`（含数据同源校验与 115 项 Swift 断言）；CI 定义在 `.github/workflows/`。

## 环境事实

- 2026-12-06 用户维护自有域名 `valen-robotic.cn`，Tina（阿里云 ECS 121.196.197.68）承载 learn/family/www/activate/api 子域，统一 Caddy + systemd + SSH。
- 2026-12-06 阿里云 ECS 已知坑：npm 官方源超时改用 npmmirror；macOS tar 解包后 uid 502 需 chown；pypi.org 慢，改用清华镜像。
- 2026-12-06 RK3588 设备地址 192.168.50.1，构建部署遵循 `skills/rk3588-build-env/scripts/remote_build_rk3588.sh`。

- 2026-12-06 `plugins/pstack/` 是 `cursor/plugins/pstack` 的 vendored 副本，固定 commit `ab87fbc2134ca71833bfb23e44ac4cb398960053`、版本 0.15.51、MIT；643 个文件约 8 MB。它是工程流程与原则插件，不含视觉 token。

## 待确认

- 2026-12-06 `brain/me.md` 中的工作偏好来自既有上下文，尚未逐条由用户确认。
