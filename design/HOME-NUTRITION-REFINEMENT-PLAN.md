# MoveMind — segunda rodada da Home, navbar e metas alimentares

Data: 23/10/2026. Estado: implementado e validado automaticamente após pausa/retomada.
Conferências manuais registradas separadamente. Sem novos commits, push ou PR.

Este plano evolui a [Etapa 2](HOME-MODULES-IMPLEMENTATION-PLAN.md), mantendo seus
módulos e proteções. A referência reenviada orienta a composição, o material e a
distribuição das cores. Os números, metas, avatar, foguinho e demais dados da imagem
não são dados reais do MoveMind.

## 1. Objetivo e decisões confirmadas

Aproximar a apresentação da referência: balanço nutricional com anel e barras,
cards Água/Sono mais expressivos, saudação e data em duas colunas e navbar de vidro
com Registrar maior e projetado acima da barra.

- Preservar marca, Montserrat/Be Vietnam Pro e temas Light/Dark.
- Água passa a azul/ciano; Sono a roxo/violeta; Alimentação mantém âmbar.
- Metas alimentares serão **diárias, manuais e opcionais por campo**, decisão
  confirmada pelo usuário: kcal, proteínas, carboidratos e gorduras.
- Preservar última refeição, módulos individuais, filtros/rolagem, editores,
  confirmação de operações, rascunhos, recuperação alimentar e sessão.
- Não incluir foguinho, bloco Registro rápido, checklist Metas de hoje, novos
  insights, notificações ou novos destinos na navbar.
- Metas alimentares em Perfil → Metas entram no escopo; o checklist demonstrativo
  “Metas de hoje” da Home permanece fora.
- Esta rodada inclui **mobile, API e migration**, pois o gráfico depende de metas
  persistidas. Não usar metas fictícias ou calculadas pelo perfil.

## 2. Diagnóstico da composição atual

A implementação atual usa resumo alimentar tipográfico, sem metas ou gráficos.
Os cards têm tinta muito discreta; Água e Sono não têm as cores solicitadas agora.
A métrica de Sono pode quebrar entre duração e unidade.

A navbar usa opacidade .88/.92 e o AppShell não estende o conteúdo por trás dela.
O toque pinta a coluna inteira do item; Registrar mede apenas 32dp dentro da mesma
linha dos outros ícones. Esses pontos explicam a distância visual para a referência.

No backend, MetaHabito contém um único ValorAlvo/Unidade por hábito, e seus contratos
aceitam apenas Água/Sono. Adicionar Alimentação ao enum não representa quatro alvos.
O resumo alimentar atual já fornece os consumos, a completude e as estimativas.

## 3. Linguagem visual e cores

| Papel | Direção |
| --- | --- |
| Água | Azul/ciano; ícone, barra, borda e superfície tonal da mesma família |
| Sono | Roxo/violeta; lua, barra, borda e superfície tonal correspondentes |
| Alimentação | Âmbar nos elementos de domínio e no anel de energia |
| Proteínas | Verde, como subcor nutricional |
| Carboidratos | Ciano, como subcor nutricional |
| Gorduras | Violeta, como subcor nutricional |
| Registrar | Gradiente ciano → violeta, reservado à ação central |

Definir variantes próprias para Light/Dark, com texto sólido e contraste verificado.
Não usar cores como único identificador: manter ícones, títulos, valores e unidades.
As subcores dos macros são papéis próprios; não dependem dos tokens de Água/Sono.

Separar waterAccent de vitalAccent: hoje ambos compartilham verde. O verde
institucional, de saúde e sucesso continua verde. Rever usos de water como cor de
identidade/saúde no Perfil antes de propagar a troca.

Aplicar os acentos coerentemente na Home, menu/históricos, resumos, editores,
seleção de registro, metas e seleções de Água/Sono já existentes no onboarding.
Essa propagação altera cores, sem reformular os demais fluxos.

Os cards ganham gradiente tonal, borda do domínio e ícone em disco tonal mais
perceptíveis. Gota/lua podem compor decoração discreta dentro do recorte, sem
novas fotografias ou brilho contínuo. Preservar mais espaço entre seções do que
na imagem de referência.

## 4. Home

Ordem: marca/sino → acolhimento/data → balanço nutricional → Água/Sono → última refeição.

### Cabeçalho

- Manter saudação, primeiro nome de exibição/nome social e frase atual de acolhimento.
- Coluna esquerda: “Bom dia/Boa tarde/Boa noite, nome” e o texto de apoio.
- Coluna direita, alinhada à direita: dia da semana e data, por exemplo
  “Sexta-feira” / “23 de outubro”. Usar o dia coordenado pela API, não trocar
  silenciosamente a referência pelo calendário do aparelho.
