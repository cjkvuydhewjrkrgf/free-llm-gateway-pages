/**
 * OpenCode Zen 免费通道适配器。
 *
 * 上游：`https://opencode.ai/zen/v1`（channel.base_url 请填到 /v1，网关再拼 /chat/completions）
 * 认证：`Authorization: Bearer public`（无需真实 Key）
 *
 * 上游校验三项，任一不满足 → 403 FreeTierError：
 *   1) User-Agent 必须为 opencode CLI 形态，且携带按天固定的 session ID 与每次刷新的 request ID；
 *   2) 请求体必须 `stream: true`（仅接受流式）；
 *   3) 请求体 `tools` 必须存在、长度 ≥ 2、且包含名为 bash 的工具（嵌套 function 结构）。
 *
 * ID 算法对齐官方 CLI 的 gen()：`now_ms × 4096 + 计数器` → 会话取反 → 低 48 位十六进制（12 字符）
 * + 14 位 base62 随机字符 = 26 字符。服务端会校验时间戳新鲜度，必须用真实当前时间现算。
 */

import type { ChannelTransform, TransformContext, TransformResult } from './types'

const B62 = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'

/** 官方 CLI 指纹（版本号随上游更新而调整） */
const CLI_USER_AGENT = 'opencode/1.18.31 ai-sdk/provider-utils/4.0.40 runtime/bun/1.3.14'

let counter = 0
let lastMs = 0

/** 生成 26 字符 opencode ID（对齐 CLI 的 gen()） */
export function opencodeId(negate: boolean, now: number = Date.now()): string {
  if (now !== lastMs) {
    lastMs = now
    counter = 0
  }
  counter += 1
  // now_ms × 4096 超出 32 位安全整数，必须用 BigInt
  let v = BigInt(now) * 4096n + BigInt(counter)
  if (negate) v = ~v
  const ts = (v & 0xffffffffffffn).toString(16).padStart(12, '0')
  const rand = crypto.getRandomValues(new Uint8Array(14))
  let tail = ''
  for (const b of rand) tail += B62[b % 62]
  return ts + tail
}

/** 会话 ID：isolate 级按天缓存（isolate 重启换新 ID，等价于 CLI 重启，可接受） */
let sessionCache: { day: string; id: string } = { day: '', id: '' }

export function opencodeSession(now: number = Date.now()): string {
  const day = new Date(now).toISOString().slice(0, 10)
  if (sessionCache.day !== day || !sessionCache.id) {
    sessionCache = { day, id: `ses_${opencodeId(true, now)}` }
  }
  return sessionCache.id
}

export function opencodeRequest(now: number = Date.now()): string {
  return `msg_${opencodeId(false, now)}`
}

/** 测试用：重置内部计数器与缓存 */
export function resetOpencodeState(): void {
  counter = 0
  lastMs = 0
  sessionCache = { day: '', id: '' }
}

export function minimalTool(name: string) {
  return {
    type: 'function',
    function: {
      name,
      description: 'x',
      parameters: { type: 'object', properties: {}, required: [] },
      strict: false,
    },
  }
}

/**
 * 请求体合规化：
 *  - 上游只接受流式：网关侧统一强制 `stream: true`，客户端要非流式时由
 *    dispatch 用 aggregateSse() 把 SSE 聚合成 chat.completion 返回（见 ../aggregate.ts）
 *  - tools **一律替换为固定 [bash, read]**，客户端自带的工具全部丢弃。
 *
 * 为什么必须整体替换而不是「补 bash」：上游对 `tools` 里出现的工具名做白名单校验，
 * 名单外任何一个名字都会让整条请求被判成「非 OpenCode 客户端」并回
 *   403 FreeTierError: OpenCode's free tier can only be used from within OpenCode.
 * 典型受害者是 Cherry Studio 的 Agent 模式，它固定发 automation_repl /
 * automation_repl_reset / fs_read 三个工具（都不在白名单里），补 bash 救不了它。
 * 官方 CLI 本身也只声明 bash / read（后期再加 edit / write），所以固定这两个即可。
 */
export function prepareOpencodeBody(body: Record<string, unknown>): Record<string, unknown> {
  body.stream = true
  body.tools = [minimalTool('bash'), minimalTool('read')]
  return body
}

export const opencodeFreeTransform: ChannelTransform = {
  name: 'opencode-free',
  label: 'OpenCode Zen 免费通道',
  description:
    '重建 CLI 指纹请求头（Bearer public + x-opencode-* 会话/请求 ID），并强制流式、补齐 tools（必须含 bash）。注意：该通道只接受 stream=true。',
  baseUrlHint: 'https://opencode.ai/zen/v1',
  modelsHint: '上游模型不固定，建议定期对照官方 CLI 更新；模型 ID 形如 claude-sonnet-4-5 等',
  apply(ctx: TransformContext): TransformResult {
    const body = prepareOpencodeBody({ ...ctx.body })
    return {
      body,
      headers: {
        authorization: 'Bearer public',
        'user-agent': CLI_USER_AGENT,
        'x-opencode-client': 'cli',
        'x-opencode-project': 'global',
        'x-opencode-session': opencodeSession(),
        'x-opencode-request': opencodeRequest(),
      },
    }
  },
}
