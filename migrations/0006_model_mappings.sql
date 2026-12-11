-- 模型映射（虚拟模型）：客户端可见的「虚拟模型名」→（渠道 + 上游真实模型）。
--
--   name            对外模型名（客户端在 /v1/models 看到、在请求体里 model 字段填的名字）
--   channel_id      归属渠道（外键语义，渠道停用/删除后该条映射自然失效）
--   upstream_model  发往该渠道时替换成的真实模型名（从该渠道「支持的模型」里选）
--   priority        同一虚拟模型名下多条时的候选顺序（越大越优先，用于故障转移）
--
-- 一个虚拟模型名可以有多条记录：一条 = 一个候选（渠道 + 上游模型），
-- 请求时按 priority DESC 依次尝试，失败可重试的自动切下一条。
-- 同一 (name, channel_id, upstream_model) 唯一，避免重复候选。
--
-- 与 channels.model_map 的关系：model_map 是渠道级 JSON 别名表，
-- 只在「未命中映射表、退回渠道匹配」时仍然生效（向后兼容）。

CREATE TABLE IF NOT EXISTS model_mappings (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  name           TEXT    NOT NULL,
  channel_id     INTEGER NOT NULL,
  upstream_model TEXT    NOT NULL,
  priority       INTEGER NOT NULL DEFAULT 0,
  enabled        INTEGER NOT NULL DEFAULT 1,
  remark         TEXT    NOT NULL DEFAULT '',
  created_at     INTEGER NOT NULL,
  updated_at     INTEGER NOT NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_model_mappings_unique ON model_mappings (name, channel_id, upstream_model);
CREATE INDEX IF NOT EXISTS idx_model_mappings_name ON model_mappings (name, enabled, priority);
CREATE INDEX IF NOT EXISTS idx_model_mappings_channel ON model_mappings (channel_id);