- Preservar as faixas de Brasília e a atualização da saudação na retomada/próxima faixa.
- Duas colunas quando couberem. Em largura/texto que inviabilize a leitura, colocar
  a data abaixo do acolhimento; não comprimir as fontes para manter duas colunas.
- Não acrescentar seletor Hoje/Ontem, avatar sem contrato ou mensagem de progresso
  não comprovada pelos dados.

### Balanço nutricional

- Título “Balanço nutricional”, identidade âmbar e acesso ao módulo do dia.
- Na disposição ampla: anel de calorias à esquerda; três linhas de macros à direita.
- Centro do anel: kcal consumidas; abaixo, meta diária quando configurada.
- Cada macro: marcador colorido e nome, consumo/meta em gramas e barra horizontal.
  Seguir a hierarquia da referência; não usar três pequenos cartões ou anéis de macros.
- Em pouca largura/texto ampliado: anel acima e barras abaixo. Rótulos podem mudar
  de linha; cada expressão numérica com sua unidade permanece inteira.
- Manter quantidade de refeições e “Registrar refeição” com menor peso visual.
- Sem meta: mostrar o consumo e “Sem meta definida”; trilha neutra sem percentual
  inventado. Uma ação única “Definir metas” abre a seção de Alimentação em Metas.
- Percentual acima de 100% continua explícito; apenas o desenho é limitado a 100%.
- Nutriente desconhecido aparece como “—”, nunca como zero. Um dia comprovadamente
  sem refeições pode ter consumo zero, distinto de refeições com dados ausentes.
- Conservar “Resumo parcial” e “Inclui estimativas”. Para total parcial, o progresso
  considera somente o consumo conhecido e é identificado como parcial; não declarar
  conclusão com base em informação incompleta. Usar a completude de cada nutriente.

### Água, Sono e última refeição

- Água e Sono com identidade mais próxima da referência, valores em destaque,
  meta/período legíveis e barras horizontais nos dois cards. O anel principal
  passa a ser o alimentar, evitando competição entre indicadores.
- Água em azul/ciano; Sono em violeta, com lua e decoração contida.
- Preservar metas diárias/semanais/mistas e percentuais reais. O valor principal
  continua sendo o registro do dia, sem converter uma meta semanal em diária.
- Os botões abrem os formulários existentes; não adicionar gravação direta +250mL.
- Manter a última refeição do dia com nome, horário, kcal e foto privada opcional,
  usando o novo acabamento. Sem refeição, omitir; erro da foto não bloqueia o detalhe.

## 5. Métricas sem quebra e responsividade

Criar apresentação compartilhada para número/unidade indivisíveis. Exemplos de
formatação compacta: “7h 40min”, “1,85 L” e “1.450 kcal”; esses exemplos não são metas.
Conservar precisão/unidade e oferecer a descrição completa à acessibilidade.

- Não usar quebra, reticências ou corte nas métricas; não reduzir a escala de texto
  escolhida pelo usuário para fazê-las caber.
- Medir o conteúdo real, incluindo unidade, escala e largura disponível. O limite
  fixo de 336dp não será suficiente como único critério do mosaico.
- Se Água/Sono não couberem lado a lado, usar largura inteira. Se anel e macros
  não couberem juntos, empilhar os blocos. Alturas acompanham o conteúdo.
- Em valores extremos que ainda excedam um card inteiro com texto ampliado,
  permitir deslocamento horizontal apenas da métrica, com indicação e semântica
  completas; não diminuir fonte, inventar arredondamento ou esconder o valor.
- Textos explicativos e datas continuam adaptáveis. A regra de linha única vale
  para métricas, não para toda a interface.

## 6. Navbar de vidro e Registrar

- Material mais transparente, blur localizado, borda fina/reflexo suave e texto
  sólido. Tokens de navegação separados dos cards, sem reduzir globalmente a
  opacidade de DomainSurface. Começar com o Flutter existente, sem pacote novo
  ou shader de refração como requisito desta entrega.
- Estender o conteúdo por trás da barra para o vidro ter fundo real. Centralizar
  altura, safe area e folga de conteúdo no AppShell; nenhum último item, aviso ou
  botão pode ficar inacessível sob a navegação.
