# Claude Desktop: zwei Konten gleichzeitig unter Windows

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · **Deutsch** · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*Diese Übersetzung wurde mit KI erstellt. Korrekturen sind per Pull Request willkommen.*

Führe unter Windows eine **zweite Claude-Desktop-App mit einem anderen Konto** aus, gleichzeitig mit deiner Haupt-App. Ohne virtuelle Maschine und ohne zweiten Windows-Benutzer.

> Inoffizieller Workaround aus der Community. Nicht mit Anthropic verbunden und nicht von Anthropic unterstützt. Er beruht auf undokumentiertem Verhalten der App und kann nach einem Claude-Update aufhören zu funktionieren.

## Das Problem

Eine zweite Instanz zu öffnen ist der einfache Teil, und das ist an vielen Stellen beschrieben:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Das zweite Fenster öffnet sich, **aber du kannst dich dort nicht anmelden**. Bei der Anmeldung mit Google gibt der Browser das Ergebnis über einen `claude://login/...`-Link an die App zurück. Wenn Claude Desktop als MSIX-Paket installiert ist (aus dem Microsoft Store oder über den MSIX-Installer):

1. Windows öffnet diesen Link über die **Protokollregistrierung des Pakets**. Dieser Weg ignoriert `HKCU\Software\Classes\claude`, Änderungen in der Registry bringen also nichts, und Claude überschreibt diesen Schlüssel ohnehin bei jedem Start.
2. Der Link startet Claude deshalb immer **ohne** dein `--user-data-dir`, landet also bei der **Haupt**instanz, die ihn verwirft.
3. Außerdem gibt die Anmeldeseite nichts an die App zurück, wenn dein Browser bereits bei claude.ai angemeldet ist.

Das Ergebnis: Das zweite Fenster bleibt für immer auf dem Anmeldebildschirm hängen.

## Die Lösung

`Watch-ClaudeLogin.ps1` wartet einige Minuten auf den `claude://login/...`-Aufruf, den Windows auslöst, und startet die sekundäre Instanz mit **demselben Link**. Die Single-Instance-Sperre von Electron reicht ihn an das laufende sekundäre Fenster weiter, das die Anmeldung abschließt. Es werden nur `claude://login/`-Links weitergeleitet, und die Einmalcodes darin werden nie protokolliert.

Du brauchst das nur bei der ersten Anmeldung (oder nach einer Abmeldung). Danach bleibt das Konto in seinem eigenen Profil angemeldet.

## Voraussetzungen

- Windows 10/11
- Claude Desktop als **MSIX-Paket** installiert, aus dem Microsoft Store oder über den MSIX-Installer. Die App liegt unter `C:\Program Files\WindowsApps\Claude_...`. Zum Prüfen:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Wenn eine Version ausgegeben wird, passt alles. `SignatureKind` ist `Store` beim Microsoft Store und `Developer` beim MSIX-Installer: Beides funktioniert. Wird nichts ausgegeben, ist dieses Tool nichts für dich.
- Windows PowerShell 5.1 (bereits enthalten)

## Installation

1. Lade dieses Repository herunter oder klone es. Wenn du das ZIP herunterlädst, landen die Dateien in einem Ordner namens `claude-desktop-dual-account-main`.
2. Führe in PowerShell aus dem Ordner, der `scripts` enthält, Folgendes aus:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Das legt zwei Verknüpfungen im Startmenü und auf dem Desktop an:

| Verknüpfung | Was sie tut |
|---|---|
| **Claude 2** | Öffnet die zweite Claude-App. Für den täglichen Gebrauch. |
| **Claude 2 - Login** | Öffnet die zweite App und die Anmelde-Weiterleitung für 10 Minuten. Nur zum Anmelden verwenden. |

Optionen: `-Name "Claude Work"`, um den Namen der Verknüpfungen zu ändern, `-ProfileName "Claude-Work"`, um einen anderen Datenordner zu verwenden (du kannst mehrere Konten mit unterschiedlichen Namen installieren), `-NoDesktop` nur für das Startmenü.

## Erste Anmeldung

