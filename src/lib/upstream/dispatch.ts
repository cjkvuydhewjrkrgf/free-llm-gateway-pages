/**
 * 单次出站：先跑协议适配器（补齐上游要求的客户端指纹/请求体形状），
 * 再按渠道协议分派到 mock / http / sse / ws 适配器。
 *
 * 多渠道故障转移见 ./cascade.ts（它在 dispatch 之上做重试与冷却）。
 */

import { aggregateSse } from './aggregate'
import { dispatchHttp, openUpstreamSocket } from './http'
import { dispatchMock, isMockChannel, mockSocketResponse } from './mock'
import { getTransform } from './transforms'
import type { DispatchInput, DispatchResult } from './types'

/** 跑适配器：产出规范化后的 body 与出站请求头（可能抛 RequestRejected） */
export function applyAdapter(input: DispatchInput): DispatchInput {
  const transform = getTransform(input.channel.adapter)
  const { body, headers } = transform.apply({
    channel: input.channel,
    endpoint: input.endpoint,
    path: input.path,
    body: { ...input.body },
    upstreamModel: input.upstreamModel,
    stream: input.stream,
  })
  return { ...input, body, headers }
}

/** 统一出站（HTTP / SSE；协议由渠道 protocol 决定） */
export async function dispatch(rawInput: DispatchInput): Promise<DispatchResult> {
  const input = applyAdapter(rawInput)
  // 适配器可能把 stream 强制改成 true（如 OpenCode 免费通道只接受流式）。
  // 客户端原本要非流式时，出站仍走流式，拿到 SSE 后在这里聚合成 chat.completion，
  // 让非流式客户端（Cherry Studio 检测、各类 SDK 默认路径）也能正常使用。
  const forcedStream = input.body.stream === true && !input.stream
  const outbound: DispatchInput = forcedStream ? { ...input, stream: true, body: { ...input.body, stream: true } } : input

  const result = isMockChannel(outbound.env, outbound.channel.baseUrl)
    ? await dispatchMock(outbound)
    : await dispatchHttp(outbound)

  if (!forcedStream || !outbound.stream) return result
  if (!result.stream) return result
  if (result.response.status >= 400) return result

  const aggregated = await aggregateSse(result.response, { model: rawInput.body.model as string })
  return { ...result, response: aggregated, stream: false }
}

/** WebSocket 出站（回落到 mock 回显） */
export async function openSocket(rawInput: DispatchInput): Promise<Response> {
  const input = applyAdapter(rawInput)
  if (isMockChannel(input.env, input.channel.baseUrl)) return mockSocketResponse()
  return openUpstreamSocket(input)
}
