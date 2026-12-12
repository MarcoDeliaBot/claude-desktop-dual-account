# Dual Claude · Claude デスクトップ版：Windows で 2 つ以上のアカウントを同時に使う

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · **日本語** · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*この翻訳は AI で作成しました。修正は pull request で歓迎します。*

Windows で、メインのアプリと同時に、**別のアカウントで 2 つ目（または 3 つ目……）の Claude デスクトップアプリ**を使えます。追加のアプリには、それぞれ専用のデータフォルダー、専用のタスク バーのボタン、専用の色のアイコンがあります。仮想マシンも、2 人目の Windows ユーザーも必要ありません。

> 非公式のコミュニティによる回避策です。Anthropic とは無関係で、Anthropic の承認も受けていません。アプリの非公開の挙動に依存しているため、Claude のアップデートで動かなくなる可能性があります。

## バージョン 2 の新機能

- **追加のアプリで拡張機能が使えます。** データフォルダーは AppData の外の `%USERPROFILE%\ClaudeProfiles\claude-2` になりました。バージョン 1 のフォルダーは AppData の中にあり、Windows-MCP や Filesystem などの拡張機能をインストールできませんでした。
- **番号付きプロファイル。** `-Number 3` で 3 つ目のアカウント、`-Number 4` で 4 つ目のアカウントを用意できます。
- **プロファイルごとに専用のタスク バーのボタンとアイコンの色**：2 は青、3 は緑、4 は紫、5 以降はグレー。メインのアプリはオレンジのアイコンのままです。
- **`Move-ClaudeProfile.ps1`** はバージョン 1 のプロファイルを新しいフォルダーにコピーするので、サインインしたままになります。[バージョン 1 からのアップデート](#upgrade)を参照してください。

## 問題

2 つ目のインスタンスを開くのは簡単で、あちこちで紹介されています：

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Claude デスクトップ版が MSIX パッケージとして（Microsoft Store または MSIX インストーラーから）インストールされている場合、そのあと 3 つの問題が起きます。

### 1. サインインできない

Google でサインインすると、ブラウザーは `claude://login/...` リンクを通じて結果をアプリに返します。

1. Windows はそのリンクを**パッケージのプロトコル登録**経由で開きます。この経路は `HKCU\Software\Classes\claude` を無視するため、レジストリを編集しても効果はありません。しかも Claude は起動のたびにこのキーを書き換えます。
2. そのため、リンクは常に `--user-data-dir` **なしで** Claude を起動し、**メイン**インスタンスに届きます。メインインスタンスはそれを破棄します。
3. さらに、ブラウザーがすでに claude.ai にサインインしていると、サインインページはアプリに何も返しません。

結果として、2 つ目のウィンドウはいつまでもサインイン画面のままになります。

### 2. 拡張機能をインストールできない

パッケージ化されたアプリが AppData に書き込むファイルを、Windows は `%LOCALAPPDATA%\Packages\Claude_...\LocalCache` の専用コピーにリダイレクトします。データフォルダーが AppData にあると、Windows-MCP や Filesystem などの拡張機能を 2 つ目のアプリにインストールできません。考えられる原因：Claude の拡張機能インストーラーは作業フォルダーの実際の場所を確認し、別の場所にあると拒否します。AppData の外のデータフォルダーはリダイレクトされないので、そこでは拡張機能をインストールできます。

### 3. タスク バーのボタンが 1 つだけ

Windows はタスク バーのボタンをアプリ ID ごとにまとめますが、2 つのインスタンスの ID は同じです。2 つのウィンドウは同じオレンジのアイコンの下にまとめられます。

## 解決方法

- `Watch-ClaudeLogin.ps1` は、Windows が行う `claude://login/...` の起動を数分間監視し、**同じリンク**で追加のインスタンスを起動します。Electron のシングルインスタンスロックがリンクを実行中のウィンドウに渡し、そこでサインインが完了します。転送されるのは `claude://login/` リンクだけで、そこに含まれるワンタイムコードがログに記録されることはありません。これが必要なのは最初のサインイン時（またはサインアウト後）だけです。
- プロファイル N のデータフォルダーは、AppData の外の `%USERPROFILE%\ClaudeProfiles\claude-N` です。
- `Start-ClaudeSecondary.ps1` はインスタンスを起動し、そのウィンドウに専用のアプリ ID（`ClaudeProfiles.ClaudeN`）とアイコンを設定します。ウィンドウを閉じると Windows はこの設定を忘れるため、ショートカットが起動のたびに設定し直します。アイコンのファイルも AppData の外に置きます。パッケージ化されたアプリのウィンドウでは、ファイルが AppData にあるとタスク バーのアイコンが空白になるためです。

## 動作要件

- Windows 10/11
- **MSIX パッケージ**としてインストールされた Claude デスクトップ版（Microsoft Store または MSIX インストーラーから）。アプリは `C:\Program Files\WindowsApps\Claude_...` にあります。確認方法：

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  バージョンが表示されれば大丈夫です。`SignatureKind` は Microsoft Store なら `Store`、MSIX インストーラーなら `Developer` で、どちらでも動作します。何も表示されない場合、このツールは使えません。
- Windows PowerShell 5.1（標準搭載）

## インストール

1. このリポジトリをダウンロードまたはクローンします。ZIP をダウンロードした場合、ファイルは `claude-desktop-dual-account-main` という名前のフォルダーに入ります。
2. `scripts` を含むフォルダーで、PowerShell から次を実行します：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

プロファイル 2 が用意され、スタート メニューとデスクトップに 2 つのショートカットが作成されます：

| ショートカット | 内容 |
|---|---|
| **Claude 2** | 2 つ目の Claude アプリを開きます。普段はこちらを使います。 |
| **Claude 2 - Login** | 2 つ目のアプリと、サインイン転送ツールを 10 分間起動します。サインインするときだけ使います。 |

3 つ目のアカウントには、`-Number 3` を付けてもう一度実行します。**Claude 3** と **Claude 3 - Login** が作成されます。

| プロファイル | データフォルダー | アイコン |
|---|---|---|
| 1（メインのアプリ） | 変更なし | オレンジ |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | 青 |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | 緑 |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | 紫 |
| 5 以降 | `%USERPROFILE%\ClaudeProfiles\claude-N` | グレー |

オプション：`-Number 3` で別のプロファイル、`-Name "Claude Work"` でショートカット名を変更、`-DataDir "D:\Claude\work"` で別のデータフォルダーを使用（AppData の外にしてください）、`-NoDesktop` でスタート メニューにのみ作成。バージョン 1 のオプション `-ProfileName` も使えますが、データフォルダーが再び AppData に置かれるため、おすすめしません。

<a id="upgrade"></a>
## バージョン 1 からのアップデート

バージョン 1 はデータフォルダーを `%LOCALAPPDATA%\Claude-Second` に置いていました。サインインしたまま移動するには：

1. 2 つ目の Claude ウィンドウを閉じます。アイコンが通知領域に残っている場合は、右クリックして終了します。
2. バージョン 2 をダウンロードし、`scripts` を含むフォルダーからプロファイルをコピーします：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   `-ProfileName` を付けてインストールした場合は、そのフォルダー名を使ってください。スクリプトは実際の場所（パッケージの `LocalCache` のコピーのほうがファイルが多い場合はそちら）からコピーし、古いフォルダーを削除することはありません。
3. バージョン 2 をインストールします。ショートカットが置き換えられます：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   以前 `-Name` を使った場合は、同じ値を付けてください。
4. **Claude 2** を開きます。サインインしたままです。
5. 数日問題なく動いたら、古いフォルダー `%LOCALAPPDATA%\Claude-Second` と、そのコピー `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second` を削除します。

## 初回サインイン

1. 既定のブラウザーで **claude.ai からサインアウト**します（後でまたサインインできます）。
2. **Claude 2 - Login** を開きます。最小化された PowerShell ウィンドウが監視を始め、2 つ目の Claude ウィンドウが開きます。
3. **2 つ目の Claude ウィンドウ**で **Google で続ける**（Continue with Google）（または Apple）をクリックします。サインイン画面のまま止まっていて、タスク バーに専用の青いボタンがあるほうがそれです。
4. ブラウザーで、2 つ目のアプリに使いたいアカウントを選びます。
5. ブラウザーに「**Claude を開きますか？**」（Open Claude?）と表示されたら、許可します。
6. 数秒以内に 2 つ目のウィンドウがサインインされます。監視は 10 分後に自動で終了します。

以降は **Claude 2** を開くだけです。

## サインインできない場合

2 つのログを確認してください：

- `%TEMP%\claude-secondary-login.log` に `Forwarded to the secondary instance: claude://login/google-auth` が含まれているはずです。
- その直後に、`%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` に `[oauth] obtained new token` が含まれているはずです。

よくある原因：

- **「Forwarded」の行がない**：ブラウザーがまだ claude.ai にサインインしている（サインアウトして再試行）、または 10 分間の監視が終わっている（**Claude 2 - Login** をもう一度開く）。
- **「Forwarded」はあるがトークンがない**：リンクが古くなっています。サインインリンクの有効期間は約 30 分で、使えるのは最新のものだけです。2 つ目のウィンドウで **Google で続ける** をもう一度クリックし、サインインをやり直してください。

サインイン直後に `main.log` に `AbortError` の行が出ることがありますが、問題ありません。

## ヒント

- 追加のプロファイルは、必ずそのショートカットから開いてください。ショートカットがウィンドウに専用のタスク バーのボタンを設定します。別の方法で開くと、ショートカットから開き直すまでメインのアプリとボタンを共有します。
- 2 つ目のウィンドウを X で閉じても、Claude は通知領域で動き続けます。**Claude 2** をもう一度開けば元に戻ります。
- タスク バーにピン留めするには：スタート → `Claude 2` と入力 → 右クリック → *タスク バーにピン留めする*（*Pin to taskbar*）。Windows ではスクリプトから項目をピン留めできません。
- 転送ツールのログは `%TEMP%\claude-secondary-login.log` にあります。

## アンインストール

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

`-RemoveProfile` を付けると、そのアカウントのローカルデータも削除されます（先にそのウィンドウを閉じてください）。インストール時と同じ `-Number`、`-Name`、`-DataDir` を指定してください。

## 制限事項

- バージョン 1 は、Windows 11 の 2 台のマシン（うち 1 台は Insider Preview ビルド）で、Google サインインを使ってテストしました。どちらも Claude デスクトップ版を MSIX インストーラーからインストールしています（`SignatureKind` は `Developer`、1 台目のバージョンは 18.35363）。2 台目では、この README の手順だけで行った新規インストールで動作しました。
- バージョン 2 は、Windows 11 と MSIX インストーラーからの Claude デスクトップ版 19.9903.1 の 1 台のマシンでテストしました：プロファイル 2〜11 とそのタスク バーのボタンとアイコン、プロファイル 2 での Windows-MCP、そして新しいフォルダーにコピーしてもサインインしたままだったプロファイル。サインイン転送ツールはバージョン 2 では再テストしていません。変わったのはデータフォルダーだけです。
- 追加のプロファイルでの Cowork は未テストです。
- Microsoft Store 版のパッケージも同じように動くはずですが、未テストです。Apple サインインも同じ経路をたどるはずですが、未テストです。
- MSIX パッケージ以外のインストールはサポートしていません。
- メインと追加のインスタンスは独立しています。設定、拡張機能、MCP サーバー、Claude Code のセッションは共有されません。
- Anthropic が公式のアカウント切り替え機能を提供したら、そちらを使ってください。

## 支援

役に立ったら、[コーヒーを一杯おごってもらえるとうれしいです ☕](https://github.com/sponsors/MarcoDeliaBot)。

## ライセンス

[MIT](LICENSE)
