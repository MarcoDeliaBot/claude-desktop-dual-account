# Claude desktop: two accounts side by side on Windows

**English** · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

Run a **second Claude desktop app with a different account**, at the same time as your main one, on Windows. No virtual machine, no second Windows user.

> Unofficial community workaround. Not affiliated with or endorsed by Anthropic. It relies on undocumented app behavior and may stop working after a Claude update.

## The problem

Opening a second instance is the easy part, and it is documented in many places:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

The second window opens, **but you cannot sign in to it**. With Google sign-in, the browser hands the result back to the app through a `claude://login/...` link. When Claude desktop is installed as an MSIX package (from the Microsoft Store or from the MSIX installer):

1. Windows opens that link through the **package's protocol registration**. That path ignores `HKCU\Software\Classes\claude`, so editing the registry does nothing, and Claude rewrites that key at every start anyway.
2. The link therefore always starts Claude **without** your `--user-data-dir`, so it reaches the **main** instance, which discards it.
3. On top of that, if your browser is already signed in to claude.ai, the sign-in page does not hand anything back to the app.

The result: the second window stays on the sign-in screen forever.

## The fix

`Watch-ClaudeLogin.ps1` listens for a few minutes for the `claude://login/...` launch that Windows makes, and starts the secondary instance with the **same link**. Electron's single-instance lock passes it to the running secondary window, which completes the sign-in. Only `claude://login/` links are forwarded, and the one-time codes in them are never logged.

You need this only for the first sign-in (or after you sign out). The account then stays signed in in its own profile.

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

This creates two shortcuts in the Start menu and on the desktop:

| Shortcut | What it does |
|---|---|
| **Claude 2** | Opens the second Claude app. Use it every day. |
| **Claude 2 - Login** | Opens the second app and the sign-in forwarder for 10 minutes. Use it only to sign in. |

Options: `-Name "Claude Work"` to change the shortcut name, `-ProfileName "Claude-Work"` to use another data folder (you can install several accounts with different names), `-NoDesktop` for the Start menu only.

## First sign-in

1. In your default browser, **sign out of claude.ai** (you can sign back in afterwards).
2. Open **Claude 2 - Login**. A minimized PowerShell window starts listening, and the second Claude window opens.
3. In the **second Claude window**, click **Continue with Google** (or Apple). You can recognize it because it stays on the sign-in screen; on the taskbar it sits under the same icon as the main one.
4. In the browser, choose the account you want for the second app.
5. When the browser asks **"Open Claude?"**, confirm.
6. The second window signs in within a few seconds. The listener stops on its own after 10 minutes.

From then on, just open **Claude 2**.

## If the sign-in does not work

Look at the two logs:

- `%TEMP%\claude-secondary-login.log` should contain `Forwarded to the secondary instance: claude://login/google-auth`.
- `%LOCALAPPDATA%\Claude-Second\logs\main.log` should contain `[oauth] obtained new token` right after.

Typical causes:

- **No "Forwarded" line:** the browser is still signed in to claude.ai (sign out and retry), or the 10 minutes of listening are over (open **Claude 2 - Login** again).
- **"Forwarded" but no token:** the link was old. The sign-in link is valid for about 30 minutes and only the latest one works: click **Continue with Google** again in the second window and redo the sign-in.

`AbortError` lines may appear in `main.log` right after the sign-in. They are harmless.

## Tips

- If you close the second window with X, Claude keeps running in the notification area. Open **Claude 2** again to bring it back.
- To pin it to the taskbar: Start → type `Claude 2` → right click → *Pin to taskbar*. Windows does not let scripts pin items.
- Both windows group under the same taskbar icon, because Windows sees them as the same app. The account name in the bottom left tells them apart.
- The forwarder log is in `%TEMP%\claude-secondary-login.log`.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1
```

Add `-RemoveProfile` to also delete the second account's local data (close its window first). Use the same `-Name` / `-ProfileName` you installed with.

## Limits

- Tested on two machines with Windows 11 (one of them an Insider Preview build) and Google sign-in, both with Claude desktop installed from the MSIX installer (`SignatureKind` `Developer`, version 18.35363 on the first one). On the second machine, a fresh install that only followed this README worked. The Microsoft Store package should behave the same, but has not been tested. Apple sign-in should take the same path but has not been tested.
- An installation that is not an MSIX package is not supported.
- The main and the secondary instance are independent: settings, extensions, MCP servers and Claude Code sessions are not shared.
- If Anthropic ships built-in account switching, use that instead.

## Support

If this saved you time, you can [buy me a coffee ☕](https://github.com/sponsors/MarcoDeliaBot).

## License

[MIT](LICENSE)
