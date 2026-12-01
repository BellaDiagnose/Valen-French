# BELLA 助手 · iOS 原生版

法语复习 App 的 iOS 实现：SwiftUI 宿主 + `WKWebView` 托管与小程序同一套设计的 HTML 界面，数据与排卡逻辑同源。仓库总览（两端对照）见 [`../README.md`](../README.md)。

## 打开与运行

```bash
open ios/ValenFrench.xcodeproj
```

1. Xcode 选中 `ValenFrench` target → **Signing & Capabilities** → 勾选 Team（免费 Apple ID 即可）。
2. 需要时改 `PRODUCT_BUNDLE_IDENTIFIER`（默认 `cn.valenrobotic.bellafrench`）。
3. 选择 iPhone 模拟器或真机 → ⌘R。

**环境要求**：Xcode 15 及以上、iOS 16.0 及以上。工程为手写 `project.pbxproj`（objectVersion 56），未包含 `xcuserdata`，首次打开由 Xcode 自行生成。

## 两端怎么分工

iOS 是 **SwiftUI 宿主 + `WKWebView`**：界面、交互、排卡逻辑跑的是与小程序同一份设计（`docs/Bella_Valen_Full_App_Prototype.html`），Swift 只负责 WebView 装不下的能力。

| 方面 | 小程序 | iOS |
| --- | --- | --- |
| 界面载体 | WXML / WXSS（`pages/learning`，按原型手写） | `WKWebView` 加载 `Resources/LearningApp.html`（由原型生成） |
| 学习数据 | `miniprogram/core/{words,science}.js` | 同一份，由生成脚本注入 HTML 的 `BVData` |
| 排卡算法 | `miniprogram/core/planner.js` | 同一份，整个 script 段替换进 HTML |
| 学习记录 | `wx.setStorageSync` | WebView 的 `localStorage`（同一份键名与结构） |
| 发音 | 无（已移除） | `AVSpeechSynthesizer`，通过 `learningNative` 桥伪装成 `window.speechSynthesis` |
| 模型调用 | `wx.request` 直连 TokenHub | 原生 `URLSession`（绕开 CORS），Key 存 Keychain |
| 导出备份 | 复制 JSON 到剪贴板 | 原生分享面板（`UIActivityViewController`） |

## 重复点与唯一真源

入口只有一条：`ValenFrenchApp` → `LearningAppView` → `Resources/LearningApp.html`。三样东西各只有一个真源，其余都是生成物：

| 内容 | 唯一真源 | 生成物 | 生成方式 |
| --- | --- | --- | --- |
| 学习数据（词库/语法/科学/变位） | `miniprogram/core/{words,science}.js` | HTML 内嵌 `BVData` | `node tools/sync-learning-ui.cjs` |
| 界面 | `docs/Bella_Valen_Full_App_Prototype.html` | `Resources/LearningApp.html` | 同上 |
| 排卡算法 | `miniprogram/core/planner.js` | HTML 内嵌 planner | 同上，整段替换 |

改动顺序固定为：先改 `docs/` 原型与 `miniprogram/core/`，再跑 `sync-learning-ui.cjs`，最后提交生成物。`LearningApp.html` 是生成物，不要手改。

原生 SwiftUI 五 tab（`RootView` / `AppStore` / `StudyEngine` / `WordBank` / `Theme` / `SpeechService` 等 20 个文件、约 7.4k 行）与配套的 `Words.json` / `Science.json` 已删除；需要对照或回滚时从 tag `ios-v0.8.4` 取回。

## 目录结构

```
ios/
├── ValenFrench.xcodeproj/project.pbxproj   手写工程文件（2 个 Swift 源 + 1 个 HTML 资源）
├── ValenFrench/
│   ├── App/ValenFrenchApp.swift            入口：WindowGroup { LearningAppView() }
│   ├── Learning/LearningAppView.swift      WKWebView 宿主 + learningNative 桥 + Keychain + URLSession
│   ├── Resources/LearningApp.html          生成物（原型 + core 数据 + planner），勿手改
│   ├── Assets.xcassets                     AppIcon（由 Tools/make_appicon.py 生成）
│   └── Info.plist                          CFBundleDisplayName = BELLA 助手
├── Design/                                 设计稿导出（appicon-preview.png）
├── Tools/sync-learning-ui.cjs              原型 + core/{words,science,planner}.js → LearningApp.html
├── Tools/make_appicon.py                   生成 AppIcon（爱尔兰三叶草 + BELLA 字标）
└── Tools/install_iphone.sh                 取最新 ipa → xtool 签名 → 装机（7 天续期）
```

## 数据流

```
miniprogram/core/words.js    ┐
miniprogram/core/science.js  ├─→ tools/sync-learning-ui.cjs ─→ Resources/LearningApp.html ─→ WKWebView
miniprogram/core/planner.js  ┘        ↑
                       docs/Bella_Valen_Full_App_Prototype.html
```

