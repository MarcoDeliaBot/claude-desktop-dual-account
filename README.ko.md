# Claude 데스크톱: Windows에서 두 계정을 동시에 사용하기

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · **한국어**

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*이 문서는 AI로 번역되었습니다. 수정 사항은 pull request로 보내 주시면 환영합니다.*

Windows에서 기본 앱과 동시에 **다른 계정으로 두 번째 Claude 데스크톱 앱**을 실행할 수 있습니다. 가상 머신도, 두 번째 Windows 사용자도 필요 없습니다.

> 비공식 커뮤니티 해결책입니다. Anthropic과 제휴하거나 Anthropic의 승인을 받은 것이 아닙니다. 문서화되지 않은 앱 동작에 의존하므로 Claude 업데이트 후 작동하지 않을 수 있습니다.

## 문제

두 번째 인스턴스를 여는 것은 쉬운 부분이고, 여러 곳에 이미 설명되어 있습니다:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

두 번째 창은 열리지만 **로그인할 수 없습니다**. Google로 로그인하면 브라우저가 `claude://login/...` 링크를 통해 결과를 앱에 돌려줍니다. Claude 데스크톱이 MSIX 패키지로 설치된 경우(Microsoft Store 또는 MSIX 설치 프로그램):

1. Windows는 이 링크를 **패키지의 프로토콜 등록**을 통해 엽니다. 이 경로는 `HKCU\Software\Classes\claude`를 무시하므로 레지스트리를 수정해도 소용없고, 어차피 Claude가 시작할 때마다 이 키를 다시 씁니다.
2. 그래서 링크는 항상 `--user-data-dir` **없이** Claude를 시작하고 **기본** 인스턴스에 도달하며, 기본 인스턴스는 이를 버립니다.
3. 게다가 브라우저가 이미 claude.ai에 로그인되어 있으면 로그인 페이지가 앱에 아무것도 돌려주지 않습니다.

결과적으로 두 번째 창은 계속 로그인 화면에 머뭅니다.

## 해결 방법

`Watch-ClaudeLogin.ps1`은 Windows가 `claude://login/...` 링크로 Claude를 실행하는 것을 몇 분 동안 감시하다가, **같은 링크**로 보조 인스턴스를 시작합니다. Electron의 단일 인스턴스 잠금이 이 링크를 실행 중인 보조 창에 전달하고, 보조 창이 로그인을 완료합니다. `claude://login/` 링크만 전달되며, 그 안의 일회용 코드는 절대 로그에 기록되지 않습니다.

이 과정은 첫 로그인 때(또는 로그아웃한 후)에만 필요합니다. 그 후에는 계정이 자체 프로필에 로그인된 상태로 유지됩니다.

## 요구 사항

- Windows 10/11
- **MSIX 패키지**로 설치된 Claude 데스크톱(Microsoft Store 또는 MSIX 설치 프로그램). 앱은 `C:\Program Files\WindowsApps\Claude_...` 아래에 있습니다. 확인하려면:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  버전이 출력되면 문제없습니다. `SignatureKind`는 Microsoft Store 버전이면 `Store`, MSIX 설치 프로그램 버전이면 `Developer`이며 둘 다 작동합니다. 아무것도 출력되지 않으면 이 도구를 사용할 수 없습니다.
- Windows PowerShell 5.1(기본 내장)

## 설치

1. 이 저장소를 다운로드하거나 클론합니다. ZIP으로 다운로드하면 파일이 `claude-desktop-dual-account-main` 폴더에 들어갑니다.
2. `scripts`가 들어 있는 폴더에서 PowerShell로 다음을 실행합니다:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

시작 메뉴와 바탕 화면에 바로 가기 두 개가 만들어집니다:

| 바로 가기 | 기능 |
|---|---|
| **Claude 2** | 두 번째 Claude 앱을 엽니다. 평소에는 이것을 사용하세요. |
| **Claude 2 - Login** | 두 번째 앱을 열고 로그인 전달기를 10분 동안 실행합니다. 로그인할 때만 사용하세요. |

옵션: `-Name "Claude Work"`로 바로 가기 이름 변경, `-ProfileName "Claude-Work"`로 다른 데이터 폴더 사용(이름을 다르게 하면 여러 계정을 설치할 수 있습니다), `-NoDesktop`으로 시작 메뉴에만 생성.

## 첫 로그인

