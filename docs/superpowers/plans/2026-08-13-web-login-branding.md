# Web Login and Branding Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fazer sessões sem perfil retornarem ao login e aplicar a marca ComaBEM aprovada no Flutter, PWA e APK Android.

**Architecture:** O `ProfileGate` ganhará dependências opcionais para carregar o perfil e encerrar a sessão, permitindo testar a integração sem acessar o Supabase real. O carregamento assíncrono encerrará uma sessão incompleta fora do método `build`; a atualização do stream de autenticação fará o `AuthGate` mostrar o login. A marca terá um SVG mestre e PNGs derivados por um gerador determinístico, sem nova dependência em tempo de execução.

**Tech Stack:** Flutter 3.44.5, Dart 3.12.2, `flutter_test`, Supabase Flutter, SVG, Node.js + Sharp somente para geração local de PNGs, Cloudflare Pages e GitHub Actions.

## Global Constraints

- Preservar Flutter, Supabase, Cloudflare Pages e Google Gemini existentes.
- Proteína continua sendo a métrica número 1 do produto.
- Não alterar schema, RLS, usuários, chaves ou configuração do Supabase.
- Não adicionar dependência em tempo de execução apenas para mostrar a logo.
- A marca usa `#36783F`, `#78AD4F` e `#F8F7EB`, com prato circular, aro fino, folha e garfo.
- Manter a largura web máxima de 520 px.
- Gerar o APK com `build-apk.ps1`, pois esta máquina exige TEMP redirecionada.
- Não expor chaves, tokens, sessões ou dados de usuários em logs e documentos.
- Validar o resultado real antes de publicar e manter o commit anterior da `main` como ponto de retorno.

## File Map

- `lib/pages/auth_gate.dart`: carregar perfil, encerrar sessão incompleta uma vez e manter estados de carregamento/erro.
- `test/auth_gate_test.dart`: regressão do caso sessão presente sem perfil.
- `assets/branding/comabem_logo.svg`: fonte vetorial aprovada da marca.
- `assets/branding/comabem_logo.png`: PNG transparente usado dentro do Flutter.
- `tool/generate_brand_assets.cjs`: exportar PNGs web e Android do SVG mestre.
- `lib/pages/auth_page.dart`: trocar o ícone genérico pela marca.
- `test/auth_page_test.dart`: garantir que a tela de login usa o ativo aprovado.
- `pubspec.yaml`: declarar o ativo de branding.
- `web/index.html`: usar a marca na tela de carregamento.
- `web/favicon.png` e `web/icons/*.png`: favicon e ícones PWA.
- `android/app/src/main/res/mipmap-*/ic_launcher.png`: ícones do launcher Android.
- `README.md`: corrigir documentação antiga da Anthropic para Google Gemini.
- `docs/CONTINUIDADE.md`: registrar versão, origem, validações e como retomar.

---

### Task 1: Encerrar sessão incompleta sem abrir o onboarding

**Files:**
- Create: `test/auth_gate_test.dart`
- Modify: `lib/pages/auth_gate.dart`

**Interfaces:**
- Consumes: `ProfileRepo().fetch()`, `supa.auth.signOut()` e `supa.auth.onAuthStateChange` existentes.
- Produces: `typedef ProfileLoader = Future<Profile?> Function();`, `typedef SessionSignOut = Future<void> Function();` e parâmetros opcionais `loadProfile`/`signOut` em `ProfileGate`.

- [ ] **Step 1: Ler as regras de testes antes de editar**

Ler por completo:

```text
C:\Users\Rafael - Difranca\.codex\skills\test-driven-development\writing-good-tests.md
```

- [ ] **Step 2: Criar o teste de regressão que representa a falha real**

Criar `test/auth_gate_test.dart`:

```dart
import 'package:comabem/pages/auth_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('encerra uma vez a sessão quando o perfil não existe',
      (tester) async {
    var signOutCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileGate(
          loadProfile: () async => null,
          signOut: () async => signOutCalls++,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(signOutCalls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
```

- [ ] **Step 3: Executar o teste e confirmar RED**

Run:

```powershell
flutter test test/auth_gate_test.dart
```

Expected: FAIL de compilação porque `ProfileGate` ainda não possui os parâmetros `loadProfile` e `signOut`.

- [ ] **Step 4: Implementar as dependências testáveis e o carregamento com logout**

