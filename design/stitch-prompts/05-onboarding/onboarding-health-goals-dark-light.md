# Prompt 12 — Onboarding: perfil de saúde e metas Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 4 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente QUATRO telas de interface mobile Android independentes para as duas etapas finais do onboarding conceitual do MoveMind: Perfil de saúde e Metas iniciais, cada uma em Dark e Light. Não gerar uma prancha com vários celulares, comparison board, component sheet, desktop, tablet, imagens isoladas, estados adicionais ou quinta tela.

TÍTULOS EXATOS DOS CANVASES
1. CONCEITUAL — Onboarding perfil de saúde — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Onboarding perfil de saúde — Vitalidade Imersiva Light 01
3. CONCEITUAL — Onboarding metas iniciais — Vitalidade Imersiva Dark 01
4. CONCEITUAL — Onboarding metas iniciais — Vitalidade Imersiva Light 01

REFERÊNCIA E PRECEDÊNCIA
Use as Homes e as etapas anteriores aprovadas como north star. Preserve a direção “Vitalidade Imersiva”: health-tech cinematográfica, moderna, dinâmica, premium e humana. Montserrat em títulos e métricas; Be Vietnam Pro em corpo, campos e botões. Em qualquer conflito, prevalece a linguagem das telas MoveMind já aprovadas.

CONTEXTO E LIMITE DE DADOS
O backend real aceita no perfil de saúde: peso, altura, objetivo principal, preferências e observações. As metas reais atualmente cobrem Água e Sono. Não inventar idade, diagnóstico, medicamento, condição clínica, pressão, frequência cardíaca, IMC, calorias prescritas ou recomendação médica. Todos os dados podem ser revisados depois.

TELA 1 E 2 — PERFIL DE SAÚDE, MESMA ARQUITETURA EM DARK E LIGHT
1. App bar compacta com voltar e indicador acessível “Etapa 3 de 4”. Sem bottom navigation.
2. Título “Conte um pouco sobre você”.
3. Apoio “Essas informações ajudam a ajustar sua experiência. Você poderá editar tudo depois.”
4. Pequena composição abstrata humana de equilíbrio e movimento, integrada ao cabeçalho e sem competir com o formulário.
5. Campo numérico persistente “Peso”, exemplo “72,0” e unidade fixa “kg”.
6. Campo numérico persistente “Altura”, exemplo “175” e unidade fixa “cm”.
7. Seletor “Objetivo principal” com valor “Cuidar melhor da minha rotina” e affordance clara para abrir opções.
8. Campo ou grupo de chips “Preferências” com exemplos selecionáveis “Lembretes discretos” e “Registros rápidos”. Não tratar essas preferências como diagnósticos.
9. Campo opcional “Algo mais que devemos considerar?” com contador curto e rótulo “Opcional”; não preencher com dado sensível.
10. Nota de privacidade concisa “Use apenas o que se sentir confortável em compartilhar.”
11. Botão principal “Continuar” e ação secundária discreta “Preencher depois”, porque os campos do perfil são opcionais e editáveis.

ESTADOS DO FORMULÁRIO, SEM TELAS EXTRAS
Prever foco, preenchido, erro inline, disabled e loading. Unidades permanecem visíveis; teclado numérico adequado; vírgula decimal aceita para peso. Campos opcionais devem ser claramente identificados. Não exibir todos os estados simultaneamente na tela principal.

TELA 3 E 4 — METAS INICIAIS, MESMA ARQUITETURA EM DARK E LIGHT
1. App bar com voltar e indicador “Etapa 4 de 4”.
2. Título “Defina um ponto de partida”.
3. Apoio “Comece com metas ajustáveis para acompanhar seu ritmo, sem cobrança.”
4. Bloco expressivo de Água: ícone vetorial, rótulo “Água por dia”, controle menos/mais e valor demonstrativo “2,5 L”. Permitir toque em valor para edição numérica.
5. Bloco expressivo de Sono: ícone vetorial, rótulo “Sono por noite”, controle menos/mais e valor demonstrativo “8h”.
6. Diferenciar Água e Sono por cor sem depender apenas dela; usar ícone, rótulo e forma. Evitar dois cards genéricos idênticos: variar composição mantendo coerência.
7. Microtexto “Você poderá ajustar essas metas no Perfil.”
8. Botão principal “Concluir configuração”.
9. Ação secundária discreta “Usar valores sugeridos”, que restaura os valores demonstrativos; não chamar de recomendação médica.
10. Link de baixa ênfase “Definir depois”, sem competir com a conclusão.

DARK
Fundo #050E1E; superfícies #071326–#102644; texto #DAE6FF/#98ACD1; azul #81B6FF; água em verde vital #66E48C; sono em violeta controlado. Um glow localizado pode apoiar a área visual ou a métrica selecionada. Campos precisam de preenchimento, contorno e foco claros; sem preto puro e sem vidro em toda a interface.

LIGHT
Fundo #F3F7FC; superfícies #FFFFFF/#EAF1F8; texto #10213A/#52637A; contorno #788CA3; foco e azul funcional #1769AA; verde #187A47; violeta #6952BA. Preserve profundidade por recortes, superfícies tonais e escala, não por sombras pesadas ou simples inversão do Dark.

MOTION E HAPTICS
Foco e seleção em 80–150ms; alteração numérica e progresso em 180–260ms; avanço/conclusão em 220–300ms. Haptic leve ao ajustar metas e ao concluir. Reduced motion usa fade curto ou mudança instantânea. Nenhum loop decorativo.

ACESSIBILIDADE E FLUTTER
Android 390×844dp, robusto entre 360–430dp, safe areas e rolagem com teclado sem ocultar CTA. Touch targets 48dp, gaps 8dp, labels persistentes, contraste 4.5:1, componentes 3:1, erros ligados ao campo, ordem TalkBack lógica e suporte a texto ampliado. Viável com ThemeData, tokens semânticos, Form/TextFormField, controles nativos, SVG e WebP; sem 3D, vídeo, Rive, Lottie, shader ou biblioteca nova.

PROIBIÇÕES
Não calcular IMC, prescrever meta, diagnosticar, exibir gráfico clínico, moralizar números, criar ranking/streak, inventar logomark, adicionar bottom navigation, usar emoji, bento grid, glass/glow dominante ou gerar qualquer tela além das quatro solicitadas.

VERIFICAÇÃO FINAL
Confirme exatamente quatro canvases independentes com títulos exatos: Perfil de saúde Dark/Light e Metas iniciais Dark/Light. Os pares devem ter a mesma estrutura e dados, com tratamento temático equivalente e acessível.
```
