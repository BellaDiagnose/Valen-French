# BELLA 助手 · iOS 原生版

法语复习 App 的 iOS 实现：**纯 SwiftUI**，学习内核用 Swift 重写，界面用原生视图绘制，不含任何内嵌网页。仓库总览（两端对照）见 [`../README.md`](../README.md)。

## 打开与运行

```bash
open ios/ValenFrench.xcodeproj
```

1. Xcode 选中 `ValenFrench` target → **Signing & Capabilities** → 勾选 Team（免费 Apple ID 即可）。
2. 需要时改 `PRODUCT_BUNDLE_IDENTIFIER`（默认 `cn.valenrobotic.bellafrench`）。
3. 选择 iPhone 模拟器或真机 → ⌘R。

**环境要求**：Xcode 15 及以上、iOS 16.0 及以上。工程文件由 `tools/gen-xcodeproj.py` 按文件树生成（见下文「工程文件」）。

## 两端怎么分工

| 方面 | 小程序 | iOS |
| --- | --- | --- |
| 界面载体 | WXML / WXSS（`pages/learning`） | SwiftUI（`UI/`），按同一套设计令牌手写 |
| 学习内核 | `miniprogram/core/*.js` | Swift 重写（`Core/`），逐函数对照移植，无 JS 运行时 |
| 学习数据 | `miniprogram/core/{words,science}.js` | 同一份源导出的 `Resources/Data.json` |
| 学习记录 | `wx.setStorageSync` | `UserDefaults` 的 `valen.learning.db.v3`（整份 JSON） |
| 发音 | 无 | `AVSpeechSynthesizer`（fr-FR / en-IE） |
| 模型调用 | `wx.request` 直连 TokenHub | 原生 `URLSession`，Key 存 Keychain |
| 导出备份 | 复制 JSON 到剪贴板 | 原生分享面板（`ShareLink`）+ `fileImporter` 恢复 |

两端共享的是**逻辑口径与数据**，不是代码文件。Swift 侧每个函数在 `core/*.js` 里都有对应实现，改名时两边一起看：

| 小程序 | iOS |
| --- | --- |
| `core/engine.js` | `Core/Engine.swift` |
| `core/planner.js` | `Core/Planner.swift` |
| `core/recall.js` | `Core/Recall.swift` |
| `core/app.js` 的 `view()` / `dispatch()` | `Core/LearningStore.swift`（一次性的 `Screen` 快照） |
| `core/app.js` 的 `analytics()` | `Core/Analytics.swift` |

## 目录结构

```
ios/
├── ValenFrench.xcodeproj/project.pbxproj   由 tools/gen-xcodeproj.py 生成，勿手改
├── ValenFrench/
│   ├── App/ValenFrenchApp.swift            入口：WindowGroup { RootView() }
│   ├── Core/                               内核（Foundation only，可在 macOS 上编译测试）
│   │   ├── Catalog.swift                   题库组装（Data.json → 四门课）
│   │   ├── Profile.swift                   档案、设置、事件、计划等数据模型
│   │   ├── Engine.swift                    SRS 阶段、卡组、作答记录、出题
│   │   ├── Planner.swift                   今日四模块计划、完成推进、备份校验
│   │   ├── Recall.swift                    默写判分三档、提示骨架
│   │   ├── Analytics.swift                 记忆曲线与阶段分布
│   │   ├── LegacyMigration.swift           旧 UserDefaults 记录迁移
│   │   └── LearningStore.swift             状态机 + Screen 快照 + 持久化
│   ├── UI/
│   │   ├── Theme.swift                     色板、卡片、按钮、进度环、流式布局
│   │   ├── RootView.swift                  顶栏 / 科目菜单 / 贴底 tabbar / 路由
│   │   ├── HomeView.swift                  今日计划、三环状态、模块卡
│   │   ├── CardPaneView.swift              每日背诵卡面
│   │   ├── StudyTabs.swift                 知识点 / 变位表 / 复习计划 / 讲解
│   │   ├── QuizView.swift                  自测（四选一、默写、手写板）
│   │   ├── SettingsView.swift              档案、预算、备份、代理
│   │   └── AnalyticsView.swift             学习记录与 Hy 评估
│   ├── Services/
│   │   ├── SpeechService.swift             AVSpeechSynthesizer 朗读
│   │   └── CoachService.swift              Hy4 批改 + Keychain
│   ├── Resources/Data.json                 生成物（勿手改）
│   ├── Assets.xcassets                     AppIcon（由 Tools/make_appicon.py 生成）
│   └── Info.plist                          CFBundleDisplayName = BELLA 助手
├── Tests/
│   ├── CoreCheck/main.swift                内核等价测试（62 项）
│   └── StoreCheck/StoreMain.swift          状态机冒烟测试（46 项）
├── Tools/make_appicon.py                   生成 AppIcon（爱尔兰三叶草 + BELLA 字标）
└── Tools/install_iphone.sh                 取最新 ipa → xtool 签名 → 装机（7 天续期）
```

## 工程文件

`project.pbxproj` 不再手改。Xcode 工程是单 target，文件列表完全由目录决定：

```bash
python3 tools/gen-xcodeproj.py     # 扫描 ios/ValenFrench/**，重写 pbxproj
plutil -lint ios/ValenFrench.xcodeproj/project.pbxproj
```

`Sources` 阶段收 `App/Core/UI/Services` 下所有 `.swift`，`Resources` 阶段收 `Resources/` 下的非 `.swift` 文件。对象 ID 由相对路径的 md5 派生，重跑结果稳定、diff 可读。新增文件后重跑一次即可，不需要开 Xcode 点加号。

