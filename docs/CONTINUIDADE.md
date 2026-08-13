# Continuidade de entrega — acesso web e marca ComaBEM

Data de referência: 13/08/2026. Versão atual do código-fonte: `0.3.0+3`.

## Estado publicado antes da correção final

- Ponto-base anterior à entrega: `1bed578b5e04c7d1e90dac5ff85326b778bd1b79`.
- SHA publicado antes desta onda final:
  `1141fd8b66c63b9fbc3d4312753fce0445ed0156`.
- Execução publicada no GitHub Actions: `31705602915`.
- Produção web: `https://comabem.pages.dev`.
- APK local verificado: SHA-256
  `ED777A19708B8C1FA6C4E15A5833EC4AC88A3697F67492041035F70696E26C7D`.
- APK produzido pela CI na execução acima: SHA-256 registrado como
  `1A499D...DD00F`. Este é um artefato diferente do APK local e, por isso, os
  hashes não devem ser comparados como se fossem o mesmo binário.

A correção final descrita neste documento ainda depende da revisão, do push e
da publicação pelo controlador. A tag imutável
`comabem-v0.3.0-login-branding` também está pendente e não deve ser tratada
como existente até essa etapa.

## Fluxo final de autenticação

O `AuthGate` permanece como fonte única da decisão observável:

```text
Sem sessão -> Login
Sessão com perfil -> Aplicativo
Sessão sem perfil + onboarding_pending=true -> Onboarding
Sessão sem perfil + marcador ausente/inativo -> encerrar sessão uma vez -> Login
Erro ao carregar perfil -> Tentar novamente ou Sair
```

O fluxo atual de `Criar conta` grava `onboarding_pending=true` no metadata do
usuário do Supabase. Depois que o primeiro perfil é salvo, o app atualiza esse
metadata para `false` e recarrega o perfil, entrando no aplicativo. Assim, um
cadastro novo pode concluir o onboarding, enquanto uma sessão antiga ou
incompleta sem marcador continua sendo encerrada. Não houve mudança de schema,
RLS ou configuração do projeto Supabase.

## Inventário e geração reproduzível da marca

- Mestre vetorial: `assets/branding/comabem_logo.svg`.
- Logo Flutter: `assets/branding/comabem_logo.png`, declarada em `pubspec.yaml`
  e mostrada no carregamento e no login.
- Web/PWA: `web/favicon.png`, `web/icons/Icon-192.png`,
  `web/icons/Icon-512.png`, `web/icons/Icon-maskable-192.png` e
  `web/icons/Icon-maskable-512.png`.
- Android:
  `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`.
- Gerador: `tool/generate_brand_assets.cjs`.

O Sharp é uma dependência de desenvolvimento Node fixada exatamente em
`package.json` e `package-lock.json`. Ele serve somente à geração dos ativos e
não é uma dependência de runtime do Flutter. Em uma instalação limpa, execute:

```powershell
npm ci
npm run generate:brand
```

Uma segunda execução de `npm run generate:brand` deve preservar dimensões e
SHA-256 de todos os PNGs derivados.

## IA e segredos

A estimativa textual usa Google Gemini na cota gratuita. A `GEMINI_API_KEY`
deve ficar exclusivamente nos segredos da Edge Function `estimate-food` do
Supabase. Não registrar valores de chaves em arquivos, commits, APK ou logs.

## Comandos de verificação e build

Execute na raiz do repositório, em uma verificação fresca:

```powershell
npm ci
npm run generate:brand
flutter pub get
flutter test
flutter analyze
flutter build web --release
.\build-apk.ps1
```

O script do APK redireciona `TEMP` e `TMP` do processo para `~\.jtmp`, pois
nesta máquina o Gradle pode falhar ao abrir o socket de loopback no diretório
temporário padrão. O artefato esperado é
`build\app\outputs\flutter-apk\app-release.apk`.

Depois do build, confira tamanho, hash e assinatura. O bloco localiza a versão
mais recente de `apksigner.bat` nos SDKs usuais e prepara o Java do processo sem
alterar `JAVA_HOME` ou `PATH` de forma persistente:

