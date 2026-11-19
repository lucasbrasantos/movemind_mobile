# Metas alimentares

Perfil → Metas e a última etapa do onboarding permitem definir quatro alvos diários independentes:
calorias (kcal), proteínas (g), carboidratos disponíveis (g) e gorduras (g). Todos são
opcionais; vazio remove o alvo na vigência escolhida. O assistente oferece uma
prévia editável de manutenção, calculada no servidor e aceita explicitamente.
Configurar as metas continua opcional no onboarding. Valores definidos são positivos,
com até duas casas decimais e limite da precisão SQL (16 algarismos inteiros).

## Vigência e contrato

- GET `/api/v1/me/metas/alimentacao?data=YYYY-MM-DD`: `dataReferencia`, `versao`,
  `aplicavel`, `vigente`, `agendada`. Data omitida usa hoje civil de Brasília.
- PUT mesma rota: `dataInicio`, `versao` e presença explícita de `caloriasKcal`,
  `proteinasG`, `carboidratosDisponiveisG`, `gordurasG`. Quatro `null` removem todos.
- Início hoje ou futuro. Uma configuração passada não recebe data corrigida
  silenciosamente: o editor exige nova vigência explícita.
- Salvar hoje conserva a agendada. Salvar no futuro substitui a única agendada.
  Um marcador vazio mantém a remoção sem ressuscitar configurações antigas.
- Versão cobre o conjunto inteiro. `409/nutrition_goals_conflict` exige consultar
  versão atual e revisar o rascunho antes de salvar novamente.
- O bloco `alimentacao` em GET `/me/metas` não participa das agendadas legadas de
  Água/Sono. A modelagem escalar `MetaHabito` e seus contratos permanecem iguais.

Detalhes, migration e exemplos: [guia backend](../../movemind_backend/MoveMind/docs/METAS-ALIMENTARES.md).
Publicar backend/migration antes do mobile. A aplicação desta migration foi
validada somente no `movemind_temp1`; conferir a conexão runtime antes de iniciar
a API, cujo bootstrap aplica migrations.

## Estado e gráficos

`NutritionGoalsStore` gerencia o recurso sem acoplar indisponibilidade da nova
rota ao Perfil legado. `FoodGoalsEditorPage` mantém os campos em memória diante
de validação, conflito e falha de comunicação. Não repete PUT automaticamente.
Gravação incerta bloqueia outro envio até consulta explícita. Não persiste campos
temporários nem altera refeições, imagens ou rascunhos alimentares.

PUT confirmado atualiza Perfil com nova geração de leitura, resumo global
alimentar e resumos diários dos feeds visitados. Conserva filtros/rolagem/páginas,
foto, IDs e versão de mutação da refeição. Falha posterior é pendência de leitura:
“Atualizar” executa somente GET. Token/geração descartam respostas antigas.

O resumo alimentar acrescenta `metasAlimentares` e `progressoAlimentar` para o dia
exato consultado. `MealNutritionProgress` valida `consumo`, `alvo`, `percentual`,
`parcial` e `possuiEstimativas`. O app não recalcula percentuais, energia pelos
macros ou metas. A barra/anel limita somente o desenho a 100%, mantendo o percentual
textual. Nutriente ausente permanece `—`; parcial significa consumo conhecido.

Servidor antigo sem os blocos novos conserva os consumos já disponíveis, sem
fabricar metas. Indisponibilidade do endpoint de edição gera recuperação local,
sem esconder Água/Sono, apagar a sessão ou repetir gravações.


## Configuração guiada e cards expansíveis

Onboarding mantém quatro etapas. Prioridades aceita Água, Sono e Alimentação,
sem criar metas nem ocultar cards da Home. A etapa de metas e Perfil → Metas usam
cards expansíveis, um por vez; recolher/trocar conserva os rascunhos, sem salvar.
Rotas atuais abrem o domínio solicitado. A saída avisa sobre alterações pendentes.

