# Prompt 13 — Perfil e configurações Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 4 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente QUATRO telas de interface mobile Android independentes para o grupo Perfil do MoveMind: Visão geral do perfil e Configurações, cada uma em Dark e Light. Não gerar prancha comparativa, mockup com vários celulares, component sheet, desktop, tablet, imagens isoladas, variantes adicionais ou quinta tela.

TÍTULOS EXATOS DOS CANVASES
1. CONCEITUAL — Perfil visão geral — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Perfil visão geral — Vitalidade Imersiva Light 01
3. CONCEITUAL — Configurações e aparência — Vitalidade Imersiva Dark 01
4. CONCEITUAL — Configurações e aparência — Vitalidade Imersiva Light 01

REFERÊNCIA
Use as Homes e os fluxos já aprovados do projeto como north star. Preserve “Vitalidade Imersiva”: health-tech cinematográfica, expressiva, moderna, premium e humana, com composição editorial, superfícies tonais, hierarquia forte e imagens contextuais. Montserrat em títulos e métricas; Be Vietnam Pro na interface. Não parecer rede social, prontuário, fintech, academia hardcore ou tela genérica de ajustes do sistema.

DADOS DA PERSONA
Use “Lucas” como nome demonstrativo e “lucas@email.com” como e-mail. Não inventar idade, diagnóstico, medicamento, foto pessoal real, condição clínica ou outros dados sensíveis. Se usar avatar, crie um tratamento abstrato ou monograma “L”, sem inventar logomark do MoveMind.

TELA 1 E 2 — VISÃO GERAL DO PERFIL, MESMA ARQUITETURA EM DARK E LIGHT
1. Safe area Android e cabeçalho “Perfil” com ação de configurações em ícone vetorial rotulado.
2. Bloco editorial de identidade com avatar/monograma, nome “Lucas”, e-mail “lucas@email.com” e ação “Editar perfil”.
3. Indicador não julgador “Configuração do perfil” com texto “Dados principais preenchidos” e link “Revisar”. Não usar nota de saúde, score clínico ou porcentagem moralizante.
4. Área “Seu ponto de partida” com duas métricas reais do produto: “Meta de água 2,5 L” e “Meta de sono 8h”. Ações claras “Ajustar metas”.
5. Área de acessos com hierarquia e ritmo visual: “Dados e preferências”, “Metas”, “Lembretes” e “Privacidade e conta”. Ícones outline arredondados; variar agrupamentos sem formar grade monótona de cards iguais.
6. Pequeno momento visual contextual ou abstrato sobre continuidade/evolução pessoal, integrado a uma única região.
7. Bottom navigation principal com Hoje, Registros, Registrar, Insights e Perfil; Perfil selecionado por ícone filled, rótulo e estado tonal. Registrar permanece ação central, mas não compete com Perfil.

TELA 3 E 4 — CONFIGURAÇÕES E APARÊNCIA, MESMA ARQUITETURA EM DARK E LIGHT
1. Fluxo focado com app bar voltar e título “Configurações”; sem bottom navigation.
2. Seção “Aparência” com controle segmentado acessível de três opções: “Sistema”, “Claro” e “Escuro”. Mostrar “Sistema” selecionado por padrão usando ícone/check, contorno e estado tonal, não somente cor.
3. Microtexto “Usa o tema do seu dispositivo. Sua escolha fica salva neste aparelho.”
4. Pequena prévia tonal do tema atual, sem mostrar dois celulares nem criar outra tela.
5. Seção “Notificações” com linhas “Lembretes de hábitos” e “Resumo do dia”, cada uma com descrição curta e switch acessível. Tratar como preferência conceitual, sem inventar agendamentos específicos.
6. Seção “Conta e segurança” com “Dados pessoais”, “Privacidade” e “Sair da conta”.
7. “Sair da conta” deve parecer ação destrutiva secundária: texto e ícone claros, sem botão vermelho dominante. A confirmação ocorrerá em diálogo separado no futuro, mas não gerar esse canvas agora.
8. Versão do aplicativo discreta no rodapé somente se houver espaço, sem roubar prioridade.

DARK
Fundo #050E1E; superfícies #071326–#102644; texto #DAE6FF/#98ACD1; azul #81B6FF; verde #66E48C; âmbar #FFB45B; violeta e coral apenas semânticos. Glow localizado somente no visual editorial ou seleção principal. Não usar preto puro, neon ou translucidez em todas as linhas.

LIGHT
Fundo #F3F7FC; superfícies #FFFFFF/#EAF1F8; texto #10213A/#52637A; contorno interativo #788CA3; foco #1769AA; cores funcionais acessíveis #187A47, #9A5600, #6952BA e #B94C3D. Manter profundidade e energia por recorte, contraste de escala e superfícies tonais; não inverter automaticamente o Dark.

ESTADOS E INTERAÇÃO
Prever focus, pressed, selected, disabled e loading quando uma preferência estiver sendo salva, sem mostrar todos de uma vez. Switches e seletor de tema precisam de rótulos completos e feedback imediato. Troca de tema não pode causar flash branco no Dark. Persistência local é conceitual nesta fase e não autoriza implementação.

MOTION E HAPTICS
Resposta de controles em 80–150ms; troca de tema por crossfade de 180–260ms; transição para páginas em 220–300ms; haptic leve ao confirmar seleção ou logout, não em cada rolagem. Reduced motion remove deslocamento e usa fade curto ou atualização imediata.

ACESSIBILIDADE E FLUTTER
Android portrait 390×844dp, adaptável 360–430dp, safe areas, conteúdo rolável com inset para barras fixas. Touch targets 48dp, gaps 8dp, contraste 4.5:1, controles 3:1, texto ampliado, TalkBack, ícones com rótulos e cor nunca como único estado. Navegação com no máximo cinco destinos. Viável futuramente com ThemeMode.system, ThemeData, tokens semânticos, armazenamento local já existente, widgets nativos, SVG e WebP; sem nova arquitetura ou biblioteca sem necessidade.

PROIBIÇÕES
Não criar prontuário, score de saúde, dados clínicos, feed social, conquistas, assinatura premium, logomark, emojis, bento grid obrigatório, glass/glow dominante, bottom navigation na tela Configurações ou qualquer tela além das quatro pedidas.

VERIFICAÇÃO FINAL
Confirme exatamente quatro canvases mobile independentes: Perfil Dark/Light e Configurações Dark/Light, com títulos exatos, dados coerentes e paridade funcional entre temas.
```