Em `lib/pages/auth_gate.dart`, remover o import de `onboarding_page.dart`, declarar:

```dart
typedef ProfileLoader = Future<Profile?> Function();
typedef SessionSignOut = Future<void> Function();
```

Alterar `ProfileGate` para:

```dart
class ProfileGate extends StatefulWidget {
  const ProfileGate({
    super.key,
    this.loadProfile,
    this.signOut,
  });

  final ProfileLoader? loadProfile;
  final SessionSignOut? signOut;

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}
```

Na classe `_ProfileGateState`, substituir a inicialização direta por:

```dart
Future<Profile?> _loadProfileOrClearSession() async {
  final loader = widget.loadProfile ?? () => ProfileRepo().fetch();
  final signOut = widget.signOut ?? () => supa.auth.signOut();
  final profile = await loader();
  if (profile == null) await signOut();
  return profile;
}

@override
void initState() {
  super.initState();
  _future = _loadProfileOrClearSession();
}

void _reload() {
  setState(() => _future = _loadProfileOrClearSession());
}
```

Quando `snapshot.data` for `null`, retornar o mesmo `Scaffold` com `CircularProgressIndicator` usado no carregamento. O stream do `AuthGate` fará a troca para `AuthPage` após `signOut()`.

- [ ] **Step 5: Executar o teste focado e confirmar GREEN**

Run:

```powershell
flutter test test/auth_gate_test.dart
```

Expected: PASS, com `signOutCalls == 1`.

- [ ] **Step 6: Executar toda a suíte para detectar regressões**

Run:

```powershell
flutter test
```

Expected: todos os testes passam.

- [ ] **Step 7: Commitar a correção isoladamente**

```powershell
git add -- lib/pages/auth_gate.dart test/auth_gate_test.dart
git commit -m "fix: return incomplete sessions to login"
```

---

### Task 2: Criar e aplicar a identidade ComaBEM

**Files:**
- Create: `assets/branding/comabem_logo.svg`
- Create: `assets/branding/comabem_logo.png`
- Create: `tool/generate_brand_assets.cjs`
- Create: `test/auth_page_test.dart`
- Modify: `lib/pages/auth_page.dart`
- Modify: `pubspec.yaml`
- Modify: `web/index.html`
- Modify: `web/favicon.png`
- Modify: `web/icons/Icon-192.png`
- Modify: `web/icons/Icon-512.png`
- Modify: `web/icons/Icon-maskable-192.png`
- Modify: `web/icons/Icon-maskable-512.png`
- Modify: `android/app/src/main/res/mipmap-mdpi/ic_launcher.png`
- Modify: `android/app/src/main/res/mipmap-hdpi/ic_launcher.png`
- Modify: `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png`
- Modify: `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png`
- Modify: `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`

**Interfaces:**
- Consumes: paleta e geometria aprovadas na especificação.
- Produces: `assets/branding/comabem_logo.png` para `Image.asset`; ícones PWA e Android nos caminhos já consumidos pelos manifestos.

- [ ] **Step 1: Criar o teste visual mínimo da tela de login**

Criar `test/auth_page_test.dart`:

```dart
import 'package:comabem/pages/auth_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('exibe a logo aprovada na tela de login', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AuthPage()));

    final image = tester.widget<Image>(
      find.bySemanticsLabel('Logo ComaBEM'),
    );
    expect(
      (image.image as AssetImage).assetName,
      'assets/branding/comabem_logo.png',
    );
    expect(find.text('ComaBEM'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Executar o teste e confirmar RED**

Run:

```powershell
flutter test test/auth_page_test.dart
```

Expected: FAIL porque não existe imagem com o rótulo semântico `Logo ComaBEM`.

- [ ] **Step 3: Criar o SVG mestre aprovado**

Criar `assets/branding/comabem_logo.svg` com `viewBox="0 0 128 128"`, fundo externo transparente e esta geometria:

```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
  <circle cx="64" cy="64" r="52" fill="#F8F7EB" stroke="#36783F" stroke-width="6"/>
  <path d="M60 71c4-21 17-31 38-30-1 20-13 33-35 35" fill="#78AD4F"/>
  <path d="M57 82c8-17 20-27 37-35" fill="none" stroke="#2F6F3A" stroke-width="4.5" stroke-linecap="round"/>
  <path d="M40 40v47M33 40v17c0 8 14 8 14 0V40" fill="none" stroke="#36783F" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
