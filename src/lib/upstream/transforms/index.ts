/**
 * 适配器注册表：`channels.adapter` 字段 → 具体实现。
 * 未知/空值一律回落直通适配器（fail-open，不影响标准 OpenAI 兼容上游）。
 */

import { clineCliTransform, clineVscodeTransform } from './cline-free'
import { kiloFreeTransform } from './kilo-free'
import { opencodeFreeTransform } from './opencode-free'
import type { ChannelTransform } from './types'
import { noopTransform } from './types'

const REGISTRY: ChannelTransform[] = [
  noopTransform,
  kiloFreeTransform,
  opencodeFreeTransform,
  clineCliTransform,
  clineVscodeTransform,
]

export function getTransform(name: string | undefined | null): ChannelTransform {
  if (!name) return noopTransform
  return REGISTRY.find((t) => t.name === name) ?? noopTransform
}

/** 后台下拉选项（含 base_url / models 填写提示） */
export function listTransforms(): { name: string; label: string; description: string; baseUrlHint: string; modelsHint?: string }[] {
  return REGISTRY.map(({ name, label, description, baseUrlHint, modelsHint }) => ({ name, label, description, baseUrlHint, modelsHint }))
}

export { RequestRejected } from './types'
export type { ChannelTransform, TransformContext, TransformResult } from './types'
