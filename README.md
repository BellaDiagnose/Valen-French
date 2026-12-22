# BELLA 助手 · 法语复习 + 七/八年级生物 + 八年级化学

给女儿做的复习 App：法语两本教材、双词库、艾宾浩斯间隔重复；**另含初二生物 / 化学双语知识点与公式**（上海新教材 × 爱尔兰 Leaving Certificate）。**同一套学习算法与爱尔兰绿配色**——微信小程序（WXML）与 iOS（SwiftUI 宿主 + 同一份 HTML 界面）。

| 平台 | 位置 | 技术栈 | 状态 |
| --- | --- | --- | --- |
| 微信小程序 | `miniprogram/` | WXML / WXSS / 原生 JS，纯本地存储；法语 + 科学（生物 7/8、化学 8） | 已可用，未真机预览 |
| iOS | `ios/` | 纯 SwiftUI（iOS 16+）：内核用 Swift 重写，界面原生绘制，数据由 `miniprogram/core/` 导出为 JSON | 已编译并侧载到真机运行 |

> 科学模块在**两端均已实现**：生物覆盖七、八年级，化学为八年级。数据以 `miniprogram/core/science.js` 为唯一真源，`node tools/export-data.cjs` 导出 iOS 读取的 `Data.json`，两端记忆档案互相隔离。

> Agent 规则入口是 [`AGENTS.md`](AGENTS.md)，长期记忆在 [`brain/`](brain/AGENTS.md)，角色分工与自治边界见 [`docs/AGENT-ARCHITECTURE.md`](docs/AGENT-ARCHITECTURE.md)。工程流程/原则插件 `cursor/plugins/pstack` 已原样 vendored 到 [`plugins/pstack/`](plugins/pstack/README.local.md)；它是流程参考，不是视觉设计规范。

> 代码规范见 [`LINT.md`](LINT.md)：源码零注释，提交前跑 `python3 tools/lint.py`。

## 快速开始

### 微信小程序

微信开发者工具 →「导入项目」→ 目录选**本仓库根目录**。工程配置只有仓库根一份 `project.config.json`，其中 `"miniprogramRoot": "miniprogram/"` 指向小程序源码。

> 不要单独打开 `miniprogram/` 子目录：它不再有独立的工程配置，直接打开会被当成新工程、小程序根解析成空串，报 `app.json is not found in the project root directory`。`project.private.config.json` 由工具在本机生成（记录基础库版本、编译条件），已在 `.gitignore` 里，不进仓库。

AppID `wx7c642f582ed0c718`，基础库 3.18.0，`urlCheck: false`（无后端、无网络请求）。

#### 启动页：学习助手（`pages/learning`）

启动页是与 `docs/Bella_Valen_Full_App_Prototype.html` **同一套设计**的实现，也是 iOS `UI/` 原生视图的等价物。它是小程序唯一注册的页面（`app.json` 里只有 `pages/learning/learning`）；早期分页界面（home / french / science / settings）已删除，需要对照时用 `git show 733cc54:miniprogram/pages/...` 取回。

| 区域 | 对齐原型的做法 |
| --- | --- |
| 顶栏 | `navigationStyle: custom`：左圆形按钮（首页=⚙ / 其他=⌂）、居中标题 + 科目副标题、右侧进度环（`conic-gradient`，环内法语=连续天数 / 科学=今日已背）。右上按 `wx.getMenuButtonBoundingClientRect()` 预留胶囊宽度，环不被遮挡 |
| 首页 | hero（`BELLA · TODAY` + 今日预算 picker）→ 今日任务列表（序号圈 / 模块 · 分钟 · 完成度 / 排卡理由）→ 三色同心进度环 + 状态行 →「内容库 · 自由学习」四宫格模块卡（顶部色条、百分比、进度条、固化/待复习） |
| 卡组 | 卡片区域独立成 flex 面板：卡面内容在卡内滚动，四个操作按钮与「需要讲解 / 独立再测」**固定在底部**，不随长释义滚走；科学卡面正反面都带释义，翻面追加关键词与 LC 提示 |
| 五个 tab | 每日背诵 / 知识点 / 自测 / 变位表（科学为公式）/ 复习计划，顺序与文案和原型一致 |
| 知识点 | 法语按单元（En Avant 21 单元含例句；简明法语 30 课）；科学为可展开条目，章节筛选只在知识点页 |
| 设置 | 学习档案切换、今日方案四模块统计、每日预算、记录备份、模型代理、教材与版本 |

