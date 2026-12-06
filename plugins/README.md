# plugins/

本目录放 **vendored**（原样入库）的第三方 agent 插件，不与本仓库自有的 `skills/` 混放。

| 插件 | 来源 | 固定版本 | 定位 |
| --- | --- | --- | --- |
| [`pstack/`](pstack/README.local.md) | `cursor/plugins/tree/main/pstack` | `ab87fbc2134ca71833bfb23e44ac4cb398960053` / 0.15.51 | 工程流程与原则插件（workflow / principles / review / planning），**不是视觉设计规范** |

升级规则：重新取上游指定 commit 覆盖目录 → 更新 `README.local.md` 的 commit / version → 在 `brain/decisions.md` 追加一行「为什么升级」。不要在本地修改上游文件；用法和取舍写进本仓库的 `AGENTS.md` / `brain/` / `docs/`。