改了词库、例句、变位或科学知识点后，重跑生成脚本再编译，Swift 代码不用动：

```bash
node tools/sync-learning-ui.cjs
```

## App 图标

图标由 `ios/Tools/make_appicon.py` 用代码绘制（Pillow + numpy，4× 超采样后缩放），不依赖任何外部素材：

```bash
python3 ios/Tools/make_appicon.py --preview
# → ValenFrench/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
# → Design/appicon-preview.png（圆角预览，模拟主屏效果）
```

设计：爱尔兰绿渐变底（`#22AC70` → `#053A28`）+ 白色三叶草 + Avenir Next Heavy 的 `BELLA` 字标。三叶草三片叶由心形参数方程生成（叶尖汇于中心、叶缘外翻成缺口），叶宽/间隙/茎宽集中在脚本顶部 `SHAMROCK` 常量；底色改 `GREEN_TOP` / `GREEN_BOTTOM` 即可。输出 1024×1024 RGB 无 alpha，符合 App Store 要求。

## 记忆曲线（与 core/engine.js 一致）

- 阶段间隔 `1 / 2 / 4 / 7 / 15 / 30 / 60` 天，到达第 7 阶段视为「已固化」。
- 每日新词默认 20，动态区间 10–30：自测正确率 ≥ 85% 加 5，< 60% 减 5，昨日完成率 < 50% 再减 5。
- 间隔 ≥ 3 天打开 → 强制热身自测 10 题，答完按正确率调整次日额度。
- 进度环 = 今日已背词数（按 `lastReview` 落在今天、且属于当前词库）÷ 今日队列长度，封顶 100%。

## 配色

色板在 `Resources/LearningApp.html` 的 CSS 变量里：`primary #0F8A5A`、`primarySoft #22AC70`、`primaryDeep #053A28`，底色 `#F2F8F4`，正文墨绿黑 `#10261D`；主色取自图标渐变。`AccentColor.colorset` 同步为 `#0F8A5A`，与小程序 `app.wxss` 的变量保持一致。

## 真机安装（无本机 Xcode 的做法）

本机只有 Command Line Tools（没有 Xcode，磁盘也放不下），所以编译与签名拆成两段：**GitHub 的 macOS runner 负责编译，本机只做签名和推包**。

```
git tag -f ios-v0.1.2 && git push -f origin ios-v0.1.2   # 触发 .github/workflows/ios-ipa.yml
./ios/Tools/install_iphone.sh                            # 取最新 ipa → xtool 签名 → 装到 iPhone
```

| 环节 | 谁做 | 说明 |
| --- | --- | --- |
| 编译 | GitHub Actions `macos-15`（Xcode 16.4） | `xcodebuild -target ValenFrench -sdk iphoneos CODE_SIGNING_ALLOWED=NO`，产物是**未签名** ipa |
| 分发 | Release 附件 | workflow 用 `if: always()` 把 `ValenFrench-unsigned.ipa` 和 `xcodebuild.log` 挂到 Release，公开仓库可匿名下载，本机不需要 token。**构建失败也能拿到日志** |
| 签名安装 | 本机 [xtool](https://github.com/xtool-org/xtool) 1.24.0 | `xtool install` 解包 → 配对握手 → Developer Services 自动注册设备/证书/App ID → 就地签名 → 重打包 → AFC 上传安装 |

首次准备：

```bash
# xtool 官方 macOS 发布包，Apple 公证签名
curl -L -o /tmp/xtool.app.zip https://github.com/xtool-org/xtool/releases/download/1.24.0/xtool.app.zip
unzip -q /tmp/xtool.app.zip -d /tmp && cp -R /tmp/xtool.app /Applications/
ln -fs /Applications/xtool.app/Contents/Resources/bin/xtool ~/.local/bin/xtool
xtool auth login      # Apple ID + 密码 + 双重认证码，交互式，凭证存本机
```

几条实测事实：

- **bundle ID 会被改写**。免费账号的 App ID 必须全局唯一，xtool 会注册成 `XTL-<TeamID>.cn.valenrobotic.bellafrench`，装到设备上的 `CFBundleIdentifier` 也是这个。`xtool launch` 用它才找得到，用原 ID 会报 `Could not find an installed app`。
- **首次打开要先信任开发者**：设置 → 通用 → VPN 与设备管理 → 信任 `jibin.zou@gmail.com`。
- **签名 7 天过期**，重跑 `install_iphone.sh` 即可续期（同一份 ipa，不需要重新编译）。
- **`xtool launch` 会失败**（`DebugserverClient.Error.unknown`）：本机没有 Developer Disk Image，`DDIMounter` 在 xtool 里是 `#if false` 的死代码。装完从桌面图标启动，不要用命令行启动。
- 工程文件的 `Resources` 阶段必须引用 `PBXBuildFile`（`003F`），不能直接塞 `PBXFileReference`；塞错会让 xcodebuild 直接报「project is damaged」并以 `-[PBXFileReference buildPhase]: unrecognized selector` 崩溃。

