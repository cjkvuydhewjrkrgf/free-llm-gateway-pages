-- 渠道容错 + 动态模型清单
--   channels.models_url    非空时从该地址动态拉取模型清单（可为绝对 URL，或相对 base_url 的路径）
--   model_cache            拉取结果的落库缓存（按渠道一行，避免每个请求都打上游）
--   request_logs.attempts  本次请求实际尝试的渠道次数（>1 表示发生了故障转移）
--   request_logs.trail     尝试轨迹，形如 "primary(503) → backup(200)"，便于排障

ALTER TABLE channels ADD COLUMN models_url TEXT;

CREATE TABLE IF NOT EXISTS model_cache (
  channel_id INTEGER PRIMARY KEY,
  models     TEXT NOT NULL,
  fetched_at INTEGER NOT NULL,
  source     TEXT,
  error      TEXT
);

ALTER TABLE request_logs ADD COLUMN attempts INTEGER NOT NULL DEFAULT 1;
ALTER TABLE request_logs ADD COLUMN trail TEXT;
