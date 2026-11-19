# Perfil e Configurações — implementação na nuvem

## Objetivo e contexto

Perfil e Configurações foram implementados em seis etapas após aprovação do
plano. Este documento mantém as referências e decisões do escopo e registra
a entrega validada ao final. O ambiente da nuvem já foi configurado: não repetir o setup,
apenas conferir o checkout e a disponibilidade dos serviços.

Trabalhar na branch `lucas`, preservando `main` no mobile e `master` no backend.
Não abrir PR nem modificar as branches principais sem autorização explícita.
Os caminhos abaixo são relativos ao repositório mobile; localizar os checkouts
reais da nuvem, sem usar diretórios Windows como caminhos de execução.

## Referências e direção visual

- Perfil: `design/references/screens/profile/conceitual-profile.png`.
- Base de Configurações: `design/references/screens/profile/conceitual-configuracoes.png`.
- Apoio para ícones/agrupamentos: `design/references/screens/profile/conceitual-configuracoes-2.png`.
- Prompt: `design/stitch-prompts/06-profile/profile-settings-dark-light.md`.
- Convenções: `AGENTS.md` e `design/SCREEN-IMPLEMENTATION-WORKFLOW.md`.
- Home implementada: `design/HOME-IMPLEMENTATION-PLAN.md` e código da feature.

Preservar Vitalidade Imersiva: superfícies tonais, ícones coloridos, contornos
discretos, cantos arredondados e glows localizados suaves. Usar tokens atuais,
Montserrat/Be Vietnam Pro e `AppFeatureColors.water` (verde)/`sleep` (azul), sem
trocar a primária global. Outros acentos recorrentes devem ser semânticos.
Uma composição por tela Dark/Light; marca pela luminosidade via `AppImages`.

Usar o primeiro modelo de Configurações para hierarquia e o segundo como apoio
para linhas tonais/ícones, sem duplicar a identidade já presente no Perfil.
Não copiar nomes, e-mails, metas, versões, assinatura ou IDs demonstrativos.
O artefato sobre o avatar do print de Perfil não pertence à UI. Não inventar
completude percentual, sincronização, calibração circadiana, “OLED amigável” ou
promessa clínica. O preview de aparência pode mostrar as cores reais do tema.
Liquid Glass da navegação/AppBar fica para uma etapa própria; não introduzir
blur dominante nos cards nem dependências de efeitos nesta entrega por padrão.

## Perfil: proposta de escopo

1. Nome de exibição e e-mail reais, avatar de iniciais. Sem upload de foto nem
   edição cadastral sem contrato. O botão de edição pode abrir **Dados de saúde**,
   com esse nome claro, em vez de prometer edição de nome/e-mail.
2. Estado baseado na existência de `perfil-saude`: “Dados de saúde cadastrados”
   ou “Dados de saúde ainda não preenchidos”. Existência não significa todos os
   campos completos. A ação abre o editor desses dados.
3. “Seu ponto de partida”: metas **vigentes** de água/sono, valor, unidade e
   periodicidade reais. Agendadas ficam identificadas separadamente. Ausência
   de meta é explícita; referência padrão, se exibida, tem esse rótulo e não
   será gravada. Não apresentar futura como vigente ou semanal como diária.
4. Ajustes com ícones tonais: Dados de saúde e preferências; Prioridades; Metas;
   Configurações. Prioridades controlam a Home; preferências de uso continuam
   armazenadas, sem ativar notificações automaticamente.
5. Mensagem editorial estática acolhedora, sem estatística fictícia. Versão
   somente dos metadados reais do aplicativo, nunca do print.

Avaliar páginas focadas ou sheets roláveis para saúde, prioridades e metas.
Reutilizar/extrair os editores do onboarding sem reabrir o assistente e sem
alterar seu marcador. Salvar só com ação explícita; cancelar preserva os dados.
Atualizar a Home após edição bem-sucedida. Não oferecer exclusão de meta: não
há endpoint dessa operação. Preservar histórico, vigências e opções avançadas.

## Configurações: proposta de escopo

Topo com Voltar, introdução compacta, Aparência e Conta, sem barra inferior.

- Aparência: **Sistema → Dark → Light**, com `AppProvider.themeMode`,
  `enabledThemeModes` e `setThemeMode`. Não criar outro storage nem redefinir
  tema ao navegar. Mostrar só modos habilitados. Adaptar o segmento a textos
  ampliados sem truncar rótulos. Se o retorno for `false`, informar a falha e
  permitir tentar de novo, preservando a escolha em memória.
