# Claude デスクトップ版：Windows で 2 つのアカウントを同時に使う

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · **日本語** · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*この翻訳は AI で作成しました。修正は pull request で歓迎します。*

Windows で、メインのアプリと同時に**別のアカウントで 2 つ目の Claude デスクトップアプリ**を動かせます。仮想マシンも、2 つ目の Windows ユーザーも不要です。

> 非公式のコミュニティによる回避策です。Anthropic とは無関係で、Anthropic の承認も受けていません。アプリの非公開の挙動に依存しているため、Claude のアップデートで動かなくなる可能性があります。

## 問題

2 つ目のインスタンスを開くのは簡単で、あちこちで紹介されています：

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

2 つ目のウィンドウは開きますが、**サインインできません**。Google でサインインすると、ブラウザーは `claude://login/...` リンクを通じて結果をアプリに返します。Claude デスクトップ版が MSIX パッケージとして（Microsoft Store または MSIX インストーラーから）インストールされている場合：

1. Windows はそのリンクを**パッケージのプロトコル登録**経由で開きます。この経路は `HKCU\Software\Classes\claude` を無視するため、レジストリを編集しても効果はありません。しかも Claude は起動のたびにこのキーを書き換えます。
2. そのため、リンクは常に `--user-data-dir` **なしで** Claude を起動し、**メイン**インスタンスに届きます。メインインスタンスはそれを破棄します。
3. さらに、ブラウザーがすでに claude.ai にサインインしていると、サインインページはアプリに何も返しません。

結果として、2 つ目のウィンドウはいつまでもサインイン画面のままになります。

## 解決方法

`Watch-ClaudeLogin.ps1` は、Windows が行う `claude://login/...` の起動を数分間監視し、**同じリンク**でセカンダリインスタンスを起動します。Electron のシングルインスタンスロックがリンクを実行中のセカンダリウィンドウに渡し、そこでサインインが完了します。転送されるのは `claude://login/` リンクだけで、そこに含まれるワンタイムコードがログに記録されることはありません。

これが必要なのは最初のサインイン時（またはサインアウト後）だけです。その後、アカウントは専用のプロファイル内でサインインしたままになります。

## 動作要件

- Windows 10/11
- **MSIX パッケージ**としてインストールされた Claude デスクトップ版（Microsoft Store または MSIX インストーラーから）。アプリは `C:\Program Files\WindowsApps\Claude_...` にあります。確認方法：

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  バージョンが表示されれば問題ありません。`SignatureKind` は Microsoft Store 版なら `Store`、MSIX インストーラー版なら `Developer` で、どちらでも動作します。何も表示されない場合、このツールは使えません。
- Windows PowerShell 5.1（標準搭載）

## インストール

1. このリポジトリをダウンロードまたはクローンします。ZIP をダウンロードした場合、ファイルは `claude-desktop-dual-account-main` という名前のフォルダーに入ります。
2. `scripts` を含むフォルダーで、PowerShell から次を実行します：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

スタート メニューとデスクトップに 2 つのショートカットが作成されます：

| ショートカット | 内容 |
|---|---|
| **Claude 2** | 2 つ目の Claude アプリを開きます。普段はこちらを使います。 |
| **Claude 2 - Login** | 2 つ目のアプリと、サインイン転送ツールを 10 分間起動します。サインインするときだけ使います。 |

オプション：`-Name "Claude Work"` でショートカット名を変更、`-ProfileName "Claude-Work"` で別のデータフォルダーを使用（名前を変えれば複数のアカウントをインストールできます）、`-NoDesktop` でスタート メニューにのみ作成。

## 初回サインイン

1. 既定のブラウザーで **claude.ai からサインアウト**します（後でまたサインインできます）。
2. **Claude 2 - Login** を開きます。最小化された PowerShell ウィンドウが監視を始め、2 つ目の Claude ウィンドウが開きます。
3. **2 つ目の Claude ウィンドウ**で **Google で続ける**（Continue with Google）（または Apple）をクリックします。サインイン画面のまま止まっているほうがそれです。タスク バーではメインと同じアイコンの下にまとまっています。
4. ブラウザーで、2 つ目のアプリに使いたいアカウントを選びます。
5. ブラウザーに「**Claude を開きますか？**」（Open Claude?）と表示されたら、許可します。
6. 数秒以内に 2 つ目のウィンドウがサインインされます。監視は 10 分後に自動で終了します。

以降は **Claude 2** を開くだけです。

## サインインできない場合

2 つのログを確認してください：

- `%TEMP%\claude-secondary-login.log` に `Forwarded to the secondary instance: claude://login/google-auth` が含まれているはずです。
- その直後に、`%LOCALAPPDATA%\Claude-Second\logs\main.log` に `[oauth] obtained new token` が含まれているはずです。

よくある原因：

- **「Forwarded」の行がない**：ブラウザーがまだ claude.ai にサインインしている（サインアウトして再試行）、または 10 分間の監視が終わっている（**Claude 2 - Login** をもう一度開く）。
- **「Forwarded」はあるがトークンがない**：リンクが古くなっています。サインインリンクの有効期間は約 30 分で、使えるのは最新のものだけです。2 つ目のウィンドウで **Google で続ける** をもう一度クリックし、サインインをやり直してください。

サインイン直後に `main.log` に `AbortError` の行が出ることがありますが、問題ありません。

## ヒント

- 2 つ目のウィンドウを X で閉じても、Claude は通知領域で動き続けます。**Claude 2** をもう一度開けば元に戻ります。
- タスク バーにピン留めするには：スタート → `Claude 2` と入力 → 右クリック → *タスク バーにピン留めする*（*Pin to taskbar*）。Windows ではスクリプトから項目をピン留めできません。
- Windows からは同じアプリに見えるため、2 つのウィンドウはタスク バーの同じアイコンにまとめられます。左下のアカウント名で見分けられます。
- 転送ツールのログは `%TEMP%\claude-secondary-login.log` にあります。

## アンインストール

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1
```

`-RemoveProfile` を付けると、2 つ目のアカウントのローカルデータも削除されます（先にそのウィンドウを閉じてください）。インストール時と同じ `-Name` / `-ProfileName` を指定してください。

## 制限事項

- Windows 11 の 2 台のマシン（うち 1 台は Insider Preview ビルド）で、Google サインインを使ってテストしました。どちらも Claude デスクトップ版を MSIX インストーラーからインストールしています（`SignatureKind` は `Developer`、1 台目のバージョンは 18.35363）。2 台目では、この README の手順だけで行った新規インストールで動作しました。Microsoft Store 版のパッケージも同じように動くはずですが、未テストです。Apple サインインも同じ経路をたどるはずですが、未テストです。
- MSIX パッケージ以外のインストールはサポートしていません。
- メインとセカンダリのインスタンスは独立しています。設定、拡張機能、MCP サーバー、Claude Code のセッションは共有されません。
- Anthropic が公式のアカウント切り替え機能を提供したら、そちらを使ってください。

## 支援

役に立ったら、[コーヒーを一杯おごってもらえるとうれしいです ☕](https://github.com/sponsors/MarcoDeliaBot)。

## ライセンス

[MIT](LICENSE)
