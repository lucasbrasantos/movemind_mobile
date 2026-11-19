# Home responsiva e metas guiadas — execução

Plano aprovado em 26/10/2026. Android; manter identidade, temas e fluxos existentes.
Sem commits/push/PR. Preservar configurações locais e o trabalho anterior.

## Blocos e retomada

1. Backend: prioridade Alimentação, migration oficial e prévia Henry 2005 sem gravação. **Implementado.**
2. Metas: cards expansíveis, presets, assistente e salvamento recuperável. **Implementado e verificado automaticamente.**
3. Onboarding: quatro etapas atuais, três prioridades/metas e acabamento atualizado. **Implementado e verificado automaticamente.**
4. Home: mosaico por medição, métricas inteiras em 320/360dp e acessibilidade. **Implementado e verificado automaticamente.**
5. Validação/documentação: **concluída automaticamente e em emulador**; APK Release 72,9 MB gerado. Conferência física, TalkBack falado e API real pendentes.

## Decisões

- Água: 1,5 / 2 / 2,5 L; Sono: 7 / 8 / 9 h. Modelos editáveis diários; não criar metas automaticamente.
- Alimentação: estimativa de manutenção para adultos ou quatro campos manuais opcionais.
- Henry 2005 peso/altura (tabela 15, MJ), PAL 1,4 / 1,6 / 1,8 / 2,0; 20/50/30% P/C/G.
- Sugestão arredondada a 50 kcal e gramas inteiras; sem alterar nutrientes consumidos.
- Entradas auxiliares transitórias, sem persistência ou logs de conteúdo.
- Um card aberto por vez, preservando os rascunhos; salvar é uma ação explícita.
- Reutilizar contratos/versionamento/vigências atuais. Gravação confirmada não se repete após falha de leitura.
- Migration somente no movemind_temp1 após conferir a conexão.
- Foguinho, nutrientes adicionais e iPhone fora do escopo.

## Verificações

- Backend: 26 testes novos e suíte Release com 261 aprovados / 19 opt-ins ignorados (suítes se sobrepõem).
- Migration oficial `20261026235128_PrioridadeAlimentacao` aplicada em `(localdb)\mssqllocaldb/movemind_temp1` com conexão explícita. Bootstrap/runtime e appsettings locais não foram alterados.
- Flutter: 274 casos distintos verificados; após corrigir o toque fora da tela no teste, cinco cenários de acessibilidade aprovados. Análise final sem problemas. Evidências em [validação](../docs/RESPONSIVE-GOALS-VALIDATION.md).
- SQL: teste focado confirmou prioridades 1/2/3 e rejeição do tipo 4; transação revertida ao terminar.
- E-mail de marco enviado em 26/10: Metas guiadas — integração pronta para revisão visual.
- Android/profile: rodada e confirmação aprovadas; 26 variantes Home, 16 de metas, 93 capturas. Emulador restaurado a 1280x2856/480dpi/fonte 1,0 após a área temporária de 440dp. Performance física, teclado real, TalkBack falado e API real continuam pendentes.
- Evidências da rodada anterior não comprovam esta entrega.
BV8800: conferir disponibilidade, densidade, largura lógica e escala antes de alegar validação física.
Enviar marcos visuais ao e-mail principal autorizado, com as limitações efetivamente observadas.

## Retomada após esta entrega

Código, contratos, migration de teste, documentação, análise e build concluídos.
APK: `build/app/outputs/flutter-apk/app-release.apk`.
Próximo ponto é a rodada conjunta no BV8800, com API real, teclado/TalkBack e
fluidez. Não alegar aprovação física a partir das fixtures ou dos tempos de
raster altos do emulador. Nenhum commit, push ou PR foi realizado.

- E-mail final enviado em 26/10: Home e metas guiadas — APK pronto.