Água oferece 1,5/2/2,5 L e Sono 7/8/9 h como pontos de partida diários editáveis.
Os novos rascunhos começam em 2 L/8 h e não são persistidos ao abrir a tela.
Metas existentes prevalecem; presets não substituem metas semanais nem mudam
unidade, datas ou observações. O valor ampliado não tem contorno de input em
nenhum estado; controles e teclado permanecem acessíveis. Onda/lua são decorativas.

Alimentação oferece “Estimar com meus dados” ou configuração manual. Dados →
prévia → revisão usa peso/altura conferidos, idade, parâmetro da fórmula e nível
de atividade. Modelo geral para adultos; menores, gestação/amamentação e outras
necessidades seguem o caminho manual. São quatro campos independentes e opcionais.
“Usar estes valores” preenche somente o rascunho; salvar continua explícito.

POST `/api/v1/me/metas/alimentacao/sugestao` é autenticado e não grava. Henry 2005,
peso+altura/tabela 15, manutenção e PAL 1,4/1,6/1,8/2,0; modelo inicial 20/50/30%.
Alvos arredondados a 50 kcal e gramas inteiras. Entradas adicionais vivem somente
na memória do formulário e não alteram o Perfil. Não há cálculo nutricional no
widget nem IA. Fórmulas/fontes/validações: [contrato backend](../../movemind_backend/MoveMind/docs/METAS-ALIMENTARES.md).
Servidor sem sugestão mantém a configuração manual e mensagens seguras.

`NutritionSuggestionStore` pertence a cada formulário. Serializa pedidos e
invalida preview ao mudar entradas, cancelar ou trocar sessão. Resposta atrasada
não preenche campos nem restaura credenciais. O app não persiste as entradas.

`OnboardingStore` valida sessão/geração, grava somente metas escolhidas/alteradas
e coordena os PUTs sequencialmente. Sucessos são lembrados durante o fluxo; uma
falha posterior não repete gravações confirmadas. Falha incerta/conflito exige
consulta explícita; rascunhos permanecem e correspondências confirmadas pelo GET
são reconciliadas. As datas históricas não são corrigidas automaticamente.
A pilha do onboarding também é substituída ao trocar token.

Usuários que já concluíram o onboarding acessam as novidades pelo Perfil.
Não é necessário repetir o onboarding. Não foram adicionadas dependências.

Evidências desta entrega e limites da rodada: [RESPONSIVE-GOALS-VALIDATION.md](RESPONSIVE-GOALS-VALIDATION.md).

## Leitura dos cards recolhidos (28/10/2026)

Indicador e texto diferenciam Opcional, Selecionada (rascunho), Ativa e Agendada,
inclusive na semântica do cabeçalho. Expandir/recolher continua sem gravar; a indicação
não substitui as regras de vigência ou o aceite explícito da prévia nutricional.

## Como a sugestão é calculada

1. A API recebe peso em kg, altura em cm, idade, parâmetro masculino/feminino e
   nível de atividade. Henry 2005/tabela 15 calcula o gasto em repouso em MJ/dia,
   convertendo a altura para metros e escolhendo a faixa 18–29, 30–59 ou 60+.
2. Divide MJ por 0,004184 para obter kcal e multiplica pelo PAL 1,4 / 1,6 / 1,8 / 2,0.
   O alvo de manutenção é arredondado aos 50 kcal mais próximos.
3. O modelo editável do produto distribui a energia em 20% proteínas, 50%
   carboidratos disponíveis e 30% gorduras. Converte para gramas por 4/4/9 kcal/g,
   arredondando gramas para inteiros (empates para cima).

Exemplo de saída de 2.350 kcal: proteínas `2350×0,20÷4 → 118 g`, carboidratos
`2350×0,50÷4 → 294 g`, gorduras `2350×0,30÷9 → 78 g`. Esses são alvos sugeridos;
os consumos da Home continuam vindo dos nutrientes efetivamente registrados.
Escolher um objetivo no formulário de saúde preenche texto livre e não aplica
déficit/superávit automaticamente. “Usar estes valores” preenche o rascunho; salvar
persiste somente o que foi confirmado. A implementação desta etapa manteve o
serviço de estimativa existente sem alterar fórmula, percentuais ou contratos.
