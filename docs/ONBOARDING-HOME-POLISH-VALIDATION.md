# Onboarding e Home — entrega e validação de 28/10/2026

Android. Alterações somente no mobile/documentação; backend, contratos, cálculo
nutricional, dependências e configurações locais preservados. Sem commits/push/PR.

## Entregue

- Abertura compacta com imagem proporcional à altura, cores dos domínios e Começar
  fora da rolagem. Fonte normal em 320×568 sem rolagem; texto ampliado conserva o botão visível.
- Objetivos sugeridos editáveis, preferências com imagens locais e estado selecionado,
  peso/altura adaptáveis e observações com título externo e texto no início do campo.
- Metas recolhidas distinguem Opcional, Selecionada (rascunho), Ativa e Agendada.
  Expandir/recolher continua sem salvar. Mantidos rascunhos e contratos existentes.
- Vazio comprovado na Home mostra convite e primeiro registro; loading/erro/retry
  e nutrientes desconhecidos de refeições existentes continuam distintos.
- Cards preenchidos sem Registrar; Registro rápido abre os três fluxos existentes.
- Registrar central abre Água/Refeição/Sono/Outros em arco; texto/altura restritos
  reorganizam as opções sem reduzir a escala. Outros abre o sheet agrupado, com
  Atividade Física exibindo somente aviso futuro. Fechamento por centro, fora e voltar.
- Data alinhada à baseline da saudação, com fallback em coluna.
- Painel editorial com imagens já existentes no projeto, troca manual e indicadores;
  última refeição mantida. Sem autoplay, nova API ou recomendações personalizadas.

O AppShell concentra o encaminhamento e guarda operações/sessão; a âncora radial é
medida no Overlay do Navigator. Não houve gravação direta de água nem novo fluxo
físico simulado. Rotas, retorno à origem, 401, feedback e recuperação permanecem protegidos.

## Evidências automatizadas

| Verificação | Resultado / evidência |
| --- | --- |
| Regressão integrada | 207 testes aprovados, `build/polish-20261028-regression.log`. |
| Confirmação dos componentes ajustados | 155 testes aprovados, `build/polish-20261028-tests-confirm.log`; sobreposição com a regressão. |
| Estados alimentares no Perfil | 6 testes aprovados, incluindo ativo, agendado, campos removidos e rascunho recolhido; `build/polish-20261028-food-status.log`. |
| Análise final | `flutter analyze --no-pub` sem problemas; `build/polish-20261028-analyze-delivery.log`. |
| Android/profile, rodada completa | Três casos de integração aprovados, mais teardown. 26 variantes Home, 16 de onboarding/metas e 4 de vazio. 105 capturas; `build/polish-20261028-android-complete.log`. |
| Confirmação visual focada | Onboarding e vazio aprovados; 37 capturas, com sobreposição; `build/polish-20261028-android-confirm.log`. |
| APK Release | Aprovado, 73,0 MB; `build/polish-20261028-release.log`. Lockfile preservado e registrador sem plugin de integração. |

A primeira preparação do ensaio ainda apontava para os botões removidos dos cards;
os alvos foram corrigidos para Registro rápido. A rodada completa passou em seguida.
A inspeção reuniu claro/escuro e os novos estados; textos/ação dos vazios compactos
foram aliviados numa única rodada de ajustes e confirmados. A ligação do marcador
alimentar do Perfil foi complementada após a inspeção e validada por testes focados,
sem nova rodada de polimento. Capturas desse cabeçalho anteriores ao complemento
não comprovam sua ligação final; o componente visual compartilhado permaneceu o mesmo.

Fixtures sintéticas: nenhuma conta Firebase, API ou banco real foi usada no ensaio.
Capturas Flutter 2× excluem barras do sistema. A entrada de idade nativa do assistente
usa controller sintético após interferência do IME; não comprova digitação real.
A semântica automatizada não substitui TalkBack falado.

## Limites da conferência

O único dispositivo disponível foi `emulator-5554`, 1280×2856, 480dpi e escala 1,0.
A largura foi temporariamente ajustada para 440dp para a matriz 320/360/390/430dp,
com texto até 200% e cenário em negrito. Resolução original restaurada, densidade
preservada e escala 1,0 conferida ao terminar.

Profile da rodada completa: escuro, 93 frames, build médio 2,296 ms/raster 89,206 ms;
claro, 176 frames, build médio 3,132 ms/raster 30,110 ms. São medidas de fixture em
emulador, sem comparação controlada da carga do host; não aprovam fluidez física.
A confirmação focada não repetiu o benchmark nem os módulos já conferidos.

Pendentes: BV8800, teclado/IME real, TalkBack falado, gestos/safe areas do aparelho,
fluxo com API real e fluidez física. As verificações automatizadas não são prova
nesses contextos. Nesta etapa não há migration nem publicação de backend a realizar.

## Artefatos e retomada

- APK: `build/app/outputs/flutter-apk/app-release.apk`.
- Capturas e metadados: `build/polish-20261028-qa/`; `round1-summary.json` preserva a
  rodada completa e `summary.json` a confirmação. Evidências geradas permanecem fora do Git.
- Próximo passo: rodada conjunta no BV8800, preservando as alterações atuais.
- Cálculo das metas explicado em [NUTRITION-GOALS.md](NUTRITION-GOALS.md#como-a-sugestão-é-calculada).
