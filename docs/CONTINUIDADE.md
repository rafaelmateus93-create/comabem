# Continuidade de entrega — acesso web e marca ComaBEM

Data de referência: 13/08/2026.

## Branch e commits

A alteração está na branch `feat/web-login-branding` e parte do commit anterior
da `main`, `1bed578b5e04c7d1e90dac5ff85326b778bd1b79`.

- `a21fbb270d14224c89195a17de51a7b1c27f98e7` — retorna sessões sem perfil ao login;
- `453d1d505db7a943aa345a5e7e173d95271e959b` — aplica a marca ComaBEM nas plataformas.

O commit desta documentação deve ser mantido junto desses dois commits na mesma
branch antes de abrir ou publicar a alteração.

## Problema corrigido e fluxo final

Na web, uma sessão persistida sem perfil não pode mais pular a tela de login e
abrir o onboarding. O `AuthGate` continua sendo a fonte única da decisão:

```text
Sem sessão -> Login
Sessão com perfil -> Aplicativo
Sessão sem perfil -> encerrar sessão uma única vez -> Login
Erro ao carregar perfil -> Tentar novamente ou Sair
```

O encerramento da sessão incompleta ocorre fora de `build`, enquanto a interface
exibe um carregamento curto. Não houve mudança de schema, RLS, contas ou chaves
do Supabase.

## Inventário da marca

- Mestre vetorial: `assets/branding/comabem_logo.svg`.
- Logo Flutter: `assets/branding/comabem_logo.png`, declarada em `pubspec.yaml`
  e mostrada no carregamento e no login.
- Web/PWA: `web/favicon.png`, `web/icons/Icon-192.png`,
  `web/icons/Icon-512.png`, `web/icons/Icon-maskable-192.png` e
  `web/icons/Icon-maskable-512.png`; o `web/manifest.json` referencia os quatro
  ícones PWA.
- Android: `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`.
- O gerador determinístico dos derivados está em `tool/generate_brand_assets.cjs`.

## IA e segredos

A estimativa textual usa Google Gemini na cota gratuita. A `GEMINI_API_KEY`
deve ficar exclusivamente nos segredos da Edge Function `estimate-food` do
Supabase. Não registrar valores de chaves em arquivos, commits, APK ou logs.

## Comandos de verificação e build

Execute na raiz do repositório, em uma verificação fresca:

```powershell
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

Depois do build, confira tamanho, hash e assinatura:

```powershell
$apk='build\app\outputs\flutter-apk\app-release.apk'
Get-Item -LiteralPath $apk | Select-Object FullName,Length,LastWriteTime
Get-FileHash -Algorithm SHA256 -LiteralPath $apk
& 'C:\Android\Sdk\build-tools\37.0.0\apksigner.bat' verify --verbose --print-certs $apk
```

Verificação de 13/08/2026: `app-release.apk` com 54.877.979 bytes (52,3 MB),
gerado às 10:16:21 -03:00, SHA-256
`ED777A19708B8C1FA6C4E15A5833EC4AC88A3697F67492041035F70696E26C7D`.
O `apksigner` 37.0.0 confirmou a assinatura v2 por um único certificado
`CN=Android Debug`. Atualize esses dados ao gerar um APK novo, pois o binário e
seu hash mudam a cada build.

## Limitações conhecidas

- O APK de release usa a assinatura debug padrão; ele é apropriado para
  distribuição direta de teste, não para uma distribuição ampla. Para uma
  assinatura própria, configurar um keystore em `android/key.properties` sem
  versioná-lo.
- A validação visual web exige abrir o build local sem sessão do domínio e
  conferir login, splash, favicon, manifesto, console e larguras abaixo e acima
  de 520 px. Ela não substitui a publicação ou a validação de uma sessão real
  de usuário.
- Publicação em Cloudflare Pages e alterações de Supabase estão fora desta
  entrega; dependem da confirmação final de Rafael.

## Recuperação sem `git reset --hard`

Enquanto a alteração ainda estiver só nesta branch, volte ao estado anterior da
`main` com:

```powershell
git switch main
git pull --ff-only
```

Isso não apaga a branch de trabalho. Depois de mesclada, crie uma reversão
auditável em vez de reescrever histórico:

```powershell
git switch main
git pull --ff-only
git revert --no-edit <commit-da-documentacao> 453d1d5 a21fbb2
```

Substitua `<commit-da-documentacao>` pelo hash do commit `docs: update ComaBEM
deployment continuity`. O `git revert` gera novos commits de retorno e preserva
o ponto anterior da `main` (`1bed578...`) para auditoria.
