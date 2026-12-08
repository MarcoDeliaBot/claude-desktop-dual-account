# Claude desktop: two accounts side by side on Windows

[Italiano](README.it.md)

Run a **second Claude desktop app with a different account**, at the same time as your main one, on Windows. No virtual machine, no second Windows user.

> Unofficial community workaround. Not affiliated with or endorsed by Anthropic. It relies on undocumented app behavior and may stop working after a Claude update.

## The problem

Opening a second instance is the easy part, and it is documented in many places:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

The second window opens, **but you cannot sign in to it**. With Google sign-in, the browser hands the result back to the app through a `claude://login/...` link. On the Microsoft Store (MSIX) build of Claude desktop:

1. Windows opens that link through the **package's protocol registration**. That path ignores `HKCU\Software\Classes\claude`, so editing the registry does nothing, and Claude rewrites that key at every start anyway.
2. The link therefore always starts Claude **without** your `--user-data-dir`, so it reaches the **main** instance, which discards it.
3. On top of that, if your browser is already signed in to claude.ai, the sign-in page does not hand anything back to the app.

The result: the second window stays on the sign-in screen forever.

## The fix

`Watch-ClaudeLogin.ps1` listens for a few minutes for the `claude://login/...` launch that Windows makes, and starts the secondary instance with the **same link**. Electron's single-instance lock passes it to the running secondary window, which completes the sign-in. Only `claude://login/` links are forwarded, and the one-time codes in them are never logged.

You need this only for the first sign-in (or after you sign out). The account then stays signed in in its own profile.

## Requirements

- Windows 10/11
- Claude desktop installed from the **Microsoft Store / MSIX installer** (the app lives under `C:\Program Files\WindowsApps\Claude_...`)
- Windows PowerShell 5.1 (built in)

## Install

1. Download or clone this repository.
2. Run in PowerShell, from the repository folder:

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
3. In the **second Claude window**, click **Continue with Google** (or Apple).
4. In the browser, choose the account you want for the second app.
5. When the browser asks **"Open Claude?"**, confirm.
6. The second window signs in within a few seconds. The listener stops on its own after 10 minutes.

From then on, just open **Claude 2**.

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

- Tested on two machines with Windows 11 (one of them an Insider Preview build), Claude desktop from the Microsoft Store (18.35363 on the first one), Google sign-in. On the second machine, a fresh install that only followed this README worked. Apple sign-in should take the same path but has not been tested.
- The non-Store installer (if you have one) has not been tested.
- The main and the secondary instance are independent: settings, extensions, MCP servers and Claude Code sessions are not shared.
- If Anthropic ships built-in account switching, use that instead.

## License

[MIT](LICENSE)