## 数据流

```
miniprogram/core/words.js    ┐
miniprogram/core/science.js  ├─→ tools/export-data.cjs ─→ Resources/Data.json ─→ Catalog.swift
                             ┘                                   （383 KB，构建期只读）
```

改了词库、例句、变位或科学知识点后：

```bash
node tools/export-data.cjs          # 重新导出
node tools/export-data.cjs --check  # 校验与 core 源一致（test-core.sh 会先跑这条）
```

Swift 代码不用动。`Data.json` 是生成物，不要手改。

## 本地校验（无 Xcode）

本机只有 Command Line Tools，`xcodebuild` 跑不了，但**内核与状态机可以直接在 macOS 上编译运行**：

```bash
./tools/test-core.sh
```

它会先校验 `Data.json` 与 core 源一致，然后用 `swiftc` 编出两个可执行文件：

| 测试 | 覆盖 |
| --- | --- |
| `CoreCheck`（62 项） | 题库条目数、SRS 阶段推进、同天不跳档、忘记归零、91 天复查、预算伸缩、已完成任务存活、判分三档、括号/阴阳性写法、化学式下标还原、提示骨架、曲线口径、备份校验、旧记录迁移、四模块出题 |
| `StoreCheck`（46 项） | 首页→切科目→卡片翻面→作答推进→自测选择/默写/手写→知识点/变位表/计划→科学模块翻转→讲解保存→设置切换学员/预算/代理→备份导出恢复→学习记录→反复重建 |

`tools/test-core.sh` 里有一段绕过 Command Line Tools 自身问题的处理：`usr/include/swift` 下 `module.modulemap` 与 `bridging.modulemap` 重复定义 `SwiftBridging`，Foundation 因此无法编译。脚本用一棵去掉重复项的符号链接树（`/tmp/valen-swift-root`）避开，不改系统目录。

iOS 目标本身（SwiftUI 视图）只能在 CI 的 macOS runner 上真编译。

## App 图标

图标由 `ios/Tools/make_appicon.py` 用代码绘制（Pillow + numpy，4× 超采样后缩放），不依赖任何外部素材：

```bash
python3 ios/Tools/make_appicon.py --preview
# → ValenFrench/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
# → Design/appicon-preview.png（圆角预览，模拟主屏效果）
```

设计：爱尔兰绿渐变底（`#22AC70` → `#053A28`）+ 白色三叶草 + Avenir Next Heavy 的 `BELLA` 字标。三叶草三片叶由心形参数方程生成（叶尖汇于中心、叶缘外翻成缺口），叶宽/间隙/茎宽集中在脚本顶部 `SHAMROCK` 常量；底色改 `GREEN_TOP` / `GREEN_BOTTOM` 即可。输出 1024×1024 RGB 无 alpha，符合 App Store 要求。

## 记忆曲线（与 core/engine.js 一致）

- 阶段间隔 `1 / 2 / 4 / 7 / 15 / 30 / 60` 天，到达第 7 阶段视为「已固化」，90 天后重新抽查。
- 同一天连续作答不跳档（`sameDay` 时保持原阶段）；答错直接归零。
- 每日新卡额度 20，动态区间 15–25：正确率 ≥ 85% 取 25，< 60% 取 15。
- 断更 ≥ 3 天 → 当日新卡额度归 0，只恢复旧知识。
- 进度环 = 今日已作答条目 ÷ 今日队列长度，封顶 100%。

## 配色

设计令牌集中在 `UI/Theme.swift`：`primary #0f8a5a`、`deep #053a28`、`soft #e4f1e9`，底色 `#f2f8f4`，正文墨绿黑 `#10261d`，辅色 `gold #d9a334` / `blue #3b83a0`。与小程序 `pages/learning/learning.wxss` 的 `page` 变量逐项对应，改一处要同步另一处。`AccentColor.colorset` 同为 `#0F8A5A`。

## 真机安装（无本机 Xcode 的做法）

本机只有 Command Line Tools（没有 Xcode，磁盘也放不下），所以编译与签名拆成两段：**GitHub 的 macOS runner 负责编译，本机只做签名和推包**。

```
git tag ios-v0.9.0 && git push origin ios-v0.9.0   # 触发 .github/workflows/ios-ipa.yml
./ios/Tools/install_iphone.sh                      # 取最新 ipa → xtool 签名 → 装到 iPhone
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

- **bundle ID 会被改写**。免费账号的 App ID 必须全局唯一，xtool 会注册成 `XTL-<TeamID>.cn.valenrobotic.bellafrench`，装到设备上的 `CFBundleIdentifier` 也是这个。
- **首次打开要先信任开发者**：设置 → 通用 → VPN 与设备管理 → 信任 `jibin.zou@gmail.com`。
- **签名 7 天过期**，重跑 `install_iphone.sh` 即可续期（同一份 ipa，不需要重新编译）。
- **`xtool launch` 会失败**（`DebugserverClient.Error.unknown`）：本机没有 Developer Disk Image，`DDIMounter` 在 xtool 里是 `#if false` 的死代码。装完从桌面图标启动，不要用命令行启动。
- 装机脚本下载失败会静默复用旧 ipa 的问题已修：下载前 `rm -f`、`curl -sSLf`、装前从 `Info.plist` 打印实际版本。**CI 刚 success 时 Release 可能还没创建，报出旧版本号就再跑一次。**
