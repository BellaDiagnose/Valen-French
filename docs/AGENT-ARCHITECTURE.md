# Agent 架构（BELLA / Valen-French）

依据 Greg Isenberg 的 agent 使用指南（[原帖](https://x.com/gregisenberg/status/2128546860163879229)，七部分全文通过[镜像](https://preview.youmind.com/landing/x-viral-articles/master-ai-agents-guide)核对）建立。核心思想只有一句：**把原本只在脑子里的东西写成 agent 能读的纯文本文件**。模型会换，文件留下。

> 2026-12-06：x.com 直取失败（`WebFetch` 本地 fallback 被禁用；syndication 接口返回 `{}`），因此用全文镜像核对内容，未擅自补写推文不存在的内容。

## 七部分 → 本仓库落点

| Greg 的部分 | 本仓库文件 | 作用 |
| --- | --- | --- |
| 1. 像带新人一样简报 | `briefs/BRIEF-TEMPLATE.md`、`AGENTS.md` | Goal / Context / Done looks like / Avoid / Check your work；开始前最多 5 个问题 |
| 2. 给记忆 | `brain/AGENTS.md`、`me.md`、`voice.md`、`facts.md`、`decisions.md`、`taste.md`、`inbox.md`、`handoff.md`、`projects/` | 每次任务前读，结束后追加；不删旧条目，冲突就问 |
| 3. 写自己的 skill | `skills/dual-platform-ui-change/`、`skills/ios-install-verify/` | 一页一 job；含步骤、完成检查、用户纠正过的错误 |
| 4. 用 eval 验证 | `evals/dual-platform-ui-change/`（cases / grader / results / log / held-out） | PASS/FAIL 打分；cases 与 grader 锁定；一次只改 skill 一处 |
| 5. 品味与自主权 | `brain/taste.md`、`AGENTS.md` 的自治边界 | 喜欢/讨厌的具体例子；可逆操作自主做，不可逆操作先问 |
| 6. 多 agent 并行 | 本文件的角色分工与 worktree 约定 | manager 派活、builder 隔离写、reviewer 用另一个模型只读评审 |
| 7. 接工具并定时 | `.github/workflows/`、`ios/Tools/install_iphone.sh`；定时草案见下文 | 云端构建、本机安装；定时任务只在用户明确要求时创建 |

## Vendored 插件：pstack

`plugins/pstack/` 是 `cursor/plugins/pstack` 的**原样入库副本**（MIT，版本 0.15.51，固定 commit `ab87fbc2134ca71833bfb23e44ac4cb398960053`，643 文件约 8 MB）。定位是**工程流程与原则插件**——workflow / principles / review / planning，不是视觉设计系统。本地说明见 [`plugins/pstack/README.local.md`](../plugins/pstack/README.local.md)，上游文档见该目录的 `README.md`。

- 可读：24 条 `skills/principle-*/SKILL.md`、22 个 `skills/poteto-mode/playbooks/`、10 篇 `docs/guide/`。
- 不自动执行：上游脚本 / automations 不接入本仓库构建或 CI；需要时摘成 `skills/` 里的一页本地 skill。
- 优先级：本仓库 `AGENTS.md` + `brain/` > `plugins/pstack/` > 通用最佳实践。冲突时本地规则赢，并写入 `brain/decisions.md`。
- 视觉真源仍是 `Theme.swift` / `learning.wxss`；pstack 没有色值或组件 token。
- 升级需用户确认：覆盖目录 → 更新 `README.local.md` 与 `plugins/README.md` 的固定点 → 在 `brain/decisions.md` 记录原因 → 跑测试。

## 分层

```text
plugins/pstack/（外部流程原则参考，只读）
        │
briefs/（意图）                     brain/（记忆与品味）
        │                                │
        ▼                                ▼
   AGENTS.md（入口规则：读什么、能做什么、做完怎么验）
        │
        ├── skills/（可复用的做事方法）
        ├── evals/（验证方法与锁定用例）
        └── docs/AGENT-ARCHITECTURE.md（角色与流程）
                    │
                    ▼
   iOS / miniprogram 代码与测试  ←→  CI / Release / 真机
```

## 每个任务的循环

1. 读 `AGENTS.md` → `brain/AGENTS.md` → `me/voice/facts/taste` → 项目页 → 相关 skill。
2. 把用户的一句话还原成 brief；缺信息先问（最多 5 个问题），大改动先给计划等确认。
3. 实现：按阶段走「分析 → 修改 → 验证」，不跳阶段；用户在中途反转时以最后一条指令为准。
4. 验证：跑 `node --test tests/*.test.cjs`、`./tools/test-core.sh`、Swift typecheck，UI 改动附预览。
5. 评审：对照 `brain/taste.md` 与对应 eval 的 grader 自评；不通过就回到第 3 步，不写「已修复」糊过去。
6. 收尾：更新 `brain/handoff.md`；新决定写 `decisions.md`，新事实写 `facts.md`，新否决理由写 `taste.md`；明确说明已提交 / 未提交 / 待装机。

## 角色分工

| 角色 | 谁来做 | 权限 | 产出 |
| --- | --- | --- | --- |
| Lead / 主会话 | 当前用户直接对话的 agent | 读全部；改本地文件；跑测试；写 handoff | 计划、实现、验证摘要、记忆更新 |
| Builder | 并行任务的 agent，各自一个 git worktree | 只改派给它的目录；不改 cases / grader / 真实记忆 | 代码 + 本任务日志 |
| Reviewer | **不同模型**的只读 agent | 只读 `brain/taste.md`、`evals/`、`briefs/` 与产物 | `ship / fix / start over` + 引用违反的规则 |
| Manager | 仅在 3 个以上互不依赖任务时启用 | 派活、收结果、跑 eval；不直接改业务代码 | 一份汇总：什么完成、什么失败、需用户决策什么 |

并行只适合有明确终点且有 eval 的任务；模糊、审美判断重的任务留在主会话。worktree 示例：

```bash
git worktree add ../valen-ios-flip -b ios-flip
git worktree add ../valen-mp-flip -b mp-flip
git worktree add ../valen-doc-audit -b doc-audit
```

## 自治边界

| 可自主 | 需确认 |
| --- | --- |
| 本地改文件、跑测试、生成预览 | `git commit` / `push` / 打 tag / 触发 Release |
| 追加 `brain/inbox.md`、`handoff.md` | 真机安装、删除文件、改数据真源 |
| 只读排查、写 `brain/proposed/` 提案 | 把提案合并进正式记忆、改 Key / Token |
| 按 skill 完成一页以内的重复工作 | 花钱、对外发送、任何不可逆操作 |

没有清单时 agent 会对所有事发问，反而拖慢节奏；上面这张表就是清单。

## eval 自改进循环（可交给 agent 跑）

前置：用**不同模型**盲跑同一 case 三次，填写 `evals/dual-platform-ui-change/results/` 的真实基线；手评 10 份结果校准 grader。之后：

1. 跑 eval，记录 PASS 率、耗时、成本。
2. 读失败项，选最常见的一个。
3. 只改 `skills/[name]/SKILL.md` 一处小改动。
4. 再跑 eval：分数涨了保留，没涨撤销。
5. 在 `evals/[name]/log.md` 写一行。

上限 20 轮；达到 95% 提前停，最后跑一次 held-out。cases 与 grader 永远锁定——否则 agent 会把测试改简单而不是把 skill 改好。

## 定时草案（未启用）

以下只是设计草案；**用户明确要求后**才创建自动化任务，且前两周只产出草稿不发送。

- 每日 07:30：读今天的待办与上次 handoff，产出「今日三件需决策的事 + 对应文件路径」，只写到 `briefs/today/`。
- 每晚 23:00：读当天会话，列用户纠正过、重复要求过、手工做过的事；把对 `brain/` 或 `skills/` 的修改建议写进 `brain/proposed/YYYY-MM-DD.md`，**不改正式文件**。
- 每次 `ios-v*` tag 后：核对 Release 里的 ipa 版本与 tag 一致（CI 已覆盖构建，这里只做一致性检查）。

## 反模式

- 把 `AGENTS.md` 写成百科全书：每个文件控制一页，超了拆分。
- 用「通常来说 / 已优化」代替路径、命令和验证结果。
- 结果不达预期时手改输出而不修 brief / skill；下次还会犯。
- 让 reviewer 用同一个模型评自己的输出；模型会偏心自己。
- 为了通过 eval 改 cases 或 grader。
- 只改一端 UI 就宣称对齐；只跑 typecheck 就宣称真机验证过。
