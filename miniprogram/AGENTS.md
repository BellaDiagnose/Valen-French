# miniprogram/AGENTS.md — 小程序本地规则

适用目录：`miniprogram/`。通用规则见仓库根 `AGENTS.md` 和 `brain/AGENTS.md`。

## 工程约定

- 微信开发者工具导入**仓库根目录**，不是本目录。工程配置只有仓库根 `project.config.json`（`miniprogramRoot: "miniprogram/"`）；本目录再放一份会报 `app.json is not found`。
- `pages/learning/learning` 是唯一注册页；不要恢复 home / french / science / settings 分页。
- `core/` 是纯 CommonJS 学习内核，禁止 `Page()` / `wx.*` 调用；页面只 `require('./core/app.js')`。
- 词库 / 科学数据在 `core/words.js`、`core/science.js`，是双端唯一真源；改完必须跑 `node tools/export-data.cjs` 更新 iOS 生成物。

## 验证

```bash
node --test tests/*.test.cjs         # 在仓库根执行
node --check miniprogram/core/app.js
node --check miniprogram/pages/learning/learning.js
```

Chrome headless 预览只是近似，不能替代微信开发者工具；但可用来检查 flex 压缩、tab bar 贴底、卡片翻转样式。历史预览生成方式记录在 `brain/handoff.md`。

## UI 约束

- 样式集中在 `pages/learning/learning.wxss`；图标集中在 `pages/learning/icons.wxss`（mask + `currentColor` 的 inline SVG），不要退回字符图标。
- 原型 CSS 按 px→rpx ×2 移植；色值真源是 `learning.wxss` 与 iOS `Theme.swift`，历史 HTML 原型只作参考。
- 输入法场景：`.recall-input` 固定高度、`flex-shrink:0`，操作按钮不能压住输入。
- 卡片翻转用 `flip-scene + rotateY + backface-visibility`；隐藏面 `pointer-events:none`；支持 `prefers-reduced-motion`。
- 顶栏为 `navigationStyle: custom`，右侧按 `wx.getMenuButtonBoundingClientRect()` 给胶囊留位。

## 边界

- 小程序没有 TTS、音频下载、手写 OCR；倒计时是纯文本计时，手写是笔迹保留。
- Provider Key 不进小程序包，也不写进仓库；可选模型代理只在设置页内存里保存 token。
- 真机使用 Hy4 前需把 `tokenhub.tencentmaas.com` 配进微信公众平台 request 合法域名。
