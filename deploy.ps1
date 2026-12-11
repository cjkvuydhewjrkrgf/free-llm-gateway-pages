# ============================================================
# Free LLM Gateway -- 一键部署到 Cloudflare Pages
#
# 用法:
#   .\deploy.ps1                       # 交互式
#   .\deploy.ps1 -Project my-gw        # 指定 Pages 项目名
#   .\deploy.ps1 -DbName my-db         # 指定 D1 库名
#   .\deploy.ps1 -SkipDb               # 跳过建库 / 迁移 / 种子
#   .\deploy.ps1 -SkipSeed             # 只跳过种子数据
#   .\deploy.ps1 -SkipSecrets          # 跳过 secrets
#   .\deploy.ps1 -Yes                  # 全部默认值，不交互
#
# 换账号: 先 wrangler logout，再 wrangler login，然后跑本脚本。
# ============================================================
param(
  [string]$Project   = "free-llm-gateway",
  [string]$DbName    = "free-llm-gateway",
  [string]$PublicDir = "public",
  [switch]$SkipSecrets,
  [switch]$SkipDb,
  [switch]$SkipSeed,
  [switch]$Yes
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

function Step($m) { Write-Host ""; Write-Host "==> $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "    [OK] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "    [!]  $m" -ForegroundColor Yellow }
function Confirm($m) {
  if ($Yes) { return $true }
  $a = Read-Host "    $m (Y/n)"
  return (-not $a -or $a -eq "y" -or $a -eq "Y")
}

# ---------- 0. 环境检查 ----------
Step "检查环境"
$w = Get-Command wrangler -ErrorAction SilentlyContinue
if (-not $w) {
  Warn "没找到 wrangler，正在安装..."
  npm install -g wrangler
  $w = Get-Command wrangler -ErrorAction SilentlyContinue
  if (-not $w) { throw "wrangler 安装失败" }
}
Ok "wrangler 就绪"

$pub = Join-Path $root $PublicDir
if (-not (Test-Path $pub)) { throw "找不到部署目录 $PublicDir" }
$wk = Join-Path $pub "_worker.js"
if (-not (Test-Path $wk)) { throw "找不到 $PublicDir/_worker.js，页面目录结构不对" }
$sum = (Get-ChildItem $pub -Recurse -File | Measure-Object Length -Sum).Sum
Ok ("部署产物就绪: " + $PublicDir + " (" + [math]::Round($sum / 1MB, 2) + " MB)")

# ---------- 1. 登录 ----------
Step "登录 Cloudflare"
Write-Host "    要部署到另一个账号的话，先在浏览器退出当前账号，再重跑本脚本。"
if (-not $Yes) {
  wrangler whoami 2>&1 | Out-Host
  if (-not (Confirm "继续用当前账号部署?")) {
    throw "已取消。请先 wrangler logout，再 wrangler login"
  }
}

# ---------- 2. Pages 项目 ----------
Step ("确认 Pages 项目: " + $Project)
$exists = $false
try {
  $out = wrangler pages project list 2>&1 | Out-String
  if ($out -match [regex]::Escape($Project)) { $exists = $true }
} catch {}
if ($exists) {
  Ok "项目已存在，将部署新版本"
} else {
  wrangler pages project create $Project --production-branch main
  if ($LASTEXITCODE -ne 0) { throw "创建 Pages 项目失败" }
  Ok "项目已创建"
}

# ---------- 3. D1 ----------
if (-not $SkipDb) {
  Step ("确认 D1 数据库: " + $DbName)
  $dbId = $null
  try {
    $dbs = (wrangler d1 list --json 2>$null | Out-String) | ConvertFrom-Json
    $hit = $dbs | Where-Object { $_.name -eq $DbName } | Select-Object -First 1
    if ($hit) { $dbId = $hit.uuid }
  } catch {}
  if ($dbId) {
    Ok ("数据库已存在，id = " + $dbId)
  } else {
    $co = wrangler d1 create $DbName 2>&1 | Out-String
    Write-Host $co
    $g = "([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})"
    if ($co -match $g) { $dbId = $matches[1] }
    if (-not $dbId) { throw "建库成功但没解析到 database_id" }
    Ok ("数据库已创建，id = " + $dbId)
  }

  Step "写入 wrangler.jsonc"
  $cfg = @"
{
  "`$schema": "https://raw.githubusercontent.com/cloudflare/workers-sdk/main/packages/wrangler/config-schema.json",
  "name": "$Project",
  "compatibility_date": "2026-09-01",
  "compatibility_flags": ["nodejs_compat"],
  "pages_build_output_dir": "$PublicDir",
  "d1_databases": [
    { "binding": "DB", "database_name": "$DbName", "database_id": "$dbId" }
  ],
  "observability": { "enabled": true }
}
"@
  [System.IO.File]::WriteAllText((Join-Path $root "wrangler.jsonc"), $cfg)
  Ok "wrangler.jsonc 已生成"

  Step "应用 D1 迁移"
  wrangler d1 migrations apply $DbName --remote
  if ($LASTEXITCODE -ne 0) { throw "D1 迁移失败" }
  Ok "迁移完成"
} else {
  Warn "跳过 D1 建库与迁移（-SkipDb）"
}

# ---------- 4. 种子数据（渠道 + 模型映射） ----------
if (-not $SkipSeed) {
  $seed = Join-Path $root "seed.sql"
  if (-not (Test-Path $seed)) {
    Warn "没找到 seed.sql，跳过种子数据"
  } else {
    Step "导入种子数据（2 个渠道 + 28 条模型映射）"
    if (Confirm "导入 seed.sql？同名渠道/映射会被覆盖") {
      wrangler d1 execute $DbName --remote --file=$seed
      if ($LASTEXITCODE -ne 0) { throw "seed.sql 导入失败（可加 -SkipSeed 跳过）" }
      Ok "种子数据已导入"
    } else {
      Warn "已跳过种子数据；之后可在 /admin 手动配渠道"
    }
  }
} else {
  Warn "跳过种子数据（-SkipSeed）"
}

# ---------- 5. Secrets ----------
$pairs = @()
if (-not $SkipSecrets) {
  Step "写入 Secrets"
  $ef = Join-Path $root "secrets.txt"
  if (Test-Path $ef) {
    foreach ($line in Get-Content $ef -Encoding UTF8) {
      $t = $line.Trim()
      if (-not $t -or $t.StartsWith("#")) { continue }
      $i = $t.IndexOf("=")
      if ($i -gt 0) { $pairs += , @($t.Substring(0, $i).Trim(), $t.Substring($i + 1).Trim()) }
    }
    Ok ("从 secrets.txt 读到 " + $pairs.Count + " 项")
  } else {
    Warn "没找到 secrets.txt，逐个输入（回车跳过）"
    foreach ($k in @("GATEWAY_API_KEYS", "ADMIN_TOKEN_SECRET", "APP_SECRET", "ADMIN_USERNAME", "ADMIN_PASSWORD")) {
      $v = Read-Host "    $k"
      if ($v) { $pairs += , @($k, $v) }
    }
  }
  foreach ($pr in $pairs) {
    Write-Host ("    -> " + $pr[0]) -NoNewline
    $pr[1] | wrangler pages secret put $pr[0] --project-name $Project 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) { Write-Host "  [OK]" -ForegroundColor Green }
    else { Write-Host "  [FAIL]" -ForegroundColor Red }
  }
} else {
  Warn "跳过 secrets（-SkipSecrets）"
}

# ---------- 6. 部署 ----------
Step "部署到 Cloudflare Pages"
wrangler pages deploy $PublicDir --project-name $Project --branch main --commit-dirty=true
if ($LASTEXITCODE -ne 0) { throw "部署失败" }

Write-Host ""
Write-Host "==========================================" -ForegroundColor Green
Write-Host " 部署完成" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
Write-Host (" 站点地址: https://" + $Project + ".pages.dev")
Write-Host (" 后台管理: https://" + $Project + ".pages.dev/admin")
Write-Host ""
Write-Host " 自检:" -ForegroundColor Cyan
Write-Host ("   curl https://" + $Project + ".pages.dev/health")
$keyHint = $pairs | Where-Object { $_[0] -eq "GATEWAY_API_KEYS" } | Select-Object -First 1
if ($keyHint) {
  Write-Host ("   curl -H ""Authorization: Bearer " + $keyHint[1] + """ https://" + $Project + ".pages.dev/v1/models")
  Write-Host ""
  Write-Host (" 客户端基址填: https://" + $Project + ".pages.dev/v1")
  Write-Host (" 客户端 API Key 填: " + $keyHint[1])
}
Write-Host ""
