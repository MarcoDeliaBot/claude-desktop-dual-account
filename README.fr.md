# Claude desktop : deux comptes en parallèle sous Windows

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · **Français** · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*Cette traduction a été réalisée avec l'IA. Les corrections sont les bienvenues par pull request.*

Lancez une **deuxième application Claude desktop avec un autre compte**, en même temps que votre application principale, sous Windows. Sans machine virtuelle et sans second utilisateur Windows.

> Contournement non officiel proposé par la communauté. Non affilié à Anthropic ni approuvé par Anthropic. Il repose sur un comportement non documenté de l'application et peut cesser de fonctionner après une mise à jour de Claude.

## Le problème

Ouvrir une deuxième instance est la partie facile, et c'est expliqué à de nombreux endroits :

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

La deuxième fenêtre s'ouvre, **mais impossible de s'y connecter**. Avec la connexion Google, le navigateur renvoie le résultat à l'application via un lien `claude://login/...`. Quand Claude desktop est installé sous forme de paquet MSIX (depuis le Microsoft Store ou avec l'installeur MSIX) :

1. Windows ouvre ce lien via l'**enregistrement de protocole du paquet**. Ce chemin ignore `HKCU\Software\Classes\claude` : modifier le registre ne sert donc à rien, et Claude réécrit de toute façon cette clé à chaque démarrage.
2. Le lien démarre donc toujours Claude **sans** votre `--user-data-dir` : il arrive à l'instance **principale**, qui l'ignore.
3. En plus, si votre navigateur est déjà connecté à claude.ai, la page de connexion ne renvoie rien à l'application.

Résultat : la deuxième fenêtre reste bloquée indéfiniment sur l'écran de connexion.

## La solution

`Watch-ClaudeLogin.ps1` reste à l'écoute pendant quelques minutes du lancement `claude://login/...` effectué par Windows, et démarre l'instance secondaire avec **le même lien**. Le verrou d'instance unique d'Electron le transmet à la fenêtre secondaire déjà ouverte, qui termine la connexion. Seuls les liens `claude://login/` sont transmis, et les codes à usage unique qu'ils contiennent ne sont jamais journalisés.

Vous n'en avez besoin que pour la première connexion (ou après une déconnexion). Le compte reste ensuite connecté dans son propre profil.

## Prérequis

- Windows 10/11
- Claude desktop installé sous forme de **paquet MSIX**, depuis le Microsoft Store ou avec l'installeur MSIX. L'application se trouve dans `C:\Program Files\WindowsApps\Claude_...`. Pour vérifier :

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Si une version s'affiche, c'est bon. `SignatureKind` vaut `Store` pour le Microsoft Store et `Developer` pour l'installeur MSIX : les deux fonctionnent. Si rien ne s'affiche, cet outil ne s'applique pas à votre installation.
- Windows PowerShell 5.1 (inclus)

## Installation

1. Téléchargez ou clonez ce dépôt. Si vous téléchargez le ZIP, les fichiers se retrouvent dans un dossier nommé `claude-desktop-dual-account-main`.
2. Exécutez dans PowerShell, depuis le dossier qui contient `scripts` :

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Cela crée deux raccourcis, dans le menu Démarrer et sur le Bureau :

| Raccourci | Ce qu'il fait |
|---|---|
| **Claude 2** | Ouvre la deuxième application Claude. À utiliser au quotidien. |
| **Claude 2 - Login** | Ouvre la deuxième application et le relais de connexion pendant 10 minutes. À utiliser uniquement pour se connecter. |

Options : `-Name "Claude Work"` pour changer le nom des raccourcis, `-ProfileName "Claude-Work"` pour utiliser un autre dossier de données (vous pouvez installer plusieurs comptes avec des noms différents), `-NoDesktop` pour le menu Démarrer uniquement.

## Première connexion

1. Dans votre navigateur par défaut, **déconnectez-vous de claude.ai** (vous pourrez vous reconnecter ensuite).
2. Ouvrez **Claude 2 - Login**. Une fenêtre PowerShell réduite se met à l'écoute, et la deuxième fenêtre de Claude s'ouvre.
3. Dans la **deuxième fenêtre de Claude**, cliquez sur **Continuer avec Google** (Continue with Google) ou avec Apple. Vous la reconnaissez parce qu'elle reste sur l'écran de connexion ; dans la barre des tâches, elle est regroupée sous la même icône que la fenêtre principale.
4. Dans le navigateur, choisissez le compte que vous voulez pour la deuxième application.
5. Quand le navigateur demande **« Ouvrir Claude ? »** (Open Claude?), confirmez.
6. La deuxième fenêtre se connecte en quelques secondes. L'écoute s'arrête d'elle-même au bout de 10 minutes.

Ensuite, il suffit d'ouvrir **Claude 2**.

## Si la connexion ne fonctionne pas

Consultez les deux journaux :

- `%TEMP%\claude-secondary-login.log` doit contenir `Forwarded to the secondary instance: claude://login/google-auth`.
- `%LOCALAPPDATA%\Claude-Second\logs\main.log` doit contenir `[oauth] obtained new token` juste après.

Causes fréquentes :

- **Pas de ligne « Forwarded » :** le navigateur est encore connecté à claude.ai (déconnectez-vous et réessayez), ou les 10 minutes d'écoute sont écoulées (rouvrez **Claude 2 - Login**).
- **« Forwarded » présent, mais pas de jeton :** le lien était périmé. Le lien de connexion est valable environ 30 minutes et seul le plus récent fonctionne : cliquez à nouveau sur **Continuer avec Google** dans la deuxième fenêtre et recommencez la connexion.

Des lignes `AbortError` peuvent apparaître dans `main.log` juste après la connexion. Elles sont sans conséquence.

## Astuces

- Si vous fermez la deuxième fenêtre avec le X, Claude continue de tourner dans la zone de notification. Rouvrez **Claude 2** pour la faire revenir.
- Pour l'épingler à la barre des tâches : Démarrer → tapez `Claude 2` → clic droit → *Épingler à la barre des tâches* (Pin to taskbar). Windows n'autorise pas les scripts à épingler des éléments.
- Les deux fenêtres sont regroupées sous la même icône de la barre des tâches, car Windows les considère comme la même application. Le nom du compte en bas à gauche permet de les distinguer.
- Le journal du relais se trouve dans `%TEMP%\claude-secondary-login.log`.

## Désinstallation

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1
```

Ajoutez `-RemoveProfile` pour supprimer aussi les données locales du deuxième compte (fermez d'abord sa fenêtre). Utilisez les mêmes `-Name` / `-ProfileName` qu'à l'installation.

## Limites

- Testé sur deux machines sous Windows 11 (dont une avec une build Insider Preview) et connexion Google, toutes deux avec Claude desktop installé via l'installeur MSIX (`SignatureKind` `Developer`, version 18.35363 sur la première). Sur la deuxième machine, une installation neuve faite en suivant uniquement ce README a fonctionné. Le paquet du Microsoft Store devrait se comporter de la même façon, mais n'a pas été testé. La connexion Apple devrait suivre le même chemin, mais n'a pas été testée.
- Une installation qui n'est pas un paquet MSIX n'est pas prise en charge.
- Les instances principale et secondaire sont indépendantes : paramètres, extensions, serveurs MCP et sessions Claude Code ne sont pas partagés.
- Si Anthropic propose un jour un changement de compte intégré, utilisez-le plutôt.

## Soutenir le projet

Si cet outil vous a fait gagner du temps, vous pouvez [m'offrir un café ☕](https://github.com/sponsors/MarcoDeliaBot).

## Licence

[MIT](LICENSE)