- Separar a camada recortada do vidro da camada dos controles. Registrar será um
  círculo de aproximadamente 64–68dp, projetado cerca de 18–24dp acima da barra,
  com + branco, gradiente ciano/violeta e rótulo legível quando houver espaço.
  Ajustar essas medidas na conferência visual, mantendo alvo e área real de toque.
- Reservar espaço e hit testing para toda a projeção; não apenas deslocar o desenho
  para fora de um container recortado.
- Remover o realce retangular de toda a célula. Feedback de toque/foco dos itens
  fica recortado em disco circular de pelo menos 48dp. Seleção persiste pelo
  ícone/texto e um indicador pequeno, sem placa clara ocupando a coluna.
- Preservar Hoje, Registros, Registrar, Insights e Perfil, incluindo sheet,
  estado/rolagem, retorno e popup atual de Insights. Não copiar os destinos
  demonstrativos Nutrição/Hábitos da imagem.
- Alto contraste usa superfície mais opaca; redução de movimento elimina efeitos
  dispensáveis. Labels que não couberem conservam tooltip e semântica.

## 7. Metas alimentares — backend e banco

Criar MetaNutricional própria, sem remodelar MetaHabito nem alterar seus valores
persistidos/enums de Água/Sono. Uma configuração por usuário/vigência contém quatro
decimais anuláveis: CaloriasKcal, ProteinasG, CarboidratosDisponiveisG e GordurasG.
Usar dias civis de Brasília, identificador, início/fim e versão de concorrência.

- Valores definidos são positivos e têm precisão/limite técnico documentados;
  null significa sem meta. Zero não representa ausência de meta.
- PUT exige presença explícita dos quatro campos: omissão é validação; null remove uma meta; quatro
  null removem todas. Preservar a vigência dessa remoção para a configuração antiga
  não voltar a aparecer.
- Modificações valem a partir da data confirmada, preservando dias passados.
  Seguir o padrão de Metas para hoje/futuro, com no máximo uma configuração futura
  e sem edição retroativa silenciosa. Correções do próprio dia são permitidas.
- Impedir vigências sobrepostas e perda de atualização concorrente em transação.
  Versão divergente retorna conflito recuperável; nunca apagar os outros campos
  silenciosamente ao salvar um único alvo.
- A versão cobre o conjunto vigente/agendado, inclusive o estado inicial vazio.
  Salvar hoje preserva o agendamento; salvar no futuro substitui o único agendamento.
- Não gerar alvos para contas antigas, não usar IA/perfil para calculá-los e não
  obrigar kcal a corresponderem a uma equação dos macros digitados.
- Gerar migration oficial EF para tabela, relacionamento, índices e validações.
  Aplicação somente no movemind_temp1 após conferir a conexão; não iniciar API
  com migration automática antes dessa conferência.

### Interfaces propostas

| Interface | Papel |
| --- | --- |
| GET /api/v1/me/metas/alimentacao?data=YYYY-MM-DD | Meta aplicável ao dia, com ausência como estado normal e dados para edição/agendamento |
| PUT /api/v1/me/metas/alimentacao | Snapshot dos quatro alvos, início de vigência e versão |
| GET /api/v1/me/metas | Bloco alimentar opcional para Perfil; preservar Água/Sono e suas agendadas |
| GET /api/v1/me/registros/refeicoes/resumo-diario | Bloco opcional de metas/progresso para o dia do próprio resumo |

Não misturar agendamentos alimentares na coleção legada de Água/Sono. Preservar
envelope, códigos de erro, ownership, sessão, totais e campos de completude existentes.

| Meta | Total nutricional existente |
| --- | --- |
| Calorias | ENERGIA_KCAL |
| Proteínas | PROTEINAS_G |
| Carboidratos | CARBOIDRATO_DISPONIVEL_G |
| Gorduras | GORDURAS_G |

Calorias continuam vindo da energia registrada, sem recalcular por 4/4/9. Carboidratos
mantêm a base disponível já usada no sistema. Percentuais são calculados pela API;
o mobile apenas apresenta os dados e limita o desenho dos indicadores.

## 8. Mobile e integração das metas

- Perfil → Metas passa a oferecer Água, Sono e Alimentação. Alimentação abre quatro
  campos com unidades fixas e explicação de que são metas diárias definidas pela pessoa.
- Permitir configurar, alterar e remover cada alvo ou todos, com validação local
  de entrada e retorno de negócio do servidor. Não acrescentar cadastro obrigatório
  de metas alimentares ao onboarding nesta rodada.
- Reutilizar os frames/controles de edição efetivamente comuns. Criar DTO/service
  e estado específicos, sem forçar quatro alvos no GoalInput escalar atual.
