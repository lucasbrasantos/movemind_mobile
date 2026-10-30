# Home V2 — validação e retomada

Data: 23/10/2026. Estado: implementação concluída e verificações automatizadas aprovadas;
conferências manuais abaixo permanecem pendentes. Sem commits/push/PR.

## Implementado

- API: configuração nutricional própria, quatro alvos opcionais, vigência e versão
  do agregado. Snapshot de leitura/gravação serializável, sem repetição automática
  de PUT. Contratos aditivos e percentuais calculados no servidor.
- Migration oficial `20261023212815_MetasAlimentaresDiarias` aplicada somente em
  `(localdb)\mssqllocaldb` / `movemind_temp1`, após conferir destino. Configuração
  runtime local preservada; o factory EF não inicializa API/provedores.
- Mobile: editor alimentar, resumos independentes e recuperação de conflito,
  gravação incerta e falha de leitura posterior. Perfil descarta GET anterior à
  confirmação e mantém pendência de atualização após o aviso temporário.
- Home: cabeçalho responsivo, kcal/macros gráficos, cores por domínio, métricas
  indivisíveis, Água/Sono em barras e última refeição privada preservada.
- Navbar: painel translúcido separado dos controles, alvos circulares,
  Registrar de 64dp elevado 20dp, insets de conteúdo/avisos centralizados pelo Shell.

## Evidências até aqui

- Backend Release: compilação sem avisos/erros. Suíte sem opt-ins: 235 aprovados/
  19 ignorados; após ajustes de concorrência, 14 focados sem SQL e 2 SQL concorrentes
  aprovados. Rodadas se sobrepõem; não somar contagens.
- A revisão automática recusou a repetição ampliada da suíte SQL antes da pausa;
  essa ação não foi contornada. Somente os testes focados necessários à correção
  foram executados após a retomada explícita do usuário.
- Análise Flutter final em `build/homev2-analyze-final.log`: sem apontamentos.
- Regressão relacionada: **355 aprovados**, em `build/homev2-regression-final.log`.
  Após serializar a atualização pendente do Perfil, confirmação focada de
  **33 aprovados**, em `build/homev2-concurrency-final.log`. Suítes se sobrepõem.
  Cobrem contratos/percentuais, alvos opcionais, conflitos, rascunhos, atualização
  pós-PUT, sessão/401, fotos privadas, filtros, rotas, barra e semântica.
- Preparados `integration_test/home_v2_smoke_test.dart` e driver correspondente.
  Fixtures sintéticas não acessam contas, Firebase, API, banco ou fotos reais.
- Primeira rodada Android/profile aprovada: **26 variações da Home** e 60 capturas,
  incluindo Light/Dark,320/360/390/430dp,100/125/200% e negrito. Toque na projeção
  do Registrar, sheet, retorno do editor, módulo e configuração alimentar passaram.
  Resultado original preservado em `build/homev2-qa/round1-summary.json`.
- Confirmação Android aprovada: mesmas 26 variações, **62 capturas**, gráficos,
  métricas comuns sem deslocamento em 320dp/200%, rotas e Registrar elevado.
  `build/homev2-android-confirm.log`; relatório final em
  `build/homev2-qa/homev2-summary.json`. Revisão conjunta feita em
  `final-overview.png` e `final-accessibility.png`, no mesmo diretório.
- APK Release gerado: `build/app/outputs/flutter-apk/app-release.apk`, 72,7MB,
  76.186.159 bytes. Log: `build/homev2-release-final.log`.
  Gradle avisa sobre migração futura do KGP em plugins existentes; não bloqueou
  o build. Nenhuma atualização de dependência foi feita nesta refatoração.

## Material e medição

A inspeção conjunta identificou contraste insuficiente em Água/proteínas Light,
quebra do rótulo de meta e duração de Sono que precisava deslocamento horizontal
em 320dp/200%. Corrigidos em lote: tons Light mais escuros, contraste de rótulos
testado em 4,5:1 sobre fundo real tonal, medidas comuns em 24sp de base nos dois
modos de card, texto de meta compacto e indicação visual para valores extremos.
A escala escolhida continua intacta; o extremo desloca só a métrica.

Medição de rolagem da Home inteira **com navbar**, antes das capturas, três ciclos
de 650dp/500ms por direção no mesmo AVD. Não é um benchmark isolado do blur.

| Rodada | Frames Dark/Light | Build médio(ms) Dark/Light | Raster médio(ms) Dark/Light | Raster p90(ms) Dark/Light |
| --- | --- | --- | --- | --- |
| Base anterior | 275/277 | 1,205/1,350 | 11,114/12,207 | 17,292/17,791 |
| Home V2 primeira | 286/291 | 0,911/0,821 | 6,560/5,762 | 8,752/6,993 |
| Home V2 confirmação | 288/296 | 0,989/1,009 | 7,095/6,486 | 11,210/8,076 |

Na rodada V2 houve 10/0 frames acima do orçamento de raster; na confirmação,
13/6, contra 41/67 na base. O orçamento medido é o do dispositivo, não um limite
genérico presumido de 16,7ms.
Não houve regressão relevante observada neste ensaio. Emulador, fixtures, caches,
conteúdo e carga do host limitam a comparação; não demonstra fluidez no aparelho.

## Limites e conferências manuais

- Há sinais nativos de IME aberto em Light/Dark no log, mas a medição do inset
  no contexto do campo retornou zero. O relatório conserva
  `nativeKeyboardObserved: false`. As capturas Flutter excluem o teclado do sistema:
  não demonstram integralmente seu comportamento, entrada de texto ou teclado físico.
- TalkBack falado, uso em aparelho físico e fluxo conectado à API real com conta
  do usuário não foram comprovados pelas fixtures. Conferir esses pontos no APK.
- Intercalação real de GET e PUT no SQL não foi ensaiada separadamente. O código
  impõe snapshot serializável em ambos; as duas corridas de escritores passaram.
- A revisão automática bloqueou a repetição SQL ampliada antes da pausa; não foi
  repetida. As validações SQL focadas da correção passaram somente no temp1.
- Publicar API/migration antes do mobile e conferir a conexão runtime antes de
  iniciar o bootstrap. LocalDB de validação não comprova implantação em outra instância.

O AVD teve densidade temporária de 400 para oferecer pelo menos 430dp; restaurada
para 480 ao final. Não houve gravação em API real pelas rodadas visuais, alteração
de credenciais/configurações locais, commit, push ou PR. Foguinho permanece fora.
