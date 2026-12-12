# Dual Claude · Claude 桌面版：在 Windows 上同时使用两个或更多账号

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · **中文** · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*本文由 AI 翻译，欢迎通过 pull request 提交修正。*

在 Windows 上，与主应用同时运行**第二个（或第三个……）使用其他账号的 Claude 桌面应用**。每个额外的应用都有自己的数据文件夹、自己的任务栏按钮和自己颜色的图标。无需虚拟机，也无需第二个 Windows 用户。

> 非官方的社区解决方案，与 Anthropic 无关，也未获得 Anthropic 认可。它依赖应用未公开的行为，Claude 更新后可能失效。

## 版本 2 的新功能

- **扩展可以在额外的应用中使用。** 它的数据文件夹现在是 `%USERPROFILE%\ClaudeProfiles\claude-2`，位于 AppData 之外。版本 1 的文件夹位于 AppData 中，Windows-MCP 或 Filesystem 等扩展无法安装。
- **编号配置文件。** `-Number 3` 设置第三个账号，`-Number 4` 设置第四个，以此类推。
- **每个配置文件都有自己的任务栏按钮和图标颜色**：2 蓝色，3 绿色，4 紫色，5 及以上灰色。主应用保留橙色图标。
- **`Move-ClaudeProfile.ps1`** 会把版本 1 的配置文件复制到新文件夹，账号保持登录。参见[从版本 1 升级](#upgrade)。

## 问题所在

打开第二个实例很简单，很多地方都有介绍：

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

如果 Claude 桌面版是以 MSIX 包形式安装的（来自 Microsoft Store 或 MSIX 安装程序），接下来会出现三个问题。

### 1. 无法登录

使用 Google 登录时，浏览器会通过 `claude://login/...` 链接把结果交还给应用。

1. Windows 会通过**该包的协议注册**打开这个链接。这条路径会忽略 `HKCU\Software\Classes\claude`，所以修改注册表没有任何作用，而且 Claude 每次启动时都会重写这个键。
2. 因此，这个链接启动 Claude 时**不会**带上你的 `--user-data-dir`，于是它到达的是**主**实例，而主实例会直接丢弃它。
3. 此外，如果浏览器已经登录了 claude.ai，登录页面不会把任何内容交还给应用。

结果：第二个窗口永远停留在登录界面。

### 2. 扩展无法安装

打包应用写入 AppData 的文件会被 Windows 重定向到一个私有副本中，位于 `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`。数据文件夹位于 AppData 时，Windows-MCP 或 Filesystem 等扩展无法在第二个应用中安装。可能的原因：Claude 的扩展安装程序会检查其工作文件夹的实际位置，如果位置不符就拒绝使用。AppData 之外的数据文件夹不会被重定向，扩展可以在那里安装。

### 3. 两个应用共用一个任务栏按钮

Windows 按应用 ID 对任务栏按钮分组，而两个实例的 ID 相同。两个窗口都位于同一个橙色图标下。

## 解决方法

- `Watch-ClaudeLogin.ps1` 会在几分钟内监听 Windows 发起的 `claude://login/...` 启动，并用**同一个链接**启动额外的实例。Electron 的单实例锁会把链接交给正在运行的窗口，由它完成登录。只有 `claude://login/` 链接会被转发，其中的一次性代码绝不会写入日志。只有首次登录（或退出登录后）才需要它。
- 配置文件 N 的数据文件夹是 `%USERPROFILE%\ClaudeProfiles\claude-N`，位于 AppData 之外。
- `Start-ClaudeSecondary.ps1` 启动实例，然后为它的窗口设置自己的应用 ID（`ClaudeProfiles.ClaudeN`）和自己的图标。窗口关闭后 Windows 会忘记这些设置，所以快捷方式在每次启动时都会重新设置。图标文件也位于 AppData 之外：对于打包应用的窗口，如果图标文件位于 AppData 中，任务栏会显示空白图标。

## 系统要求

- Windows 10/11
- 以 **MSIX 包**形式安装的 Claude 桌面版，来自 Microsoft Store 或 MSIX 安装程序。应用位于 `C:\Program Files\WindowsApps\Claude_...`。检查方法：

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  如果输出了版本号，就没问题。`SignatureKind` 为 `Store` 表示来自 Microsoft Store，为 `Developer` 表示来自 MSIX 安装程序：两者都可以。如果什么都没有输出，则本工具不适用。
- Windows PowerShell 5.1（系统自带）

## 安装

1. 下载或克隆本仓库。如果下载的是 ZIP，文件会位于名为 `claude-desktop-dual-account-main` 的文件夹中。
2. 在 PowerShell 中，从包含 `scripts` 的文件夹运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

这会设置配置文件 2，并在开始菜单和桌面上创建两个快捷方式：

| 快捷方式 | 作用 |
|---|---|
| **Claude 2** | 打开第二个 Claude 应用。日常使用这个。 |
| **Claude 2 - Login** | 打开第二个应用，并运行登录转发器 10 分钟。仅在登录时使用。 |

如需第三个账号，用 `-Number 3` 再运行一次：会得到 **Claude 3** 和 **Claude 3 - Login**。

| 配置文件 | 数据文件夹 | 图标 |
|---|---|---|
| 1（你的主应用） | 不变 | 橙色 |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | 蓝色 |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | 绿色 |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | 紫色 |
| 5 及以上 | `%USERPROFILE%\ClaudeProfiles\claude-N` | 灰色 |

选项：`-Number 3` 用于其他配置文件，`-Name "Claude Work"` 用于更改快捷方式名称，`-DataDir "D:\Claude\work"` 用于使用其他数据文件夹（请放在 AppData 之外），`-NoDesktop` 只在开始菜单中创建快捷方式。版本 1 的 `-ProfileName` 选项仍然可用，但会把数据文件夹重新放回 AppData：不推荐。

<a id="upgrade"></a>
## 从版本 1 升级

版本 1 把数据文件夹放在 `%LOCALAPPDATA%\Claude-Second`。要移动它并保持登录：

1. 关闭第二个 Claude 窗口。如果它的图标仍在通知区域中，右键单击并退出。
2. 下载版本 2，然后从包含 `scripts` 的文件夹复制配置文件：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   如果安装时使用了 `-ProfileName`，请改用你的文件夹名称。脚本从实际位置复制（如果包的 `LocalCache` 副本中的文件更多，就从那里复制），并且绝不会删除旧文件夹。
3. 安装版本 2。它会替换快捷方式：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   如果之前使用过 `-Name`，请加上同样的值。
4. 打开 **Claude 2**。它仍然处于登录状态。
5. 正常使用几天后，删除旧文件夹 `%LOCALAPPDATA%\Claude-Second` 及其副本 `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`。

## 首次登录

1. 在默认浏览器中**退出 claude.ai 的登录**（之后可以再登录回来）。
2. 打开 **Claude 2 - Login**。一个最小化的 PowerShell 窗口开始监听，同时第二个 Claude 窗口打开。
3. 在**第二个 Claude 窗口**中，点击**使用 Google 继续**（Continue with Google）（或 Apple）。停留在登录界面、并且在任务栏上有自己的蓝色按钮的那个就是它。
4. 在浏览器中，选择要用于第二个应用的账号。
5. 当浏览器询问“**要打开 Claude 吗？**”（Open Claude?）时，确认即可。
6. 几秒钟内第二个窗口就会完成登录。监听器会在 10 分钟后自动停止。

此后只需打开 **Claude 2**。

## 如果登录失败

查看这两个日志：

- `%TEMP%\claude-secondary-login.log` 中应包含 `Forwarded to the secondary instance: claude://login/google-auth`。
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` 中紧接着应包含 `[oauth] obtained new token`。

常见原因：

- **没有“Forwarded”行**：浏览器仍登录着 claude.ai（退出后重试），或者 10 分钟的监听时间已过（重新打开 **Claude 2 - Login**）。
- **有“Forwarded”但没有 token**：链接已过期。登录链接的有效期约为 30 分钟，并且只有最新的那个有效：在第二个窗口中再次点击**使用 Google 继续**，重新登录。

登录后，`main.log` 中可能马上出现 `AbortError` 行，这些都无害。

## 小贴士

- 请始终通过快捷方式打开额外的配置文件。快捷方式会为其窗口设置自己的任务栏按钮。如果用其他方式打开，它会与主应用共用按钮，直到你再次通过快捷方式打开它。
- 如果用 X 关闭第二个窗口，Claude 会继续在通知区域中运行。再次打开 **Claude 2** 即可让它重新出现。
- 固定到任务栏：开始 → 输入 `Claude 2` → 右键 → *固定到任务栏*（*Pin to taskbar*）。Windows 不允许脚本固定项目。
- 转发器日志位于 `%TEMP%\claude-secondary-login.log`。

## 卸载

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

添加 `-RemoveProfile` 可同时删除该账号的本地数据（请先关闭其窗口）。请使用与安装时相同的 `-Number`、`-Name` 和 `-DataDir`。

## 局限性

- 版本 1 已在两台 Windows 11 电脑上测试（其中一台为 Insider Preview 版本），使用 Google 登录，两台都通过 MSIX 安装程序安装了 Claude 桌面版（`SignatureKind` 为 `Developer`，第一台上的版本为 18.35363）。在第二台电脑上，仅按照本 README 全新安装即可正常使用。
- 版本 2 已在一台 Windows 11 电脑上测试，Claude 桌面版 19.9903.1 来自 MSIX 安装程序：配置文件 2 到 11 及其任务栏按钮和图标、配置文件 2 中的 Windows-MCP，以及一个复制到新文件夹后仍保持登录的已登录配置文件。登录转发器未在版本 2 中重新测试：只有它的数据文件夹发生了变化。
- 尚未测试额外配置文件中的 Cowork。
- Microsoft Store 包的表现应该相同，但尚未测试。Apple 登录应该走相同的流程，但尚未测试。
- 不支持非 MSIX 包的安装方式。
- 主实例和额外实例相互独立：设置、扩展、MCP 服务器和 Claude Code 会话都不共享。
- 如果 Anthropic 推出了内置的账号切换功能，请改用它。

## 支持本项目

如果它为你节省了时间，可以[请我喝杯咖啡 ☕](https://github.com/sponsors/MarcoDeliaBot)。

## 许可证

[MIT](LICENSE)