样式集中在 `pages/learning/learning.wxss`，按原型 CSS 的 px→rpx ×2 移植（同一组色板：`#f2f8f4 / #0d7a50 / #053a28 / #e4f1e9 / #5e7368`，按 WCAG AA 校准过对比度，明细见 `ios/README.md`）。`docs/Bella_Valen_Full_App_Prototype.html` 是历史设计稿，色值与尺寸以 `ios/ValenFrench/UI/Theme.swift` 和 `learning.wxss` 为准（前者已按 WCAG AA 校准对比度），两者不一致时改代码而不是改原型。

### iOS

```bash
open ios/ValenFrench.xcodeproj
```

1. 选中 `ValenFrench` target → **Signing & Capabilities** → 勾选 Team（免费 Apple ID 即可）。
2. 需要时改 `PRODUCT_BUNDLE_IDENTIFIER`（默认 `cn.valenrobotic.bellafrench`）。
3. 选 iPhone 模拟器或真机 → ⌘R。

要求 Xcode 15+ / iOS 16.0+。工程是手写 `project.pbxproj`，不含 `xcuserdata`，首次打开由 Xcode 自行生成。

### 没有 Xcode 也能编译（GitHub Actions）

本机只有 Command Line Tools 时无法编译 Swift：CLT 的 Swift 标准库只有 `macosx / maccatalyst / xros`，**没有 `iphoneos`**，`swiftc -target arm64-apple-ios` 必然失败。改用仓库自带的流水线，在云端 macOS 上编译：

1. 推到 GitHub → **Actions** → `iOS IPA (unsigned)` → **Run workflow**（或打 `ios-v*` tag 自动触发）。
2. 跑完在 artifact 或 Release 附件里拿到 `ValenFrench-unsigned.ipa`（约 1.5 分钟）。
3. 用仓库自带的 `./ios/Tools/install_iphone.sh`（xtool 签名 + 安装）或 **iloader / SideStore / Sideloadly** 以你自己的 Apple ID 签名后装进 iPhone。

产物是**未签名** ipa，构建过程不需要任何 Apple 证书；签名与安装都在本机侧载工具里完成。公开仓库的 macOS runner 免费且不计量分钟数（私有仓库按 Linux 的 10 倍计费，免费额度折合约 200 分钟/月）。完整链路（xtool 登录、bundle ID 改写、7 天续期）见 [`ios/README.md`](ios/README.md)。

家用侧载的固有限制（免费 Apple ID）：签名 **7 天过期**、同时最多 **3 个**侧载应用、iOS 16+ 需在「设置 → 隐私与安全性 → 开发者模式」打开开关。到期重跑一次 `install_iphone.sh` 即可续期，不必重新编译。

### iOS UI 操作测试（GitHub Actions）

