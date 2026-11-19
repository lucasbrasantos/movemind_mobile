# MoveMind — atlas de referências para alimentação V2.1

Pesquisa realizada em **20/10/2026**. Plano 1 entregue para avaliação visual;
o Plano 2 de Flutter simulado ainda depende das escolhas do usuário.

## Abra a galeria

Abra [index.html](index.html) diretamente no navegador. Não exige servidor,
instalação, build, conta ou API. Mantenha a pasta dentro do repositório mobile:
fontes, marca e as cinco imagens do MoveMind usam caminhos relativos existentes.
As 16 imagens externas são locais e não exigem internet; os links das fontes exigem.

1. Comece pela seleção **Recomendadas**.
2. Filtre por etapa e aplicativo. Use **Todas as referências** para ver o acervo inteiro.
3. Abra **Ver análise e fonte**; a imagem pode ser ampliada para ler seus detalhes.
4. Marque duas referências com **Comparar** e abra a comparação pela barra inferior.
   Para comparar com o MoveMind, altere o filtro: a seleção anterior será preservada.
5. Marque **Favoritar** nas ideias úteis e use **Exportar favoritas**. O arquivo
   Markdown inclui IDs, links, recomendações e espaço para suas observações.

Favoritas e tema ficam no navegador, sem transmissão. Navegação privada,
restrições de armazenamento ou mudança de navegador/caminho podem impedir a
persistência. A exportação é a forma de compartilhar a seleção. Favoritar uma
imagem não aprova automaticamente todas as funcionalidades nela ilustradas.

## Resultado e método

Foram triados e incluídos **seis apps**, usando sites, artigos e ajuda oficiais.
São **16 referências externas + 5 protótipos locais**. Há sete referências de
entrada/captura e uma analogia de espera: 8/16 apoiam diretamente a discussão
das primeiras telas, mas **a analogia não comprova processamento nutricional**.

As peças foram inspecionadas visualmente. Cada ficha distingue observação,
avaliação de UX, proposta para o MoveMind e limite da evidência. Capturas de
tutorial, fotografias de aparelhos e mockups promocionais são identificados.
Não instalamos aplicativos, contratamos assinaturas ou executamos os fluxos.
Não medimos velocidade, precisão nutricional ou conversão desses produtos.

As imagens originais foram preservadas byte a byte, sem gerar telas, redesenhar
controles ou inserir funcionalidades. URLs dos assets, dimensões, tamanho e
SHA-256 estão em [assets-manifest.json](assets-manifest.json). Materiais de
marketing podem representar versões anteriores; data da consulta não é data
de lançamento da interface. Algumas páginas de ajuda bloquearam a coleta HTTP
direta; seus textos foram consultados pela pesquisa web e os anexos públicos
foram acessados separadamente. Não houve acesso autenticado.

### Triagem dos aplicativos

