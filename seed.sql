-- ============================================================
-- Free LLM Gateway - 渠道与模型映射种子数据
-- 由当前线上部署导出（渠道 api_key 为空，故不含任何密钥）
-- 导出时间: 2026-10-22T22:22:58.162Z
-- 包含: 2 个渠道 / 28 条模型映射 / 6 条设置
-- 用法: wrangler d1 execute <DbName> --remote --file=seed.sql
-- ============================================================

PRAGMA foreign_keys=OFF;

-- ---------- 渠道 ----------
INSERT OR REPLACE INTO channels (id, name, provider, base_url, api_key, protocol, models, model_map, extra_headers, ws_path, priority, timeout_ms, enabled, remark, created_at, updated_at, adapter, models_url, rotation, provider_preset, models_protocol, connect_timeout_ms, response_timeout_ms, max_retries, retry_delay_ms) VALUES (2, 'opencode-free', 'opencode-free', 'https://opencode.ai/zen/v1', '', 'sse', '["flint-40b-free"]', '{}', '{}', NULL, 0, 120000, 1, '无需真实 Key（固定 Bearer public）。上游校验 CLI 指纹并要求请求体 stream=true 且 tools 含 bash，适配器已自动补齐；仅接受流式。免费模型会上下架，建议保留 modelsUrl 动态拉取。额度/风控按出口 IP 计，可用"出口池"轮换多个中继基址。', 1792462968496, 1792657999431, 'opencode-free', '/models', 'egress', NULL, 'openai', NULL, NULL, NULL, NULL);
INSERT OR REPLACE INTO channels (id, name, provider, base_url, api_key, protocol, models, model_map, extra_headers, ws_path, priority, timeout_ms, enabled, remark, created_at, updated_at, adapter, models_url, rotation, provider_preset, models_protocol, connect_timeout_ms, response_timeout_ms, max_retries, retry_delay_ms) VALUES (3, 'kilo-free', 'kilo', 'https://api.kilo.ai/api/gateway', '', 'auto', '["kilo-auto/free","minimax/minimax-m3.1-flash:free","nvidia/nemotron-3.5-super-vl:free","reflection/beam-free","stealth/glyph-cluster","recursive/flint-v1.0:free","xingchen-agi/xing4.0-29b-a4b:free","dots-studio/dots-3-note-preview:free","liquid/lfm-2.5-2.6b:free","nvidia/nemotron-3.5-lightning:free","poolside/laguna-s-2.1:free","poolside/laguna-xs-2.1:free","cohere/north-mini-code:free","nvidia/nemotron-3.5-content-safety:free","nvidia/nemotron-3-ultra-550b-a55b:free","nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free","nvidia/nemotron-3-super-120b-a12b:free","openrouter/free"]', '{}', '{}', NULL, 10, 120000, 1, 'zen-gate 主力免费来源：Kilo 免费池，免凭据（仅 UA: zen-gate/1.4），不限制工具名，流式与非流式均支持。免费池提示词可能被上游记录，勿提交机密。', 1792639797267, 1792640084499, 'kilo-free', '/models', 'none', NULL, 'openai', NULL, NULL, NULL, NULL);

