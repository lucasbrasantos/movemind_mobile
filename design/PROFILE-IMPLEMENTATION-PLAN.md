# Perfil e Configurações — planejamento na nuvem

## Objetivo e contexto

Planejar o próximo destino autenticado: Perfil, com Configurações como tela
focada. Este documento orienta a análise; essas telas ainda não foram
implementadas. O ambiente da nuvem já foi configurado: não repetir o setup,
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

Reutilizar `UserModel`, services e padrão de stores existentes. Drafts/editores
de metas ainda são privados em `OnboardingPage`: extraí-los só na medida da
reutilização real. Não misturar a instância de estado do assistente com o editor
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

## Prompt para a nova tarefa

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
