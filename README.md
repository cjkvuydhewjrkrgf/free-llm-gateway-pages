# Free LLM Gateway — Cloudflare Pages 部署包

把 [xu-ux/free-llm-gateway](https://github.com/xu-ux/free-llm-gateway) 部署到任意 Cloudflare 账号的 Pages 上。
本包已包含**全部构建产物**，换账号不需要重新编译。

> 这一版在上一版基础上多了 **kilo-free 免费渠道**（18 个模型）和 **seed.sql 种子数据**，
> 新账号部署完就有 **2 个渠道 / 28 个模型** 可用，不用再手动配渠道。

---

## 一、包内有什么

| 路径 | 说明 |
|---|---|
| `public/` | **可以直接部署的 Pages 站点**（`_worker.js` + 后台页面） |
| `migrations/` | D1 数据库建表脚本（8 个） |
| `seed.sql` | **渠道 + 模型映射 + 重试设置**的种子数据（不含任何密钥） |
| `src/` | 本包相对上游代码做的 5 处修复源码 |
| `deploy.ps1` | 一键部署脚本（Windows PowerShell） |
| `secrets.example.txt` | secrets 模板，复制成 `secrets.txt` 后填自己的值 |

`public/` 结构：

```
public/
├── _worker.js          # 网关主程序（已含全部业务逻辑）
├── index.html          # 管理后台首页
└── assets/
    ├── index-*.js      # 后台前端
    └── index-*.css
```

---

## 二、部署到新账号（3 步）

### 第 1 步：准备

需要 Node.js 18+ 和 wrangler。

```powershell
npm install -g wrangler
wrangler login        # 浏览器里登录【目标账号】
```

> 换账号：先 `wrangler logout`，再 `wrangler login`，确保登录的是目标账号。
> 可以用 `wrangler whoami` 确认。

### 第 2 步：填 secrets

复制 `secrets.example.txt` 为 `secrets.txt`，把里面的值改成你自己的：

```ini
GATEWAY_API_KEYS=sk-free-llm-改成你要的key
ADMIN_USERNAME=admin
ADMIN_PASSWORD=设一个强密码
ADMIN_TOKEN_SECRET=随便一串长随机字符
APP_SECRET=32字节以上的随机字符
```

### 第 3 步：跑脚本

```powershell
cd <本包目录>
.\deploy.ps1
```

脚本会自动完成：
1. 创建 Pages 项目
2. 创建 D1 数据库并跑完 8 个迁移
3. **导入 `seed.sql`（2 个渠道 + 28 条模型映射）**
4. 生成 `wrangler.jsonc`
5. 写入 5 个 secrets
6. 部署到 `https://<项目名>.pages.dev`

---

## 三、脚本参数

```powershell
.\deploy.ps1 -Project my-gateway       # 换 Pages 项目名
.\deploy.ps1 -DbName my-db             # 换 D1 库名
.\deploy.ps1 -SkipDb                   # 跳过建库+迁移+种子
.\deploy.ps1 -SkipSeed                 # 只跳过种子数据
.\deploy.ps1 -SkipSecrets              # 跳过 secrets（已配过）
.\deploy.ps1 -Yes                      # 全自动，不交互（CI 用）
```

---

## 四、验证部署

```powershell
# 健康检查（应返回 200 + JSON）
curl https://<项目名>.pages.dev/health

# 模型列表（应返回 28 个；需要 GATEWAY_API_KEYS 里的 key）
curl -H "Authorization: Bearer <你的key>" https://<项目名>.pages.dev/v1/models

# 对话测试（kilo 渠道，最稳）
curl -H "Authorization: Bearer <你的key>" -H "Content-Type: application/json" ^
  -d "{\"model\":\"kilo-auto/free\",\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}],\"stream\":false}" ^
  https://<项目名>.pages.dev/v1/chat/completions
```

管理后台：`https://<项目名>.pages.dev/admin`，用 `ADMIN_USERNAME` / `ADMIN_PASSWORD` 登录。

---

## 五、seed.sql 里有什么

由当前线上部署导出，**不含任何密钥**（两个渠道的 `api_key` 本来就是空的，免费通道不需要 key）：

| 表 | 行数 | 内容 |
|---|---|---|
| `channels` | 2 | `opencode-free`（`https://opencode.ai/zen/v1`，adapter=opencode-free，rotation=egress）<br>`kilo-free`（`https://api.kilo.ai/api/gateway`，adapter=kilo-free，priority=10） |
| `model_mappings` | 28 | 10 个 opencode 免费模型（`-free`）+ 18 个 kilo 免费模型（`:free`） |
| `settings` | 6 | 重试次数 3、退避 1200ms、冷却阈值/秒数 |
| `meta` | 1 | `admin_session_epoch` |

单独手动导入：

```powershell
wrangler d1 execute <DbName> --remote --file=seed.sql
```

想从零自己配渠道也可以：不跑种子，登录 `/admin` → 渠道管理 → 新建渠道。

---

## 六、本包相对上游的 5 处修复

上游仓库按 Worker 部署，直接在 Pages 上跑会遇到三个问题：**非流式请求被拒**、**带工具的请求被上游 403**、**缺 kilo 免费渠道**。本包已修好：

### 1. `src/lib/upstream/aggregate.ts`（新增）

把 SSE 流聚合成标准 `chat.completion` 响应体。用于：部分上游（如 opencode 免费通道）只接受 `stream: true`，而 Cherry Studio 的「检测」和各语言 SDK 的默认路径都发非流式请求。

### 2. `src/lib/upstream/dispatch.ts`（修改）

`dispatch()` 里识别「适配器强制把 stream 改成 true，但客户端要的是非流式」的情况：出站仍走流式，拿到 SSE 后调用 `aggregateSse()` 转回非流式，再把结果交给客户端。

```js
const forcedStream = input.body.stream === true && !input.stream
// ... 出站后
const aggregated = await aggregateSse(result.response, { model: rawInput.body.model })
return { ...result, response: aggregated, stream: false }
```

### 3. `src/lib/upstream/transforms/opencode-free.ts`（修改）

**把客户端传上来的 tools 裁掉，只留上游白名单里的 `bash` / `read`。**
opencode 免费通道对 `tools` 里出现的工具名做白名单校验，客户端自带工具列表时上游会回：

```json
{"type":"error","error":{"type":"FreeTierError","message":"Request validation failed ... Invalid tool name"}}
```

（这就是 Cherry Studio 开启「智能体/工具」后一直报错的原因。）

### 4. `src/lib/upstream/transforms/kilo-free.ts`（新增）

kilo 免费池（`https://api.kilo.ai/api/gateway`）的适配器：免费模型带 `:free` 后缀，需要把请求体的模型名映射成上游认得的形式，并处理它返回的 `reasoning_content`。

### 5. `src/lib/upstream/transforms/index.ts`（修改）

注册 `kilo-free` 适配器，让它能通过 D1 `channels.adapter` 字段被选中。

---

## 七、已知限制

### 上游按模型限流（429）

opencode 免费额度按**出口 IP + 模型**组合计数。用久了部分模型会返回：

```json
{"type":"error","error":{"type":"FreeUsageLimitError","message":"Free usage limit reached. Subscribe to OpenCode Go to keep going: https://opencode.ai/go"}}
```

这不是网关的问题，额度会自动恢复。同一时刻不同模型的额度通常不同，可以多放几个模型轮换（kilo 渠道的 18 个模型更宽松）。

### 上游端点下线（402 / 404 / 410）

部分模型上游会下线端点，返回 `Endpoint is unavailable` / `ModelDeprecated`。到管理后台删掉该模型映射即可。当前已知不可用的 4 个：

| 模型 | 状态 |
|---|---|
| `minimax-m3.1-flash-free` | 410 `ModelDeprecated`（上游建议改用 `deepseek-v4.1-flash-free`） |
| `flint-40b-free` | 503 `Endpoint is unavailable` |
| `longcat-2.5-preview-free` | 402 `Endpoint is unavailable` |
| `nvidia/nemotron-3-super-120b-a12b:free` | 404 |

在后台把这几条映射 `enabled` 关掉，或直接从客户端隐藏即可。

---

## 八、常见问题

**Q: 部署后 `/v1/models` 返回空？**
A: 没跑 seed，或渠道被禁用了。跑一次 `wrangler d1 execute <DbName> --remote --file=seed.sql`，再登录 `/admin` 看渠道是否 enabled。

**Q: 管理后台登录 401？**
A: `ADMIN_USERNAME`/`ADMIN_PASSWORD` 没写进 Pages secrets。重跑 `deploy.ps1 -SkipDb` 只更新 secrets。

**Q: 客户端（Cherry Studio / Cursor / NextChat…）怎么填？**
A: 基址填 `https://<项目名>.pages.dev/v1`，API Key 填 `GATEWAY_API_KEYS` 里的 key。

**Q: 要不要绑定自定义域名？**
A: 不需要。`<项目名>.pages.dev` 走 Cloudflare 公共 CDN，国内一般可直连，不用挂代理。

**Q: 同一账号重复部署会不会冲突？**
A: `deploy.ps1` 会复用已存在的 Pages 项目和 D1 库，seed 用 `INSERT OR REPLACE`，可重复执行。

---

## 九、数据都在哪里

| 内容 | 位置 |
|---|---|
| 渠道、模型映射、请求日志 | D1 数据库 `<DbName>` |
| 管理员凭据、签名密钥、网关 key | Pages 项目 Secrets |
| 后台前端页面 | `public/index.html` + `public/assets/` |

重建 D1 后是全新的空库，重跑一次 `seed.sql` 即可恢复渠道和模型。