| App | Evidência mais útil | Limite / decisão de adaptação |
|---|---|---|
| YAZIO | [Câmera e resumos oficiais](https://www.yazio.com/en); [edição documentada](https://help.yazio.com/hc/pt-br/articles/39137901903889-O-que-%C3%A9-o-recurso-de-acompanhamento-de-calorias-com-IA-e-como-ele-funciona) | A tela de espera é da criação de plano. Não copiar percentual, gamificação ou metas. |
| Lose It! | [Captura oficial](https://www.loseit.com/); [troca e porção documentadas](https://loseit.zendesk.com/hc/en-us/articles/47771695186580-How-to-Use-Snap-It) | Boa referência de correção por item; não verificamos a revisão em execução. |
| MyFitnessPal | [Entradas iOS/Android](https://support.myfitnesspal.com/hc/en-us/articles/360045761612-How-to-use-the-Meal-Scanner); [tabela de nutrientes](https://support.myfitnesspal.com/hc/en-us/articles/15457546881805-What-is-included-in-the-free-version) | Extrair hierarquia, não todos os métodos. A tabela é de alimento, não de refeição. |
| Lifesum | [Painel de métodos e agrupamento nutricional](https://lifesum.com/); [contexto do AI Tracking](https://help.lifesum.com/en/article/ai-tracking-how-does-it-work-15sw7rk/) | Não importar chat, registro imediato ou metas diárias; ajuda e marketing podem divergir em versão. |
| Cronometer | [Captura](https://cronometer.com/features/photo-voice-logging.html); [revisão compacta](https://cronometer.com/blog/photo-logging/) | Fotografias têm limitações de leitura. Suas fontes de nutrientes não são as do MoveMind. |
| Cal AI | [Mockups de captura, resultado e busca](https://www.calai.app/) | Aproveitar hierarquia e continuidade. Não copiar health score, caixas sobre ingredientes ou alegações de precisão. |

## Recomendação para Registrar

Base: **R01 + R03 + R05**, confrontadas com **M01**.

- Preservar a tela de entrada atual e sua identidade. Foto editorial menor,
  sem classificação de prato balanceado; ação de câmera visível cedo.
- Botão principal **Tirar foto**; **Escolher da galeria** como alternativa clara.
- Catálogo e manual em um grupo secundário com rótulos, sem prometer marcas,
  voz ou leitura de código de barras.
- Rascunho em faixa compacta, apenas quando existir: retomar com clareza e
  descarte separado. Evitar um X ambíguo ao lado de outra ação de descartar.
- Uma orientação breve para iluminar/enquadrar o prato; ajuda adicional sob
  demanda. Não transformar dicas em um tutorial obrigatório a cada registro.
- Captura e seleção nativas continuam como proposta. As câmeras dos concorrentes
  ajudam a avaliar hierarquia; não justificam criar um scanner próprio.

No Plano 2, conferir estados sem rascunho/com rascunho, seletor cancelado e
indisponibilidade de caminhos futuros. Mockups são insuficientes para validar
permissões e retomada. A persistência real de ajustes por usuário continua no
plano completo, não é comprovada pela simulação das duas primeiras telas.

## Recomendação para Análise

Base: **M02 simplificada**, com **R08 somente como analogia de foco visual**.

- Foto estável, um indicador indeterminado e uma mensagem do estado real.
- Uma frase informa a possibilidade de sair; **Continuar depois** e
  **Cancelar análise** têm comportamentos distintos.
- Evitar skeleton + barra + vários cartões explicando a mesma espera.
- Não mostrar percentual, duração estimada, ingredientes parciais ou etapas
  internas do Gemini sem evidência no contrato público.
- No futuro Flutter, simulação e serviço HTTP devem compartilhar a interface
  de estados; o temporizador demonstrativo não vira progresso de produção.

**Movimento proposto:** arco indeterminado discreto próximo à foto; transição
de texto de 150–250 ms somente quando mudar o estado. Com movimento reduzido,
texto e indicador estático. Sem giro da foto, pulsação intensa ou caixas de
reconhecimento inventadas. A proposta não foi observada em vídeo dos concorrentes.

O [Material mantém variantes indeterminadas](https://github.com/material-components/material-components-android/blob/master/docs/components/ProgressIndicator.md)
para espera sem medida. O índice público de [Apple HIG — Loading](https://developer.apple.com/design/human-interface-guidelines/loading)
orienta feedback de carregamento; a consulta ao conteúdo completo foi limitada
pela renderização JavaScript. Não usamos detalhes não acessados como evidência.

Falha, nova tentativa, cancelamento, retomada e conclusão devem ser cenários
controláveis no Plano 2. A simulação não realizará upload, Gemini ou confirmação
de refeição. Não prometer aviso por push.

## Diretrizes para o restante do fluxo

**Revisão — R09, comportamento do Lose It!, M03:** conferir uma lista, com nome,
preparo útil, porção em gramas e acesso à troca. Metadados opcionais recolhidos.
Resumo curto e confirmação única. TBCA e estimativa válida podem estar prontos;
somente pendência concreta destaca o item. Não pedir confirmação individual
redundante nem abrir cinco candidatos por padrão.

**Resolver — R12 e M04:** janela dedicada ao item, com busca e manual. Nome e
gramas são essenciais; nutrientes manuais por 100 g ficam recolhidos. Ausência
desses nutrientes gera total parcial. A ação mantém os outros itens no rascunho,
sem criar um alimento global ou dizer que a refeição já foi salva.

**Detalhe — R10 + R13 + R14, confrontados com M05:** energia e macros cedo,
foto menor, tabela nutricional expansível e alimentos com porções. Preferir
comparação de macros em gramas com escala comum e energia separada em kcal.
Não copiar metas diárias nem misturar mg/g/kcal em gráficos proporcionais.
Editar é secundário; excluir fica em menu com confirmação. Manter fontes por
item, traços, ausências e indicação de totais parciais.

### Comparação com o Stitch atual

| Referência | Preservar | Reorganizar / corrigir |
|---|---|---|
| M01 · Registro | Caminhos compreensíveis e identidade | Reduzir foto/rascunho; remover classificação de prato e promessa de marcas. |
| M02 · Análise | Contexto da foto e continuar depois | Unificar feedback; português; remover avatar e progresso aparentemente determinado. |
| M03 · Revisão | Itens preenchidos e porções | Lista compacta, metadados recolhidos, menos repetição da origem IA. |
| M04 · Resolver | Edição de um item e nutrientes opcionais | Um cabeçalho; linguagem de rascunho; retirar atalhos arbitrários de gramas. |
| M05 · Detalhe | Foto vinculada e conteúdo nutricional | Nutrição antes de metadados; tabela; exclusão discreta; corrigir origem da estimativa. |

## Índice visual

| ID | App / referência | Uso principal |
|---|---|---|
| [R01](assets/yazio-camera.png) | YAZIO · câmera | Registrar |
| [R02](assets/lose-result.png) | Lose It! · câmera | Registrar |
| [R03](assets/mfp-ios.png) | MyFitnessPal · atalhos iOS | Registrar |
| [R04](assets/mfp-android.png) | MyFitnessPal · atalhos Android | Registrar |
| [R05](assets/life-mmt.png) | Lifesum · métodos | Registrar |
| [R06](assets/crono-camera.webp) | Cronometer · captura | Registrar |
| [R07](assets/cal-hero.webp) | Cal AI · câmera e resultado | Continuidade |
| [R08](assets/yazio-plan.png) | YAZIO · criação de plano | Analogia de espera, não análise nutricional |
| [R09](assets/crono-review.jpg) | Cronometer · lista de revisão | Revisar |
| [R10](assets/cal-analyzed.webp) | Cal AI · resumo nutricional | Visualizar |
| [R11](assets/life-feature.png) | Lifesum · refeição no contexto | Agrupamento |
| [R12](assets/cal-search.webp) | Cal AI · pesquisa | Resolver |
| [R13](assets/mfp-table.png) | MyFitnessPal · tabela | Visualizar |
| [R14](assets/life-macros.png) | Lifesum · macros | Agrupar nutrientes |
| [R15](assets/yazio-diary.png) | YAZIO · diário | Níveis de informação |
| [R16](assets/cal-dark.webp) | Cal AI · diário Dark | Superfícies e miniaturas |
| [M01](../../references/screens/analiseNutricionalV2/registro.png) | MoveMind · registrar | Comparação local |
| [M02](../../references/screens/analiseNutricionalV2/analise.png) | MoveMind · análise | Comparação local |
| [M03](../../references/screens/analiseNutricionalV2/revisao.png) | MoveMind · revisão | Comparação local |
| [M04](../../references/screens/analiseNutricionalV2/identificar.png) | MoveMind · resolver | Comparação local |
| [M05](../../references/screens/analiseNutricionalV2/visualizacao.png) | MoveMind · detalhe | Comparação local |

## Como fechar o Plano 2

Após avaliar a galeria, informar os IDs que deseja aproveitar e o motivo.
Priorizar escolha da entrada e da espera; favoritos das demais etapas ficam
como direção, sem obrigar a implementá-las nesta rodada.

A proposta padrão é **manter M01 mais enxuta e simplificar M02**, apoiadas nas
referências indicadas. Validar primeiro essas duas telas no Flutter simulado,
em Dark/Light, antes de revisão, resolução e detalhe. Não é necessário gerar
novamente todas as imagens no Stitch.

As recomendações usam a skill UI/UX Pro Max (hierarquia, movimento reduzido,
semântica e interação) e os tokens locais: Montserrat, Be Vietnam Pro, navy e
superfícies minerais, alvos de pelo menos 48 dp, transições de 150/250 ms.
Sugestões genéricas de estilo da skill não substituíram a identidade existente.

## Manutenção e validação

- `references.js`: dados, análise e fontes; script clássico para abrir por arquivo.
- `gallery.js` / `gallery.css`: interação e apresentação, sem bibliotecas externas.
- `assets-manifest.json`: procedência e integridade dos 16 arquivos de terceiros.
- [VALIDATION.md](VALIDATION.md): resultados e limites dos testes da galeria.
- `qa/gallery.spec.cjs`: verificação funcional com Playwright, opcional para manutenção.

Imagens e marcas pertencem aos respectivos titulares. Este acervo de pesquisa
não é asset do aplicativo nem autorização de redistribuição comercial. As
imagens externas somam aproximadamente 17,23 MB; carregamento sob demanda evita
carregar as 16 em toda abertura. A fotografia R11 representa a maior parte do
volume; foi preservada integralmente para manter a evidência original.

Nenhum código Flutter/backend, dependência mobile ou API pública foi alterado.
Não houve commit ou push desta entrega.