1. Melde dich in deinem Standardbrowser **von claude.ai ab** (danach kannst du dich wieder anmelden).
2. Öffne **Claude 2 - Login**. Ein minimiertes PowerShell-Fenster beginnt zu lauschen, und das zweite Claude-Fenster öffnet sich.
3. Klicke im **zweiten Claude-Fenster** auf **Weiter mit Google** (Continue with Google) oder mit Apple. Du erkennst es daran, dass es auf dem Anmeldebildschirm bleibt; in der Taskleiste liegt es unter demselben Symbol wie das Hauptfenster.
4. Wähle im Browser das Konto aus, das du für die zweite App willst.
5. Wenn der Browser **„Claude öffnen?“** (Open Claude?) fragt, bestätige.
6. Das zweite Fenster ist innerhalb weniger Sekunden angemeldet. Der Listener beendet sich nach 10 Minuten von selbst.

Ab dann öffnest du einfach **Claude 2**.

## Wenn die Anmeldung nicht klappt

Sieh dir die beiden Logs an:

- `%TEMP%\claude-secondary-login.log` sollte `Forwarded to the secondary instance: claude://login/google-auth` enthalten.
- `%LOCALAPPDATA%\Claude-Second\logs\main.log` sollte direkt danach `[oauth] obtained new token` enthalten.

Typische Ursachen:

- **Keine „Forwarded“-Zeile:** Der Browser ist noch bei claude.ai angemeldet (abmelden und erneut versuchen), oder die 10 Minuten sind abgelaufen (**Claude 2 - Login** erneut öffnen).
- **„Forwarded“ vorhanden, aber kein Token:** Der Link war veraltet. Der Anmeldelink ist etwa 30 Minuten gültig, und nur der neueste funktioniert: Klicke im zweiten Fenster erneut auf **Weiter mit Google** und melde dich noch einmal an.

Direkt nach der Anmeldung können in `main.log` `AbortError`-Zeilen auftauchen. Die sind harmlos.

## Tipps

- Wenn du das zweite Fenster mit X schließt, läuft Claude im Infobereich weiter. Öffne **Claude 2** erneut, um es zurückzuholen.
- Zum Anheften an die Taskleiste: Start → `Claude 2` eintippen → Rechtsklick → *An Taskleiste anheften* (Pin to taskbar). Windows erlaubt Skripten nicht, Elemente anzuheften.
- Beide Fenster werden unter demselben Taskleistensymbol gruppiert, weil Windows sie als dieselbe App ansieht. Am Kontonamen unten links erkennst du, welches welches ist.
- Das Log der Weiterleitung liegt in `%TEMP%\claude-secondary-login.log`.

## Deinstallation

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1
```

Mit `-RemoveProfile` werden auch die lokalen Daten des zweiten Kontos gelöscht (schließe vorher sein Fenster). Verwende dieselben Werte für `-Name` / `-ProfileName` wie bei der Installation.

## Einschränkungen

- Getestet auf zwei Rechnern mit Windows 11 (einer davon mit einem Insider-Preview-Build) und Google-Anmeldung, beide mit Claude Desktop über den MSIX-Installer installiert (`SignatureKind` `Developer`, Version 18.35363 auf dem ersten). Auf dem zweiten Rechner hat eine Neuinstallation funktioniert, bei der nur diese README befolgt wurde. Das Paket aus dem Microsoft Store sollte sich genauso verhalten, wurde aber nicht getestet. Die Anmeldung mit Apple sollte denselben Weg nehmen, wurde aber nicht getestet.
- Eine Installation, die kein MSIX-Paket ist, wird nicht unterstützt.
- Haupt- und sekundäre Instanz sind unabhängig: Einstellungen, Erweiterungen, MCP-Server und Claude-Code-Sitzungen werden nicht geteilt.
- Falls Anthropic einen eingebauten Kontowechsel einführt, nutze lieber den.

## Unterstützung

Wenn dir das Zeit gespart hat, kannst du [mir einen Kaffee spendieren ☕](https://github.com/sponsors/MarcoDeliaBot).

## Lizenz

[MIT](LICENSE)
