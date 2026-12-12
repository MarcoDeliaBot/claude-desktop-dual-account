# Dual Claude · Claude desktop : deux comptes ou plus en parallèle sous Windows

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · **Français** · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*Cette traduction a été réalisée avec l'IA. Les corrections sont les bienvenues par pull request.*

Utilisez une **deuxième (ou troisième, ...) application Claude desktop avec un autre compte**, en même temps que l'application principale, sous Windows. Chaque application supplémentaire a son propre dossier de données, son propre bouton dans la barre des tâches et une icône de sa propre couleur. Sans machine virtuelle ni second utilisateur Windows.

> Contournement non officiel proposé par la communauté. Non affilié à Anthropic ni approuvé par Anthropic. Il repose sur un comportement non documenté de l'application et peut cesser de fonctionner après une mise à jour de Claude.

## Nouveautés de la version 2

- **Les extensions fonctionnent dans l'application supplémentaire.** Son dossier de données est désormais `%USERPROFILE%\ClaudeProfiles\claude-2`, hors d'AppData. Avec le dossier de la version 1, dans AppData, des extensions comme Windows-MCP ou Filesystem ne s'installaient pas.
- **Profils numérotés.** `-Number 3` prépare un troisième compte, `-Number 4` un quatrième, et ainsi de suite.
- **Bouton et couleur d'icône propres** à chaque profil : 2 bleu, 3 vert, 4 violet, 5 et plus gris. Votre application principale garde l'icône orange.
- **`Move-ClaudeProfile.ps1`** copie un profil de la version 1 dans le nouveau dossier, pour que le compte reste connecté. Voir [Mise à jour depuis la version 1](#upgrade).

## Les problèmes

Ouvrir une deuxième instance est la partie facile, et c'est expliqué à de nombreux endroits :

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Quand Claude desktop est installé sous forme de paquet MSIX (depuis le Microsoft Store ou avec l'installeur MSIX), trois choses se passent mal ensuite.

### 1. Impossible de se connecter

Avec la connexion Google, le navigateur renvoie le résultat à l'application via un lien `claude://login/...`.

1. Windows ouvre ce lien via l'**enregistrement de protocole du paquet**. Ce chemin ignore `HKCU\Software\Classes\claude` : modifier le registre ne sert donc à rien, et Claude réécrit de toute façon cette clé à chaque démarrage.
2. Le lien démarre donc toujours Claude **sans** votre `--user-data-dir` : il arrive à l'instance **principale**, qui l'ignore.
3. En plus, si votre navigateur est déjà connecté à claude.ai, la page de connexion ne renvoie rien à l'application.

Résultat : la deuxième fenêtre reste bloquée indéfiniment sur l'écran de connexion.

### 2. Les extensions ne s'installent pas

Windows redirige les fichiers qu'une application empaquetée écrit dans AppData vers une copie privée, dans `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`. Avec le dossier de données dans AppData, des extensions comme Windows-MCP ou Filesystem ne s'installent pas dans la deuxième application. La cause probable : l'installeur d'extensions de Claude vérifie l'emplacement réel de son dossier de travail et le refuse s'il se trouve ailleurs. Un dossier de données hors d'AppData n'est pas redirigé, et là les extensions s'installent.

### 3. Un seul bouton pour les deux

Windows regroupe les boutons de la barre des tâches par identifiant d'application, et les deux instances ont le même. Les deux fenêtres se retrouvent sous la même icône orange.

## La solution

- `Watch-ClaudeLogin.ps1` reste à l'écoute pendant quelques minutes du lancement `claude://login/...` effectué par Windows, et démarre l'instance supplémentaire avec **le même lien**. Le verrou d'instance unique d'Electron le transmet à la fenêtre déjà ouverte, qui termine la connexion. Seuls les liens `claude://login/` sont transmis, et les codes à usage unique qu'ils contiennent ne sont jamais journalisés. Vous n'en avez besoin que pour la première connexion (ou après une déconnexion).
- Le dossier de données du profil N est `%USERPROFILE%\ClaudeProfiles\claude-N`, hors d'AppData.
- `Start-ClaudeSecondary.ps1` démarre l'instance, puis donne à ses fenêtres leur propre identifiant d'application (`ClaudeProfiles.ClaudeN`) et leur propre icône. Windows l'oublie quand une fenêtre se ferme, c'est pourquoi le raccourci le réapplique à chaque démarrage. Le fichier de l'icône est lui aussi hors d'AppData : pour les fenêtres d'une application empaquetée, la barre des tâches affiche une icône vide si le fichier est dans AppData.

## Prérequis

- Windows 10/11
- Claude desktop installé sous forme de **paquet MSIX**, depuis le Microsoft Store ou avec l'installeur MSIX. L'application se trouve dans `C:\Program Files\WindowsApps\Claude_...`. Pour vérifier :

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Si une version s'affiche, c'est bon. `SignatureKind` vaut `Store` pour le Microsoft Store et `Developer` pour l'installeur MSIX : les deux fonctionnent. Si rien ne s'affiche, cet outil ne vous concerne pas.
- Windows PowerShell 5.1 (intégré)

## Installation

1. Téléchargez ou clonez ce dépôt. Si vous téléchargez le ZIP, les fichiers se retrouvent dans un dossier nommé `claude-desktop-dual-account-main`.
2. Exécutez dans PowerShell, depuis le dossier qui contient `scripts` :

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Cela prépare le profil 2 et crée deux raccourcis, dans le menu Démarrer et sur le Bureau :

| Raccourci | Ce qu'il fait |
|---|---|
| **Claude 2** | Ouvre la deuxième application Claude. À utiliser au quotidien. |
| **Claude 2 - Login** | Ouvre la deuxième application et le relais de connexion pendant 10 minutes. À utiliser uniquement pour se connecter. |

Pour un troisième compte, relancez-le avec `-Number 3` : vous obtenez **Claude 3** et **Claude 3 - Login**.

| Profil | Dossier de données | Icône |
|---|---|---|
| 1 (votre application principale) | inchangé | orange |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | bleue |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | verte |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | violette |
| 5 et plus | `%USERPROFILE%\ClaudeProfiles\claude-N` | grise |

Options : `-Number 3` pour un autre profil, `-Name "Claude Work"` pour changer le nom des raccourcis, `-DataDir "D:\Claude\work"` pour utiliser un autre dossier de données (gardez-le hors d'AppData), `-NoDesktop` pour le menu Démarrer uniquement. L'option `-ProfileName` de la version 1 fonctionne encore, mais remet le dossier de données dans AppData : déconseillé.

<a id="upgrade"></a>
## Mise à jour depuis la version 1

La version 1 gardait le dossier de données dans `%LOCALAPPDATA%\Claude-Second`. Pour le déplacer sans perdre la connexion :

1. Fermez la deuxième fenêtre de Claude. Si son icône est encore dans la zone de notification, clic droit et quitter.
2. Téléchargez la version 2 et, depuis le dossier qui contient `scripts`, copiez le profil :

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   Utilisez le nom de votre dossier si vous aviez installé avec `-ProfileName`. Le script copie depuis l'emplacement réel (la copie `LocalCache` du paquet, quand elle contient plus de fichiers) et ne supprime jamais l'ancien dossier.
3. Installez la version 2. Elle remplace les raccourcis :

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   Ajoutez le même `-Name` qu'avant, si vous en aviez utilisé un.
4. Ouvrez **Claude 2**. Il est toujours connecté.
5. Quand tout fonctionne depuis quelques jours, supprimez l'ancien dossier `%LOCALAPPDATA%\Claude-Second` et sa copie `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`.

## Première connexion

1. Dans votre navigateur par défaut, **déconnectez-vous de claude.ai** (vous pourrez vous reconnecter ensuite).
2. Ouvrez **Claude 2 - Login**. Une fenêtre PowerShell réduite se met à l'écoute, et la deuxième fenêtre de Claude s'ouvre.
3. Dans la **deuxième fenêtre de Claude**, cliquez sur **Continuer avec Google** (Continue with Google) ou avec Apple. Vous la reconnaissez parce qu'elle reste sur l'écran de connexion et qu'elle a son propre bouton bleu dans la barre des tâches.
4. Dans le navigateur, choisissez le compte que vous voulez pour la deuxième application.
5. Quand le navigateur demande **« Ouvrir Claude ? »** (Open Claude?), confirmez.
6. La deuxième fenêtre se connecte en quelques secondes. L'écoute s'arrête d'elle-même au bout de 10 minutes.

Ensuite, il suffit d'ouvrir **Claude 2**.

## Si la connexion ne fonctionne pas

Consultez les deux journaux :

- `%TEMP%\claude-secondary-login.log` doit contenir `Forwarded to the secondary instance: claude://login/google-auth`.
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` doit contenir `[oauth] obtained new token` juste après.

Causes fréquentes :

- **Pas de ligne « Forwarded » :** le navigateur est encore connecté à claude.ai (déconnectez-vous et réessayez), ou les 10 minutes d'écoute sont écoulées (rouvrez **Claude 2 - Login**).
- **« Forwarded » présent, mais pas de jeton :** le lien était périmé. Le lien de connexion est valable environ 30 minutes et seul le plus récent fonctionne : cliquez à nouveau sur **Continuer avec Google** dans la deuxième fenêtre et recommencez la connexion.

Des lignes `AbortError` peuvent apparaître dans `main.log` juste après la connexion. Elles sont sans conséquence.

## Astuces

- Ouvrez toujours un profil supplémentaire avec son raccourci. Le raccourci donne à sa fenêtre son propre bouton dans la barre des tâches. Ouverte autrement, elle partage le bouton de l'application principale jusqu'à ce que vous la rouvriez avec le raccourci.
- Si vous fermez la deuxième fenêtre avec le X, Claude continue de tourner dans la zone de notification. Rouvrez **Claude 2** pour la faire revenir.
- Pour l'épingler à la barre des tâches : Démarrer → tapez `Claude 2` → clic droit → *Épingler à la barre des tâches* (Pin to taskbar). Windows n'autorise pas les scripts à épingler des éléments.
- Le journal du relais se trouve dans `%TEMP%\claude-secondary-login.log`.

## Désinstallation

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

Ajoutez `-RemoveProfile` pour supprimer aussi les données locales de ce compte (fermez d'abord sa fenêtre). Utilisez les mêmes `-Number`, `-Name` et `-DataDir` qu'à l'installation.

## Limites

- La version 1 a été testée sur deux machines sous Windows 11 (dont une avec une build Insider Preview) et connexion Google, toutes deux avec Claude desktop installé via l'installeur MSIX (`SignatureKind` `Developer`, version 18.35363 sur la première). Sur la deuxième machine, une installation neuve faite en suivant uniquement ce README a fonctionné.
- La version 2 a été testée sur une machine sous Windows 11 avec Claude desktop 19.9903.1 installé via l'installeur MSIX : profils 2 à 11 avec leurs boutons et leurs icônes, Windows-MCP dans le profil 2, et un profil connecté copié dans le nouveau dossier, qui est resté connecté. Le relais de connexion n'a pas été retesté avec la version 2 : seul son dossier de données a changé.
- Cowork dans un profil supplémentaire n'a pas été testé.
- Le paquet du Microsoft Store devrait se comporter de la même façon, mais n'a pas été testé. La connexion Apple devrait suivre le même chemin, mais n'a pas été testée.
- Une installation qui n'est pas un paquet MSIX n'est pas prise en charge.
- L'instance principale et les instances supplémentaires sont indépendantes : paramètres, extensions, serveurs MCP et sessions Claude Code ne sont pas partagés.
- Si Anthropic propose un jour un changement de compte intégré, utilisez-le plutôt.

## Soutenir le projet

Si cet outil vous a fait gagner du temps, vous pouvez [m'offrir un café ☕](https://github.com/sponsors/MarcoDeliaBot).

## Licence

[MIT](LICENSE)