```powershell
$apk='build\app\outputs\flutter-apk\app-release.apk'
Get-Item -LiteralPath $apk | Select-Object FullName,Length,LastWriteTime
Get-FileHash -Algorithm SHA256 -LiteralPath $apk

$sdkRoots = @(
  (Join-Path $env:LOCALAPPDATA 'Android\Sdk'),
  'C:\Android\Sdk'
) | Where-Object { Test-Path -LiteralPath $_ }
$apksigner = $sdkRoots |
  ForEach-Object {
    Get-ChildItem -LiteralPath (Join-Path $_ 'build-tools') -Filter apksigner.bat -File -Recurse -ErrorAction SilentlyContinue
  } |
  Sort-Object { [version]$_.Directory.Name } -Descending |
  Select-Object -First 1
if (-not $apksigner) { throw 'apksigner.bat não foi encontrado nos Android SDKs locais.' }

$jbr = @(
  $env:JAVA_HOME,
  'C:\Program Files\Android\Android Studio\jbr',
  'C:\Program Files\JetBrains\Android Studio\jbr'
) | Where-Object {
  $_ -and (Test-Path -LiteralPath (Join-Path $_ 'bin\java.exe'))
} | Select-Object -First 1
if (-not $jbr) { throw 'Java/JBR não encontrado; instale o Android Studio ou defina JAVA_HOME somente nesta sessão.' }

$env:JAVA_HOME = $jbr
$env:PATH = "$(Join-Path $jbr 'bin');$env:PATH"
& $apksigner.FullName verify --verbose --print-certs $apk
```

O APK local registrado acima tinha 54.877.979 bytes e assinatura v2 por um
único certificado `CN=Android Debug`. Gere e registre novos dados somente se um
novo APK for criado.

## Limitações conhecidas

- O APK de release usa a assinatura debug padrão; ele é apropriado para
  distribuição direta de teste, não para distribuição ampla.
- A validação visual web exige abrir o build local sem sessão do domínio e
  conferir login, splash, favicon, manifesto, console e larguras abaixo e acima
  de 520 px. Ela não substitui a publicação ou a validação de uma sessão real.
- Push, publicação, criação da tag e alterações em Supabase ou Cloudflare estão
  fora desta onda final e dependem do controlador.

## Recuperação auditável pelo endpoint imutável

Depois que o controlador criar e publicar a tag
`comabem-v0.3.0-login-branding`, use o fluxo abaixo. Ele resolve a tag, valida
o intervalo e cria commits de reversão; nunca reescreve o histórico.

```powershell
git switch main
git pull --ff-only

$releaseTag='comabem-v0.3.0-login-branding'
$base='1bed578b5e04c7d1e90dac5ff85326b778bd1b79'

git fetch origin "refs/tags/${releaseTag}:refs/tags/${releaseTag}"
if ($LASTEXITCODE -ne 0) { throw "Não foi possível buscar a tag $releaseTag." }

$endpoint=(git rev-parse --verify "${releaseTag}^{commit}").Trim()
if ($LASTEXITCODE -ne 0 -or -not $endpoint) { throw "A tag $releaseTag não resolve para um commit." }

git merge-base --is-ancestor $base $endpoint
if ($LASTEXITCODE -ne 0) { throw 'O ponto-base não é ancestral do endpoint etiquetado.' }

$range='{0}..{1}' -f $base,$endpoint
$mergeCommits=@(git rev-list --merges $range)
if ($mergeCommits.Count -gt 0) {
  throw "O intervalo $range contém merge commits; reversão automática abortada."
}

$deliveryCommits=@(git rev-list --first-parent $range)
if ($deliveryCommits.Count -eq 0) { throw "Nenhum commit foi encontrado em $range." }

Write-Host "Intervalo exato a reverter: $range"
git log --first-parent --oneline $range
Write-Host 'Commits em ordem de reversão, do mais recente para o mais antigo:'
$deliveryCommits | ForEach-Object { Write-Host $_ }

$expectedConfirmation="REVERTER $range"
$confirmation=Read-Host "Digite '$expectedConfirmation' para confirmar"
if ($confirmation -cne $expectedConfirmation) { throw 'Confirmação divergente; nenhuma reversão foi criada.' }

git revert --no-edit $deliveryCommits
if ($LASTEXITCODE -ne 0) { throw 'A reversão falhou; resolva o conflito sem reescrever o histórico.' }
```

`git rev-list --first-parent` enumera somente o primeiro pai entre o ponto-base
e o commit resolvido da tag, na ordem exigida pelo `git revert`: do mais recente
para o mais antigo. O fluxo aborta antes da reversão se encontrar merge commits
ou qualquer divergência estrutural.
