# BQG Agent 自动生产约定（PixelFX 侧）

本文件补充 `docs/PRODUCTION_PIPELINE.md`。PixelFX Agent 的目标是自动完成 PixelFX 侧全部生产工作，并以可审查的证据交付给 BQG；不负责 Godot 集成和游戏最终验收。

## 自动执行默认值

收到带有 BQG requirement ID 的任务后：
1. 读取任务 Brief、Contract 和本仓库生产规范；从任务记录和仓库内容补齐已有信息。
2. 自动执行复用检索，并实际渲染候选；不要求人提供候选列表。
3. Brief 已明确视觉方向时直接制作；方向开放时生成 3–5 个实质不同方案供人选择。
4. 完成 draft、render/inspect 和至少三轮有效 refine。三轮是内部质量门禁，不是三次人工审批。
5. 运行 `node tools/check.mjs <effect-id>`，修复 FAIL，并复核全部 warning。
6. 运行最终 sheet 导出，检查 PNG/JSON/manifest 一致性。
7. 生成 README、production record、预览证据和交付包；提交或交付给 BQG。
8. 所有证据齐全后才更新 `PIXELFX_READY`，并通知 BQG Orchestrator 自动启动 intake。

## 仅在这些情况请求人

- Brief 缺少触发语义、目标对象、目标尺寸或验收标准，无法安全推断。
- 视觉方向开放且无法从已有设计规范确定唯一方向。
- 需要改变已批准设计方向或 Contract 语义。
- 自动修复三次仍不能通过，或本地渲染/导出环境不可用。

其他情况自主完成，不逐轮询问是否继续。人只需要确认设计方向和处理真正的阻塞决策。

## 自动化证据

每轮精修记录 issue → change → render → result；最终交付记录 source commit、effect/Contract version、Check 输出、PNG/JSON 实际元数据、manifest 校验和预览证据。不能以命令执行成功代替视觉质量判断。

## 权限边界

- 只修改 PixelFX 仓库及其生产产物。
- 不创建或修改 BQG 的 Godot 场景、Resource、玩法脚本、物理或事件时序。
- 不擅自改变共享 Contract；跨仓库 Contract 变更必须提出并协调。
- `PIXELFX_READY` 仅代表 PixelFX 侧可交付，不代表 BQG 集成或验收完成。
