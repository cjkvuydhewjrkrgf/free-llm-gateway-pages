-- 0004: 供应商预设 + 账号池/中继池轮询
--
-- 轮询的两种形态（channels.rotation）：
--   account —— 单供应商多账号轮询（Cline：多个 Bearer Token，靠 x-client-type 身份头区分客户端）
--   egress  —— 单供应商多出口轮询（OpenCode Free：多个中继基址，各自走不同出口 IP）
--
-- 注意：Cloudflare Workers 的 fetch 无法指定出站代理（无 proxy 选项），
-- 所以"代理池"在网关侧实现为「基址池」：每条 egress 记录是一个与上游同构的中继/网关基址，
-- 出口 IP 的差异由这些中继自己负责。详见 plan/PLAN.md。

-- 渠道级：轮询模式 + 来自哪个内置预设
ALTER TABLE channels ADD COLUMN rotation TEXT NOT NULL DEFAULT 'none';
ALTER TABLE channels ADD COLUMN provider_preset TEXT;

-- 池条目：kind=account 用 api_key，kind=egress 用 base_url
CREATE TABLE IF NOT EXISTS channel_pool (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  channel_id    INTEGER NOT NULL,
  kind          TEXT NOT NULL DEFAULT 'account',   -- account | egress
  label         TEXT NOT NULL DEFAULT '',
  api_key       TEXT,                              -- AES-GCM 密文（kind=account）
  base_url      TEXT,                              -- kind=egress
  extra_headers TEXT NOT NULL DEFAULT '{}',        -- 每条目可带自己的附加头（中继鉴权等）
  meta          TEXT NOT NULL DEFAULT '{}',        -- 预留：oauth refresh_token / expires_at 等
  enabled       INTEGER NOT NULL DEFAULT 1,
  weight        INTEGER NOT NULL DEFAULT 1,
  fail_count    INTEGER NOT NULL DEFAULT 0,
  success_count INTEGER NOT NULL DEFAULT 0,
  cooldown_until INTEGER,
  last_used_at  INTEGER,
  last_error    TEXT,
  created_at    INTEGER NOT NULL,
  updated_at    INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_pool_channel ON channel_pool(channel_id, kind, enabled);

-- 请求日志：记录本次请求实际用的池条目
ALTER TABLE request_logs ADD COLUMN entry_label TEXT;
