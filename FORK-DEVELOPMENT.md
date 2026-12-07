# PhoneBox: fork personal (Windows x64 + tablet Android por Wi-Fi)

Fork de [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox) (licencia MIT, ver [LICENSE](LICENSE); autoría
original conservada). Este documento cubre solo lo propio del fork; la documentación original sigue en
[README.md](README.md), [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) y [docs/SETUP.md](docs/SETUP.md).

## Resumen

| Pieza | Dónde |
|---|---|
| Repositorio | `origin` = `Urbii22/phonebox` (fork), `upstream` = `ersinkoc/phonebox` (solo lectura: push deshabilitado) |
| GitHub Actions del fork | **Desactivadas** (no hay builds ni releases automáticas). Reactivar solo a propósito |
| Agente instalado | `%LOCALAPPDATA%\PhoneBox\app\PhoneBoxAgent.exe --port 18765` (acceso directo en el menú Inicio, sin inicio automático) |
| Ajustes y emparejamientos | `%APPDATA%\PhoneBox\config.json` + `lan-cert.pfx` (no se tocan al reinstalar) |
| Log | `%LOCALAPPDATA%\PhoneBox\agent.log` |
| Ajustes en el navegador | <http://127.0.0.1:18765/> |
| Puerto Wi-Fi (tablet) | 8766, solo red **Privada** y subred local |
| APK | `dist\PhoneBox-<versión>.apk` (también `android\app\build\outputs\apk\release\app-release.apk`) |
| Clave de firma | `%USERPROFILE%\.phonebox-signing\phonebox-release.jks` (fuera del repo) |
| Contraseñas de firma | `%USERPROFILE%\.gradle\gradle.properties` (`PHONEBOX_STORE_*`, `PHONEBOX_KEY_*`) |

**Por qué el puerto 18765:** el 8765 (el de serie) lo usa otra herramienta de este PC. El puerto local solo afecta
a los ajustes en el navegador; la tablet usa el 8766 por Wi-Fi. `scripts\install.ps1 -Port N` pasa `--port N` al
agente y a sus accesos directos.

**Actualizaciones automáticas desactivadas:** `config.json` tiene `updates.auto = false` y
`updates.repo = "Urbii22/phonebox"`. Así ni el agente ni la app de la tablet se sustituyen por releases oficiales.
`scripts\fork\configure-agent.ps1` vuelve a aplicarlo en cada reinstalación.

## Requisitos (ya instalados en este PC)

- .NET 10 SDK (`winget install Microsoft.DotNet.SDK.10`)
- JDK 17 (`JAVA_HOME`), Android SDK en `%LOCALAPPDATA%\Android\Sdk` (platform 35, build-tools);
  `android\local.properties` apunta ahí (no se versiona)
- Python 3 (servidor de vista previa, checks), Node.js 22+ (solo para los tests de navegador)
- Git y GitHub CLI (`gh auth status`)

## Flujo diario

Todo desde la raíz del repo, en PowerShell 5.1 o superior:

