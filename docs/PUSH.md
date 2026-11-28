# Push no MoveMind

## Android

O módulo `features/push` adapta o transporte e o tratamento de toque do Base.App. A inicialização do Firebase é compartilhada com o login Google. O módulo é montado apenas no Android e a falha do Firebase aparece nas configurações, sem impedir o acesso ao app.

Abra o **sino da Home** ou **Perfil → Configurações → Notificações do aparelho**. O interruptor **Receber notificações** controla os avisos neste aparelho e vem desligado por padrão. Ao ligar, conceda a permissão do Android e aguarde **Aparelho pronto para receber avisos**, que confirma o vínculo com a conta na API.

O app mantém o UUID local e a preferência em armazenamento seguro. A API associa o UUID e o FID à sessão autenticada via `POST /api/v1/me/push/registrar`. Pausar remove o vínculo ativo por `POST /api/v1/me/push/remover` e desativa o registro no SDK. O logout tenta desvincular o aparelho antes de encerrar a sessão. O status na tela apresenta falhas de sincronização e permite tentar novamente.

O Android usa a configuração nativa existente para `com.movemind.app.movemind`, o canal `movemind_reminders` e o ícone `ic_stat_notification`. A permissão é pedida por ação explícita. Em primeiro plano, `onMessage` aciona um banner no topo e reproduz o toque configurado no canal **Lembretes do MoveMind**, conforme as preferências de som do Android. O banner fecha em cinco segundos ou por ação da pessoa. Em segundo plano ou com o processo encerrado, o Android apresenta o aviso com o payload `notification`.

## Central

O sino da Home abre a aba **Recebidas** e usa a contagem de avisos não lidos da API. Acima de nove, mostra **9+**. Ao tocar no banner ou num item, um cartão centralizado mostra o tipo, a mensagem, a data e hora de envio quando disponíveis e o atalho para registrar o hábito correspondente. Ao abrir o detalhe, o aviso é marcado como lido. A lista agrupa avisos por data, tem carregamento de itens mais antigos e permite **Marcar todas como lidas** ou **Limpar lidas**. Limpar arquiva os avisos lidos. O app consulta a caixa ao restaurar a sessão, ao voltar do segundo plano e após um evento do Firebase.

O controle **Avisos neste aparelho** reutiliza o registro Android. Pausar preserva o histórico da conta.

## Lembretes

Abra **Notificações → Lembretes → Novo lembrete**. Escolha Água, Sono, Alimentação ou Personalizado, informe o nome e adicione um ou mais horários de Brasília. A repetição aceita uma data única, todos os dias, dias úteis ou uma seleção manual. O tipo Personalizado permite escrever também uma mensagem opcional. Toque em um lembrete da agenda para editar ou excluir.

Use o interruptor da linha para controlar um lembrete. **Pausar todos** vale para a conta e preserva a seleção individual. **Retomar lembretes** calcula os próximos horários futuros. O interruptor de avisos no topo controla a entrega neste aparelho.

Para validar um disparo real, execute a API atualizada, ligue os avisos neste aparelho e agende um lembrete **Uma vez** para um horário futuro próximo. Confira o banner com o app aberto e a entrada em **Recebidas**. O backend processa a agenda e usa o Firebase para entregar o aviso.

### Formato aceito pelo app

Para avisos do MoveMind, envie `notification` com título e corpo e `data` com dois campos de texto:

| Campo | Valor |
| --- | --- |
| `type` | `water_reminder`, `sleep_reminder`, `food_reminder`, `custom_reminder` ou `push_test` |
| `usuarioId` | ID numérico de domínio da conta, serializado como texto |
| `notificacaoId` | ID do aviso no histórico, serializado como texto |

Ao tocar na notificação do Android, Água, Sono e Alimentação abrem seus fluxos protegidos depois da restauração da sessão e do onboarding. Avisos personalizados e de teste abrem o detalhe na central. Aberturas que não correspondem à conta são descartadas. Rotas e argumentos vindos do payload são rejeitados. FIDs e dados de mensagens não são registrados em logs pelo módulo.

## Teste manual

1. Inicie o backend atualizado em `Development`, com a configuração Firebase Admin e o banco de teste.
2. Entre no app, ligue o interruptor pelo sino da Home e aguarde **Aparelho pronto para receber avisos**.
3. No Swagger ou Postman, use o JWT MoveMind da mesma conta e execute `POST /api/v1/me/push/teste`, sem corpo. O aviso **MoveMind** tem o texto **Este é um teste de notificação.**
4. Com a Home aberta, veja o banner e aguarde cinco segundos. O contador permanece no sino. Abra a central, toque no aviso e confirme que o contador baixou. Use **Limpar lidas** e confira que os avisos lidos saíram da lista.
5. Em segundo plano, confira o aviso do Android. Volte ao app e confirme que o histórico sincronizou. Pause os avisos e repita. Com esse como único aparelho ativo da conta, a API retorna `404` com `push_no_installation`.

## Atalhos e medicamentos

**Registrar → Outros** e a Home abrem a agenda e o cadastro de **Medicamentos**. O sino abre a aba **Recebidas**. A Home mostra os próximos horários que a API retorna.

Ao pausar a agenda, cada lembrete mostra seu estado. **Pausado pela agenda** indica uma pausa temporária. **Desativado** indica a preferência individual.

O cadastro de medicamentos registra nome, descrição opcional, dose padrão e uma rotina com dias da semana e vários horários de Brasília. Cada horário pode ter uma dose específica. O interruptor **Ativar lembretes** controla os avisos, mantendo a rotina disponível no cadastro. A agenda agrupa Hábitos, Personalizados e Medicamentos em seções recolhíveis. Tocar num item de Medicamentos abre o cadastro vinculado. A pausa geral também se aplica a esses avisos. A notificação do Android usa texto genérico.

## Continuação

- **Sugestões de horários e avisos por hábito.** A agenda manual pode receber um rascunho gerado por IA. Regras automáticas, como consultar se a meta já foi atingida antes do disparo, são evoluções da agenda.
- **3 — Fechamento.** Revisar os casos de entrega, permissões, troca de conta e comportamento de toque. Conectar os módulos que usarem o mesmo fluxo conforme o escopo aprovado.
