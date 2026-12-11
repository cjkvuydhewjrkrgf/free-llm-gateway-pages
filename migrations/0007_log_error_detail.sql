-- 0007: 请求日志的错误详情（上游状态码 / 错误码 / 错误正文）
--
-- 背景：原先只把 `error` 写成一行的 "upstream 400"，排障时既看不到上游业务错误码，
-- 也看不到上游返回的错误正文（"为什么 400"）。这里补齐四个字段：
--
--   upstream_status  INTEGER  上游真实 HTTP 状态码（网关对外可能返回不同的码，如 502）
--   error_kind       TEXT     错误分类：upstream | network | timeout | rejected | internal
--   error_code       TEXT     上游/适配器给的业务错误码，如 invalid_request_error、insufficient_quota
--   error_body       TEXT     上游错误响应正文原文（截断，见 ERROR_BODY_LIMIT）
--
-- `error` 字段语义不变：仍是一行摘要（错误码 + 消息），列表页直接展示。

ALTER TABLE request_logs ADD COLUMN upstream_status INTEGER;
ALTER TABLE request_logs ADD COLUMN error_kind TEXT;
ALTER TABLE request_logs ADD COLUMN error_code TEXT;
ALTER TABLE request_logs ADD COLUMN error_body TEXT;
