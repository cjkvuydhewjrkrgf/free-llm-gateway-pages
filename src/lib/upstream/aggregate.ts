/**
 * SSE → JSON 聚合。
 *
 * 背景：OpenCode Zen 免费通道只接受 `stream: true`，而大量 OpenAI 兼容客户端
 * （Cherry Studio 的「检测」、ChatGPT 桌面端、各类 SDK 的默认行为）走的是非流式请求。
 * 若直接拒绝，这些客户端就完全用不了该通道。
 *
 * 做法：网关对这类「必须流式」的上游始终发流式请求，客户端要非流式时，
 * 在网关侧把 SSE 事件流聚合成一个完整的 `chat.completion` 对象返回。
 * 客户端无感知，得到的是标准非流式响应（含 usage）。
 */

interface ToolCallAcc {
  id: string
  type: string
  function: { name: string; arguments: string }
}

function asRecord(v: unknown): Record<string, unknown> | undefined {
  return v && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : undefined
}

function asArray(v: unknown): unknown[] {
  return Array.isArray(v) ? v : []
}

/** 解析单个 `data:` 行（上游都是单行 JSON） */
function parseChunk(line: string): Record<string, unknown> | null {
  if (!line.startsWith('data:')) return null
  const payload = line.slice(5).trim()
  if (!payload || payload === '[DONE]') return null
  try {
    const parsed: unknown = JSON.parse(payload)
    return parsed && typeof parsed === 'object' ? (parsed as Record<string, unknown>) : null
  } catch {
    return null
  }
}

/**
 * 把一个上游 SSE 响应聚合成非流式 chat.completion。
 *
 * @param res   上游返回的流式 Response
 * @param opts  model = 客户端请求的模型名，用于回填响应体
 */
export async function aggregateSse(res: Response, opts: { model: string }): Promise<Response> {
  const body = res.body
  if (!body) {
    return new Response(
      JSON.stringify({ error: { message: '上游未返回响应体', type: 'upstream_error' } }),
      {
        status: 502,
        headers: { 'content-type': 'application/json; charset=utf-8' },
      },
    )
  }

  const created = Math.floor(Date.now() / 1000)
  let id = ''
  let model = opts.model
  let role = 'assistant'
  let content = ''
  let reasoning = ''
  let finishReason: string | null = null
  const toolCalls: ToolCallAcc[] = []
  let usage: Record<string, unknown> | null = null

  const reader = body.getReader()
  const decoder = new TextDecoder()
  let buffer = ''

  try {
    for (;;) {
      const { done, value } = await reader.read()
      if (done) break
      buffer += decoder.decode(value, { stream: true })

      // SSE 事件以空行分隔；兼容 \r\n
      let idx: number
      while ((idx = buffer.search(/\r?\n\r?\n/)) !== -1) {
        const rawEvent = buffer.slice(0, idx)
        buffer = buffer.slice(idx).replace(/^(\r?\n\r?\n)/, '')

        for (const line of rawEvent.split(/\r?\n/)) {
          const chunk = parseChunk(line)
          if (!chunk) continue

          if (!id && typeof chunk.id === 'string') id = chunk.id
          if (typeof chunk.model === 'string' && chunk.model) model = chunk.model
          const u = asRecord(chunk.usage)
          if (u) usage = u

          for (const choice of asArray(chunk.choices)) {
            const c = asRecord(choice)
            if (!c) continue

            const delta = asRecord(c.delta) ?? asRecord(c.message)
            if (delta) {
              if (typeof delta.role === 'string' && delta.role) role = delta.role
// 正文与思维链分开累积
              if (typeof delta.content === 'string') content += delta.content
              if (typeof delta.reasoning_content === 'string') reasoning += delta.reasoning_content
              else if (typeof delta.reasoning === 'string') reasoning += delta.reasoning

              for (const tc of asArray(delta.tool_calls)) {
                const t = asRecord(tc)
                if (!t) continue
                const fn = asRecord(t.function) ?? {}
                const index = typeof t.index === 'number' ? t.index : toolCalls.length
                while (toolCalls.length <= index) {
                  toolCalls.push({ id: '', type: 'function', function: { name: '', arguments: '' } })
                }
                const slot = toolCalls[index]
                if (typeof t.id === 'string' && t.id) slot.id = t.id
                if (typeof t.type === 'string' && t.type) slot.type = t.type
                if (typeof fn.name === 'string' && fn.name) slot.function.name += fn.name
                if (typeof fn.arguments === 'string') slot.function.arguments += fn.arguments
              }
            }
            if (typeof c.finish_reason === 'string' && c.finish_reason) finishReason = c.finish_reason
          }
        }
      }
    }
  } finally {
    try {
      reader.releaseLock()
    } catch {
      /* 已释放 */
    }
  }

  const message: Record<string, unknown> = { role: role || 'assistant', content }
  if (reasoning) message.reasoning_content = reasoning
  if (toolCalls.length > 0) {
    message.tool_calls = toolCalls.map((t, i) => ({
      id: t.id || `call_${i}`,
      type: t.type || 'function',
      function: { name: t.function.name, arguments: t.function.arguments || '{}' },
    }))
    if (!finishReason) finishReason = 'tool_calls'
  }

  const completion = {
    id: id || `chatcmpl-${created}`,
    object: 'chat.completion',
    created,
    model,
    choices: [{ index: 0, message, finish_reason: finishReason ?? 'stop' }],
    ...(usage ? { usage } : {}),
  }

  return new Response(JSON.stringify(completion), {
    status: 200,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'cache-control': 'no-cache',
    },
  })
}