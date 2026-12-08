# Claude desktop: dos cuentas a la vez en Windows

[English](README.md) · [Italiano](README.it.md) · **Español** · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot)

*Esta traducción se hizo con IA. Si ves algún error, las correcciones son bienvenidas mediante pull request.*

Usa una **segunda app de Claude desktop con otra cuenta**, al mismo tiempo que la principal, en Windows. Sin máquina virtual y sin un segundo usuario de Windows.

> Solución no oficial de la comunidad. No está afiliada a Anthropic ni cuenta con su respaldo. Depende de un comportamiento no documentado de la app y puede dejar de funcionar tras una actualización de Claude.

## El problema

Abrir una segunda instancia es lo fácil, y está explicado en muchos sitios:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

La segunda ventana se abre, **pero no puedes iniciar sesión en ella**. Con el inicio de sesión de Google, el navegador devuelve el resultado a la app mediante un enlace `claude://login/...`. Cuando Claude desktop está instalado como paquete MSIX (desde Microsoft Store o con el instalador MSIX):

1. Windows abre ese enlace a través del **registro de protocolo del paquete**. Esa vía ignora `HKCU\Software\Classes\claude`, así que editar el registro no sirve de nada, y además Claude reescribe esa clave cada vez que arranca.
2. Por eso el enlace siempre inicia Claude **sin** tu `--user-data-dir`, llega a la instancia **principal** y esta lo descarta.
3. Encima, si tu navegador ya tiene la sesión iniciada en claude.ai, la página de inicio de sesión no devuelve nada a la app.

Resultado: la segunda ventana se queda para siempre en la pantalla de inicio de sesión.

## La solución

`Watch-ClaudeLogin.ps1` se queda escuchando unos minutos a que Windows lance Claude con el enlace `claude://login/...`, e inicia la instancia secundaria con **el mismo enlace**. El bloqueo de instancia única de Electron se lo pasa a la ventana secundaria que ya está abierta, y esta completa el inicio de sesión. Solo se reenvían los enlaces `claude://login/`, y los códigos de un solo uso que contienen nunca se escriben en el log.

Solo lo necesitas para el primer inicio de sesión (o después de cerrar sesión). Luego la cuenta sigue conectada en su propio perfil.

## Requisitos

- Windows 10/11
- Claude desktop instalado como **paquete MSIX**, desde Microsoft Store o con el instalador MSIX. La app está en `C:\Program Files\WindowsApps\Claude_...`. Para comprobarlo:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Si muestra una versión, todo bien. `SignatureKind` es `Store` para Microsoft Store y `Developer` para el instalador MSIX: los dos funcionan. Si no muestra nada, esta herramienta no te sirve.
- Windows PowerShell 5.1 (incluido en Windows)

## Instalación

1. Descarga o clona este repositorio. Si descargas el ZIP, los archivos quedan en una carpeta llamada `claude-desktop-dual-account-main`.
2. Ejecuta en PowerShell, desde la carpeta que contiene `scripts`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Esto crea dos accesos directos en el menú Inicio y en el escritorio:

| Acceso directo | Qué hace |
|---|---|
| **Claude 2** | Abre la segunda app de Claude. Es el que usarás a diario. |
| **Claude 2 - Login** | Abre la segunda app y el reenvío del inicio de sesión durante 10 minutos. Úsalo solo para iniciar sesión. |

Opciones: `-Name "Claude Trabajo"` para cambiar el nombre de los accesos directos, `-ProfileName "Claude-Trabajo"` para usar otra carpeta de datos (puedes instalar varias cuentas con nombres distintos), `-NoDesktop` para crearlos solo en el menú Inicio.

## Primer inicio de sesión

1. En tu navegador predeterminado, **cierra sesión en claude.ai** (luego puedes volver a entrar).
2. Abre **Claude 2 - Login**. Una ventana de PowerShell minimizada se pone a escuchar y se abre la segunda ventana de Claude.
3. En la **segunda ventana de Claude**, haz clic en **Continuar con Google** (Continue with Google) (o Apple). La reconocerás porque se queda en la pantalla de inicio de sesión; en la barra de tareas aparece bajo el mismo icono que la principal.
4. En el navegador, elige la cuenta que quieres para la segunda app.
5. Cuando el navegador pregunte **"¿Abrir Claude?"** ("Open Claude?"), confirma.
6. En pocos segundos la segunda ventana inicia sesión. La escucha se detiene sola a los 10 minutos.

A partir de ahí, basta con abrir **Claude 2**.

## Si el inicio de sesión no funciona

Revisa los dos logs:

- `%TEMP%\claude-secondary-login.log` debe contener `Forwarded to the secondary instance: claude://login/google-auth`.
- `%LOCALAPPDATA%\Claude-Second\logs\main.log` debe contener `[oauth] obtained new token` justo después.

Causas habituales:

- **No hay ninguna línea "Forwarded":** el navegador sigue con la sesión iniciada en claude.ai (cierra sesión y vuelve a intentarlo), o ya pasaron los 10 minutos de escucha (abre de nuevo **Claude 2 - Login**).
- **Hay "Forwarded" pero no token:** el enlace era antiguo. El enlace de inicio de sesión vale unos 30 minutos y solo funciona el último: vuelve a hacer clic en **Continuar con Google** en la segunda ventana y repite el inicio de sesión.

Justo después de iniciar sesión pueden aparecer líneas `AbortError` en `main.log`. Son inofensivas.

## Consejos

- Si cierras la segunda ventana con la X, Claude sigue funcionando en el área de notificación. Abre **Claude 2** otra vez para recuperarla.
- Para anclarla a la barra de tareas: Inicio → escribe `Claude 2` → clic derecho → *Anclar a la barra de tareas* (*Pin to taskbar*). Windows no permite que los scripts anclen elementos.
- Las dos ventanas se agrupan bajo el mismo icono de la barra de tareas, porque para Windows son la misma app. Las distingues por el nombre de la cuenta abajo a la izquierda.
- El log del reenvío está en `%TEMP%\claude-secondary-login.log`.

## Desinstalación

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1
```

Añade `-RemoveProfile` para borrar también los datos locales de la segunda cuenta (cierra antes su ventana). Usa los mismos `-Name` / `-ProfileName` que en la instalación.

## Limitaciones

- Probado en dos equipos con Windows 11 (uno de ellos con una compilación Insider Preview) e inicio de sesión de Google, ambos con Claude desktop instalado con el instalador MSIX (`SignatureKind` `Developer`, versión 18.35363 en el primero). En el segundo equipo funcionó una instalación desde cero siguiendo solo este README. El paquete de Microsoft Store debería comportarse igual, pero no se ha probado. El inicio de sesión con Apple debería seguir el mismo camino, pero no se ha probado.
- Una instalación que no sea un paquete MSIX no está soportada.
- La instancia principal y la secundaria son independientes: no comparten ajustes, extensiones, servidores MCP ni sesiones de Claude Code.
- Si Anthropic añade el cambio de cuenta integrado, usa eso.

## Apoya el proyecto

Si esto te ahorró tiempo, puedes [invitarme a un café ☕](https://github.com/sponsors/MarcoDeliaBot).

## Licencia

[MIT](LICENSE)