- Salvar relê as metas e os resumos alimentares afetados, na Home e nos módulos
  visitados, sem substituir o resumo global por consulta histórica.
- Atualização de meta não altera refeições, fotos, UUIDs ou rascunhos e não exige
  reler a última refeição se apenas os alvos mudaram.
- PUT confirmado com GET posterior falho usa o feedback existente e retry somente
  de leitura. Preservar os dados editados diante de erro/conflito.
- Continuar descartando respostas de outra sessão, data ou revisão. Manter 401,
  cancelamento, logout e prevenção de múltiplos envios.
- Backend é publicado antes do mobile. Ausência do novo bloco em servidor antigo
  mantém os consumos sem metas inventadas; indisponibilidade da rota de edição é
  tratada como falha de serviço, não como autorização para repetir a gravação.

## 9. Ordem de execução após aprovação

1. Conferir o diff atual e preservar os trabalhos anteriores; esta rodada não
   autoriza novos commits, push ou PR. Não incluir appsettings/credenciais locais.
2. Implementar contratos/modelagem/testes das metas alimentares e gerar migration.
3. Entregar a configuração alimentar em Perfil → Metas e sua atualização de estado.
4. Separar tokens de domínio/institucionais e aplicar as novas cores consistentemente.
5. Refazer cabeçalho, balanço nutricional, métricas e Água/Sono na nova composição.
6. Entregar navbar transparente, áreas circulares e Registrar projetado.
7. Comparar referência e app no mesmo tamanho, ajustar o conjunto em uma rodada
   e confirmar visual/funcional; atualizar documentação, Postman e evidências.

## 10. Verificações e conclusão

Backend: alvos independentes/ausentes, remoção individual/total, validação, vigência,
histórico/agendamento, concorrência, isolamento por usuário, totais parciais/estimados,
valores desconhecidos, dia sem refeições e progresso acima de 100%. Testar também a
compatibilidade dos contratos de Água/Sono e dos consumidores antigos do resumo.

Mobile: cadastro/edição das metas, perda de conexão, conflito, falha de leitura após
PUT, retomada do rascunho, atualização dos gráficos sem reenviar refeições, escopos
históricos independentes, troca de conta e respostas atrasadas.

Visual/interação: Light/Dark, 320/360/390/430dp e texto 100%/125%/150%/200%; nomes e
valores extensos, métricas sem quebra/corte, alvos ≥48dp, foco/TalkBack, safe areas,
gestos do Android, teclado aberto, avisos temporários e toque na parte projetada
de Registrar. Conferir conteúdo rolando por trás do vidro e último item acessível.

Executar build/testes Release do backend, flutter analyze --no-pub, testes Flutter
relacionados e build Android Release. Validar Flutter elevada desde o início conforme
a rotina do projeto. Medir a navbar em profile: a etapa anterior já registrou picos
de rasterização, portanto não presumir que mais blur será gratuito. Comparar os
resultados e simplificar o material se houver regressão relevante.

Separar automação/semântica de uso em aparelho físico, teclado nativo e TalkBack
falado. Não apresentar capturas de fixtures como teste de conta/API reais.

Conclusão: a referência se torna reconhecível na hierarquia, gráficos, cores e navbar;
os quatro alvos opcionais são reais e preservam o histórico; métricas ficam inteiras;
as funcionalidades e proteções já entregues continuam funcionando. Foguinho permanece
em sua etapa própria.


## Execução e resultado — 23/10/2026

Fundação/backend, configuração alimentar, Home e navbar entregues. Migration
oficial aplicada exclusivamente no LocalDB/movemind_temp1. Regressão Flutter de
355 cenários aprovada e confirmação focada de 33 cenários após serializar o retry;
análise sem apontamentos. Não somar suítes sobrepostas.

Uma rodada conjunta Android e uma confirmação, com 26 variações da Home em cada,
passaram. Confirmados gráficos, métricas, contraste, navegação e toque na projeção
do Registrar. APK Release gerado. Resultado, medições de profile, logs, capturas e
pendências em [HOME-V2-VALIDATION.md](../docs/HOME-V2-VALIDATION.md).

A conferência com TalkBack falado, aparelho físico, teclado completo e API real
permanece manual. O e-mail de marco visual foi enviado ao destinatário principal
autorizado. Nenhum commit, push ou PR; configurações locais e alterações anteriores
preservadas. Retomar dessas verificações manuais, sem repetir a rodada automatizada
por rotina quando não houver novas alterações ou falhas.
