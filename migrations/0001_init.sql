-- Free LLM 网关 · 初始化表结构
-- 应用：wrangler d1 migrations apply free-llm-gateway --local|--remote

-- ============ 运行期 KV（计数 / 时间戳 / 开关状态）============
CREATE TABLE IF NOT EXISTS meta (
  key        TEXT PRIMARY KEY,
  value      TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

-- ============ 全局设置（KV，值为 JSON）============
CREATE TABLE IF NOT EXISTS settings (
  key        TEXT PRIMARY KEY,
  value      TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

-- ============ 上游渠道（一家 token 供应商 = 一条渠道）============
CREATE TABLE IF NOT EXISTS channels (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  name          TEXT NOT NULL UNIQUE,               -- 渠道名（后台展示、/v1/models 的 owned_by）
  provider      TEXT NOT NULL DEFAULT 'openai-compatible',
  base_url      TEXT NOT NULL,                      -- https://api.openai.com/v1 ；本地自测可用 mock://local
  api_key       TEXT NOT NULL DEFAULT '',           -- AES-GCM 密文，明文不落库
  protocol      TEXT NOT NULL DEFAULT 'auto',       -- auto | json | sse | ws
  models        TEXT NOT NULL DEFAULT '[]',         -- JSON 数组；'*' 表示接受任意模型名
  model_map     TEXT NOT NULL DEFAULT '{}',         -- JSON：对外模型名 → 上游模型名
  extra_headers TEXT NOT NULL DEFAULT '{}',         -- JSON：附加请求头
  ws_path       TEXT,                               -- WebSocket 上游路径，缺省 /chat/completions
  priority      INTEGER NOT NULL DEFAULT 0,         -- 越大越优先
  timeout_ms    INTEGER NOT NULL DEFAULT 120000,
  enabled       INTEGER NOT NULL DEFAULT 1,
  remark        TEXT NOT NULL DEFAULT '',
  created_at    INTEGER NOT NULL,
  updated_at    INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_channels_enabled ON channels(enabled, priority DESC);

-- ============ 网关入站 API Key（只存 sha256，明文仅创建时返回一次）============
CREATE TABLE IF NOT EXISTS api_keys (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  name           TEXT NOT NULL,
  key_hash       TEXT NOT NULL UNIQUE,
  key_prefix     TEXT NOT NULL,                     -- sk-llm-abcd…（展示用）
  enabled        INTEGER NOT NULL DEFAULT 1,
  expires_at     INTEGER,                           -- NULL = 永不过期
  quota_total    INTEGER,                           -- NULL = 不限次数
  quota_used     INTEGER NOT NULL DEFAULT 0,
  allowed_models TEXT NOT NULL DEFAULT '[]',        -- JSON 数组，[] = 不限模型
  last_used_at   INTEGER,
  remark         TEXT NOT NULL DEFAULT '',
  created_at     INTEGER NOT NULL,
  updated_at     INTEGER NOT NULL
);

-- ============ 请求日志（网关出站调用与结果）============
CREATE TABLE IF NOT EXISTS request_logs (
  id                INTEGER PRIMARY KEY AUTOINCREMENT,
  created_at        INTEGER NOT NULL,
  request_id        TEXT,
  endpoint          TEXT NOT NULL,                  -- /v1/chat/completions
  transport         TEXT,                           -- json | sse | ws
  stream            INTEGER NOT NULL DEFAULT 0,
  model             TEXT,                           -- 客户端请求的模型名
  upstream_model    TEXT,                           -- 实际发往上游的模型名
  channel_id        INTEGER,
  channel_name      TEXT,
  key_id            INTEGER,
  key_name          TEXT,
  auth_source       TEXT,                           -- env | db | anonymous
  status            INTEGER NOT NULL DEFAULT 0,
  duration_ms       INTEGER,
  first_byte_ms     INTEGER,
  prompt_tokens     INTEGER,
  completion_tokens INTEGER,
  total_tokens      INTEGER,
  error             TEXT,
  client_ip         TEXT
);
CREATE INDEX IF NOT EXISTS idx_logs_time ON request_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_logs_key ON request_logs(key_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_logs_channel ON request_logs(channel_id, created_at DESC);