```

- [ ] **Step 4: Criar o gerador determinístico de PNGs**

Criar `tool/generate_brand_assets.cjs`. Ele deve usar `sharp`, ler o SVG mestre, criar diretórios ausentes e gerar:

```javascript
const regularTargets = [
  ['assets/branding/comabem_logo.png', 1024],
  ['web/favicon.png', 64],
  ['web/icons/Icon-192.png', 192],
  ['web/icons/Icon-512.png', 512],
  ['android/app/src/main/res/mipmap-mdpi/ic_launcher.png', 48],
  ['android/app/src/main/res/mipmap-hdpi/ic_launcher.png', 72],
  ['android/app/src/main/res/mipmap-xhdpi/ic_launcher.png', 96],
  ['android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png', 144],
  ['android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png', 192],
];

const maskableTargets = [
  ['web/icons/Icon-maskable-192.png', 192],
  ['web/icons/Icon-maskable-512.png', 512],
];
```

Para os alvos regulares, redimensionar o SVG ao tamanho exato. Para os alvos maskable, criar uma tela quadrada `#F8F7EB` e compor a marca com 78% do tamanho no centro. Depois de gravar, ler os metadados de cada PNG e lançar erro se largura ou altura divergirem do tamanho esperado.

- [ ] **Step 5: Gerar e validar os PNGs**

Run:

```powershell
npx --yes --package sharp node tool/generate_brand_assets.cjs
```

Expected: lista de 11 arquivos gerados e validação de dimensões concluída sem erro.

- [ ] **Step 6: Declarar e aplicar a logo dentro do Flutter**

Em `pubspec.yaml`, acrescentar:

```yaml
    - assets/branding/comabem_logo.png
```

Em `lib/pages/auth_page.dart`, substituir a chamada atual
`Icon(Icons.restaurant_rounded, size: 64, color: scheme.primary)` por:

```dart
Image.asset(
  'assets/branding/comabem_logo.png',
  width: 88,
  height: 88,
  semanticLabel: 'Logo ComaBEM',
)
```

- [ ] **Step 7: Aplicar a marca na tela de carregamento web**

Em `web/index.html`, substituir o emoji por:

```html
<img class="logo" src="icons/Icon-192.png" alt="Logo ComaBEM">
```

E substituir a regra `.logo` por:

```css
#loading .logo { width: 88px; height: 88px; }
```

- [ ] **Step 8: Executar o teste visual e confirmar GREEN**

Run:

```powershell
flutter test test/auth_page_test.dart
```

Expected: PASS.

- [ ] **Step 9: Inspecionar os ativos representativos**

Abrir visualmente:

```text
assets/branding/comabem_logo.png
web/icons/Icon-maskable-512.png
android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png
```

Confirmar aro fino, folha e garfo íntegros, transparência externa no ativo regular, margem segura no maskable e ausência de recorte.

- [ ] **Step 10: Executar testes completos e análise estática**

```powershell
flutter test
flutter analyze
```

Expected: ambos terminam com exit code 0, sem testes falhos nem erros de análise.

- [ ] **Step 11: Commitar a identidade multiplataforma**

```powershell
git add -- assets/branding tool/generate_brand_assets.cjs lib/pages/auth_page.dart test/auth_page_test.dart pubspec.yaml web android/app/src/main/res
git commit -m "feat: add ComaBEM branding across platforms"
```

---

### Task 3: Atualizar documentação e validar os artefatos

**Files:**
- Modify: `README.md`
- Create: `docs/CONTINUIDADE.md`
- Generated: `build/web/**`
- Generated: `build/app/outputs/flutter-apk/app-release.apk`

**Interfaces:**
- Consumes: correção e ativos das Tasks 1 e 2.
- Produces: documentação atual, build web validado, APK validado e evidências de entrega.

- [ ] **Step 1: Corrigir as referências antigas à Anthropic no README**

Trocar `claude-opus-5` por `Google Gemini (cota gratuita)`, remover a exigência de créditos Anthropic e documentar que a chave do Gemini vive nos segredos da Edge Function `estimate-food`. Não registrar valores de chaves.

- [ ] **Step 2: Criar o documento de continuidade**

Criar `docs/CONTINUIDADE.md` com:

