# Etapa 2 — evidências e verificações pendentes

Consolidado em 23/10/2026. Implementação e ensaio Android iniciados em 22/10.
Esta entrega altera somente o mobile. Nenhum endpoint, contrato HTTP, banco,
dependência ou configuração local foi alterado. Não houve push/PR.

## Resultado funcional

- Home com saudação por faixa de Brasília/primeiro nome de exibição, frase neutra e data da API.
- Alimentação primeiro, mosaico adaptável Água/Sono e última refeição do dia exibido.
- Cores e fontes existentes preservadas; alimentação tem token semântico próprio.
- Menu Registros com três módulos protegidos, cada um com resumo e histórico.
- Filtros, paginação e rolagem próprios; Home abre consulta temporária independente.
- Resumos históricos isolados dos globais. Intervalos de vários dias omitem resumo diário.
- Fotos privadas sob demanda, com descarte de resposta antiga após troca de ID/sessão.
- Retornos, edição/exclusão, feedback, rascunhos e recuperação existentes preservados.

## Verificações automatizadas

| Verificação | Resultado |
| --- | --- |
| Análise estática | `flutter analyze --no-pub`, sem apontamentos |
| Regressão relacionada | 280 aprovados, log `build/stage2-regression-final.log` |
| Proteção adicional de fotos | 53 aprovados (Home + um caso específico novo), log `build/stage2-photo-guard.log` |
| Personalizado e retorno aos módulos | 53 aprovados (Registros + um caso específico novo), log `build/stage2-filter-final.log` |
| Android profile | Ensaio concluído em emulator-5554 / Pixel_10_Pro, log `build/stage2-android-confirm.log` |
| Build Android Release | Aprovado (72,4 MB), log `build/stage2-release-final.log`; APK em `build/app/outputs/flutter-apk/app-release.apk` |
| Higiene de diff | `git diff --check` sem apontamentos |

As rodadas adicionais incluem testes da regressão, portanto suas contagens **não devem
ser somadas integralmente**. Elas acrescentam dois casos específicos aos 280 anteriores.
Não foi reaberta a suíte/backend da etapa 1 nem executado ensaio com gravação em API real.

A regressão inclui dados/estado e páginas de Home, RecordsStore/RecordsPage/AppShell,
Alimentação real/HTTP/câmera/rotas de prévia e proteção de onboarding. Os testes novos
verificam, entre outros:

- Faixas 5h/12h/18h, primeiro nome social/de exibição, ausência de nome, timer e retomada.
- Layout 320/360/390/430dp, texto 100%/125%/200%, temas e alvos/nomes acessíveis.
- Última refeição com página de um item e ordenação descendente, vazio, erro, retry,
  data divergente, exclusão e resposta atrasada após troca de conta.
- Foto fora da área visível não consultada; falha da foto não bloqueia detalhe/cards.
  Mudança de ID/logout descarta URLs recebidas tardiamente e não provoca GET anônimo.
- Filtros/rolagem independentes, feeds temporários/aninhados, virada de dia de filtros
  relativos, consultas fixas e resumos históricos que não alteram o global.
- Personalizado igual a Hoje continua fixo e identificado como Personalizado.
- Gravação confirmada atualiza escopos visitados, com retry somente de leitura;
  paginação, edição/exclusão, operação incerta, 401 e logout preservam suas proteções.
- Metas semanais/mistas/padrão, percentual textual acima de 100%, nutrientes ausentes
  ou estimados, refeições isoladas e sono atravessando meia-noite.

## Android e inspeção visual

O ensaio `integration_test/home_modules_smoke_test.dart` usa **fixtures de sessão e HTTP**.
Não inicia Firebase, SMTP, backend ou banco. O driver exportou 19 capturas em
`build/stage2-qa` e o relatório `home-modules-summary.json`.

Foram percorridas 16 variantes da Home: Light/Dark × 320/360/390/430dp × 100%/200%.
Os três módulos foram abertos nos dois temas, com resumo de um dia e filtro de vários
dias, incluindo texto 200%. Também foram verificados retorno do formulário à consulta,
origem Home/menu, ausência de barra duplicada e abertura do detalhe da última refeição.
As capturas registram Flutter renderizado no Android, em 2x; não incluem barras do sistema.
A densidade do emulador foi temporariamente ajustada para permitir 430dp e restaurada
para 480 ao encerrar. Não foram alterados AVD, câmera ou credenciais.

Houve uma rodada de inspeção em conjunto de capturas e uma confirmação. A primeira
execução interrompeu uma asserção do roteiro que esperava Hoje ao revisitar um módulo:
o app havia preservado corretamente 7 dias. O roteiro passou a selecionar Hoje antes
da captura diária; a confirmação completa foi aprovada.

A inspeção verificou hierarquia, espaçamento, contraste visual, safe areas e reorganização
a 200%. A conferência numérica das cores de texto/acento nas superfícies tonais resultou
em mínimo aproximado de **5,02:1 no Light** e **7,56:1 no Dark** para os pares inspecionados
(`palette-contrast.json`). Essa conta usa as cores/tintas do tema; não certifica todo pixel
ou todos os estados transitórios de controles da aplicação.

## Custo do vidro em profile

Medição feita antes das capturas, com fonte 100%, mesma largura de 390dp e dados sintéticos:

| Tema | Quadros | Build médio | Raster médio / p90 | Fora do orçamento build / raster |
| --- | --- | --- | --- | --- |
| Dark | 275 | 1,205 ms | 11,114 / 17,292 ms | 0 / 41 |
| Light | 277 | 1,350 ms | 12,207 / 17,791 ms | 1 / 67 |

DomainSurface mantém recorte e usa `BackdropFilter.grouped`; cada página agrupa somente
as superfícies que não se sobrepõem. A barra do AppShell permanece fora desses grupos.
A primeira medição sem agrupamento apresentou raster médio de 14,459 ms (Dark) e
14,271 ms (Light). A confirmação apresentou médias menores, mas não é um benchmark
controlado nem uma garantia de causalidade/exatidão para todo aparelho.

Ainda há picos de rasterização no emulador. Estes resultados não comprovam fluidez
em aparelho físico nem representam uma aprovação manual do usuário.

## Pendências manuais

- Aprovação visual conjunta pelo usuário e uso em aparelho Android físico.
- TalkBack falado: ordem de foco, anúncios e leitura completa dos dados.
- Conferência do teclado nativo com as contas/dados reais do usuário. As rotas dos
  editores e as regressões de dados permanecem cobertas; esta rodada não certificou
  a apresentação do teclado do sistema.
- Smoke test com API/conta reais: refeições/fotos privadas e mutações completas.

Essas verificações não foram substituídas pelos testes de semântica ou fixtures.
Foguinho, notificações, gráficos novos e novas metas nutricionais continuam fora.

## Git e preservação

Commits anteriores, autorizados antes da etapa 2, na branch `lucas`:
backend `e0f3581`; mobile `9355cef` e `d008e09`. A etapa 2 permanece sem commit.
O backend mantém somente a alteração local existente em `MoveMind.API/appsettings.json`,
que não foi lida, alterada ou adicionada aos commits. Configurações locais e credenciais
não foram incluídas. As evidências de build/capturas ficam fora do Git.
