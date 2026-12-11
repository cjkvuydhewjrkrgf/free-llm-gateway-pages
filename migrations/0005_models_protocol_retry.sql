-- 0005: 模型清单拉取协议（两种）+ 出站重试机制
--
-- 1) 模型清单协议 channels.models_protocol
--      auto      —— 按协议适配器推断（内置适配器都是 OpenAI 兼容形态 → openai）
--      openai    —— GET {models_url}，Authorization: Bearer <key>
--                   响应 { object:'list', data:[{ id }] }
--      anthropic —— GET {models_url}，x-api-key + anthropic-version: 2023-06-01
--                   响应 { data:[{ id, display_name }], has_more, last_id }，按 has_more 自动翻页
--
-- 2) 重试与超时（均为"渠道级覆盖"，NULL = 用全局 settings 里的默认值）
--      connect_timeout_ms   等待上游响应头的上限
--      response_timeout_ms  读响应体上限（流式 = 数据块间隔；非流式 = 整体时长）
--      max_retries          同一目标内最大重试次数（0 = 不重试）
--      retry_delay_ms       重试间隔
--    另有既有的 channels.timeout_ms 作为"整次出站（含重试）的硬上限"，0 = 不限。

ALTER TABLE channels ADD COLUMN models_protocol TEXT NOT NULL DEFAULT 'auto';
ALTER TABLE channels ADD COLUMN connect_timeout_ms INTEGER;
ALTER TABLE channels ADD COLUMN response_timeout_ms INTEGER;
ALTER TABLE channels ADD COLUMN max_retries INTEGER;
ALTER TABLE channels ADD COLUMN retry_delay_ms INTEGER;
