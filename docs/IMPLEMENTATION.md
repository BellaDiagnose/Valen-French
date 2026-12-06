# Learning assistant implementation

This branch implements the reviewed full-app prototype and the latest TTS scope.

## iOS

The SwiftUI application renders the learning UI natively (`ios/ValenFrench/UI/`) and
runs a Swift port of the engine (`ios/ValenFrench/Core/`). There is no WKWebView
and no bundled HTML: the interface is SwiftUI views over a single `Screen`
snapshot, so safe areas, scrolling and input are handled by the system rather
than by injected CSS. The earlier five-tab native screens were removed in
`ios-v0.8.5` and the prototype-HTML host in `ios-v0.9.0`; both remain reachable
from their tags for comparison. It needs no hosted website.

Apple `AVSpeechSynthesizer` supplies all speech directly (`Services/SpeechService.swift`):
French cards read in `fr-FR`, science entries in `en-IE`. There is no cloud TTS.
Actual speech quality, installed voices, interruptions and offline behavior must
be tested on an iPhone/iPad.

Model requests use native URLSession (`Services/CoachService.swift`). The
provider token is stored in Keychain. Old study records written by the pre-0.8
native app (`french_memory_v2`, `science_memory_v1`, `french_verb_memory_v1`,
second-based timestamps) are copied once into Bella's profile and the originals
are left untouched as a rollback source. Export opens the native share sheet;
restore reuses the archive validation from `Core/Planner.swift`.

The reviewed design is still `docs/Bella_Valen_Full_App_Prototype.html`, used as
a visual reference only. After changing `miniprogram/core/{words,science}.js`
run `node tools/export-data.cjs` to regenerate `ios/ValenFrench/Resources/Data.json`;
`./tools/test-core.sh` then checks it is in sync and runs the 115 local
assertions. It does not modify the Library artifact.

## WeChat mini-program

`pages/learning/learning` is the only registered page. The earlier split pages
(home / french / science / settings) were removed; recover them from commit
`733cc54` if a comparison is needed.

Layout (mini-program root is `miniprogram/`; only `pages/**` are registered
pages, `core/` is a plain CommonJS library required by the page):

```
miniprogram/
├── app.{js,json,wxss}
├── core/            # 学习内核：无 Page()，纯 JS
│   ├── app.js       # create()/view()/dispatch()，页面只 require 这个
│   ├── engine.js    # 记忆算法（原型移植）
│   ├── planner.js   # 今日方案排卡
│   ├── recall.js    # 默写提示与判分
│   ├── words.js     # 法语词库 + 语法 + 变位
│   └── science.js   # 生物 / 化学知识点与公式
└── pages/
    └── learning/    # 启动页，薄壳（导航适配 + 转发 action）
```

The new native WXML page uses `core/app.js` with
versioned Bella/Valen records, one-time legacy copy, executable daily tasks,
complete French/science catalogs, grammar, conjugations, formulas, recall,
choice questions, a compact configuration panel, timed practice, handwritten
answers saved as pending, review buckets, stage charts and export/restore.

There is **no mini-program TTS, audio download, synthesized audio cache, audio
playlist, audio dictation or speaker API**. Its countdown is text-only timed
practice. Handwriting is retained ink, not OCR or automated handwriting grading.

Provider keys must not be entered into or packaged with the mini-program.
Optional model assessments call the authenticated server at `/assess`; enter its
HTTPS URL and access token in settings. The token is memory-only. The example
server uses Node 20+, `HY_API_KEY`, optional `HY_BASE_URL`/`HY_MODEL`, and a strong
`APP_ACCESS_TOKEN`. It binds to localhost by default. Put it behind authenticated
HTTPS and add the request domain in WeChat developer settings. No service has
been deployed by this change. The in-memory hourly limit is per-process; use a
shared quota store before running multiple instances.

## Data and learning boundaries

- Fresh accounts have no fabricated mastery. Old data is copied, not deleted.
- Same-day success does not inflate stages. Forgotten items reset to stage 0;
  long-term items return for a 90-day review.
- Task content count scales with minutes; completed tasks are preserved.
- Listening is not mastery. Handwriting/free explanation remains pending.
- The iOS chart uses measured recall observations, not a fitted personal
  forgetting model. The mini-program plots the same kind of observed gap-bin recall curve with
  native Canvas and keeps missing bins empty.
- Valen's dedicated primary-school curriculum and officially verified course
  mappings are still content work, not fabricated from Bella's science pack.
- Hy reminders do not automatically grade free answers or rewrite the plan.

## Motion and design decisions

[cursor/plugins 的 `pstack`](https://github.com/cursor/plugins/tree/main/pstack) 是工程流程 / 原则插件，**不含视觉规范或 design token**，所以不能照搬一套色值与组件。这里只采用其中可验证的设计原则：

| 原则 | 在卡片上的落点 |
| --- | --- |
| subtract-before-add | 不再为动画复制一份卡面状态；`Screen` 同时给出 `cardFront` / `cardBack`，`flip` 只决定朝向 |
| experience-first | 翻面用 0.32s 3D 旋转 + 卡面标签过渡，系统「减少动态效果」开启时立即切换 |
| minimize-reader-load | 卡头固定显示当前是「记忆 / 例句」还是「知识点 / 补充」，不靠颜色暗示语义 |
| visual parity | iOS 与小程序使用相同两面模型、相同 360ms 曲线与 22rpx/11pt 标签尺度 |
| prove-it-works | 测试断言两面字段、当前面标签和翻转状态，而不是只检查样式文件存在 |

## Validation

Run `node --test tests/*.test.cjs`. CI also runs an unsigned iOS Simulator build
on macOS. Linux checks cover catalogs, isolation, migrations, rules, budgets,
archive validation, native bridge callbacks and the proxy authentication gate.

Before release: pass the macOS build, import/restore on a device, test both
learners, TTS interruptions, dictation repetition, handwriting with keyboard,
WeChat WXML compilation, true offline behavior and a real configured model.
