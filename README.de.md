# Dual Claude · Claude Desktop: zwei oder mehr Konten gleichzeitig unter Windows

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · **Deutsch** · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*Diese Übersetzung wurde mit KI erstellt. Korrekturen sind per Pull Request willkommen.*

Nutze eine **zweite (oder dritte, ...) Claude-Desktop-App mit einem anderen Konto**, gleichzeitig mit deiner Haupt-App, unter Windows. Jede zusätzliche App hat ihren eigenen Datenordner, ihre eigene Taskleisten-Schaltfläche und eine eigene Symbolfarbe. Ohne virtuelle Maschine und ohne zweiten Windows-Benutzer.

> Inoffizieller Workaround aus der Community. Nicht mit Anthropic verbunden und nicht von Anthropic unterstützt. Er beruht auf undokumentiertem Verhalten der App und kann nach einem Claude-Update aufhören zu funktionieren.

## Neu in Version 2

- **Erweiterungen funktionieren in der zusätzlichen App.** Ihr Datenordner ist jetzt `%USERPROFILE%\ClaudeProfiles\claude-2`, außerhalb von AppData. Mit dem Ordner von Version 1 in AppData ließen sich Erweiterungen wie Windows-MCP oder Filesystem nicht installieren.
- **Nummerierte Profile.** `-Number 3` richtet ein drittes Konto ein, `-Number 4` ein viertes und so weiter.
- **Eigene Taskleisten-Schaltfläche und Symbolfarbe** für jedes Profil: 2 blau, 3 grün, 4 lila, ab 5 grau. Deine Haupt-App behält das orange Symbol.
- **`Move-ClaudeProfile.ps1`** kopiert ein Profil aus Version 1 in den neuen Ordner, damit das Konto angemeldet bleibt. Siehe [Update von Version 1](#upgrade).

## Die Probleme

Eine zweite Instanz zu öffnen ist der einfache Teil, und das ist an vielen Stellen beschrieben:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Wenn Claude Desktop als MSIX-Paket installiert ist (aus dem Microsoft Store oder über den MSIX-Installer), gehen danach drei Dinge schief.

### 1. Du kannst dich nicht anmelden

Bei der Anmeldung mit Google gibt der Browser das Ergebnis über einen `claude://login/...`-Link an die App zurück.

1. Windows öffnet diesen Link über die **Protokollregistrierung des Pakets**. Dieser Weg ignoriert `HKCU\Software\Classes\claude`, Änderungen in der Registry bringen also nichts, und Claude überschreibt diesen Schlüssel ohnehin bei jedem Start.
2. Der Link startet Claude deshalb immer **ohne** dein `--user-data-dir`, landet also bei der **Haupt**instanz, die ihn verwirft.
3. Außerdem gibt die Anmeldeseite nichts an die App zurück, wenn dein Browser bereits bei claude.ai angemeldet ist.

Das Ergebnis: Das zweite Fenster bleibt für immer auf dem Anmeldebildschirm hängen.

### 2. Erweiterungen lassen sich nicht installieren

Windows leitet die Dateien, die eine paketierte App in AppData schreibt, in eine private Kopie um, unter `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`. Mit dem Datenordner in AppData lassen sich Erweiterungen wie Windows-MCP oder Filesystem in der zweiten App nicht installieren. Die wahrscheinliche Ursache: Claudes Installer für Erweiterungen prüft, wo sein Arbeitsordner wirklich liegt, und lehnt ihn ab, wenn er woanders liegt. Ein Datenordner außerhalb von AppData wird nicht umgeleitet, und dort lassen sich die Erweiterungen installieren.

### 3. Eine Taskleisten-Schaltfläche für beide

Windows gruppiert Taskleisten-Schaltflächen nach App-ID, und beide Instanzen haben dieselbe. Beide Fenster liegen unter demselben orangen Symbol.

## Die Lösung

- `Watch-ClaudeLogin.ps1` wartet einige Minuten auf den `claude://login/...`-Aufruf, den Windows auslöst, und startet die zusätzliche Instanz mit **demselben Link**. Die Single-Instance-Sperre von Electron reicht ihn an das laufende Fenster weiter, das die Anmeldung abschließt. Es werden nur `claude://login/`-Links weitergeleitet, und die Einmalcodes darin werden nie protokolliert. Du brauchst das nur bei der ersten Anmeldung (oder nach einer Abmeldung).
- Der Datenordner von Profil N ist `%USERPROFILE%\ClaudeProfiles\claude-N`, außerhalb von AppData.
- `Start-ClaudeSecondary.ps1` startet die Instanz und gibt ihren Fenstern dann eine eigene App-ID (`ClaudeProfiles.ClaudeN`) und ein eigenes Symbol. Windows vergisst das, wenn ein Fenster geschlossen wird, deshalb setzt die Verknüpfung es bei jedem Start neu. Auch die Symboldatei liegt außerhalb von AppData: Für die Fenster einer paketierten App zeigt die Taskleiste ein leeres Symbol, wenn die Datei in AppData liegt.

## Voraussetzungen

- Windows 10/11
- Claude Desktop als **MSIX-Paket** installiert, aus dem Microsoft Store oder über den MSIX-Installer. Die App liegt unter `C:\Program Files\WindowsApps\Claude_...`. Zum Prüfen:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Wenn eine Version angezeigt wird, passt alles. `SignatureKind` ist `Store` beim Microsoft Store und `Developer` beim MSIX-Installer: beides funktioniert. Wenn nichts angezeigt wird, ist dieses Tool nicht für dich.
- Windows PowerShell 5.1 (vorinstalliert)

## Installation

1. Lade dieses Repository herunter oder klone es. Wenn du das ZIP herunterlädst, landen die Dateien in einem Ordner namens `claude-desktop-dual-account-main`.
2. Führe in PowerShell aus dem Ordner, der `scripts` enthält, Folgendes aus:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Das richtet Profil 2 ein und legt zwei Verknüpfungen im Startmenü und auf dem Desktop an:

| Verknüpfung | Was sie tut |
|---|---|
| **Claude 2** | Öffnet die zweite Claude-App. Für den täglichen Gebrauch. |
| **Claude 2 - Login** | Öffnet die zweite App und die Anmelde-Weiterleitung für 10 Minuten. Nur zum Anmelden verwenden. |

Für ein drittes Konto führe es erneut mit `-Number 3` aus: Du bekommst **Claude 3** und **Claude 3 - Login**.

| Profil | Datenordner | Symbol |
|---|---|---|
| 1 (deine Haupt-App) | unverändert | orange |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | blau |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | grün |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | lila |
| ab 5 | `%USERPROFILE%\ClaudeProfiles\claude-N` | grau |

Optionen: `-Number 3` für ein weiteres Profil, `-Name "Claude Work"`, um den Namen der Verknüpfungen zu ändern, `-DataDir "D:\Claude\work"`, um einen anderen Datenordner zu verwenden (lass ihn außerhalb von AppData), `-NoDesktop` nur für das Startmenü. Die Option `-ProfileName` aus Version 1 funktioniert noch, legt den Datenordner aber wieder in AppData: nicht empfohlen.

<a id="upgrade"></a>
## Update von Version 1

Version 1 legte den Datenordner unter `%LOCALAPPDATA%\Claude-Second` ab. So verschiebst du ihn und bleibst angemeldet:

1. Schließe das zweite Claude-Fenster. Wenn sein Symbol noch im Infobereich ist, Rechtsklick und beenden.
2. Lade Version 2 herunter und kopiere aus dem Ordner, der `scripts` enthält, das Profil:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   Verwende deinen eigenen Ordnernamen, wenn du mit `-ProfileName` installiert hast. Das Skript kopiert vom tatsächlichen Speicherort (der `LocalCache`-Kopie des Pakets, wenn sie mehr Dateien hat) und löscht den alten Ordner nie.
3. Installiere Version 2. Sie ersetzt die Verknüpfungen:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   Gib dasselbe `-Name` wie vorher an, falls du eins verwendet hast.
4. Öffne **Claude 2**. Es ist weiterhin angemeldet.
5. Wenn es einige Tage funktioniert hat, lösche den alten Ordner `%LOCALAPPDATA%\Claude-Second` und seine Kopie `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`.

## Erste Anmeldung

1. Melde dich in deinem Standardbrowser **von claude.ai ab** (danach kannst du dich wieder anmelden).
2. Öffne **Claude 2 - Login**. Ein minimiertes PowerShell-Fenster beginnt zu lauschen, und das zweite Claude-Fenster öffnet sich.
3. Klicke im **zweiten Claude-Fenster** auf **Weiter mit Google** (Continue with Google) oder mit Apple. Du erkennst es daran, dass es auf dem Anmeldebildschirm bleibt und eine eigene blaue Taskleisten-Schaltfläche hat.
4. Wähle im Browser das Konto aus, das du für die zweite App willst.
5. Wenn der Browser **„Claude öffnen?“** (Open Claude?) fragt, bestätige.
6. Das zweite Fenster ist innerhalb weniger Sekunden angemeldet. Der Listener beendet sich nach 10 Minuten von selbst.

Ab dann öffnest du einfach **Claude 2**.

## Wenn die Anmeldung nicht klappt

Sieh dir die beiden Logs an:

- `%TEMP%\claude-secondary-login.log` sollte `Forwarded to the secondary instance: claude://login/google-auth` enthalten.
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` sollte direkt danach `[oauth] obtained new token` enthalten.

Typische Ursachen:

- **Keine „Forwarded“-Zeile:** Der Browser ist noch bei claude.ai angemeldet (abmelden und erneut versuchen), oder die 10 Minuten sind abgelaufen (**Claude 2 - Login** erneut öffnen).
- **„Forwarded“ vorhanden, aber kein Token:** Der Link war veraltet. Der Anmeldelink ist etwa 30 Minuten gültig, und nur der neueste funktioniert: Klicke im zweiten Fenster erneut auf **Weiter mit Google** und melde dich noch einmal an.

Direkt nach der Anmeldung können in `main.log` `AbortError`-Zeilen auftauchen. Die sind harmlos.

## Tipps

- Öffne ein zusätzliches Profil immer über seine Verknüpfung. Die Verknüpfung gibt seinem Fenster eine eigene Taskleisten-Schaltfläche. Auf anderem Weg geöffnet, teilt es sich die Schaltfläche der Haupt-App, bis du es wieder über die Verknüpfung öffnest.
- Wenn du das zweite Fenster mit X schließt, läuft Claude im Infobereich weiter. Öffne **Claude 2** erneut, um es zurückzuholen.
- Zum Anheften an die Taskleiste: Start → `Claude 2` eintippen → Rechtsklick → *An Taskleiste anheften* (Pin to taskbar). Windows erlaubt Skripten nicht, Elemente anzuheften.
- Das Log der Weiterleitung liegt in `%TEMP%\claude-secondary-login.log`.

## Deinstallation

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

Mit `-RemoveProfile` werden auch die lokalen Daten dieses Kontos gelöscht (schließe vorher sein Fenster). Verwende dieselben Werte für `-Number`, `-Name` und `-DataDir` wie bei der Installation.

## Einschränkungen

- Version 1 wurde auf zwei Rechnern mit Windows 11 (einer davon mit einem Insider-Preview-Build) und Google-Anmeldung getestet, beide mit Claude Desktop über den MSIX-Installer installiert (`SignatureKind` `Developer`, Version 18.35363 auf dem ersten). Auf dem zweiten Rechner hat eine Neuinstallation funktioniert, bei der nur diese README befolgt wurde.
- Version 2 wurde auf einem Rechner mit Windows 11 und Claude Desktop 19.9903.1 aus dem MSIX-Installer getestet: Profile 2 bis 11 mit ihren Taskleisten-Schaltflächen und Symbolen, Windows-MCP in Profil 2 und ein angemeldetes Profil, das in den neuen Ordner kopiert wurde und angemeldet blieb. Die Anmelde-Weiterleitung wurde mit Version 2 nicht erneut getestet: Nur ihr Datenordner hat sich geändert.
- Cowork in einem zusätzlichen Profil wurde nicht getestet.
- Das Paket aus dem Microsoft Store sollte sich genauso verhalten, wurde aber nicht getestet. Die Anmeldung mit Apple sollte denselben Weg nehmen, wurde aber nicht getestet.
- Eine Installation, die kein MSIX-Paket ist, wird nicht unterstützt.
- Haupt- und zusätzliche Instanzen sind unabhängig: Einstellungen, Erweiterungen, MCP-Server und Claude-Code-Sitzungen werden nicht geteilt.
- Falls Anthropic einen eingebauten Kontowechsel einführt, nutze lieber den.

## Unterstützung

Wenn dir das Zeit gespart hat, kannst du [mir einen Kaffee spendieren ☕](https://github.com/sponsors/MarcoDeliaBot).

## Lizenz

[MIT](LICENSE)
