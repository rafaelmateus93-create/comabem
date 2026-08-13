# ComaBEM — correção do acesso web e identidade visual

Data: 13/08/2026

## Problema

Na versão web, uma sessão persistida do Supabase sem perfil concluído é tratada
como uma sessão válida. O `AuthGate` encaminha essa pessoa para o
`ProfileGate`, que não encontra perfil e abre o onboarding. O resultado é que a
tela de login é pulada e o site abre diretamente em "Vamos começar!".

O aplicativo também usa o ícone genérico `restaurant_rounded` na autenticação e
os ícones padrão do Flutter no navegador e no Android. Falta uma identidade
visual consistente entre site, PWA e APK.

## Público e contexto

O ComaBEM é usado por Rafael, familiares e amigos para registrar alimentação e
acompanhar macros, com proteína como métrica principal. A mesma base Flutter é
entregue como PWA no Cloudflare Pages e como APK Android.

## Resultado esperado

1. Uma pessoa sem sessão vê a tela de login.
2. Uma pessoa com sessão e perfil completo entra no aplicativo sem repetir o
   login.
3. Uma sessão sem perfil é encerrada automaticamente e retorna ao login, sem
   abrir o onboarding.
4. Erros ao consultar o perfil continuam oferecendo nova tentativa e saída da
   conta.
5. Site, PWA e APK exibem a identidade ComaBEM aprovada.

## Fluxo de autenticação

```text
Sem sessão ───────────────────────────> Login
Sessão válida ──> carregar perfil ──┬─> Perfil encontrado ──> Aplicativo
                                    ├─> Perfil ausente ─────> Encerrar sessão ──> Login
                                    └─> Erro ───────────────> Tentar novamente / Sair
```

O encerramento da sessão incompleta deve ser disparado uma única vez fora do
`build`, evitando chamadas repetidas durante reconstruções do widget. Enquanto
o Supabase atualiza o estado de autenticação, será mostrado um carregamento
curto. O `AuthGate` continuará sendo a fonte única da decisão de entrada.

## Estrutura da correção

- Isolar a decisão de destino inicial em uma unidade pequena e testável.
- Manter o listener de `onAuthStateChange` para refletir login e logout.
- No `ProfileGate`, tratar perfil ausente como sessão incompleta e solicitar
  `signOut()` uma única vez.
- Preservar o comportamento atual para perfil carregado e para erro de rede.
- Não alterar schema, RLS, usuários, chaves ou configuração do Supabase.

## Identidade visual aprovada

Direção A: prato circular com aro verde fino, folha verde e garfo, acompanhado
do nome `ComaBEM`. A espessura do aro foi reduzida para deixar a marca leve e
legível em tamanhos pequenos.

Paleta principal:

- verde escuro: `#36783F`;
- verde folha: `#78AD4F`;
- fundo claro: `#F8F7EB`.

Será mantido um arquivo vetorial mestre e exportadas imagens PNG determinísticas
para evitar diferenças entre plataformas.

## Aplicação da marca

- Tela de login: substituir o ícone genérico pela marca e manter nome e frase
  atuais.
- Flutter: declarar o ativo de marca no `pubspec.yaml`.
- Web: atualizar `favicon.png`, ícones de 192 e 512 px e equivalentes maskable
  do manifesto PWA.
- Android: atualizar todos os `mipmap-*` usados pelo launcher, preservando o
  identificador `@mipmap/ic_launcher`.
- Não incluir uma nova dependência de execução apenas para mostrar a logo.

## Testes e critérios de aceite

### Testes automatizados

- Criar primeiro um teste que falhe para o caso sessão presente + perfil
  ausente.
- Verificar que sessão ausente resulta em login.
- Verificar que sessão com perfil resulta no aplicativo.
- Manter todos os testes existentes passando.

### Verificação técnica

- `flutter test`;
- `flutter analyze`;
- build web de produção;
- geração do APK com `build-apk.ps1`;
- inspeção dos arquivos de ícone gerados e da assinatura/hash do APK.

### Verificação no produto

- Abrir o site sem sessão e confirmar a tela de login.
- Reproduzir uma sessão sem perfil e confirmar o retorno ao login.
- Entrar com conta que tenha perfil e confirmar a entrada automática posterior.
- Conferir logo, favicon, ícone PWA e ícone Android em tamanhos reais.
- Conferir o layout web estreito e largo sem regressão visual.

## Publicação e recuperação

As mudanças serão preparadas e validadas localmente. Antes do envio ao GitHub e
da publicação automática no Cloudflare Pages, Rafael verá o resultado e dará a
confirmação final. O commit anterior da `main` permanecerá como ponto de retorno.

## Fora do escopo

- Alterar o provedor Gemini ou a Edge Function de IA.
- Alterar banco, schema, RLS ou contas existentes.
- Redesenhar diário, onboarding, progresso ou perfil.
- Publicar em loja de aplicativos.
- Trocar a assinatura debug atual do APK.
