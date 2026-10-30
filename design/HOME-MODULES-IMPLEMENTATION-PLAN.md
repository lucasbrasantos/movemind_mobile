# Etapa 2 — Home acolhedora e módulos de registros individuais

Plano autorizado em 22/10/2026. Implementação concluída e evidências consolidadas
em 23/10/2026; revisão conjunta no aparelho, TalkBack e uso com conta/API reais permanecem pendentes.

## Escopo confirmado

- Identidade MoveMind, Montserrat/Be Vietnam Pro e Light/Dark preservados.
- Água verde, Sono azul, Alimentação âmbar como acentos semânticos explícitos.
- Home: cabeçalho acolhedor → Alimentação → mosaico Água/Sono → última refeição.
- Saudação pelo primeiro nome de exibição/nome social e faixas de Brasília 5h/12h/18h.
- Mosaico somente com largura útil ≥336dp e texto ≤125%; restante em coluna.
- Metas reais e período identificados; texto pode superar 100%, desenho é limitado.
- Última refeição do dia coordenado: página única de um item, foto privada opcional.
- Registros como menu de três módulos protegidos, sem barra inferior nas páginas.
- Filtros/paginação/edição/exclusão preservados; preferências e rolagem por domínio.
- Home abre consulta temporária sem alterar filtro do menu; resumos históricos isolados.
- Mais de um dia: somente histórico e total da API, sem inventar resumo do intervalo.
- Nenhum endpoint, contrato HTTP, banco, dependência ou configuração local alterados.
- Fora: foguinho, notificações, gráficos novos, metas nutricionais e novos formulários.

## Organização anterior autorizada

Antes de iniciar a etapa 2, os trabalhos anteriores foram registrados na branch `lucas`:

| Repositório | Commit | Conteúdo |
| --- | --- | --- |
| Backend | e0f3581 | Contratos de erros, correlação, códigos, testes e documentação da etapa 1 |
| Mobile | 9355cef | Erros, recuperação da sessão e feedback temporário |
| Mobile | d008e09 | Primeira Home dos três domínios e sua coordenação/validação |

Foram usadas as verificações já registradas da etapa 1, sem reabrir sua rodada.
O appsettings.json local do backend permaneceu fora dos commits. Não houve push/PR.
Novos commits da etapa 2 continuam dependendo de autorização específica.

## Execução

1. [x] Organizar os commits anteriores.
2. [x] Cor semântica de alimentação, rotas e isolamento das consultas.
3. [x] Saudação, mosaico e última refeição na Home.
4. [x] Menu Registros e históricos individuais com resumos locais.
5. [x] Conferência em emulador Android, regressão, APK Release e documentação de evidências.

A aprovação manual do usuário e a conferência em aparelho físico são pendências
explicitadas no relatório; não foram declaradas concluídas pelo ensaio com fixtures.

A implementação usa HomeStore/MealStore com HomeDashboardStore e RecordsStore como
coordenador dos históricos. DomainSurface foi promovida a shared somente após o uso
real nas duas experiências. Os formulários e o feedback temporário são reutilizados.

## Verificação

Cobrir: origem/retorno, filtros e rolagem independentes, paginação, edição/exclusão,
última refeição/foto, nutrientes ausentes/estimados, metas semanais/mistas/acima de 100%,
sono atravessando meia-noite, virada do dia, falhas parciais, troca de conta, 401 e
respostas atrasadas. Executar análise estática, testes relacionados e APK Release.

Rodada Android: Light/Dark, 320/360/390/430dp, texto até 200%, safe areas, alvos de
48dp e redução de movimento; medições de vidro em profile. Separar testes de semântica
de TalkBack falado e deixar explícitas verificações manuais pendentes.

Comportamento entregue: [Home](../docs/HOME.md) e [Registros](../docs/RECORDS.md).
Resultados e pendências: [validação](../docs/HOME-MODULES-VALIDATION.md).
