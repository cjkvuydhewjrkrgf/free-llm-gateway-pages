-- 渠道协议适配器：把「上游对官方客户端的特征校验」在 Worker 内补齐
--   none          直通（标准 OpenAI 兼容上游）
--   opencode-free OpenCode Zen 免费通道：CLI 指纹头 + 会话/请求 ID + body 合规化（强制流式 + tools）
--   cline-free    Cline 免费通道（CLI 形态头）
--   cline-vscode  Cline 免费通道（VSCode 扩展形态头，上游收紧时的备选）
ALTER TABLE channels ADD COLUMN adapter TEXT NOT NULL DEFAULT 'none';