- branch e commits da alteração;
- problema corrigido e fluxo final;
- inventário dos arquivos de marca;
- comandos de teste e build;
- limitações conhecidas, incluindo assinatura debug do APK;
- procedimento de recuperação para o commit anterior da `main` sem usar `git reset --hard`.

- [ ] **Step 3: Executar verificação completa fresca**

```powershell
flutter pub get
flutter test
flutter analyze
flutter build web --release
.\build-apk.ps1
```

Expected: todos os comandos terminam com exit code 0.

- [ ] **Step 4: Validar tamanho, integridade e hash do APK**

```powershell
$apk='build\app\outputs\flutter-apk\app-release.apk'
Get-Item -LiteralPath $apk | Select-Object FullName,Length,LastWriteTime
Get-FileHash -Algorithm SHA256 -LiteralPath $apk
& "$env:LOCALAPPDATA\Android\Sdk\build-tools\35.0.0\apksigner.bat" verify --verbose --print-certs $apk
```

Se a versão `35.0.0` não existir, localizar `apksigner.bat` em `$env:LOCALAPPDATA\Android\Sdk\build-tools` e usar a versão mais recente encontrada. Expected: APK íntegro, assinatura verificada e SHA-256 registrado em `docs/CONTINUIDADE.md`.

- [ ] **Step 5: Validar o build web localmente**

Servir `build/web` em uma porta local e abrir em navegador sem sessão do domínio local. Confirmar:

- tela de login visível;
- logo correta na tela de carregamento e no login;
- favicon e manifesto carregados;
- nenhuma exceção no console;
- layout legível abaixo e acima de 520 px.

- [ ] **Step 6: Revisar o diff e os requisitos da especificação**

```powershell
git diff --check HEAD~2..HEAD
git status --short
git diff --stat main...HEAD
```

Comparar item por item com `docs/superpowers/specs/2026-08-13-web-login-branding-design.md`. Não avançar se houver arquivo inesperado, segredo, teste falho ou requisito sem evidência.

- [ ] **Step 7: Commitar documentação e continuidade**

```powershell
git add -- README.md docs/CONTINUIDADE.md
git commit -m "docs: update ComaBEM deployment continuity"
```

---

### Task 4: Publicar e verificar a produção

**Files:**
- No additional source files.

**Interfaces:**
- Consumes: branch `feat/web-login-branding` validada e workflow `.github/workflows/deploy.yml`.
- Produces: `main` publicada, Cloudflare Pages atualizado e artefato APK da execução do GitHub Actions.

- [ ] **Step 1: Fazer a verificação final antes do envio**

```powershell
git status --short --branch
git log --oneline --decorate main..HEAD
flutter test
flutter analyze
```

Expected: árvore limpa, apenas os commits planejados à frente da `main`, testes e análise com exit code 0.

- [ ] **Step 2: Atualizar a referência remota sem sobrescrever histórico**

```powershell
git fetch origin
git log --oneline --left-right main...origin/main
```

Expected: nenhum commit remoto inesperado. Se houver divergência, parar e reconciliar antes de publicar.

- [ ] **Step 3: Avançar a `main` localmente e enviar**

```powershell
git switch main
git merge --ff-only feat/web-login-branding
git push origin main
```

Expected: push aceito sem force; o workflow `Publicar ComaBEM` inicia automaticamente.

- [ ] **Step 4: Acompanhar os três jobs do GitHub Actions**

Na execução criada pelo push, confirmar:

- `Testes`: sucesso;
- `Publicar site`: sucesso;
- `Gerar APK`: sucesso e artefato `comabem-apk` disponível.

Se qualquer job falhar, não declarar publicação concluída; registrar o erro exato e corrigir na branch.

- [ ] **Step 5: Verificar o site publicado sem confiar no cache**

Calcular `$publishedSha = git rev-parse --short HEAD` e abrir
`https://comabem.pages.dev/?v=$publishedSha` em uma sessão sem autenticação.
Confirmar a tela de login e a marca. Na sessão que antes abria o onboarding,
confirmar que a sessão incompleta é encerrada e que a tela de login aparece.
Conferir `favicon.png`, `manifest.json`, ícones 192/512, aparência em largura
móvel e desktop e console sem erros.

- [ ] **Step 6: Registrar a entrega final**

Informar:

- SHA do commit publicado;
- URL validada;
- resultado dos três jobs;
- SHA-256 e assinatura do APK local;
- limitações ainda existentes;
- commit anterior da `main` que permite recuperação.