- Conta: identidade em leitura, logout via `AuthStore.logout` e prévia debug
  somente quando a configuração existente estiver habilitada.
- Notificações, privacidade e edição cadastral não têm fluxo funcional
  verificado para esta entrega. Omitir ou manter linha com o aviso de
  indisponibilidade da Home. Explicitar a opção no plano. Não mostrar switches
  que prometam configurar notificações sem serviço/persistência.
- Splash e launcher icon continuam independentes do tema persistido do app.

## Contratos e reutilização

Conferidos no `MeController` local em 03/10/2026; reconfirmar na nuvem:

| Necessidade | Contrato | Cuidado |
| --- | --- | --- |
| Identidade | `GET /api/v1/me` | Nome social prevalece se preenchido; esse controller não tem PUT cadastral. |
| Prioridades | `GET/PUT /api/v1/me/prioridades` | Somente `agua`/`sono`; PUT substitui o conjunto. |
| Saúde | `GET/PUT /api/v1/me/perfil-saude` | Peso, altura, objetivo, observações, preferências textuais e estruturadas; preservar campos não editados. |
| Metas | `GET/PUT /api/v1/me/metas` | Vigentes e agendadas; preservar o outro hábito ao editar. |
| Meta individual | `GET/PUT /api/v1/me/metas/{tipoHabito}` | `agua`/`sono`; conferir DTO, vigência e versionamento. |

A implementação reutiliza `UserModel`, services e o padrão de stores existentes.
`GoalDraft` e os controles de metas/saúde/prioridades foram extraídos do
onboarding na medida da reutilização real com os editores do Perfil. Não misturar a instância de estado do assistente com o editor
do Perfil. Services cuidam de HTTP/DTO; providers de loading/erro/salvamento;
widgets não criam services. Não duplicar cálculos de metas do backend no Flutter.

Não usar `admin/usuarios` para editar a própria conta. Não criar API ou migration
para reproduzir recurso demonstrativo. Se alteração real no backend for
indispensável, apresentar contrato/escopo antes de implementar. Mudança
aprovada de API exige nova coleção completa em `postman`, preservando antigas
e sem credenciais. Migration apenas por tooling EF Core, sem implantação
automática em banco fora da etapa própria.

## Navegação, estados e validação

Com Hoje e Perfil reais, extrair a estrutura para `app/shell/AppShell`; não
copiar barra entre páginas. Preservar Home visual atual e rolagem quando viável.
Selecionar Perfil ao abri-lo; Hoje retorna à Home. Registros/Registrar/Insights
continuam com aviso. Mover logout/prévia debug do modal temporário para Conta.

Centralizar rotas protegidas de Configurações/editores e preservar onboarding.
Logout/401 também fecham páginas focadas e dialogs; voltar não revela sessão
anterior. Descartar respostas atrasadas ao trocar de conta/sair, como na Home.
Prever loading, erro/retry, ausência de perfil/metas, cancelamento e salvamento
sem envio duplo. Não registrar dados pessoais, tokens ou senhas em logs.

Projetar pela **largura lógica disponível** e pelo `TextScaler`, não por resolução
física/modelo do celular. Reorganizar grids e ícones/fotos quando comprimirem
texto; detalhes podem ocupar a largura inteira. Não reduzir globalmente fontes,
bloquear acessibilidade ou esconder informação essencial por ellipsis.
Manter toque de 48 dp, safe areas, rolagem, teclado, foco e redução de movimento.

Testes essenciais: dados reais/ausentes/falha, salvar/cancelar, refresh da Home
após prioridades/metas, tema/falha de persistência, logout/401, voltar entre
abas/rotas e isolamento por conta. Reutilizar testes de versionamento da API.
Conferir Dark/Light em 320/360/390 dp, fontes 1,0/1,2/1,8, teclado e redução de
movimento. Executar análise, testes completos e build Android debug quando
suportado; distinguir prévias de widgets, QA no dispositivo e validação iOS.

## Prompt original de planejamento (já aprovado)

