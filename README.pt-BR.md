# Claude desktop: duas contas ao mesmo tempo no Windows

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · **Português** · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*Esta tradução foi feita com IA. Se encontrar algum erro, correções são bem-vindas via pull request.*

Rode um **segundo app Claude desktop com outra conta**, ao mesmo tempo que o principal, no Windows. Sem máquina virtual e sem um segundo usuário do Windows.

> Solução não oficial da comunidade. Não tem afiliação nem aprovação da Anthropic. Depende de um comportamento não documentado do app e pode parar de funcionar depois de uma atualização do Claude.

## O problema

Abrir uma segunda instância é a parte fácil, e isso está explicado em vários lugares:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

A segunda janela abre, **mas não dá para fazer login nela**. Com o login do Google, o navegador devolve o resultado ao app por um link `claude://login/...`. Quando o Claude desktop está instalado como pacote MSIX (pela Microsoft Store ou pelo instalador MSIX):

1. O Windows abre esse link pelo **registro de protocolo do pacote**. Esse caminho ignora `HKCU\Software\Classes\claude`, então editar o registro não adianta nada, e de qualquer forma o Claude reescreve essa chave toda vez que inicia.
2. Por isso o link sempre inicia o Claude **sem** o seu `--user-data-dir`, chega à instância **principal** e ela o descarta.
3. Além disso, se o seu navegador já estiver logado no claude.ai, a página de login não devolve nada ao app.

Resultado: a segunda janela fica para sempre na tela de login.

## A solução

`Watch-ClaudeLogin.ps1` fica escutando por alguns minutos até o Windows abrir o Claude com o link `claude://login/...`, e inicia a instância secundária com **o mesmo link**. O bloqueio de instância única do Electron repassa o link para a janela secundária já aberta, que conclui o login. Só links `claude://login/` são repassados, e os códigos de uso único que eles contêm nunca vão para o log.

Você só precisa disso no primeiro login (ou depois de sair da conta). Depois a conta continua conectada no próprio perfil.

## Requisitos

- Windows 10/11
- Claude desktop instalado como **pacote MSIX**, pela Microsoft Store ou pelo instalador MSIX. O app fica em `C:\Program Files\WindowsApps\Claude_...`. Para conferir:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Se aparecer uma versão, está tudo certo. `SignatureKind` é `Store` para a Microsoft Store e `Developer` para o instalador MSIX: os dois funcionam. Se não aparecer nada, esta ferramenta não serve para você.
- Windows PowerShell 5.1 (já vem no Windows)

## Instalação

1. Baixe ou clone este repositório. Se baixar o ZIP, os arquivos ficam em uma pasta chamada `claude-desktop-dual-account-main`.
2. Execute no PowerShell, a partir da pasta que contém `scripts`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Isso cria dois atalhos, no menu Iniciar e na área de trabalho:

| Atalho | O que faz |
|---|---|
| **Claude 2** | Abre o segundo app do Claude. É o que você vai usar no dia a dia. |
| **Claude 2 - Login** | Abre o segundo app e o repasse do login por 10 minutos. Use só para fazer login. |

Opções: `-Name "Claude Trabalho"` para mudar o nome dos atalhos, `-ProfileName "Claude-Trabalho"` para usar outra pasta de dados (dá para instalar várias contas com nomes diferentes), `-NoDesktop` para criar só no menu Iniciar.

## Primeiro login

1. No navegador padrão, **saia do claude.ai** (depois você pode entrar de novo).
2. Abra **Claude 2 - Login**. Uma janela do PowerShell minimizada começa a escutar e a segunda janela do Claude abre.
3. Na **segunda janela do Claude**, clique em **Continuar com o Google** (Continue with Google) (ou Apple). Dá para reconhecê-la porque ela fica parada na tela de login; na barra de tarefas, ela aparece sob o mesmo ícone da principal.
4. No navegador, escolha a conta que você quer para o segundo app.
5. Quando o navegador perguntar **"Abrir Claude?"** ("Open Claude?"), confirme.
6. Em poucos segundos a segunda janela entra na conta. A escuta para sozinha depois de 10 minutos.

A partir daí, é só abrir **Claude 2**.

## Se o login não funcionar

Veja os dois logs:

- `%TEMP%\claude-secondary-login.log` deve conter `Forwarded to the secondary instance: claude://login/google-auth`.
- `%LOCALAPPDATA%\Claude-Second\logs\main.log` deve conter `[oauth] obtained new token` logo em seguida.

Causas comuns:

- **Nenhuma linha "Forwarded":** o navegador ainda está logado no claude.ai (saia e tente de novo), ou os 10 minutos de escuta já acabaram (abra **Claude 2 - Login** de novo).
- **Tem "Forwarded", mas nenhum token:** o link era antigo. O link de login vale cerca de 30 minutos e só o mais recente funciona: clique de novo em **Continuar com o Google** na segunda janela e refaça o login.

Logo depois do login podem aparecer linhas `AbortError` no `main.log`. Elas são inofensivas.

## Dicas

- Se você fechar a segunda janela no X, o Claude continua rodando na área de notificação. Abra **Claude 2** de novo para trazê-la de volta.
- Para fixar na barra de tarefas: Iniciar → digite `Claude 2` → botão direito → *Fixar na barra de tarefas* (*Pin to taskbar*). O Windows não deixa scripts fixarem itens.
- As duas janelas ficam agrupadas sob o mesmo ícone da barra de tarefas, porque para o Windows elas são o mesmo app. O nome da conta no canto inferior esquerdo mostra qual é qual.
- O log do repasse fica em `%TEMP%\claude-secondary-login.log`.

## Desinstalação

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1
```

Adicione `-RemoveProfile` para apagar também os dados locais da segunda conta (feche a janela dela antes). Use os mesmos `-Name` / `-ProfileName` da instalação.

## Limitações

- Testado em dois computadores com Windows 11 (um deles com uma build Insider Preview) e login do Google, ambos com o Claude desktop instalado pelo instalador MSIX (`SignatureKind` `Developer`, versão 18.35363 no primeiro). No segundo computador, uma instalação do zero seguindo só este README funcionou. O pacote da Microsoft Store deve se comportar da mesma forma, mas não foi testado. O login com Apple deve seguir o mesmo caminho, mas não foi testado.
- Uma instalação que não seja um pacote MSIX não é suportada.
- A instância principal e a secundária são independentes: configurações, extensões, servidores MCP e sessões do Claude Code não são compartilhados.
- Se a Anthropic lançar a troca de conta nativa, use isso.

## Apoie o projeto

Se isto te poupou tempo, você pode [me pagar um café ☕](https://github.com/sponsors/MarcoDeliaBot).

## Licença

[MIT](LICENSE)
