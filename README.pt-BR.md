# Dual Claude · Claude desktop: duas ou mais contas ao mesmo tempo no Windows

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · **Português** · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*Esta tradução foi feita com IA. Se encontrar algum erro, correções são bem-vindas via pull request.*

Use um **segundo (ou terceiro, ...) app do Claude desktop com outra conta**, ao mesmo tempo que o principal, no Windows. Cada app extra tem a própria pasta de dados, o próprio botão na barra de tarefas e um ícone de cor própria. Sem máquina virtual e sem um segundo usuário do Windows.

> Solução não oficial da comunidade. Não tem afiliação nem aprovação da Anthropic. Depende de um comportamento não documentado do app e pode parar de funcionar depois de uma atualização do Claude.

## Novidades da versão 2

- **As extensões funcionam no app extra.** A pasta de dados dele agora é `%USERPROFILE%\ClaudeProfiles\claude-2`, fora do AppData. Com a pasta da versão 1, dentro do AppData, extensões como Windows-MCP ou Filesystem não instalavam.
- **Perfis numerados.** `-Number 3` prepara uma terceira conta, `-Number 4` uma quarta, e assim por diante.
- **Botão e cor de ícone próprios** para cada perfil: 2 azul, 3 verde, 4 roxo, do 5 em diante cinza. O app principal continua com o ícone laranja.
- **`Move-ClaudeProfile.ps1`** copia um perfil da versão 1 para a nova pasta, para a conta continuar conectada. Veja [Atualizar a partir da versão 1](#upgrade).

## Os problemas

Abrir uma segunda instância é a parte fácil, e isso está explicado em vários lugares:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Quando o Claude desktop está instalado como pacote MSIX (pela Microsoft Store ou pelo instalador MSIX), três coisas dão errado depois.

### 1. Não dá para fazer login

Com o login do Google, o navegador devolve o resultado ao app por um link `claude://login/...`.

1. O Windows abre esse link pelo **registro de protocolo do pacote**. Esse caminho ignora `HKCU\Software\Classes\claude`, então editar o registro não adianta nada, e de qualquer forma o Claude reescreve essa chave toda vez que inicia.
2. Por isso o link sempre inicia o Claude **sem** o seu `--user-data-dir`, chega à instância **principal** e ela o descarta.
3. Além disso, se o seu navegador já estiver logado no claude.ai, a página de login não devolve nada ao app.

Resultado: a segunda janela fica para sempre na tela de login.

### 2. As extensões não instalam

O Windows redireciona os arquivos que um app empacotado grava no AppData para uma cópia privada, em `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`. Com a pasta de dados no AppData, extensões como Windows-MCP ou Filesystem não instalam no segundo app. A causa provável: o instalador de extensões do Claude verifica onde a pasta de trabalho dele está de verdade e a recusa se estiver em outro lugar. Uma pasta de dados fora do AppData não é redirecionada, e lá as extensões instalam.

### 3. Um só botão para os dois

O Windows agrupa os botões da barra de tarefas pelo ID do app, e as duas instâncias têm o mesmo. As duas janelas ficam sob o mesmo ícone laranja.

## A solução

- `Watch-ClaudeLogin.ps1` fica escutando por alguns minutos até o Windows abrir o Claude com o link `claude://login/...`, e inicia a instância extra com **o mesmo link**. O bloqueio de instância única do Electron repassa o link para a janela já aberta, que conclui o login. Só links `claude://login/` são repassados, e os códigos de uso único que eles contêm nunca vão para o log. Você só precisa disso no primeiro login (ou depois de sair da conta).
- A pasta de dados do perfil N é `%USERPROFILE%\ClaudeProfiles\claude-N`, fora do AppData.
- `Start-ClaudeSecondary.ps1` inicia a instância e depois dá às janelas dela um ID de app próprio (`ClaudeProfiles.ClaudeN`) e um ícone próprio. O Windows esquece isso quando uma janela fecha, por isso o atalho aplica de novo a cada início. O arquivo do ícone também fica fora do AppData: para as janelas de um app empacotado, a barra de tarefas mostra um ícone em branco se o arquivo estiver no AppData.

## Requisitos

- Windows 10/11
- Claude desktop instalado como **pacote MSIX**, pela Microsoft Store ou pelo instalador MSIX. O app fica em `C:\Program Files\WindowsApps\Claude_...`. Para verificar:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Se aparecer uma versão, está tudo certo. `SignatureKind` é `Store` para a Microsoft Store e `Developer` para o instalador MSIX: os dois funcionam. Se não aparecer nada, esta ferramenta não serve para você.
- Windows PowerShell 5.1 (já incluído)

## Instalação

1. Baixe ou clone este repositório. Se baixar o ZIP, os arquivos ficam em uma pasta chamada `claude-desktop-dual-account-main`.
2. Execute no PowerShell, a partir da pasta que contém `scripts`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Isso prepara o perfil 2 e cria dois atalhos, no menu Iniciar e na área de trabalho:

| Atalho | O que faz |
|---|---|
| **Claude 2** | Abre o segundo app do Claude. É o que você vai usar no dia a dia. |
| **Claude 2 - Login** | Abre o segundo app e o repasse do login por 10 minutos. Use só para fazer login. |

Para uma terceira conta, execute de novo com `-Number 3`: você ganha **Claude 3** e **Claude 3 - Login**.

| Perfil | Pasta de dados | Ícone |
|---|---|---|
| 1 (seu app principal) | sem mudança | laranja |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | azul |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | verde |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | roxo |
| do 5 em diante | `%USERPROFILE%\ClaudeProfiles\claude-N` | cinza |

Opções: `-Number 3` para outro perfil, `-Name "Claude Trabalho"` para mudar o nome dos atalhos, `-DataDir "D:\Claude\trabalho"` para usar outra pasta de dados (mantenha fora do AppData), `-NoDesktop` para criar só no menu Iniciar. A opção `-ProfileName` da versão 1 ainda funciona, mas coloca a pasta de dados de volta no AppData: não recomendado.

<a id="upgrade"></a>
## Atualizar a partir da versão 1

A versão 1 guardava a pasta de dados em `%LOCALAPPDATA%\Claude-Second`. Para movê-la sem perder o login:

1. Feche a segunda janela do Claude. Se o ícone dela ainda estiver na área de notificação, botão direito e sair.
2. Baixe a versão 2 e, a partir da pasta que contém `scripts`, copie o perfil:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   Use o nome da sua pasta se você instalou com `-ProfileName`. O script copia do local real (a cópia `LocalCache` do pacote, quando ela tem mais arquivos) e nunca apaga a pasta antiga.
3. Instale a versão 2. Ela substitui os atalhos:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   Adicione o mesmo `-Name` de antes, se você usou um.
4. Abra **Claude 2**. Ele continua logado.
5. Quando estiver funcionando há alguns dias, apague a pasta antiga `%LOCALAPPDATA%\Claude-Second` e a cópia dela `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`.

## Primeiro login

1. No navegador padrão, **saia do claude.ai** (depois você pode entrar de novo).
2. Abra **Claude 2 - Login**. Uma janela do PowerShell minimizada começa a escutar e a segunda janela do Claude abre.
3. Na **segunda janela do Claude**, clique em **Continuar com o Google** (Continue with Google) (ou Apple). Dá para reconhecê-la porque ela fica parada na tela de login e tem o próprio botão azul na barra de tarefas.
4. No navegador, escolha a conta que você quer para o segundo app.
5. Quando o navegador perguntar **"Abrir Claude?"** ("Open Claude?"), confirme.
6. Em poucos segundos a segunda janela entra na conta. A escuta para sozinha depois de 10 minutos.

A partir daí, é só abrir **Claude 2**.

## Se o login não funcionar

Veja os dois logs:

- `%TEMP%\claude-secondary-login.log` deve conter `Forwarded to the secondary instance: claude://login/google-auth`.
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` deve conter `[oauth] obtained new token` logo em seguida.

Causas comuns:

- **Nenhuma linha "Forwarded":** o navegador ainda está logado no claude.ai (saia e tente de novo), ou os 10 minutos de escuta já acabaram (abra **Claude 2 - Login** de novo).
- **Tem "Forwarded", mas nenhum token:** o link era antigo. O link de login vale cerca de 30 minutos e só o mais recente funciona: clique de novo em **Continuar com o Google** na segunda janela e refaça o login.

Logo depois do login podem aparecer linhas `AbortError` no `main.log`. Elas são inofensivas.

## Dicas

- Abra sempre um perfil extra pelo atalho dele. O atalho dá à janela o próprio botão na barra de tarefas. Aberta de outro jeito, ela divide o botão do app principal até você abri-la de novo pelo atalho.
- Se você fechar a segunda janela no X, o Claude continua rodando na área de notificação. Abra **Claude 2** de novo para trazê-la de volta.
- Para fixar na barra de tarefas: Iniciar → digite `Claude 2` → botão direito → *Fixar na barra de tarefas* (*Pin to taskbar*). O Windows não deixa scripts fixarem itens.
- O log do repasse fica em `%TEMP%\claude-secondary-login.log`.

## Desinstalação

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

Adicione `-RemoveProfile` para apagar também os dados locais dessa conta (feche a janela dela antes). Use os mesmos `-Number`, `-Name` e `-DataDir` da instalação.

## Limitações

- A versão 1 foi testada em dois computadores com Windows 11 (um deles com uma build Insider Preview) e login do Google, ambos com o Claude desktop instalado pelo instalador MSIX (`SignatureKind` `Developer`, versão 18.35363 no primeiro). No segundo computador, uma instalação do zero seguindo só este README funcionou.
- A versão 2 foi testada em um computador com Windows 11 e Claude desktop 19.9903.1 do instalador MSIX: perfis do 2 ao 11 com os botões e ícones deles, Windows-MCP no perfil 2, e um perfil logado copiado para a nova pasta, que continuou logado. O repasse do login não foi testado de novo com a versão 2: só a pasta de dados dele mudou.
- O Cowork em um perfil extra não foi testado.
- O pacote da Microsoft Store deve se comportar da mesma forma, mas não foi testado. O login com Apple deve seguir o mesmo caminho, mas não foi testado.
- Uma instalação que não seja um pacote MSIX não é suportada.
- A instância principal e as extras são independentes: configurações, extensões, servidores MCP e sessões do Claude Code não são compartilhados.
- Se a Anthropic lançar a troca de conta nativa, use isso.

## Apoie o projeto

Se isto te poupou tempo, você pode [me pagar um café ☕](https://github.com/sponsors/MarcoDeliaBot).

## Licença

[MIT](LICENSE)
