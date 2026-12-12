# Dual Claude · Claude desktop: two or more accounts side by side on Windows

**English** · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

Run a **second (or third, ...) Claude desktop app with a different account**, at the same time as your main one, on Windows. Each extra app has its own data folder, its own taskbar button and its own icon colour. No virtual machine, no second Windows user.

> Unofficial community workaround. Not affiliated with or endorsed by Anthropic. It relies on undocumented app behavior and may stop working after a Claude update.

## What's new in version 2

- **Extensions work in the extra app.** Its data folder is now `%USERPROFILE%\ClaudeProfiles\claude-2`, outside AppData. With the version 1 folder in AppData, extensions such as Windows-MCP or Filesystem did not install.
- **Numbered profiles.** `-Number 3` sets up a third account, `-Number 4` a fourth, and so on.
- **Own taskbar button and icon colour** for each profile: 2 blue, 3 green, 4 purple, 5 and more grey. Your main app keeps the orange icon.
- **`Move-ClaudeProfile.ps1`** copies a version 1 profile to the new folder, so you stay signed in. See [Upgrade from version 1](#upgrade-from-version-1).

## The problems

Opening a second instance is the easy part, and it is documented in many places:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

When Claude desktop is installed as an MSIX package (from the Microsoft Store or from the MSIX installer), three things then go wrong.

### 1. You cannot sign in

With Google sign-in, the browser hands the result back to the app through a `claude://login/...` link.

1. Windows opens that link through the **package's protocol registration**. That path ignores `HKCU\Software\Classes\claude`, so editing the registry does nothing, and Claude rewrites that key at every start anyway.
2. The link therefore always starts Claude **without** your `--user-data-dir`, so it reaches the **main** instance, which discards it.
3. On top of that, if your browser is already signed in to claude.ai, the sign-in page does not hand anything back to the app.

The result: the second window stays on the sign-in screen forever.

### 2. Extensions do not install

Windows redirects the files that a packaged app writes in AppData to a private copy, in `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`. With the data folder in AppData, extensions such as Windows-MCP or Filesystem fail to install in the second app. The likely cause: Claude's extension installer checks the real location of its staging folder and refuses it when it is somewhere else. A data folder outside AppData is not redirected, and there the extensions install.

### 3. One taskbar button for both

Windows groups taskbar buttons by app ID, and both instances have the same one. Both windows sit under the same orange icon.

## The fix

- `Watch-ClaudeLogin.ps1` listens for a few minutes for the `claude://login/...` launch that Windows makes, and starts the extra instance with the **same link**. Electron's single-instance lock passes it to the running extra window, which completes the sign-in. Only `claude://login/` links are forwarded, and the one-time codes in them are never logged. You need this only for the first sign-in (or after you sign out).
- The data folder of profile N is `%USERPROFILE%\ClaudeProfiles\claude-N`, outside AppData.
- `Start-ClaudeSecondary.ps1` starts the instance, then gives its windows their own app ID (`ClaudeProfiles.ClaudeN`) and icon. Windows forgets this when a window closes, so the shortcut does it again at every start. The icon file is outside AppData too: the taskbar shows a blank icon for a packaged app's window when the file is in AppData.

## Requirements

- Windows 10/11
- Claude desktop installed as an **MSIX package**, from the Microsoft Store or from the MSIX installer. The app lives under `C:\Program Files\WindowsApps\Claude_...`. To check:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  If it prints a version, you are fine. `SignatureKind` is `Store` for the Microsoft Store and `Developer` for the MSIX installer: both work. If it prints nothing, this tool does not apply.
- Windows PowerShell 5.1 (built in)

## Install

1. Download or clone this repository. If you download the ZIP, the files end up in a folder named `claude-desktop-dual-account-main`.
2. Run in PowerShell, from the folder that contains `scripts`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

This sets up profile 2 and creates two shortcuts in the Start menu and on the desktop:

| Shortcut | What it does |
|---|---|
| **Claude 2** | Opens the second Claude app. Use it every day. |
| **Claude 2 - Login** | Opens the second app and the sign-in forwarder for 10 minutes. Use it only to sign in. |

For a third account, run it again with `-Number 3`: you get **Claude 3** and **Claude 3 - Login**.

| Profile | Data folder | Icon |
|---|---|---|
| 1 (your main app) | unchanged | orange |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | blue |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | green |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | purple |
| 5 and more | `%USERPROFILE%\ClaudeProfiles\claude-N` | grey |

Options: `-Number 3` for another profile, `-Name "Claude Work"` to change the shortcut name, `-DataDir "D:\Claude\work"` to use another data folder (keep it outside AppData), `-NoDesktop` for the Start menu only. The version 1 option `-ProfileName` still works but puts the data folder in AppData again: not recommended.

## Upgrade from version 1

Version 1 kept the data folder in `%LOCALAPPDATA%\Claude-Second`. To move it and stay signed in:

1. Close the second Claude window. If its icon is still in the notification area, right click it and quit.
2. Download version 2 and, from the folder that contains `scripts`, copy the profile:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   Use your own folder name if you installed with `-ProfileName`. The script copies from the real location (the package's `LocalCache` copy, when it has more files) and never deletes the old folder.
3. Install version 2. It replaces the shortcuts:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   Add the same `-Name` you used before, if any.
4. Open **Claude 2**. It is still signed in.
5. When it has worked for a few days, delete the old folder `%LOCALAPPDATA%\Claude-Second` and its copy `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`.

## First sign-in

1. In your default browser, **sign out of claude.ai** (you can sign back in afterwards).
2. Open **Claude 2 - Login**. A minimized PowerShell window starts listening, and the second Claude window opens.
3. In the **second Claude window**, click **Continue with Google** (or Apple). You can recognize it because it stays on the sign-in screen and has its own blue taskbar button.
4. In the browser, choose the account you want for the second app.
5. When the browser asks **"Open Claude?"**, confirm.
6. The second window signs in within a few seconds. The listener stops on its own after 10 minutes.

From then on, just open **Claude 2**.

## If the sign-in does not work

Look at the two logs:

- `%TEMP%\claude-secondary-login.log` should contain `Forwarded to the secondary instance: claude://login/google-auth`.
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` should contain `[oauth] obtained new token` right after.

Typical causes:

- **No "Forwarded" line:** the browser is still signed in to claude.ai (sign out and retry), or the 10 minutes of listening are over (open **Claude 2 - Login** again).
- **"Forwarded" but no token:** the link was old. The sign-in link is valid for about 30 minutes and only the latest one works: click **Continue with Google** again in the second window and redo the sign-in.

`AbortError` lines may appear in `main.log` right after the sign-in. They are harmless.

## Tips

- Always open an extra profile with its shortcut. The shortcut gives its window its own taskbar button. Opened another way, it shares the button of the main app until you open it again with the shortcut.
- If you close the second window with X, Claude keeps running in the notification area. Open **Claude 2** again to bring it back.
- To pin it to the taskbar: Start → type `Claude 2` → right click → *Pin to taskbar*. Windows does not let scripts pin items.
- The forwarder log is in `%TEMP%\claude-secondary-login.log`.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

Add `-RemoveProfile` to also delete that account's local data (close its window first). Use the same `-Number`, `-Name` and `-DataDir` you installed with.

## Limits

- Version 1 was tested on two machines with Windows 11 (one of them an Insider Preview build) and Google sign-in, both with Claude desktop installed from the MSIX installer (`SignatureKind` `Developer`, version 18.35363 on the first one). On the second machine, a fresh install that only followed this README worked.
- Version 2 was tested on one machine with Windows 11 and Claude desktop 19.9903.1 from the MSIX installer: profiles 2 to 11 with their taskbar buttons and icons, Windows-MCP in profile 2, and a signed-in profile copied to the new folder, which stayed signed in. The sign-in forwarder was not tested again with version 2: only its data folder changed.
- Cowork in an extra profile has not been tested.
- The Microsoft Store package should behave the same, but has not been tested. Apple sign-in should take the same path but has not been tested.
- An installation that is not an MSIX package is not supported.
- The main and the extra instances are independent: settings, extensions, MCP servers and Claude Code sessions are not shared.
- If Anthropic ships built-in account switching, use that instead.

## Support

If this saved you time, you can [buy me a coffee ☕](https://github.com/sponsors/MarcoDeliaBot).

## More free AI tools by the same author

- [FreeDuet](https://github.com/MarcoDeliaBot/freeduet): a free, open-source alternative to Claude Duet and OpenAI dots, a self-hosted team of AI assistants.
- [handy-llm](https://github.com/MarcoDeliaBot/handy-llm): a big model thinks, a local LLM does the work for free, the big model checks.
- [FreeLLMArena](https://github.com/MarcoDeliaBot/freellmrank): the best free AI models, ranked by real Arena votes.

## License

[MIT](LICENSE)