| Quiero… | Comando |
|---|---|
| Ver cambios de interfaz sin compilar | `.\scripts\fork\dev-preview.ps1` → <http://127.0.0.1:8790/panel/> y `/settings/` (recarga para ver cambios; ventana de 780 × 360 = móvil) |
| Recompilar y reinstalar solo el agente | `.\scripts\fork\dev-agent.ps1` (añade `-Test` para pasar antes los tests) |
| Recompilar solo el APK | `.\scripts\fork\dev-apk.ps1` (`-Lint` para lint, `-Install` para instalar por adb) |
| Todo (checks + tests + agente + APK) | `.\scripts\fork\dev-all.ps1` (`-SkipTests`, `-InstallApk`) |
| Paquetes de distribución | `.\scripts\build.ps1 -Rid win-x64` (APK + zip del agente en `dist\`) |
| Traer cambios del original | `.\scripts\fork\sync-upstream.ps1` (ver abajo) |

Ni la reinstalación del agente ni la del APK borran ajustes o emparejamientos:

- `install.ps1` solo sustituye la carpeta `app\`.
- El APK se firma siempre con la misma clave, así que Android lo instala como actualización.
- Si quieres que Android vea una versión como más nueva, sube `versionCode` en `android/app/build.gradle.kts`.
  Con el mismo `versionCode`, `adb install -r` también reinstala conservando los datos.

### Desde Claude Code (app de escritorio)

La app de escritorio de Claude va empaquetada (MSIX), así que lo que escribe en `%APPDATA%` y `%LOCALAPPDATA%` va
a parar a `%LOCALAPPDATA%\Packages\Claude_*\LocalCache`. Por eso, cualquier paso que **instale o configure el agente**
se lanza desde allí con:

```powershell
.\scripts\fork\invoke-outside.ps1 scripts\fork\dev-agent.ps1
```

Compilar y pasar tests (lo que escribe solo dentro del repo) funciona igual dentro y fuera. Desde tu propia ventana
de PowerShell no hace falta `invoke-outside.ps1`.

## Tests

```powershell
dotnet test agent/PhoneBox.Agent.Tests          # ~5700 tests, ~4 min
python tools/check-release.py                   # recuentos, versiones, idiomas
powershell -File tools\test-build-staging.ps1   # tests de scripts de Windows (también test-install-apk, test-windows-source-publish)
cd android; .\gradlew.bat lintDebug testDebugUnitTest
cd tools/ui-tests; npm ci; npx playwright install chromium; npx playwright test   # navegador (opcional)
```

> **Ojo:** `tools\test-install-apk.ps1` reescribe el acceso directo real del menú Inicio (lo apunta a una carpeta
> temporal). Después de ejecutarlo, ejecuta `.\scripts\fork\dev-agent.ps1` para restaurarlo.
> No ejecutes `tools\test-windows-installer.ps1` en este PC: reinstala y desinstala el agente de verdad.

## Uso diario

- **El agente no arranca con Windows** (a propósito). Ábrelo desde el menú Inicio → **PhoneBox**: el acceso directo ya
  lleva `--port 18765`. Queda en la bandeja del sistema, junto al reloj. Desde ese icono se abren los ajustes o se
  cierra el agente.
- **En la tablet** abre la app PhoneBox. Se conecta sola por Wi-Fi en cuanto el agente está en marcha; si la abres
  antes, reintenta sola.
- **Sensores de CPU y GPU:** abre también `D:\UTILS\LibreHardwareMonitor\LibreHardwareMonitor.exe` como administrador.
- **Arranque automático (opcional):** `Win + R` → `shell:startup` y copia ahí el acceso directo PhoneBox del menú
  Inicio. Para quitarlo, borra la copia.

## Conexión Wi-Fi

Hay que hacer dos cosas una sola vez, con permisos de administrador (aceptando el aviso de UAC):

```powershell
.\scripts\fork\setup-lan-firewall.ps1
```

El script:

- Marca la red Wi-Fi de casa como **Privada**.
- Borra las reglas automáticas «Query User» que Windows creó para `PhoneBoxAgent.exe` y para `testhost.exe`. Las
  primeras bloqueaban el agente; las segundas permitían el host de tests también en redes públicas.
- Permite TCP 8766 al agente solo en el perfil Privado y desde la subred local.
- Bloquea el agente en redes Públicas y de Dominio.

No se abre nada hacia Internet: no hay redirección de puertos en el router.

## Primera instalación en la tablet y emparejamiento por QR

1. **Pasa el APK a la tablet**: `dist\PhoneBox-<versión>.apk`, por cable USB (transferencia de archivos), Google
   Drive o como prefieras. En la tablet, ábrelo con el gestor de archivos y permite «instalar apps de esta fuente».
   - **No uses el primer QR** de la ventana de emparejamiento («descargar la app»). Apunta a las releases del
     original y tiene otra firma, así que no podría actualizarse con la nuestra.
2. En el PC, abre <http://127.0.0.1:18765/> → **General** → **Wi-Fi & Tailscale**. Comprueba que «Let the phone
   connect without the USB cable» está activado (ya lo está en `config.json`).
3. Pulsa **Pair a phone over Wi-Fi**.
4. Con la cámara de la tablet, escanea el **segundo** QR (el de emparejar), abre el enlace y toca **Open in
   PhoneBox**.
5. Confirma en la tablet el código que también aparece en el PC.

El PC y la tablet deben estar en la misma red Wi-Fi.

### Actualizar la app de la tablet

- **Sin cable (Wi-Fi ADB, Android 11+):** activa *Opciones de desarrollador › Depuración inalámbrica* y empareja el
  PC con `adb pair` desde **Settings › Phone connection › Wi-Fi ADB**. Después usa `.\scripts\fork\dev-apk.ps1 -Install`.
- **A mano:** copia el APK nuevo e instálalo encima. La firma coincide, así que conserva la configuración.

## Traer actualizaciones del original

```powershell
.\scripts\fork\sync-upstream.ps1 -DryRun   # qué hay de nuevo y qué archivos chocan con los nuestros
.\scripts\fork\sync-upstream.ps1           # crea la rama sync/upstream-<fecha> y fusiona ahí upstream/main
.\scripts\fork\dev-all.ps1                 # compilar y probar en esa rama
git switch main; git merge sync/upstream-<fecha>; git push origin main
```

Los cambios propios del fork están en `scripts/fork/`, en `FORK-DEVELOPMENT.md`, `CLAUDE.md` y `DIARIO.md`, y en dos
ampliaciones opcionales de scripts existentes:

- `scripts/install.ps1 -Port`
- `scripts/build.ps1 -Rid/-NoApk/-NoAgent`

Sin esos parámetros, los dos scripts funcionan igual que en el original. Si hay conflictos en ellos, conserva ambas
partes.

## Copia de seguridad de la clave

Si pierdes la clave de firma, la tablet tendrá que desinstalar la app (y perder sus ajustes) para instalar la
siguiente versión. Guarda en un lugar seguro, por ejemplo un gestor de contraseñas o un USB cifrado:

- La carpeta `%USERPROFILE%\.phonebox-signing\`.
- Las cuatro líneas `PHONEBOX_*` de `%USERPROFILE%\.gradle\gradle.properties`.

Huella SHA-256 del certificado:
`8a:f5:59:14:cd:0e:03:3c:84:0f:bb:2c:c3:a8:24:09:9f:fd:98:28:8d:7c:d3:41:f8:54:24:b9:5a:c0:a4:61`.

## Desinstalar

`scripts\uninstall.ps1` (el del original) elimina el agente y conserva los ajustes; con `-Purge` también borra los
ajustes. Las reglas de firewall se quitan con
`Get-NetFirewallRule -Group 'PhoneBox fork' | Remove-NetFirewallRule` (como administrador).
