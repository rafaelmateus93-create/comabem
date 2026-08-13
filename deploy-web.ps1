# Publica a versão web do ComaBEM no Cloudflare Pages.
#
# Uso:  .\deploy-web.ps1
# Site: https://comabem.pages.dev
#
# Requer login uma única vez (já feito):  npx wrangler login

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

Write-Host "Compilando a versão web..." -ForegroundColor Cyan
flutter build web --release
if ($LASTEXITCODE -ne 0) { throw "Falha no build web" }

Write-Host "`nEnviando para o Cloudflare Pages..." -ForegroundColor Cyan
npx --yes wrangler@latest pages deploy build/web `
    --project-name comabem --branch main --commit-dirty=true
if ($LASTEXITCODE -ne 0) { throw "Falha no deploy" }

Write-Host "`nSite atualizado: https://comabem.pages.dev" -ForegroundColor Green
