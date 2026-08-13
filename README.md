# ComaBEM 🥗

App Android (APK) de diário alimentar para uso pessoal — registre refeições e acompanhe calorias, proteínas, carboidratos, gorduras, água e peso corporal.

## Stack

- **Flutter** (Android)
- **Supabase** — autenticação (e-mail/senha), banco Postgres com RLS
- Banco de alimentos local em `assets/foods.json` (~125 itens, valores por 100 g com base na Tabela TACO/Unicamp)

## Configuração (uma vez só)

1. **Banco de dados**: no painel do Supabase → *SQL Editor* → cole o conteúdo de
   [`supabase/schema.sql`](supabase/schema.sql) → *Run*.
2. **Confirmação de e-mail** (recomendado desativar para grupo de amigos):
   painel do Supabase → *Authentication* → *Sign In / Up* → *Email* →
   desative **"Confirm email"**. Assim a conta entra direto após o cadastro.
3. As credenciais do projeto (URL + anon key) já estão em `lib/core/env.dart`.
   A anon key é pública por design; a proteção dos dados é feita pelas
   políticas RLS do schema.

## Versão web (iPhone e qualquer navegador)

Site no ar: **https://comabem.pages.dev** (Cloudflare Pages, plano gratuito).

```bash
./deploy-web.ps1
```

No iPhone: abrir no Safari → Compartilhar → "Adicionar à Tela de Início".

> O Supabase não pode hospedar o site: Storage e Edge Functions forçam
> `text/plain` + CSP `sandbox`, então o navegador não executa o app.

## Compilar o APK

```bash
./build-apk.ps1
```

> Use o script (e não `flutter build apk` direto): nesta máquina os sockets
> Unix do Java falham dentro da pasta %TEMP% padrão, e o script redireciona
> a Temp do build para `~\.jtmp` antes de compilar. Sem isso o Gradle falha
> com "Unable to establish loopback connection".

O APK sai em `build/app/outputs/flutter-apk/app-release.apk`.
Compartilhe por Google Drive/WhatsApp; no celular, basta permitir
"instalar apps de fontes desconhecidas" na primeira vez.

> O APK atual usa a assinatura debug padrão. Para uma assinatura própria
> (recomendado antes de distribuir amplamente), configure um keystore em
> `android/key.properties` — ver docs do Flutter sobre app signing.

## Estrutura

```
lib/
  core/        tema e configuração (env.dart)
  models/      Profile (+ cálculo TDEE Mifflin-St Jeor), Food, MealEntry
  data/        FoodRepository (busca local) e repositórios Supabase
  pages/       auth, onboarding, diário, busca de alimentos, progresso, perfil
assets/foods.json   banco de alimentos (por 100 g/ml)
supabase/schema.sql schema + políticas RLS
```

## Roadmap

- [x] **Fase 1 (MVP)**: login, metas calculadas/editáveis, diário com macros, água, peso com gráfico
- [x] **v0.2.0**: IA texto → macros (Edge Function `estimate-food`, Google Gemini — cota gratuita), proteína em destaque, água com incremento atômico (`add_water`)
- [ ] **Fase 2**: refeições salvas ("meu almoço padrão"), receitas
- [ ] **Fase 3**: foto do prato → IA estima macros
- [ ] **Fase 4**: social — streaks e ranking entre amigos

> A IA usa a cota gratuita do Google Gemini. A `GEMINI_API_KEY` fica somente
> nos segredos da Edge Function `estimate-food` no Supabase; ela não faz parte
> do APK nem do código versionado. Para publicar a função, use a sessão
> autenticada da CLI do Supabase:
> `npx supabase@latest functions deploy estimate-food --project-ref pnovncbsvmlpmmbfuyce --use-api`.

## Segredos

`.secrets/` está no `.gitignore` para credenciais locais de operação. A chave
do Gemini deve permanecer nos segredos da Edge Function `estimate-food`.
Nunca colocar chaves no código do app ou em arquivos versionados.