1. 기본 브라우저에서 **claude.ai에서 로그아웃**합니다(나중에 다시 로그인하면 됩니다).
2. **Claude 2 - Login**을 엽니다. 최소화된 PowerShell 창이 감시를 시작하고, 두 번째 Claude 창이 열립니다.
3. **두 번째 Claude 창**에서 **Google로 계속하기**(Continue with Google)(또는 Apple)를 클릭합니다. 로그인 화면에 멈춰 있는 창이 바로 그 창입니다. 작업 표시줄에서는 기본 창과 같은 아이콘 아래에 묶여 있습니다.
4. 브라우저에서 두 번째 앱에 사용할 계정을 선택합니다.
5. 브라우저에 **"Claude을(를) 여시겠습니까?"**(Open Claude?)라는 창이 뜨면 확인합니다.
6. 몇 초 안에 두 번째 창에 로그인됩니다. 감시는 10분 후 자동으로 끝납니다.

그다음부터는 **Claude 2**만 열면 됩니다.

## 로그인이 안 될 때

두 로그를 확인하세요:

- `%TEMP%\claude-secondary-login.log`에 `Forwarded to the secondary instance: claude://login/google-auth`가 있어야 합니다.
- 바로 그다음 `%LOCALAPPDATA%\Claude-Second\logs\main.log`에 `[oauth] obtained new token`이 있어야 합니다.

흔한 원인:

- **"Forwarded" 줄이 없음:** 브라우저가 아직 claude.ai에 로그인되어 있거나(로그아웃 후 다시 시도), 10분간의 감시가 끝났습니다(**Claude 2 - Login**을 다시 여세요).
- **"Forwarded"는 있는데 토큰이 없음:** 링크가 오래된 것입니다. 로그인 링크는 약 30분간 유효하고 가장 최근 링크만 작동합니다. 두 번째 창에서 **Google로 계속하기**를 다시 클릭하고 로그인을 다시 진행하세요.

로그인 직후 `main.log`에 `AbortError` 줄이 나타날 수 있지만 무해합니다.

## 팁

- 두 번째 창을 X로 닫아도 Claude는 알림 영역에서 계속 실행됩니다. **Claude 2**를 다시 열면 창이 돌아옵니다.
- 작업 표시줄에 고정하려면: 시작 → `Claude 2` 입력 → 마우스 오른쪽 클릭 → *작업 표시줄에 고정*(*Pin to taskbar*). Windows는 스크립트로 항목을 고정하는 것을 허용하지 않습니다.
- Windows가 두 창을 같은 앱으로 인식하기 때문에 작업 표시줄에서 같은 아이콘 아래에 묶입니다. 왼쪽 아래의 계정 이름으로 구분할 수 있습니다.
- 전달기 로그는 `%TEMP%\claude-secondary-login.log`에 있습니다.

## 제거

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1
```

`-RemoveProfile`을 추가하면 두 번째 계정의 로컬 데이터도 삭제됩니다(먼저 해당 창을 닫으세요). 설치할 때와 같은 `-Name` / `-ProfileName`을 사용하세요.

## 제한 사항

- Windows 11 컴퓨터 두 대(그중 한 대는 Insider Preview 빌드)에서 Google 로그인으로 테스트했으며, 두 대 모두 MSIX 설치 프로그램으로 Claude 데스크톱을 설치했습니다(`SignatureKind` `Developer`, 첫 번째 컴퓨터의 버전은 18.35363). 두 번째 컴퓨터에서는 이 README만 따라 새로 설치한 환경에서 정상 작동했습니다. Microsoft Store 패키지도 같은 방식으로 동작할 것으로 보이지만 테스트하지 않았습니다. Apple 로그인도 같은 경로를 거칠 것으로 보이지만 테스트하지 않았습니다.
- MSIX 패키지가 아닌 설치는 지원하지 않습니다.
- 기본 인스턴스와 보조 인스턴스는 서로 독립적입니다. 설정, 확장 프로그램, MCP 서버, Claude Code 세션은 공유되지 않습니다.
- Anthropic이 공식 계정 전환 기능을 내놓으면 그 기능을 사용하세요.

## 후원

시간을 아끼는 데 도움이 되었다면 [커피 한 잔 사 주세요 ☕](https://github.com/sponsors/MarcoDeliaBot).

## 라이선스

[MIT](LICENSE)