-- ---------- 模型映射 ----------
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (1, 'big-pickle', 2, 'big-pickle', 0, 1, '', 1792463823633, 1792463823633);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (2, 'beam-free', 2, 'beam-free', 0, 1, '', 1792463823633, 1792463823633);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (3, 'mimo-v2.6-flash-free', 2, 'mimo-v2.6-flash-free', 0, 1, '', 1792463823633, 1792463823633);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (4, 'nemotron-3.5-super-vl-free', 2, 'nemotron-3.5-super-vl-free', 0, 1, '', 1792463823633, 1792463823633);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (5, 'nemotron-3.5-lightning-free', 2, 'nemotron-3.5-lightning-free', 0, 1, '', 1792463823633, 1792463823633);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (7, 'longcat-2.5-preview-free', 2, 'longcat-2.5-preview-free', 0, 1, '', 1792463823633, 1792463823633);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (8, 'deepseek-v4.1-flash-free', 2, 'deepseek-v4.1-flash-free', 0, 1, '', 1792463823633, 1792463823633);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (9, 'glm-5.3-flash-free', 2, 'glm-5.3-flash-free', 0, 1, '', 1792463823633, 1792463823633);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (10, 'minimax-m3.1-flash-free', 2, 'minimax-m3.1-flash-free', 0, 1, '', 1792463823633, 1792463823633);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (11, 'kilo-auto/free', 3, 'kilo-auto/free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (12, 'minimax/minimax-m3.1-flash:free', 3, 'minimax/minimax-m3.1-flash:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (13, 'nvidia/nemotron-3.5-super-vl:free', 3, 'nvidia/nemotron-3.5-super-vl:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (14, 'reflection/beam-free', 3, 'reflection/beam-free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (15, 'stealth/glyph-cluster', 3, 'stealth/glyph-cluster', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (16, 'recursive/flint-v1.0:free', 3, 'recursive/flint-v1.0:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (17, 'xingchen-agi/xing4.0-29b-a4b:free', 3, 'xingchen-agi/xing4.0-29b-a4b:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (18, 'dots-studio/dots-3-note-preview:free', 3, 'dots-studio/dots-3-note-preview:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (19, 'liquid/lfm-2.5-2.6b:free', 3, 'liquid/lfm-2.5-2.6b:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (20, 'nvidia/nemotron-3.5-lightning:free', 3, 'nvidia/nemotron-3.5-lightning:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (21, 'poolside/laguna-s-2.1:free', 3, 'poolside/laguna-s-2.1:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (22, 'poolside/laguna-xs-2.1:free', 3, 'poolside/laguna-xs-2.1:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (23, 'cohere/north-mini-code:free', 3, 'cohere/north-mini-code:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (24, 'nvidia/nemotron-3.5-content-safety:free', 3, 'nvidia/nemotron-3.5-content-safety:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (25, 'nvidia/nemotron-3-ultra-550b-a55b:free', 3, 'nvidia/nemotron-3-ultra-550b-a55b:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (26, 'nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free', 3, 'nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (27, 'nvidia/nemotron-3-super-120b-a12b:free', 3, 'nvidia/nemotron-3-super-120b-a12b:free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (28, 'openrouter/free', 3, 'openrouter/free', 0, 1, '', 1792644079990, 1792644079990);
INSERT OR REPLACE INTO model_mappings (id, name, channel_id, upstream_model, priority, enabled, remark, created_at, updated_at) VALUES (29, 'flint-40b-free', 2, 'flint-40b-free', 0, 1, 'zen-gate 免费模型补齐', 1792657379172, 1792657379172);

-- ---------- 重试/冷却设置 ----------
INSERT OR REPLACE INTO settings (key, value, updated_at) VALUES ('cooldownSeconds', '30', 1792474971596);
INSERT OR REPLACE INTO settings (key, value, updated_at) VALUES ('cooldownThreshold', '3', 1792474971596);
INSERT OR REPLACE INTO settings (key, value, updated_at) VALUES ('entryCooldownSeconds', '30', 1792474971596);
INSERT OR REPLACE INTO settings (key, value, updated_at) VALUES ('maxAttempts', '3', 1792474971596);
INSERT OR REPLACE INTO settings (key, value, updated_at) VALUES ('maxRetries', '3', 1792475794975);
INSERT OR REPLACE INTO settings (key, value, updated_at) VALUES ('retryDelayMs', '1200', 1792475794975);

-- ---------- meta ----------
INSERT OR REPLACE INTO meta (key, value, updated_at) VALUES ('admin_session_epoch', '1', 1792463705392);

-- 让 /v1/models 立刻反映种子数据
DELETE FROM model_cache;
