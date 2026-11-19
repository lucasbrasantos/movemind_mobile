# Certificados Android e Firebase

Consulta realizada em **21/10/2026** para o aplicativo Android MoveMind.

## Identificador do aplicativo

```text
com.movemind.app.movemind
```

Esse é o `applicationId` definido em `android/app/build.gradle.kts` e deve ser
informado no cadastro do aplicativo Android no Firebase.

## Certificado usado atualmente

Foi consultado o certificado existente; nenhuma chave nova foi gerada ou copiada.

| Campo | Valor confirmado |
| --- | --- |
| Keystore local | `C:\Users\lucas\.android\debug.keystore` |
| Alias | `AndroidDebugKey` |
| Tipo | Certificado debug do Android |
| Validade final | 27/07/2056 |
| Variantes | `debug`, `profile`, `release` e `debugAndroidTest` |

O build `release` usa atualmente a configuração de assinatura `debug`.
Portanto, os fingerprints abaixo valem para todas essas variantes locais.
Eles não representam uma assinatura definitiva de publicação.

### SHA-1

```text
76:0B:64:5C:8F:7E:7A:98:EB:CD:90:0A:4C:6E:C0:0E:CE:07:58:72
```

### SHA-256

```text
3A:50:77:A0:A4:E2:68:33:D8:4C:80:23:B2:BD:62:2C:26:C7:67:A2:D3:FC:B9:27:4B:F9:F4:51:8F:60:88:52
```

## Cadastro no Firebase

1. Abra Configurações do projeto → Geral → Seus aplicativos.
2. Selecione o aplicativo Android `com.movemind.app.movemind`.
3. Adicione os fingerprints SHA-1 e SHA-256 acima.
4. Habilite Google em Authentication → Provedores/Método de login.
5. Baixe o `google-services.json` atualizado após essas configurações.
6. Salve o arquivo cliente em `android/app/google-services.json`.

O arquivo cliente e a credencial administrativa pertencem ao mesmo projeto
Firebase, mas possuem funções distintas. O JSON administrativo e sua versão
Base64 ficam somente na configuração segura do backend .NET, fora dos assets
e do `.env` do mobile.

## Como consultar novamente

Na raiz deste repositório, execute em PowerShell:

```powershell
Set-Location C:\tcc\movemind\movemind_mobile\android
.\gradlew.bat :app:signingReport --console=plain
```

Na consulta registrada acima, foi usado o JDK 21.0.12 instalado em
`C:\Program Files\Java\jdk-21.0.12`. O relatório também foi conferido diretamente
com o `keytool` desse JDK no certificado existente.

O comando executado para validar a configuração das variantes foi:

```powershell
$env:JAVA_HOME = 'C:\Program Files\Java\jdk-21.0.12'
.\gradlew.bat :app:signingReport --offline --no-daemon --console=plain
```

Resultado: `BUILD SUCCESSFUL`. Os SHA do Gradle e do `keytool` coincidiram.
Essa consulta não é um build do aplicativo nem um teste de login Google/FCM.

## Assinatura futura de distribuição

- Ao configurar uma chave de release/upload, consulte e cadastre também os
  fingerprints do certificado correspondente.
- Com Play App Signing, cadastre os fingerprints do certificado de assinatura
  do aplicativo disponibilizado pelo Google Play Console. A chave de upload e
  a chave usada para assinar o aplicativo distribuído podem ser diferentes.
- Outra máquina pode possuir um certificado debug diferente; consulte-o antes
  de testar o Google Sign-In naquele ambiente.
- Não substitua ou regenere uma chave existente apenas para obter seus SHA.
- Esta pasta versiona somente esta documentação e seu `.gitignore`; keystores,
  senhas e credenciais administrativas não devem entrar no Git.

## Referências

- [Relatório de assinatura Android](https://developer.android.com/studio/publish/app-signing#signingReport)
- [Google Sign-In e atualização do google-services.json](https://firebase.google.com/docs/auth/android/google-signin)
