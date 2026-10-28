# 文档整理记录 — 2026-10-28

本记录供其他 Agent / 对话接手时追溯。本轮经用户授权，按项目整理过程文档；只处理文档，不提交或推送 Git。

## 结果与当前入口

已将 `docs/LOCAL_WORK_INDEX.md` 修正为基于最新原件记录的状态入口：Build 0.2.0 (133) 作为 2026-10-22–23 的最近已安装快照，Build 114 仅作 2026-10-07–08 历史；映射 10-20 与 10-22–23 的光流/窗口验收，区分未证实的性能门槛与未验收项目。不推断当前运行版本或当前是否有任务。`docs/LOCAL_VALIDATION.md` 原件保留未改。

## 逐文件变更

| 文件（相对项目根目录） | 操作 | 去向 / 保留副本 | 原因 |
|---|---|---|---|
| docs/TODAY_GOAL.md | 修改 | — | 将已结束的目标与旧计划明确标为历史并指向当前索引 |
| docs/REVIEW.md | 修改 | — | 将旧基线审查明确标为历史并指向当前索引 |
| docs/LOCAL_AI_HANDOFF.md | 修改 | — | 将旧交接说明明确标为历史并指向当前索引 |
| README.md | 修改 | — | 将 README 当前维护入口指向统一索引，保留历史审查与验证链接 |
| docs/LOCAL_WORK_INDEX.md | 新增 | — | 统一本机状态、下一步、限制与历史记录入口 |
| docs/LOCAL_WORK_INDEX.md | 修改 | — | 按 LOCAL_VALIDATION 最新 2026-10-22–23 记录纠正索引：Build 133 作为最近记录快照、Build 114 降为历史，逐项映射 NEXT_BETA 证据并保留未验收边界。 |
| docs/LOCAL_WORK_INDEX.md | 修改 | — | 使用稳定的源文件链接，避免依赖不确定的中英文标题锚点。 |

## 保留边界

保留 TODAY_GOAL、REVIEW、LOCAL_AI_HANDOFF、NEXT_BETA 及 LOCAL_VALIDATION 原件和原路径；新增索引只转述验收证据并标出记录日期/限制。未触碰源码、应用、运行环境、模型、测试数据或私人数据；未提交/推送。

## 验证

核对了 LOCAL_VALIDATION.md 的 2026-10-22–23 首节与 2026-10-20 光流条目；索引本地链接目标、尾随空格及冲突标记检查通过，相关受跟踪文档 `git diff --check` 通过，LOCAL_VALIDATION.md 未修改。finish 后核对 manifest 的最新 after SHA、原件备份 SHA 和记录动作表。未运行构建、应用、设备验收或代码测试；未探测当前部署。

## 恢复与原件

- 原件逐路径备份：`/Users/peter/.codex/backups/developer-doc-cleanup-2026-10-28/MoniView/originals/`。
- 机器可读清单（操作、原路径、去向、修改前后 SHA-256）：`/Users/peter/.codex/backups/developer-doc-cleanup-2026-10-28/MoniView/manifest.json`。
- 恢复删除/修改文件：从 originals 下同一路径复制回项目；先比较当前文件，避免覆盖其他 Agent 后续修改。
- 恢复归档：先恢复原路径，再核对引用；仅在确认没有后续编辑后移除本轮新增的归档目标。
- 本轮新建文档无旧副本；撤销前先核对清单中的 after_sha256。

## 后续本地提交授权（2026-10-28）

用户在上述整理完成后追加授权：将本次文档改动分别提交到各项目 Git 仓库，只包含本轮清单中的文件和本记录，排除其他 Agent 的改动，暂不推送。前文“未提交”的描述对应整理完成当时的状态。具体提交哈希见 [Developer 总记录](../DOCUMENT_CLEANUP_2026-10-28.md) 的本地提交回执，亦可通过本仓 git log 核对。
