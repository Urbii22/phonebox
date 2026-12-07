# CLAUDE.md: PhoneBox (fork personal)

Fork de ersinkoc/phonebox para un PC Windows x64 y una tablet Android por Wi-Fi. Lee primero
[FORK-DEVELOPMENT.md](FORK-DEVELOPMENT.md) (rutas, puertos, flujo) y, para el código, [CONTRIBUTING.md](CONTRIBUTING.md)
(modelo de seguridad) y [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) (arquitectura).

## Arquitectura en una línea

- **Agente:** .NET 10, en `agent/PhoneBox.Agent`, con tests xUnit en `agent/PhoneBox.Agent.Tests`. Sirve los ajustes
  y la API en 127.0.0.1, y la Wi-Fi en `:8766`.
- **App Android:** Kotlin, en `android/`. Es un WebView con el panel en ES modules (`android/app/src/main/assets/www`).
- **Catálogos y vista previa:** los widgets están en `agent/PhoneBox.Agent/widgets.json` y las plantillas en
  `templates.json`. La vista previa sin compilar se lanza con `tools/demo-server.py`.

## Reglas del fork

- **No cambies diseño ni funcionalidad original** salvo que Diego lo pida. Lo propio del fork va en `scripts/fork/` y
  en los documentos del fork. Las ampliaciones de scripts originales (`install.ps1 -Port`, `build.ps1 -Rid/-NoApk/-NoAgent`)
  son opcionales: sin parámetros, los scripts funcionan como el original.
- **Seguridad del agente:**
  - No añadas rutas a la lista permitida de `Lan.cs`.
  - No envíes secretos al teléfono (`ToPublic()`).
  - Lanza procesos solo con `ArgumentList`.
  - Construye la interfaz con `textContent` y nunca con `innerHTML` de datos externos.
- **Sin dependencias nuevas** si no son imprescindibles.
- **Nunca** subas claves, `*.jks`, `gradle.properties` del usuario, `config.json`, `lan-cert.pfx` ni `android/local.properties`.
- **No publiques releases** ni reactives GitHub Actions en el fork sin autorización explícita. Están desactivadas
  a propósito. No hagas push a `upstream` (está deshabilitado).
- **Actualizaciones automáticas:** se quedan desactivadas (`updates.auto=false`, `updates.repo=Urbii22/phonebox`).
  `configure-agent.ps1` las reaplica en cada reinstalación.
- **Inicio automático:** no se configura. Nunca uses `install.ps1 -Autostart`.
- **Red:**
  - No expongas nada a Internet.
  - El firewall solo permite el 8766 en el perfil Privado y desde la subred local (`setup-lan-firewall.ps1`).

## Entorno (Windows + PowerShell 5.1)

- **Sintaxis:** nada de `&&`, `||`, `?:` ni `??`.
- **stderr de programas nativos:** con `$ErrorActionPreference='Stop'`, el stderr de un programa nativo (keytool,
  adb, gradle) se convierte en error. Rodéalo con `'Continue'`.
- **Comillas al llamar a programas:** PS 5.1 quita las comillas dobles dentro de argumentos nativos. No pases
  código con comillas a `python -c`: escribe antes un archivo temporal.
- **Contenedor de la app de Claude:** dentro de la app de escritorio (MSIX), lo que se escribe en `%APPDATA%` o
  `%LOCALAPPDATA%` se redirige a `%LOCALAPPDATA%\Packages\Claude_*\LocalCache`.
  - Para instalar o configurar el agente, usa `.\scripts\fork\invoke-outside.ps1 <script>`.
  - Comprueba que el proceso corre desde `C:\Users\<user>\AppData\Local\PhoneBox\app`
    (`Get-CimInstance Win32_Process -Filter "Name='PhoneBoxAgent.exe'"`).
- **Puertos:**
  - El agente usa el **18765**, porque el 8765 lo ocupa otra herramienta (`python -m arena panel`). No la cierres.
  - La vista previa usa el 8790 y la Wi-Fi el 8766.
- **SDK de Android:** `%LOCALAPPDATA%\Android\Sdk`. `adb` no está en el PATH: usa `platform-tools\adb.exe` de ahí.

## Comandos

| Tarea | Comando |
|---|---|
| Vista previa de interfaz | `.\scripts\fork\dev-preview.ps1` |
| Agente (compilar + reinstalar) | `.\scripts\fork\dev-agent.ps1 [-Test]` (desde Claude: vía `invoke-outside.ps1`) |
| APK firmado | `.\scripts\fork\dev-apk.ps1 [-Lint] [-Install]` |
| Todo | `.\scripts\fork\dev-all.ps1` |
| Upstream | `.\scripts\fork\sync-upstream.ps1 [-DryRun]` (fusiona en una rama `sync/...`, nunca directo a main) |
| Tests | `dotnet test agent/PhoneBox.Agent.Tests` · `python tools/check-release.py` · `tools\test-*.ps1` |

## Trampa conocida: tests de scripts de Windows

`tools\test-install-apk.ps1` (y también `test-windows-installer.ps1`, que reinstala de verdad) reescribe el acceso
directo **real** del menú Inicio (`PhoneBox.lnk`). Lo hace apuntar a una carpeta temporal y le quita `--port 18765`.
Después de ejecutarlos, vuelve a ejecutar `dev-agent.ps1` (desde Claude, con `invoke-outside.ps1`) y comprueba el
acceso directo. No ejecutes `test-windows-installer.ps1` en este PC.

## Al terminar cambios

- Pasa los tests de la parte tocada.
- Para cambios de panel, prueba antes en la vista previa.
- Reinstala con los scripts de arriba y comprueba `http://127.0.0.1:18765/api/info`.
- Anota en [DIARIO.md](DIARIO.md) qué quedó probado en vivo y qué no (con el comando para probarlo).
