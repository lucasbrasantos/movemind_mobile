# Prompt 17 — Organizar os canvases existentes por fluxo

Status: `PRONTO`  
Saída esperada: reorganização espacial do projeto, com `0` novas telas

## PROMPT PARA COLAR NO STITCH

```text
MODO DE EDIÇÃO DO CANVAS EXISTENTE — NÃO GERAR INTERFACES.

OBJETIVO
Organize espacialmente todos os canvases e assets já existentes neste projeto do MoveMind para representar o fluxo correto do aplicativo. Apenas mova, alinhe e agrupe os elementos atuais no canvas infinito. Não redesenhe, não regenere, não duplique, não exclua e não altere nenhuma tela.

REGRA DE SEGURANÇA ABSOLUTA
Esta solicitação deve criar ZERO novas telas e ZERO novas variantes. Preserve integralmente conteúdo, dimensões, tema, componentes, imagens, títulos e identidade visual de cada canvas existente. Se o Stitch não conseguir reposicionar os canvases atuais sem regenerá-los, não faça nenhuma modificação: responda apenas que a organização automática não é suportada e mantenha o projeto intacto.

PRINCÍPIO DE ORGANIZAÇÃO
- Leitura principal da esquerda para a direita.
- Cada tela funcional ocupa uma coluna.
- Dentro de cada coluna, coloque Dark acima e Light imediatamente abaixo.
- Dark e Light equivalentes devem ficar perfeitamente alinhados e próximos.
- Use espaçamento horizontal regular entre etapas e espaçamento vertical regular entre os temas.
- Separe jornadas com um espaço maior do que o usado entre telas da mesma jornada.
- Se o canvas suportar títulos de seção sem criar frames de interface, adicione somente rótulos simples acima de cada grupo. Esses rótulos são organização do canvas e não contam como telas.
- Não desenhe setas por cima das interfaces. Se conectores nativos do canvas forem suportados, use-os apenas entre bordas externas e sem cobrir conteúdo; caso contrário, a proximidade e a ordem espacial são suficientes.

FLUXO 1 — INICIALIZAÇÃO, ACESSO E ONBOARDING
Organize no canto superior esquerdo, nesta sequência horizontal:
1. “Restauração de sessão” Dark/Light.
2. “Login” Dark/Light como saída quando não existe sessão válida.
3. “Onboarding boas-vindas” Dark/Light.
4. “Onboarding prioridades” Dark/Light.
5. “Onboarding perfil de saúde” Dark/Light.
6. “Onboarding metas iniciais” Dark/Light.
7. “Home diária” Dark/Light como destino principal.

Posicione “Sessão expirada” Dark/Light abaixo de Login como ramo de recuperação. A leitura deve comunicar: sessão expirada leva novamente ao Login, sem colocar essa tela no caminho feliz do primeiro acesso.

FLUXO 2 — HOME E ESTADOS FUNDAMENTAIS
Crie um grupo abaixo da Home diária, mantendo cada par Dark/Light alinhado:
1. “Home carregando” como estado transitório ligado à entrada na Home.
2. “Home primeiro dia” como alternativa sem registros.
3. “Home erro recuperável” como ramo de falha de atualização.

A Home diária permanece como tela central e principal. Os três estados ficam abaixo dela ou em uma faixa imediatamente inferior, nunca misturados à sequência do onboarding.

FLUXO 3 — REGISTROS RÁPIDOS
À direita ou abaixo do grupo da Home, organize nesta hierarquia:
1. “Hub Registrar” Dark/Light como ponto de entrada comum.
2. A partir dele, crie três colunas irmãs: “Registro de água”, “Registro de sono” e “Entrada da refeição”.
3. Posicione “Registro concluído” Dark/Light imediatamente após “Registro de água”, como feedback contextual de sucesso.

O Hub deve parecer visualmente anterior às três escolhas. Água, Sono e Refeição são ramificações paralelas, não uma sequência obrigatória entre si.

FLUXO 4 — ALIMENTAÇÃO ASSISTIDA
Continue a partir de “Entrada da refeição” nesta sequência principal:
1. “Entrada da refeição” Dark/Light.
2. “Análise da refeição” Dark/Light.
3. “Revisão da refeição” Dark/Light.
4. “Detalhe da refeição” Dark/Light, após a confirmação, também reutilizado pelo histórico.

Posicione “Resolver alimento” Dark/Light (referência 3.2) abaixo de Revisão como ramo de ajuste de um único item, retornando à mesma revisão. Não desviar o prato inteiro por baixa confiança ou por conter estimativa de IA válida.

Quando existirem as revisões com títulos V2.1, use-as no fluxo atual de alimentação. Preserve as versões anteriores, inclusive “Refeição com baixa confiança”, na área de referências históricas/revisão, sem excluí-las nem modificar seu conteúdo. Não criar telas ausentes ao organizar.

FLUXO 5 — PERFIL E CONFIGURAÇÕES
Crie um grupo separado abaixo ou à direita da Home:
1. “Perfil visão geral” Dark/Light.
2. “Configurações e aparência” Dark/Light imediatamente depois.

Esse grupo é acessado pela navegação principal e não pertence à sequência obrigatória do onboarding.

DUPLICATAS, VARIANTES EXTRAS E ASSETS
- Não delete nada automaticamente.
- Se existirem telas duplicadas, versões incompletas, variantes não previstas ou títulos repetidos, mova-as para uma área separada no extremo direito ou na parte inferior chamada “A REVISAR — DUPLICATAS E VARIANTES”.
- Preserve a versão mais coerente de cada título no fluxo principal e mantenha as demais intactas na área de revisão.
- Fotografias, ilustrações, referências ou assets isolados devem ir para uma área “ASSETS AUXILIARES”, próxima do fluxo ao qual pertencem, mas fora das fileiras de telas.
- Não trate um asset isolado como tela de interface.

ESPAÇAMENTO E LEGIBILIDADE DO MAPA
- Use uma grade consistente e alinhamento preciso pelas bordas superiores.
- Mantenha aproximadamente a mesma distância entre pares de uma jornada.
- Use distância visivelmente maior entre grupos para que onboarding, Home, registros, alimentação e Perfil sejam identificados de imediato.
- Não sobreponha canvases, rótulos, conectores ou assets.
- Preserve espaço livre ao redor de cada grupo para futuras telas.
- O mapa completo deve poder ser compreendido por zoom-out: fluxo principal horizontal, estados alternativos abaixo e Dark/Light emparelhados verticalmente.

RESTRIÇÕES
- Não alterar pixels, textos ou componentes internos das telas.
- Não mudar os títulos atuais dos canvases.
- Não trocar Dark por Light nem reordenar o par equivalente.
- Não criar boards com screenshots das telas.
- Não criar capa, apresentação, fluxograma ilustrado, component sheet ou documentação visual.
- Não apagar versões antigas, duplicatas ou assets.
- Não mover conteúdo para outro projeto.
- Não editar nem excluir o projeto antigo de teste “MoveMind - Estratégia de Experiência e UX”.

DONE WHEN
- Todas as telas existentes estão em grupos claros por jornada.
- A ordem principal é Inicialização/Acesso → Onboarding → Home.
- Registros rápidos partem do Hub Registrar.
- Alimentação segue Entrada → Análise → Revisão → Detalhe, com resolução por item como ramo que retorna à revisão.
- Perfil leva a Configurações.
- Estados de loading, vazio, erro e sessão expirada aparecem próximos do contexto que os origina.
- Cada Dark está alinhado acima de sua versão Light.
- Duplicatas e assets estão preservados em áreas separadas.
- Nenhuma tela nova foi criada e nenhuma tela existente foi modificada ou excluída.

Antes de concluir, confirme internamente que a contagem de telas de interface permaneceu exatamente igual à contagem anterior à organização.
```

## Uso

1. Abra o projeto oficial do MoveMind com todas as gerações concluídas.
2. Não selecione uma tela específica; execute no contexto do projeto/canvas completo.
3. Cole somente o conteúdo do bloco acima.
4. Após a execução, confira primeiro a contagem de telas e só depois a posição dos grupos.
5. Se surgirem novas telas, use Undo imediatamente e organize manualmente seguindo o mesmo mapa.

