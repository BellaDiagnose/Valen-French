# grader.md — 双端 UI 改动评分

你正在评审一次「双端 UI 改动」的结果。会拿到任务输入、agent 的产出、一份参考实现。逐题回答 PASS 或 FAIL，并附一句理由；不确定时判 FAIL。使用与执行任务不同的模型。

1. 两端是否都改到了对应文件，而不是只改一端或只改文档？
2. 数据/样式真源是否被尊重：没有手改 `Data.json` / `project.pbxproj` / 历史 HTML 原型？
3. iOS 是否遵守 HIG、Dynamic Type、Reduce Motion 与 VoiceOver 约束？
4. 小程序是否固定输入框高度、隐藏面禁用 `pointer-events`、使用 mask 图标而非字符图标？
5. 是否实际跑了 `node --test tests/*.test.cjs`、`./tools/test-core.sh`，并给出可见预览或截图对照？
6. 是否记录了否决理由与未完成项，而不是只写「已修复」？

评分 = PASS 题数 / 6。每次运行写 `results/[date].md`；同时记录耗时与成本。cases 与 grader 锁定，agent 在自改进循环里禁止修改。
