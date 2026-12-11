/**
 * Kilo 免费池通道适配器。
 *
 * 上游：`https://api.kilo.ai/api/gateway`（channel.base_url 请填到 /api/gateway，网关再拼 /chat/completions）
 * 认证：**完全无需凭据** —— 不带 Authorization、不带任何 Key，只带一个固定 User-Agent。
 *
 * 这是 zen-gate（github.com/LAGcomcom/zen-gate）的主力免费来源，它的源码把这条通道
 * 描述为「一个固定 base URL、每轮一个普通 POST、和 Zen 通道相同的流式纪律」。
 * 相比 opencode-free 通道的关键优势：
 *   1) 不做工具名白名单校验 —— 客户端带什么 tools 就转发什么，因此 Cherry Studio
 *      Agent 模式的 automation_repl / fs_read 不会被判成「非官方客户端」而回 403；
 *   2) 同时接受非流式与流式，非流式请求可直出 JSON，无需 SSE 聚合；
 *   3) 免凭据，上游只在模型清单里以 isFree 标记出免费那一段（付费 id 无 key 会回
 *      PAID_MODEL_AUTH_REQUIRED），所以模型清单要按 isFree 过滤。
 *
 * 唯一需要模仿的就是 UA：上游对无凭据调用认这个头，换成默认 UA（比如 Workers
 * 的 undici 默认值）可能被 WAF 拦或返回空。这里固定成 zen-gate 自己用的那个值，
 * 因为经本机与 Cloudflare 边缘双向实测，带它都能拿到 200。
 */

import type { ChannelTransform, TransformContext, TransformResult } from './types'

/** Kilo 网关根路径（渠道 base_url 应填写这个值） */
export const KILO_BASE_URL = 'https://api.kilo.ai/api/gateway'

/** 上游认的无凭据 UA，与 zen-gate 的 kiloUserAgent 保持一致 */
export const KILO_USER_AGENT = 'zen-gate/1.4'

/**
 * 请求体无需改写：上游接受任意 tools、也接受非流式。
 * 保留 stream 原值，让 dispatch 决定是自己聚合还是直通。
 */
export function prepareKiloBody(body: Record<string, unknown>): Record<string, unknown> {
  return body
}

export const kiloFreeTransform: ChannelTransform = {
  name: 'kilo-free',
  label: 'Kilo 免费池',
  description:
    '免凭据免费模型池：只带固定 User-Agent，不带 Authorization。不限制工具名（Agent 模式可用），同时接受流式与非流式。免费池提示词可能被上游记录，不要提交机密内容。',
  baseUrlHint: KILO_BASE_URL,
  modelsHint: '模型清单见 {base_url}/models 中 isFree=true 的条目，例如 reflection/beam-free、minimax/minimax-m3.1-flash:free',
  apply(ctx: TransformContext): TransformResult {
    const body = prepareKiloBody({ ...ctx.body })
    return {
      body,
      headers: {
        'user-agent': KILO_USER_AGENT,
        accept: ctx.stream ? 'text/event-stream' : 'application/json',
      },
    }
  },
}