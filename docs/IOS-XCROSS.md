# Executar o MoveMind em iPhone pelo Windows com xcross

Registro do setup e da execução USB de **10/10/2026**, consolidado em 20/10/2026.
A trilha de documentação está separada do commit da configuração. O teste físico
anterior chegou a instalação, debugger e hot reload. Esta documentação não afirma
uma nova execução física em 20/10 nem uma execução completa por Wi-Fi.

## Ambiente observado

- Windows, Flutter e extensão Dart/Flutter do VS Code.
- xcross **2.0.1**; a versão instalada foi conferida novamente em 20/10.
- Python **3.14.8** e pymobiledevice3 **11.26.1** no ensaio de 10/10. O Python 3.11
  existente foi preservado; essas versões registram o ensaio, não uma exigência
  universal de versões para instalações futuras.
- iPhone físico com Modo Desenvolvedor, confiança no computador e certificado de
  desenvolvimento autorizado. São permissões distintas.
- Toolchain Swift/MSVC/Windows SDK e SDK iOS configurados pelo xcross. Configuração
  da máquina em `%APPDATA%\xcross\config.yaml`; certificados, pareamentos e
  credenciais Apple permanecem fora do repositório.

Instalação e requisitos atuais: [xcross installation](https://xcross.sh/docs/installation/),
[requirements](https://xcross.sh/docs/requirements/) e
[quick start](https://xcross.sh/docs/quick-start/). Em máquina nova, seguir o setup
oficial para toolchain, SDK e assinatura; os arquivos deste repo não instalam isso.
Não é necessário refazer um ambiente já funcional para usar os perfis existentes.

## Arquivos do projeto

| Arquivo | Responsabilidade |
|---|---|
| `.vscode/launch.json` | Mantém Android e adiciona `xcross: iOS device`, com `XCROSS=true` |
| `.vscode/settings.json` | Seleciona o adaptador Flutter personalizado do workspace |
| `.vscode/xcross_dap.dart` | Encaminha o DAP para `xcross flutter dap` |
| `pubspec.yaml` | `xcross.bundle_id: prefixed`, preservando a opção usada na assinatura de desenvolvimento |

O shim resolve `XCROSS_EXECUTABLE`, depois a instalação padrão em
`%LOCALAPPDATA%\xcross\bin\xcross.exe`, depois `xcross` no PATH. Não guarda o nome
de usuário Windows. A distinção iOS/Flutter normal é feita pelo xcross a partir do
marcador do launch; o perfil Android permanece disponível.

Para atualizar a integração após instalar/atualizar xcross:

```powershell
xcross ide vscode
```

Revise o diff: o gerador pode substituir o shim portátil por um caminho absoluto.
Não publique certificados ou configuração Apple para resolver caminhos de IDE.
Veja a [integração oficial](https://xcross.sh/docs/ide-integration/).

## Executar por USB

Na raiz de `movemind_mobile`, abra um terminal novo depois de configurar o PATH:

```powershell
xcross --version
xcross flutter doctor
pymobiledevice3 usbmux list
flutter pub get
```

Use `flutter pub get` no primeiro setup ou após mudar dependências; não precisa
repeti-lo em cada debug. Se houver mais de um Python, use explicitamente o que tem
pymobiledevice3, por exemplo `py -3.14 -m pymobiledevice3 usbmux list`.

Desbloqueie o aparelho e aceite confiar no computador. Com o UDID retornado:

```powershell
xcross flutter run -u <UDID> --no-pub
```

Substitua `<UDID>` pelo identificador local; não copie um serial de outra máquina.
No VS Code, selecione **xcross: iOS device** e pressione F5. Se houver vários
aparelhos, os argumentos desse launch podem usar `--udid` e o UDID local; não é
necessário versionar um identificador pessoal para todos os desenvolvedores.

Sucesso observado no ensaio USB: `Signing app`, `Installing to device`,
`Debugger attached`, `Hot reload ready` e `Reloaded` após pressionar `r`.
No terminal interativo: `r` hot reload, `R` restart e `q` encerra. Use um terminal
real ou DAP; uma execução sem TTY pode mostrar `stdin raw mode failed`.

## API acessível pelo aparelho

No `.env` local, `API_BASE_URL` deve ser uma URL que o iPhone alcance. `localhost`
é o próprio aparelho, e `10.0.2.2` atende ao emulador Android. O fluxo já documentado
com ngrok permite usar HTTPS; consulte o README do projeto e reinicie o app após
mudar o `.env`. Não acrescente uma liberação global de HTTP ao Info.plist para
contornar rede ou certificado. Gemini e Supabase são configurados no backend.

O `.env` entra no bundle mobile; nunca colocar chaves de servidor ou Apple nele.
`scripts/run_ios.sh` é o caminho legado de macOS/Xcode e possui pré-requisitos
próprios, inclusive uma verificação de plist Firebase. Não é o procedimento xcross
validado para este app e não precisa ser executado no Windows.

## Diagnóstico em ordem

| Sintoma | Verificação/ação |
|---|---|
| `USB\DEVICE_DESCRIPTOR_FAILURE`, código 43 | Conferir cabo, adaptador, porta e enumeração Windows antes de drivers/Apple |
| Aparelho aparece no Windows, mas não no usbmux | Conferir desbloqueio, confiança e serviço Apple Mobile Device |
| Comando não encontrado após setup | Reabrir terminal/VS Code para receber o PATH atualizado |
| `Untrusted Developer` ou falha de launch após instalar | Autorizar o desenvolvedor em Ajustes → Geral → Gerenciamento de Dispositivo e VPN |
| Debuggers disputam o aparelho | Encerrar a execução anterior antes de iniciar outra |
| App abre, API não responde | Verificar a URL HTTPS pelo iPhone e o backend/túnel; não refazer a assinatura |

## Wi-Fi: preparação realizada, execução completa pendente

O pareamento e a descoberta Bonjour funcionaram no ensaio. A integração de xcross
2.0.1 chamou uma sintaxe incompatível com pymobiledevice3 11.26.1:
`lockdown wifi-connections --state on`, causando `No such option: --state`.
A forma aceita naquele ambiente foi:

```powershell
pymobiledevice3 lockdown wifi-connections on --udid <UDID>
pymobiledevice3 bonjour mobdev2 --timeout 4
```

Isso confirmou a habilitação/descoberta, mas **não** comprova debug sem cabo.
Para validar futuramente, conferir compatibilidade das versões e completar
`xcross tunnel --wifi` e a execução Flutter por Wi-Fi na mesma rede, testando
instalação, debugger e hot reload. Não repetir remoção de drivers como atalho.