```text
Objetivo: analisar e planejar Perfil e Configurações do MoveMind.

Contexto: o ambiente da nuvem já está configurado. Leia AGENTS.md e
design/PROFILE-IMPLEMENTATION-PLAN.md, os três prints em
design/references/screens/profile/, o prompt Stitch indicado e o código atual.
Confira contratos existentes no backend antes de propor integrações.

Restrições: trabalhar na branch lucas, preservando main/master e alterações
existentes. Reutilizar arquitetura, temas e contratos; uma composição Dark/Light.
Não repetir setup, inventar recursos/dados ou implementar telas nesta primeira
etapa. Não abrir PR. Só propor backend se a alteração for indispensável.

Concluído quando: apresentar plano enxuto de Perfil, Configurações, editores
reutilizáveis e AppShell, com contratos, itens pendentes e validação. Perguntar
apenas sobre decisões que mudem o escopo e aguardar minha aprovação do plano
antes de implementar.
```

## Entrega validada — 03/10/2026

Implementação em `lucas`, sem alteração no backend ou nas branches principais:

| Etapa | Resultado | Commit |
| --- | --- | --- |
| 1 | Modelos, ProfileService/ProfileStore, isolamento por usuário/token e contratos GET/PUT | `a2aeb0d` |
| 2 | Três editores, controles reutilizados e quatro etapas/marcador do onboarding preservados | `ab9f2ee` |
| 3 | Perfil real com saúde e metas vigentes/agendadas, Dark/Light e estados | `7de324a` |
| 4 | Configurações, aparência com falha/retry, conta e popups sem switches | `35f8495` |
| 5 | AppShell, navegação/rolagem, rotas protegidas e atualização Perfil/Home | `59cdd59` |
| 6 | Documentação, suíte completa, build e comunicação da entrega | Commit desta atualização |

### Estado e integração

- Perfil usa os quatro GETs atuais; nenhum dado dos prints virou fixture de produção.
- Saúde exige snapshot completo e envia campos não editados. PUT de meta é
  individual; GET agregado determina vigente/agendada e as vigências ajustadas.
- Editores não reutilizam a instância do store do onboarding nem reescrevem seu
  marcador. O caminho legado do assistente foi preservado; no Perfil, datas
  históricas permanecem intactas até uma escolha explícita de nova vigência.
- PUT confirmado seguido de falha no GET retorna sucesso com aviso separado.
  Retry consulta a API sem repetir o PUT.
- Salvar força nova leitura da Home. Respostas de GETs anteriores à gravação são
  descartadas; um teste reproduz a corrida e verifica o estado depois da resposta tardia.
- A carga inicial do Perfil ocorre no primeiro acesso. IndexedStack preserva estado e
  rolagem; Hoje selecionado leva ao topo, voltar de Perfil leva à Home.
- Configurações e editores não têm barra inferior; voltar retorna ao Perfil.
  Logout/debug saíram do modal temporário e ficam em Configurações → Conta.
  Logout/401 descartam também dialogs e rotas; a pilha autenticada muda por token.
- Notificações e Privacidade têm linhas com popup, sem switches, conforme aprovado.

### Validação executada e limites

- `flutter analyze --no-pub`: sem apontamentos.
- `flutter test --no-pub --concurrency=2 --reporter expanded`: **345 testes aprovados**
  sobre o commit isolado de implementação `59cdd59`.
- `flutter build apk --debug --no-pub`: aprovado, artefato em
  `build/app/outputs/flutter-apk/app-debug.apk` (fora do Git).
- Widgets Dark/Light conferidos em **320/360/390 dp**, texto **1,0/1,2/1,8**, incluindo
  teclado, redução de movimento, cancelamento durante GET e alvos de toque de 48 dp.
- Capturas full de Hoje, Perfil com barra, Configurações e os três editores foram
  inspecionadas. Exportar com `HOME_RENDER_DIR`/`PROFILE_RENDER_DIR`; ficam fora do
  Git e usam dados de teste identificados, sem representar dados de produção.
- Os testes de integração usam os contratos atuais com HTTP simulado; não houve
  gravação em contas reais nem validação ponta a ponta em aparelho contra a API.
- **Aparelho/emulador:** não executado; teclado, safe areas e gestos foram verificados
  em widgets e precisam de conferência real no dispositivo.
- **iOS:** sem build/execução; o ambiente Linux não fornece macOS/Xcode.
- O acompanhamento por Gmail usa anexos somente full Dark/Light; etapas sem
  alteração visual identificam as últimas capturas como referência.
- Sem PR. A abertura para `main` continua dependendo de aprovação separada.
