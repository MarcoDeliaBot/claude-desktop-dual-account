# Claude desktop: due account in contemporanea su Windows

[English](README.md) · **Italiano** · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

Usa una **seconda app Claude desktop con un altro account**, insieme a quella principale, su Windows. Senza macchina virtuale e senza un secondo utente Windows.

> Soluzione non ufficiale della community. Non è affiliata ad Anthropic né approvata da Anthropic. Si basa su un comportamento non documentato dell'app e un aggiornamento di Claude potrebbe romperla.

## Il problema

Aprire una seconda istanza è la parte facile, e la trovi spiegata in molti posti:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

La seconda finestra si apre, **ma non riesci a fare il login**. Con l'accesso Google, il browser restituisce il risultato all'app con un link `claude://login/...`. Quando Claude desktop è installato come pacchetto MSIX (dal Microsoft Store o dall'installer MSIX):

1. Windows apre quel link attraverso la **registrazione del protocollo del pacchetto**. Questa strada ignora `HKCU\Software\Classes\claude`: modificare il registro non serve, e comunque Claude riscrive quella chiave a ogni avvio.
2. Il link avvia quindi Claude **senza** il tuo `--user-data-dir`, arriva all'istanza **principale** e lei lo scarta.
3. In più, se il browser è già collegato a claude.ai, la pagina di accesso non rimanda niente all'app.

Risultato: la seconda finestra resta per sempre sulla schermata di accesso.

## La soluzione

`Watch-ClaudeLogin.ps1` resta in ascolto per qualche minuto. Quando Windows avvia Claude con il link `claude://login/...`, lancia l'istanza secondaria con **lo stesso link**. Il blocco a istanza singola di Electron lo passa alla seconda finestra già aperta, che completa l'accesso. Vengono inoltrati solo i link `claude://login/`, e i codici monouso che contengono non vengono mai scritti nel log.

Serve solo al primo accesso (o dopo un'uscita). Poi l'account resta collegato nel suo profilo.

## Requisiti

- Windows 10/11
- Claude desktop installato come **pacchetto MSIX**, dal Microsoft Store o dall'installer MSIX. L'app si trova in `C:\Program Files\WindowsApps\Claude_...`. Per controllare:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Se stampa una versione, va bene. `SignatureKind` vale `Store` per il Microsoft Store e `Developer` per l'installer MSIX: funzionano tutti e due. Se non stampa niente, questo strumento non fa per te.
- Windows PowerShell 5.1 (già incluso)

## Installazione

1. Scarica o clona questo repository. Se scarichi lo ZIP, i file finiscono in una cartella chiamata `claude-desktop-dual-account-main`.
2. In PowerShell, dalla cartella che contiene `scripts`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Vengono creati due collegamenti, nel menu Start e sul desktop:

| Collegamento | Cosa fa |
|---|---|
| **Claude 2** | Apre la seconda app Claude. È quello da usare ogni giorno. |
| **Claude 2 - Login** | Apre la seconda app e l'inoltro dell'accesso per 10 minuti. Serve solo per fare il login. |

Opzioni: `-Name "Claude Lavoro"` per cambiare il nome dei collegamenti, `-ProfileName "Claude-Lavoro"` per usare un'altra cartella dati (puoi installare più account con nomi diversi), `-NoDesktop` per avere solo il menu Start.

## Primo accesso

1. Nel browser predefinito **esci da claude.ai** (dopo puoi rientrare).
2. Apri **Claude 2 - Login**. Una finestra PowerShell ridotta a icona si mette in ascolto e si apre la seconda finestra di Claude.
3. Nella **seconda finestra di Claude** clicca **Continua con Google** (o Apple). La riconosci perché è ferma sulla schermata di accesso; sulla barra delle applicazioni sta sotto la stessa icona della principale.
4. Nel browser scegli l'account che vuoi per la seconda app.
5. Quando il browser chiede **"Aprire Claude?"**, conferma.
6. Entro pochi secondi la seconda finestra risulta collegata. L'ascolto si chiude da solo dopo 10 minuti.

Da quel momento basta aprire **Claude 2**.

## Se l'accesso non riesce

Guarda i due log:

- `%TEMP%\claude-secondary-login.log` deve contenere `Forwarded to the secondary instance: claude://login/google-auth`.
- `%LOCALAPPDATA%\Claude-Second\logs\main.log` deve contenere `[oauth] obtained new token` subito dopo.

Cause tipiche:

- **Nessuna riga "Forwarded":** il browser è ancora collegato a claude.ai (esci e riprova), oppure i 10 minuti di ascolto sono finiti (riapri **Claude 2 - Login**).
- **"Forwarded" c'è, ma il token no:** il link era vecchio. Il link di accesso vale circa 30 minuti ed è buono solo l'ultimo: clicca di nuovo **Continua con Google** nella seconda finestra e rifai l'accesso.

Subito dopo l'accesso possono comparire in `main.log` righe `AbortError`: sono innocue.

## Consigli

- Se chiudi la seconda finestra con la X, Claude resta attivo nell'area di notifica. Riapri **Claude 2** per farla ricomparire.
- Per metterla sulla barra delle applicazioni: Start → scrivi `Claude 2` → tasto destro → *Aggiungi alla barra delle applicazioni*. Windows non permette agli script di farlo.
- Le due finestre si raggruppano sotto la stessa icona sulla barra, perché per Windows sono la stessa app. Le distingui dal nome dell'account in basso a sinistra.
- Il log dell'inoltro è in `%TEMP%\claude-secondary-login.log`.

## Disinstallazione

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1
```

Aggiungi `-RemoveProfile` per cancellare anche i dati locali del secondo account (chiudi prima la sua finestra). Usa lo stesso `-Name` / `-ProfileName` dell'installazione.

## Limiti

- Provato su due computer con Windows 11 (uno con una build Insider Preview) e accesso Google, entrambi con Claude desktop installato dall'installer MSIX (`SignatureKind` `Developer`, versione 18.35363 sul primo). Sul secondo, un'installazione da zero fatta seguendo solo questo README ha funzionato. Il pacchetto del Microsoft Store dovrebbe comportarsi allo stesso modo, ma non è stato provato. L'accesso Apple dovrebbe seguire la stessa strada, ma non è stato provato.
- Un'installazione che non è un pacchetto MSIX non è supportata.
- Istanza principale e secondaria sono indipendenti: impostazioni, estensioni, server MCP e sessioni di Claude Code non sono condivisi.
- Se Anthropic introduce il cambio account ufficiale, usa quello.

## Sostieni il progetto

Se ti ha fatto risparmiare tempo, puoi [offrirmi un caffè ☕](https://github.com/sponsors/MarcoDeliaBot).

## Licenza

[MIT](LICENSE)
