# Claude 桌面版：在 Windows 上同时使用两个账号

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · **中文** · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*本文由 AI 翻译，欢迎通过 pull request 提交修正。*

在 Windows 上，与主应用同时运行**第二个使用不同账号的 Claude 桌面应用**。无需虚拟机，也无需第二个 Windows 用户。

> 非官方的社区解决方案，与 Anthropic 无关，也未获得 Anthropic 认可。它依赖应用未公开的行为，Claude 更新后可能失效。

## 问题所在

打开第二个实例很简单，很多地方都有介绍：

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

第二个窗口会打开，**但你无法登录**。使用 Google 登录时，浏览器会通过 `claude://login/...` 链接把结果交还给应用。如果 Claude 桌面版是以 MSIX 包形式安装的（来自 Microsoft Store 或 MSIX 安装程序）：

1. Windows 会通过**该包的协议注册**打开这个链接。这条路径会忽略 `HKCU\Software\Classes\claude`，所以修改注册表没有任何作用，而且 Claude 每次启动时都会重写这个键。
2. 因此，这个链接启动 Claude 时**不会**带上你的 `--user-data-dir`，于是它到达的是**主**实例，而主实例会直接丢弃它。
3. 此外，如果浏览器已经登录了 claude.ai，登录页面不会把任何内容交还给应用。

结果：第二个窗口永远停留在登录界面。

## 解决方法

`Watch-ClaudeLogin.ps1` 会在几分钟内监听 Windows 发起的 `claude://login/...` 启动，并用**同一个链接**启动第二个实例。Electron 的单实例锁会把链接交给正在运行的第二个窗口，由它完成登录。只有 `claude://login/` 链接会被转发，其中的一次性代码绝不会写入日志。

只有首次登录（或退出登录后）才需要它。之后该账号会在自己的配置文件中保持登录状态。

## 系统要求

- Windows 10/11
- 以 **MSIX 包**形式安装的 Claude 桌面版，来自 Microsoft Store 或 MSIX 安装程序。应用位于 `C:\Program Files\WindowsApps\Claude_...` 下。检查方法：

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  如果输出了版本号，就没问题。`SignatureKind` 为 `Store` 表示 Microsoft Store 版本，为 `Developer` 表示 MSIX 安装程序版本：两者都可以。如果什么都没输出，则本工具不适用。
- Windows PowerShell 5.1（系统自带）

## 安装

1. 下载或克隆本仓库。如果下载的是 ZIP，文件会位于名为 `claude-desktop-dual-account-main` 的文件夹中。
2. 在 PowerShell 中，从包含 `scripts` 的文件夹运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

这会在开始菜单和桌面上创建两个快捷方式：

| 快捷方式 | 作用 |
|---|---|
| **Claude 2** | 打开第二个 Claude 应用。日常使用这个。 |
| **Claude 2 - Login** | 打开第二个应用，并运行登录转发器 10 分钟。仅在登录时使用。 |

选项：`-Name "Claude Work"` 用于更改快捷方式名称，`-ProfileName "Claude-Work"` 用于使用其他数据文件夹（用不同名称可以安装多个账号），`-NoDesktop` 只在开始菜单中创建快捷方式。

## 首次登录

1. 在默认浏览器中**退出 claude.ai 的登录**（之后可以再登录回来）。
2. 打开 **Claude 2 - Login**。一个最小化的 PowerShell 窗口开始监听，同时第二个 Claude 窗口打开。
3. 在**第二个 Claude 窗口**中，点击**使用 Google 继续**（Continue with Google）（或 Apple）。停留在登录界面的那个就是它；在任务栏上，它和主窗口位于同一个图标下。
4. 在浏览器中，选择要用于第二个应用的账号。
5. 当浏览器询问“**要打开 Claude 吗？**”（Open Claude?）时，确认即可。
6. 几秒钟内第二个窗口就会完成登录。监听器会在 10 分钟后自动停止。

此后只需打开 **Claude 2**。

## 如果登录失败

查看这两个日志：

- `%TEMP%\claude-secondary-login.log` 中应包含 `Forwarded to the secondary instance: claude://login/google-auth`。
- `%LOCALAPPDATA%\Claude-Second\logs\main.log` 中紧接着应包含 `[oauth] obtained new token`。

常见原因：

- **没有“Forwarded”行**：浏览器仍登录着 claude.ai（退出后重试），或者 10 分钟的监听时间已过（重新打开 **Claude 2 - Login**）。
- **有“Forwarded”但没有 token**：链接已过期。登录链接的有效期约为 30 分钟，并且只有最新的那个有效：在第二个窗口中再次点击**使用 Google 继续**，重新登录。

登录后，`main.log` 中可能马上出现 `AbortError` 行，这些都无害。

## 小贴士

- 如果用 X 关闭第二个窗口，Claude 会继续在通知区域中运行。再次打开 **Claude 2** 即可让它重新出现。
- 固定到任务栏：开始 → 输入 `Claude 2` → 右键 → *固定到任务栏*（*Pin to taskbar*）。Windows 不允许脚本固定项目。
- 两个窗口会归在任务栏的同一个图标下，因为 Windows 把它们视为同一个应用。可以通过左下角的账号名称区分它们。
- 转发器日志位于 `%TEMP%\claude-secondary-login.log`。

## 卸载

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1
```

添加 `-RemoveProfile` 可同时删除第二个账号的本地数据（请先关闭其窗口）。请使用与安装时相同的 `-Name` / `-ProfileName`。

## 局限性

- 已在两台 Windows 11 电脑上测试（其中一台为 Insider Preview 版本），使用 Google 登录，两台都通过 MSIX 安装程序安装了 Claude 桌面版（`SignatureKind` 为 `Developer`，第一台上的版本为 18.35363）。在第二台电脑上，仅按照本 README 全新安装即可正常使用。Microsoft Store 包的表现应该相同，但尚未测试。Apple 登录应该走相同的流程，但尚未测试。
- 不支持非 MSIX 包的安装方式。
- 主实例和第二实例相互独立：设置、扩展、MCP 服务器和 Claude Code 会话都不共享。
- 如果 Anthropic 推出了内置的账号切换功能，请改用它。

## 支持本项目

如果它为你节省了时间，可以[请我喝杯咖啡 ☕](https://github.com/sponsors/MarcoDeliaBot)。

## 许可证

[MIT](LICENSE)
