# Dual Claude · Claude desktop: dos o más cuentas a la vez en Windows

[English](README.md) · [Italiano](README.it.md) · **Español** · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*Esta traducción se hizo con IA. Si ves algún error, las correcciones son bienvenidas mediante pull request.*

Usa una **segunda (o tercera, ...) app de Claude desktop con otra cuenta**, a la vez que la principal, en Windows. Cada app adicional tiene su propia carpeta de datos, su propio botón en la barra de tareas y un icono de su propio color. Sin máquina virtual y sin un segundo usuario de Windows.

> Solución no oficial de la comunidad. No está afiliada a Anthropic ni cuenta con su respaldo. Depende de un comportamiento no documentado de la app y puede dejar de funcionar tras una actualización de Claude.

## Novedades de la versión 2

- **Las extensiones funcionan en la app adicional.** Su carpeta de datos ahora es `%USERPROFILE%\ClaudeProfiles\claude-2`, fuera de AppData. Con la carpeta de la versión 1, dentro de AppData, extensiones como Windows-MCP o Filesystem no se instalaban.
- **Perfiles numerados.** `-Number 3` prepara una tercera cuenta, `-Number 4` una cuarta, y así sucesivamente.
- **Botón y color de icono propios** para cada perfil: 2 azul, 3 verde, 4 morado, del 5 en adelante gris. Tu app principal mantiene el icono naranja.
- **`Move-ClaudeProfile.ps1`** copia un perfil de la versión 1 a la nueva carpeta, así la cuenta sigue con la sesión iniciada. Consulta [Actualizar desde la versión 1](#upgrade).

## Los problemas

Abrir una segunda instancia es lo fácil, y está explicado en muchos sitios:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Cuando Claude desktop está instalado como paquete MSIX (desde Microsoft Store o con el instalador MSIX), después fallan tres cosas.

### 1. No puedes iniciar sesión

Con el inicio de sesión de Google, el navegador devuelve el resultado a la app mediante un enlace `claude://login/...`.

1. Windows abre ese enlace a través del **registro de protocolo del paquete**. Esa vía ignora `HKCU\Software\Classes\claude`, así que editar el registro no sirve de nada, y además Claude reescribe esa clave cada vez que arranca.
2. Por eso el enlace siempre inicia Claude **sin** tu `--user-data-dir`, llega a la instancia **principal** y esta lo descarta.
3. Encima, si tu navegador ya tiene la sesión iniciada en claude.ai, la página de inicio de sesión no devuelve nada a la app.

Resultado: la segunda ventana se queda para siempre en la pantalla de inicio de sesión.

### 2. Las extensiones no se instalan

Windows desvía los archivos que una app empaquetada escribe en AppData a una copia privada, en `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`. Con la carpeta de datos en AppData, extensiones como Windows-MCP o Filesystem no se instalan en la segunda app. La causa probable: el instalador de extensiones de Claude comprueba dónde está realmente su carpeta de trabajo y la rechaza si está en otro sitio. Una carpeta de datos fuera de AppData no se desvía, y ahí las extensiones se instalan.

### 3. Un solo botón para las dos

Windows agrupa los botones de la barra de tareas por identificador de app, y las dos instancias tienen el mismo. Las dos ventanas quedan bajo el mismo icono naranja.

## La solución

- `Watch-ClaudeLogin.ps1` se queda escuchando unos minutos a que Windows lance Claude con el enlace `claude://login/...`, e inicia la instancia adicional con **el mismo enlace**. El bloqueo de instancia única de Electron se lo pasa a la ventana que ya está abierta, y esta completa el inicio de sesión. Solo se reenvían los enlaces `claude://login/`, y los códigos de un solo uso que contienen nunca se escriben en el log. Solo lo necesitas para el primer inicio de sesión (o después de cerrar sesión).
- La carpeta de datos del perfil N es `%USERPROFILE%\ClaudeProfiles\claude-N`, fuera de AppData.
- `Start-ClaudeSecondary.ps1` inicia la instancia y luego da a sus ventanas su propio identificador de app (`ClaudeProfiles.ClaudeN`) y su propio icono. Windows lo olvida cuando una ventana se cierra, así que el acceso directo lo vuelve a aplicar en cada inicio. El archivo del icono también está fuera de AppData: para las ventanas de una app empaquetada, la barra de tareas muestra un icono en blanco si el archivo está en AppData.

## Requisitos

- Windows 10/11
- Claude desktop instalado como **paquete MSIX**, desde Microsoft Store o con el instalador MSIX. La app está en `C:\Program Files\WindowsApps\Claude_...`. Para comprobarlo:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Si muestra una versión, todo bien. `SignatureKind` es `Store` para Microsoft Store y `Developer` para el instalador MSIX: los dos funcionan. Si no muestra nada, esta herramienta no te sirve.
- Windows PowerShell 5.1 (incluido)

## Instalación

1. Descarga o clona este repositorio. Si descargas el ZIP, los archivos quedan en una carpeta llamada `claude-desktop-dual-account-main`.
2. Ejecuta en PowerShell, desde la carpeta que contiene `scripts`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Esto prepara el perfil 2 y crea dos accesos directos en el menú Inicio y en el escritorio:

| Acceso directo | Qué hace |
|---|---|
| **Claude 2** | Abre la segunda app de Claude. Es el que usarás a diario. |
| **Claude 2 - Login** | Abre la segunda app y el reenvío del inicio de sesión durante 10 minutos. Úsalo solo para iniciar sesión. |

Para una tercera cuenta, ejecútalo otra vez con `-Number 3`: obtienes **Claude 3** y **Claude 3 - Login**.

| Perfil | Carpeta de datos | Icono |
|---|---|---|
| 1 (tu app principal) | sin cambios | naranja |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | azul |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | verde |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | morado |
| del 5 en adelante | `%USERPROFILE%\ClaudeProfiles\claude-N` | gris |

Opciones: `-Number 3` para otro perfil, `-Name "Claude Trabajo"` para cambiar el nombre de los accesos directos, `-DataDir "D:\Claude\trabajo"` para usar otra carpeta de datos (mantenla fuera de AppData), `-NoDesktop` para crearlos solo en el menú Inicio. La opción `-ProfileName` de la versión 1 sigue funcionando, pero vuelve a poner la carpeta de datos en AppData: no se recomienda.

<a id="upgrade"></a>
## Actualizar desde la versión 1

La versión 1 guardaba la carpeta de datos en `%LOCALAPPDATA%\Claude-Second`. Para moverla sin perder la sesión:

1. Cierra la segunda ventana de Claude. Si su icono sigue en el área de notificación, clic derecho y salir.
2. Descarga la versión 2 y, desde la carpeta que contiene `scripts`, copia el perfil:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   Usa el nombre de tu carpeta si instalaste con `-ProfileName`. El script copia desde la ubicación real (la copia `LocalCache` del paquete, cuando tiene más archivos) y nunca borra la carpeta antigua.
3. Instala la versión 2. Sustituye los accesos directos:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   Añade el mismo `-Name` que usaste antes, si lo usaste.
4. Abre **Claude 2**. Sigue con la sesión iniciada.
5. Cuando lleve unos días funcionando, borra la carpeta antigua `%LOCALAPPDATA%\Claude-Second` y su copia `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`.

## Primer inicio de sesión

1. En tu navegador predeterminado, **cierra sesión en claude.ai** (luego puedes volver a entrar).
2. Abre **Claude 2 - Login**. Una ventana de PowerShell minimizada se pone a escuchar y se abre la segunda ventana de Claude.
3. En la **segunda ventana de Claude**, haz clic en **Continuar con Google** (Continue with Google) (o Apple). La reconocerás porque se queda en la pantalla de inicio de sesión y tiene su propio botón azul en la barra de tareas.
4. En el navegador, elige la cuenta que quieres para la segunda app.
5. Cuando el navegador pregunte **"¿Abrir Claude?"** ("Open Claude?"), confirma.
6. En pocos segundos la segunda ventana inicia sesión. La escucha se detiene sola a los 10 minutos.

A partir de ahí, basta con abrir **Claude 2**.

## Si el inicio de sesión no funciona

Revisa los dos logs:

- `%TEMP%\claude-secondary-login.log` debe contener `Forwarded to the secondary instance: claude://login/google-auth`.
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` debe contener `[oauth] obtained new token` justo después.

Causas habituales:

- **No hay ninguna línea "Forwarded":** el navegador sigue con la sesión iniciada en claude.ai (cierra sesión y vuelve a intentarlo), o ya pasaron los 10 minutos de escucha (abre de nuevo **Claude 2 - Login**).
- **Hay "Forwarded" pero no token:** el enlace era antiguo. El enlace de inicio de sesión vale unos 30 minutos y solo funciona el último: vuelve a hacer clic en **Continuar con Google** en la segunda ventana y repite el inicio de sesión.

Justo después de iniciar sesión pueden aparecer líneas `AbortError` en `main.log`. Son inofensivas.

## Consejos

- Abre siempre un perfil adicional con su acceso directo. El acceso directo da a su ventana su propio botón en la barra de tareas. Si la abres de otra forma, comparte el botón de la app principal hasta que la vuelvas a abrir con el acceso directo.
- Si cierras la segunda ventana con la X, Claude sigue funcionando en el área de notificación. Abre **Claude 2** otra vez para recuperarla.
- Para anclarla a la barra de tareas: Inicio → escribe `Claude 2` → clic derecho → *Anclar a la barra de tareas* (*Pin to taskbar*). Windows no permite que los scripts anclen elementos.
- El log del reenvío está en `%TEMP%\claude-secondary-login.log`.

## Desinstalación

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

Añade `-RemoveProfile` para borrar también los datos locales de esa cuenta (cierra antes su ventana). Usa los mismos `-Number`, `-Name` y `-DataDir` que en la instalación.

## Limitaciones

- La versión 1 se probó en dos equipos con Windows 11 (uno de ellos con una compilación Insider Preview) e inicio de sesión de Google, ambos con Claude desktop instalado con el instalador MSIX (`SignatureKind` `Developer`, versión 18.35363 en el primero). En el segundo equipo funcionó una instalación desde cero siguiendo solo este README.
- La versión 2 se probó en un equipo con Windows 11 y Claude desktop 19.9903.1 del instalador MSIX: perfiles del 2 al 11 con sus botones e iconos, Windows-MCP en el perfil 2, y un perfil con la sesión iniciada copiado a la nueva carpeta, que siguió con la sesión iniciada. El reenvío del inicio de sesión no se volvió a probar con la versión 2: solo cambió su carpeta de datos.
- Cowork en un perfil adicional no se ha probado.
- El paquete de Microsoft Store debería comportarse igual, pero no se ha probado. El inicio de sesión con Apple debería seguir el mismo camino, pero no se ha probado.
- Una instalación que no sea un paquete MSIX no está soportada.
- La instancia principal y las adicionales son independientes: no comparten ajustes, extensiones, servidores MCP ni sesiones de Claude Code.
- Si Anthropic añade el cambio de cuenta integrado, usa eso.

## Apoya el proyecto

Si esto te ahorró tiempo, puedes [invitarme a un café ☕](https://github.com/sponsors/MarcoDeliaBot).

## Licencia

[MIT](LICENSE)
