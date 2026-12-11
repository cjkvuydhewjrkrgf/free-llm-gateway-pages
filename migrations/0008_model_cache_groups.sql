-- 0008: 模型清单的分组信息（Cline 「推荐模型」接口）
--
-- 背景：Cline 的 `GET /ai/cline/recommended-models` 返回的不是 OpenAI 那种平铺列表，
-- 而是按「免费 / 推荐 / Cline Pass / Cline Cloud」分组的对象：
--   { recommended:[...], free:[...], clinePass:[...], clineCloud:[...] }
-- 其中 `free` 才是官方免费额度（不消耗 credits），其余为付费/订阅档。
--
-- 平铺后的模型 ID 仍存在 model_cache.models（保持既有读取路径不变），
-- 这里新增 groups 存归一化分组 JSON，用于后台标注「哪些模型是免费的」：
--   {"free":["cline-free/deepseek-v4.1-flash"],"recommended":[...]}
--
-- 非分组协议（openai / anthropic）写入 NULL，读取端按「无分组信息」处理。

ALTER TABLE model_cache ADD COLUMN groups TEXT;
