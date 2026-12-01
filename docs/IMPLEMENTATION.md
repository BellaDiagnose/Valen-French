# Learning assistant implementation

This branch implements the reviewed full-app prototype and the latest TTS scope.

## iOS

The SwiftUI application hosts the bundled `Resources/LearningApp.html` through
`LearningAppView`. The earlier native five-tab screens (`RootView`, `AppStore`,
`StudyEngine`, `WordBank`, `Theme`, `SpeechService` …) and their
`Words.json` / `Science.json` were removed; the tag `ios-v0.8.4` still has them
for comparison or rollback. This is a hybrid interface, not a claim that the
HTML has been rewritten as native SwiftUI controls. It needs no hosted website.

Apple `AVSpeechSynthesizer` supplies all speech through a restricted main-frame
bridge: language selection, slow playback, pause/resume, text-boundary progress,
repeated dictation prompts and one-shot playlist selection. There is no cloud
TTS. Actual speech quality, installed voices, interruptions and offline behavior
must be tested on an iPhone/iPad.

Model requests use native URLSession so they do not depend on browser CORS. The
provider API key is stored in Keychain, not localStorage. The previous plaintext
key is migrated only after a successful Keychain write. Responses from an old
learner are rejected by the learning UI. Old study records are copied once to
Bella; original UserDefaults remain unchanged as a rollback source. Export
opens the native share sheet. Restore uses the reviewed archive validation.

The reviewed interface is in `docs/Bella_Valen_Full_App_Prototype.html`. After
updating it run `node tools/sync-learning-ui.cjs`. That produces the native
bundle, removes seeded demonstration progress and injects the same planner
used by the mini-program. It does not modify the Library artifact.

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

## Validation

Run `node --test tests/*.test.cjs`. CI also runs an unsigned iOS Simulator build
on macOS. Linux checks cover catalogs, isolation, migrations, rules, budgets,
archive validation, native bridge callbacks and the proxy authentication gate.

Before release: pass the macOS build, import/restore on a device, test both
learners, TTS interruptions, dictation repetition, handwriting with keyboard,
WeChat WXML compilation, true offline behavior and a real configured model.