Playwright 官方只驱动浏览器，无法控制原生 SwiftUI。这里用 [Astur](https://github.com/Astur-mobile/Astur)：它基于 Playwright Test，通过 XCUITest agent 直接控制模拟器上的 app，`getByLabel` / `getByText` / `expect` 语法相同，无需 Appium server。

- 用例：`e2e/ios/*.test.mjs`（启动、设置导航、模块切换、卡片翻转、评分、空卡组）
- 配置：`playwright.config.mjs`（iOS 模拟器 `.app`、免签名、failure 截图与录屏）
- 触发：iOS 相关文件 push/PR 跑 `ios-ui-tests.yml`，或手动 Run workflow；macOS runner 自带 Xcode，构建 Debug-iphonesimulator `.app` 后运行
- 本机只有 Command Line Tools，只能 `npx astur-mobile test --config=playwright.config.mjs --list` 校验配置与用例收集，真实交互必须等 CI 首次运行确认
- 用例依赖 SwiftUI 视图已有的 `accessibilityLabel`；改标签文字需同步更新 `e2e/ios/`

## 功能

| 模块 | 说明 |
| --- | --- |
| 每日背诵 | 3D 翻面卡：正反两面同时建模，翻转只换朝向并淡入淡出「记忆 / 例句」或「知识点 / 补充」标签，减少动态效果开启时直接切换；卡片吃掉课次条与操作区之间的剩余高度，翻面不变；背面内嵌**现在时变位表** + 法语例句 + 中文译文；四个评分按钮与提示贴底；横排挤不下时（无障碍字号）自动换两行，见 `ios/README.md` 的字号约定 |
| 按课背诵 | 第 1–30 课课次条，每个 chip 两行显示课次与词数 |
| 自测 · 四选一 | 法↔中交替出题；答后绿/红反馈并给出例句 |
| 自测 · 默写 | 看中文自己写法语原形，不带选项。提示只给骨架（首字母 + 词数 + 字母数）。判分三档：写对 / 差一点（重音、连字符、冠词差别，算对但要重写）/ 写错；变体写法通吃（ton/ta/tes、cadeau(x)、animal (animaux)、ami, e）。可「不会，看答案」，同样推进 1/2/4/7 记忆曲线 |
| 变位表 | 39 个动词 × 5 时态（现在 / 未完成过去 / 复合过去 / 简单将来 / 过去将来），遮挡点击揭示 |
| 复习计划 | 待复习 / 学习中 / 新词分组，动态每日额度；顶部统计卡与主按钮固定在最上层，不被遮挡 |
| 知识点 | En Avant 按单元（125 条 / 21 单元）；简明法语按 A1·A2（30 课）。简明法语的课次选择器放这里，每日背诵按选定课次背 |
| 每日计划 | 默认 20 词，10–30 动态调节；间隔 ≥ 3 天打开强制 10 题热身 |
| 进度环 / 导航 | 顶栏右侧进度环（与左侧灰色圆形 home 按钮同一行）：环内显示当前模块数值（法语=连续天数 / 科学=今日已背），点击展开科目下拉（EA / CF / CH / BI），当前项描边加勾，点按即换页；「首页 / 化学 / 生物 / 两本法语书」是平行页面，页内不再放学科切换块 |

### 智能排卡与断更复盘（iOS 已落地，小程序待移植）

打开 App 就按「最近背诵情况 + 艾宾浩斯曲线」把今天的卡组排好，不需要自己挑：

| 规则 | 行为 |
| --- | --- |
| 今日卡组 | 到期复习（按到期时间升序，超期最久的排最前）+ 当日新卡额度；完成度圆环按整组算 |
| 一天背不完 | 到期卡超过上限（基准 40，正确率高 +10 / 连续没背完 -10，20~80 之间）就只排超期最久的那一批，其余往后摊，新卡压到 ≤5 张 |
| 断更 ≥3 天 | 新卡全停、复习上限再降一档、连续天数归 1；打开时先弹「今日方案」复盘，再开始背 |
| 忘记 | 按艾宾浩斯「遗忘即重学」直接回 1 天档（不是只退一档），避免 30 天的卡退成 15 天又锁死两周 |
| 新卡顺序 | 按课本/词库顺序发放，之前没学完的课也会补进来，不跳课 |

复盘页（每日背诵页 → 复习计划 →「今日方案 · Hy4」）展示体检数据（断更天数 / 到期张数 / 最久逾期 / 昨天完成率）、本地算好的分批方案，并调用 **Hy4 模型**复核给一段人话建议，当天的分析会缓存，AI 不通时方案照常能背。

模型走腾讯云大模型服务平台 **TokenHub** 的 OpenAI 兼容端点（与 Valen-Learn 同一套）：默认 Base URL `https://tokenhub.tencentmaas.com/v1`、模型 `hy4-flash`；这三个值都能在设置页覆盖。请求里显式传 `thinking: {"type":"disabled"}` 关闭推理：四模块 prompt 会让 hy4 / hy4-flash 的 reasoning 涨到 1200~2800 token，用尽 `max_tokens` 后 `content` 直接为空（`finish_reason=length`）；关掉 thinking 后两者都稳定返回正文，所以模型名可自由切换。

**设置中心**（首页左上角齿轮，两端都有）：四模块今日方案总览（EA / 简明法语 / 生物 / 化学的已学、到期、固化）、Hy4 对四模块的每日分析、版本与教材信息、AI API Token 管理。iOS 每天首次进入任意模块时触发一次 Hy4 分析并写入 `coach_daily_record_v1`；小程序进设置页当天首开触发一次并写 `coach_daily_record_mp_v1`，可点「重新分析」强制刷新，Token 只存本机 `wx.setStorageSync`。真机使用小程序 Hy4 前需把 `tokenhub.tencentmaas.com` 配进微信公众平台 request 合法域名。断网或 Key 失效时本地方案照常能背。Key **不进仓库 / 不进 CI / 不进 Release 的 ipa**：本机把 Key 放进 `ios/Tools/.coach-key`（已 gitignore），`install_iphone.sh` 签名安装前注入到 App 的 `Info.plist`（`CoachAPIKey`）；设置页手动保存的值优先级更高。换机后只需复制这个本地文件再跑装机脚本。

### 科学：生物 7/8 年级 + 化学 8 年级（两端）

由 landing page 的四模块卡进入，独立页面、独立记忆档案，不与法语词库混记。进页即对应科目，切换科目走顶栏圆环的下拉，页内不设学科切换块。两端共用同一份数据：`miniprogram/core/science.js`，iOS 侧由 `tools/export-data.cjs` 导出 `Data.json`。iOS 科学页复习计划与法语页同构：今日进度条 + 开始今日背诵 + 只看待复习 + 设置 · 今日方案，四个科目入口一致。

| 模块 | 说明 |
| --- | --- |
| 每日背诵 | 知识点栏就是「今天该背的卡」：今日到期（按到期先后）+ 当日额度内的新卡，背完即离场、次日按间隔重排。卡头只有一行「科目 · 今日背诵 + 当前卡阶段」（今日进度与到期/新卡都在顶栏圆环，卡头不再重复任何数字）；卡片吃掉「卡头与操作区之间」的全部高度（不再是减常量的死高度），翻面/换卡都不变，四个按钮与提示永远贴底；评过分自动翻下一张，卡组清空给完成态。新卡队列当天定一次（`plan.newQueues`，按科目分开），背掉不补位，避免一天无限刷 |
| 章节切换 | 只在「知识点」页显示：`全部章节` + 各章短名（`第13章` / `主题一` / `LC`）+ 该章条数，选中只筛选知识点清单；每日背诵、自测、今日进度始终走全科计划 |
| 卡面内容 | 生物 67 条（七年级 30 + 八年级 37，含 LC 衔接）+ 化学 35 条；卡面直接可读中文术语 + 英文术语 + 同语言定义 + 关键词条数，翻面看另一语言定义、LC 关键词与答题方法，两端一致 |
| 双语内容 | 每条含中文术语、LC 英文术语、中文解释、LC 定义（英文）、关键词表 |
| LC 答题法 | 每条附 Leaving Certificate 表述提示：定义必踩关键词、过程用 bullet points、图表标注与因果链 |
| 公式 | 30 条：生物文字表达式 + 遗传图解，化学式 / 必背方程式（带状态符号）/ 计算公式；中英双版本。长方程式按箭头断成「反应物 →」/「生成物」两行，系数与化学式（6O₂）不会被拆开，也不会出现行首孤立的 + 或 → |
| 自测 · 四选一 | 术语互译 / 公式配对 × 英→中 / 中→英；答对推进记忆、答错缩短间隔 |
| 自测 · 默写 | 术语：看中文写 LC 英文术语（the / a 可省，大小写不限）；公式：看中文名与文字表达式写化学式/方程式，下标直接打普通数字、→ 可写 = 或 ->。提示按题型给「首字母 + 词数 + 字母数」或「箭头左右各几个物质」。文字型条目（如「沿浓度梯度：高浓度 → 低浓度」）不进默写池 |
| 复习计划 | 按当前科目统计「今日待复习 / 学习中 / 新卡片 / 已固化」四卡；主按钮「开始今日背诵」直接回到每日卡组，公式待复习另给入口（公式不进入每日卡组，仍按单元翻阅）；四组清单点任意一条即从该条成队背起、评完自动出队，顶部「复习/浏览 · N 条 ✕」可随时退回今日卡组 |
| 记忆 | 复用 `core/engine.js` 的 1/2/4/7/15/30/60 天；键名 `science_memory_v1` / `science_plan_v1` / `science_stats_v1` |

**教材与考纲依据**：上海 2027 新教改（化学下放初二，沪教版八年级全一册四主题；生物沪教版 2024 五四学制七上细胞/植物、七下分类/多样性/生态、八上人体保障/调节、八下健康/遗传进化）；爱尔兰 Leaving Certificate 2027 新大纲（Nature of Science + 三条 strand，定义题占 15–20% 分、须覆盖全部关键词）。

**目录级校对已完成**（2026-11-28）：化学按沪科技版《八年级化学全一册》电子课本目录（含页码，4 主题 / 6 专题 / 各课题）校正了 `chapter`，元素符号 / 化学式 / 化合价归回「专题1 课题2 通用的化学语言」，补入遗漏的「专题5 课题3 结构多样的碳单质」；生物按沪教版五四学制 2024 七上（序章 + 1–5 章）/ 七下（6–11 章）/ 八上 / 八下目录校正到节，补入七年级 30 条（b38–b67），并保留八上/八下补入的「感觉器官」「性激素与青春期」「非传染病」三条。酸碱盐相关方程式（f21/f23/f24）已标注为教材外 LC 衔接预习。教材全文需付费，尚未逐页校对。

LC 衔接专题标注了上海八年级不单独教但 LC 必考的内容（酶、渗透、减数分裂、摩尔、滴定、气体定律等），在章名中标「LC」；细胞、光合作用、呼吸作用等已在七年级上册教材中系统出现。

两端差异只在实现方式：顶栏圆环小程序用 `conic-gradient`、iOS 用 `Circle().trim` + `.animation`；首页三色同心环小程序用 `conic-gradient`、iOS 用三层 `Circle().trim`。发音小程序侧已整体移除（等 MP3 重新生成），iOS 用系统离线 TTS（`AVSpeechSynthesizer` fr-FR），不占包体。

## 配色（两端统一）

主色取自 AppIcon 的绿渐变（`#22ac70 → #053a28`），两端各自用同一组令牌：

| 令牌 | 值 | 用途 |
| --- | --- | --- |
| `primary` | `#0d7a50` | 主按钮、选中态、强调数字（白字 5.36:1、白底 5.36:1） |
| `primarySoft` | `#22ac70` | 渐变亮端、进度环、二级强调 |
| `primaryDeep` | `#053a28` | 渐变暗端、标题文字渐变起点 |
| `chip` / `mint` | `#e4f1e9` | 胶囊、Tab 底、软按钮 |
| `bg` | `#f2f8f4` | 页面底色（薄荷白） |
| `ink` | `#10261d` | 正文（墨绿黑，替代原藏青 `#1f2740`） |
| `sub` | `#5e7368` | 次要文字（鼠尾草灰，替代原冷灰） |

iOS 见 `ios/ValenFrench/UI/Theme.swift` 与 `AccentColor.colorset`；小程序见 `app.wxss`。橙色（待复习）与红色（答错）语义色保持不变。

## 词库数据

| 教材 | 单词 | 例句 | 其它 |
| --- | --- | --- | --- |
| 简明法语教程（修订版）上册 | 1141 | 1141（100%） | 39 动词 × 5 时态、30 课语法、212 动词现在时变位 |
| En Avant: Mon dossier | 613 | 613（100%） | 125 知识点、21 单元、24 条教材原句 |

数据源均为扫描版 PDF，经 OCR + 人工校对入库，提取过程记录在 `小程序项目档案.md`（其中音频相关章节已过期）。

## 目录结构

```
Valen-French/
├── miniprogram/                     微信小程序（唯一注册页面：pages/learning）
│   ├── app.js / app.json / app.wxss
│   ├── sitemap.json
│   ├── core/                        学习内核：无 Page()，纯 CommonJS
│   │   ├── app.js                   create()/view()/dispatch()，页面只 require 这个
│   │   ├── engine.js                记忆算法（浏览器原型移植）
│   │   ├── planner.js               今日方案排卡
│   │   ├── recall.js                默写提示与判分
│   │   ├── words.js                 法语双词库 / 语法 / 变位（iOS HTML 的数据来源）
│   │   └── science.js               生物 67 / 化学 35 / 公式 30（同上）
│   └── pages/learning/
│       ├── learning.js/json         启动页，薄壳（导航适配 + 转发 action）
│       └── learning.wxml/wxss       原型设计实现（顶栏 / 首页 / 卡组 / 五 tab / 设置）
├── ios/                             iOS 原生（详见 ios/README.md）
│   ├── ValenFrench.xcodeproj/       由 tools/gen-xcodeproj.py 按文件树生成
│   ├── ValenFrench/
│   │   ├── App/ValenFrenchApp.swift 入口
│   │   ├── Core/                    Swift 内核：Catalog / Engine / Planner / Recall / 状态机
│   │   ├── UI/                      SwiftUI 界面：顶栏、首页、卡片、五个 tab、设置、记录
│   │   ├── Services/                AVSpeechSynthesizer 朗读、Hy4 批改、Keychain
│   │   └── Resources/Data.json      由 core/{words,science}.js 导出，不手改
│   ├── Tests/                       内核等价测试 + 状态机冒烟测试（macOS 直接跑）
│   ├── Tools/make_appicon.py        生成 AppIcon 1024 与主屏预览图
│   └── Tools/install_iphone.sh      取最新 ipa → xtool 签名 → 装到 iPhone（7 天续期也用它）
├── .github/workflows/ios-ipa.yml    云端 macOS 构建 unsigned ipa
├── .github/workflows/ios-ui-tests.yml  云端 Astur + 模拟器跑原生 UI 用例
├── e2e/ios/                         Astur 用例（启动 / 导航 / 翻卡 / 评分）
├── playwright.config.mjs            Astur 的 iOS 模拟器配置
├── tools/                           export-data / gen-xcodeproj / test-core / lint
├── LINT.md                          源码规范；tools/lint.py 的可执行规则
├── project.config.json              仓库根工程配置（miniprogramRoot）
├── AGENTS.md                        agent 入口规则（唯一规则源）
├── brain/                           记忆层：me / voice / facts / decisions / taste / handoff
├── skills/                          一页一个可复用工作（双端 UI 改动 / 装机验证）
├── evals/                           双端 UI 改动 case、grader、结果与 log
├── briefs/                          任务简报模板与今日 / backlog 队列
├── plugins/pstack/                  vendored 工程流程/原则插件（MIT，固定 commit ab87fbc）
├── docs/AGENT-ARCHITECTURE.md       agent 架构与角色分工
└── 小程序项目档案.md                 教材提取过程与素材来源记录
```

## 记忆曲线与学习计划

两端算法一致，小程序见 `miniprogram/core/engine.js`，iOS 见 `ios/ValenFrench/Core/Engine.swift`（Swift 重写，不是网页）：

- 阶段间隔 `1 / 2 / 4 / 7 / 15 / 30 / 60` 天，走完第 7 阶段视为「已固化」。
- 每日新词默认 20，区间 10–30：自测正确率 ≥ 85% 加 5，< 60% 减 5，昨日完成率 < 50% 再减 5。
- 距上次打开 ≥ 3 天 → 强制热身自测 10 题，答完按正确率调整次日额度。
- 进度环 = 今日已背词数（`lastReview` 落在今天且属于当前词库）÷ 今日队列长度，封顶 100%。

持久化：小程序落 `wx.setStorageSync`（键名见 `pages/learning/learning.js`），iOS 落 `UserDefaults` 的 `valen.learning.db.v3`（整份 `LearningDatabase` JSON）。iOS 首次启动会把旧版保留的 `french_memory_v2` / `science_memory_v1` / `french_verb_memory_v1`（秒级时间戳）迁进新档案，只迁一次、只迁 Bella、不覆盖已有记录。

## 数据同源

数据只有一份：`miniprogram/core/{words,science}.js`（613 + 1141 词、39 动词五时态、212 组词卡变位、30 课语法、125 知识点 / 21 单元；科学 132 条 —— 生物 67 / 化学 35 / 公式 30）。

iOS 侧读的是同一份数据导出的 JSON：

```bash
node tools/export-data.cjs          # 写 ios/ValenFrench/Resources/Data.json
node tools/export-data.cjs --check  # 校验是否与 core 源一致（test-core.sh 会先跑）
```

改了词库、例句或变位后跑这一条，再重新编译 iOS 即可，Swift 代码不用动。`Data.json` 是生成物，不要手改。`docs/Bella_Valen_Full_App_Prototype.html` 仅作设计参考，两端都不再加载它。

图标同理：`python3 ios/Tools/make_appicon.py` 刷新 `AppIcon-1024.png`。

## 已知问题 / 待办

- [x] 小程序 `audio/` 里 1.2M MP3 无代码引用（发音逻辑整体移除），已移出项目，并在 `project.config.json` 的 `packOptions.ignore` 排除该目录；`miniprogram/` 由 1.7M 降到 608K，代码质量「图片和音频资源 >200K」项消除。
- [x] 小程序 `app.json` 开启 `lazyCodeLoading: requiredComponents`（代码质量「LazyCodeLoading」项）。
- [x] iOS 已在真机跑起来：GitHub Actions 编译 unsigned ipa → 本机 xtool 签名安装，首页 / 法语 / 化学 / 生物四页可正常进入。本机无 Xcode，类型检查只能靠云端构建。
- [x] iOS AppIcon：爱尔兰绿渐变 + 三叶草 + BELLA 字标，`ios/Tools/make_appicon.py` 可重新生成。
- [x] 两端主色统一为爱尔兰绿（`#0d7a50` / `#22ac70` / `#053a28`），语义色（橙/红）保留；文字对比度全部过 WCAG AA。
- [x] 科学两端同步：132 条数据（生物 67 / 化学 35 / 公式 30）、707 个 LC 关键词；唯一真源为 `miniprogram/core/science.js`，iOS 侧由 `export-data.cjs` 导出 JSON，无需手改。
- [x] 科学两端都是五 tab（每日背诵 / 知识点 / 自测 / 公式 / 复习计划）：到期的按到期先后排进卡组、新卡按当日额度发一次，评完离场并自动翻下一张；计划页四卡统计、主按钮回卡组、公式待复习单独入口、清单点条目成队；章节 chip 只在知识点页，每日背诵不带。
- [x] 教材目录级校对：化学按沪科技版八年级全一册目录（含页码）校正章节归属、补碳单质；生物按沪教版五四学制 2024 七上/七下/八上/八下目录校正到节，补七年级 30 条与八年级三条遗漏；酸碱盐方程式标注为教材外。
- [ ] 教材全文需付费，**尚未逐页校对**；LC 衔接专题按 2027 首考新大纲编写，表述细节建议对照 Curriculum Online 官方 specification 复核。
- [ ] 小程序尚未真机预览验证（当前靠开发者工具模拟器）。
- [ ] En Avant 部分单元（U7/14/15/19/20/21）词汇库页排版不同，只提取到零散词条。
- [ ] 小程序发音待接回：倾向改系统 TTS（参考 iOS 的 `AVSpeechSynthesizer` 方案），可彻底摆脱音频文件与 2M 主包限制。

## License

Apache License 2.0，见 `LICENSE`。浏览器原型固定在 commit `b479709`；数据与默写辅助函数保留仓库 Apache-2.0 署名。
