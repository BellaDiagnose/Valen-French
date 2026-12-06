# inbox.md — 随手记

想到什么就直接往下加一行，不用整理。整理时把内容搬到 `facts.md` / `decisions.md` / `taste.md` / `projects/`，并在这里标注 `已归档 YYYY-MM-DD`。

- 2026-12-06 本仓库的 `.gitignore` 与 `README.md` 对 `project.private.config.json` 的描述不一致（README 说已忽略，文件未出现在 git status 但 `.gitignore` 里没有该条目）。下次碰配置时确认是否需要补一行。
- 2026-12-06 修正：上一条是误判。`git check-ignore -v` 显示 `.gitignore:17` 已包含 `project.private.config.json`，README 描述一致，不需要改动。
