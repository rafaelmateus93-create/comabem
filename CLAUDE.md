# ComaBEM — contexto para a IA desenvolvedora

App de diário alimentar do Rafael e amigos. Comunicação **sempre em português (Brasil)**.

## Decisão de produto mais importante

**A proteína é a métrica número 1 do app.** Ela aparece em destaque acima das
calorias em toda a interface (painel do dia, cabeçalho de cada refeição, tela de
detalhe, perfil). Ao criar qualquer tela nova, a proteína vem primeiro.

## Arquitetura

| Parte | Onde vive |
|---|---|
| App (Flutter) | Este repositório — Android (APK) e web (PWA) |
| Banco, login | Supabase, projeto `pnovncbsvmlpmmbfuyce` |
| IA texto→macros | Supabase Edge Function `estimate-food` (Google Gemini, cota gratuita) |
| Site | Cloudflare Pages — https://comabem.pages.dev |
| Publicação | GitHub Actions (`.github/workflows/deploy.yml`) a cada push na `main` |

## Estrutura do código

```
lib/
  core/       tema (cores dos macros) e configuração do Supabase
  models/     Profile (cálculo TDEE Mifflin-St Jeor), Food, MealEntry
  data/       banco de alimentos local, repositórios Supabase, chamada da IA
  pages/      auth, onboarding, diário, detalhe da refeição, busca, progresso, perfil
assets/foods.json      ~347 alimentos brasileiros (base Tabela TACO)
supabase/schema.sql    tabelas + RLS + função add_water
supabase/functions/    Edge Functions
test/                  testes das metas e da busca
```

## Regras e armadilhas conhecidas

- **Segredos nunca entram no repositório.** Chaves de API vivem nos segredos do
  Supabase (IA) e do GitHub (publicação). A `anon key` do Supabase em
  `lib/core/env.dart` é pública por design — quem protege os dados é o RLS.
- **Refeições**: café, almoço, lanche, jantar, pré-treino e extras.
- **Valores nutricionais divergem entre a tabela TACO e a dieta do nutricionista.**
  Por isso todo alimento tem a opção "Ajustar valores manualmente".
- **Flutter/Layout**: nunca usar `minimumSize: Size.fromHeight(...)` no tema dos
  botões — dentro de `Row` eles somem (isso já quebrou os botões de água).
- **Web**: `MaterialApp.builder` limita a largura a 520 px e centraliza, senão
  os campos esticam na tela do computador.
- **Supabase não hospeda site** (força `text/plain` + CSP `sandbox`). O site é
  no Cloudflare Pages.
- Na máquina Windows do Rafael, builds Gradle precisam da TEMP redirecionada —
  usar `build-apk.ps1`, não `flutter build apk` direto.

## Comandos

```bash
flutter test                 # testes
flutter analyze              # análise estática
./build-apk.ps1              # APK (só no PC do Rafael)
./deploy-web.ps1             # publica o site (só no PC do Rafael)
```

Pelo GitHub, um push na `main` já faz testes + site + APK automaticamente.
