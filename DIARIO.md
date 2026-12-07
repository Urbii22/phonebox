# Diario del fork

## 2026-12-07: puesta en marcha

**Hecho y comprobado**

- **Repositorio:** fork `Urbii22/phonebox`, con `origin`/`upstream` configurados (push a upstream deshabilitado) y
  GitHub Actions del fork desactivadas.
- **Entorno:** .NET SDK 10.0.404 instalado. JDK 17, Android SDK, Python 3.13 y Node 24 ya estaban.
- **Firma:** clave persistente en `%USERPROFILE%\.phonebox-signing`. `apksigner` verifica que el APK
  0.10.14 está firmado con `CN=PhoneBox fork` (v1+v2).
- **Tests y checks:**
  - `dotnet test`: 5723/5723 OK.
  - `check-release.py`: OK.
  - `test-build-staging`, `test-windows-source-publish` y `test-install-apk`: OK.
- **Agente:** 0.10.14 instalado en `%LOCALAPPDATA%\PhoneBox\app`, ejecutándose con `--port 18765`.
  - `/api/info` y la página de ajustes responden 200.
  - Escucha en 0.0.0.0:8766 (Wi-Fi activado).
  - `updates.auto=false`, `updates.repo=Urbii22/phonebox`.
- **Android:** `gradlew lintDebug testDebugUnitTest` OK.
- **Playwright:** 1518/1535 OK en paralelo. Los 17 restantes fallaron por tiempos (equipo cargado, Gradle a la
  vez) y pasan con `npx playwright test --last-failed --workers=1`. Si se repite, usar `--workers=2`.
- **Vista previa:** `dev-preview` (demo-server) responde en `/panel/` y `/settings/`.
- **Scripts del fork:** `dev-apk` y `sync-upstream -DryRun` probados.

**Incidencias resueltas**

- **Puerto ocupado:** el 8765 lo usa `python -m arena panel`. El agente pasa al 18765 (`install.ps1 -Port`).
- **Contenedor de la app de Claude:** la app es MSIX y virtualizaba AppData, así que la primera instalación quedó en
  `Packages\Claude_*\LocalCache`. Esa copia se borró y se reinstaló fuera con `invoke-outside.ps1`.

**Completado por Diego y verificado**

- [x] **Firewall y red:** la red Wi-Fi está como `Private`. Existen las 2 reglas del grupo `PhoneBox fork` (permitir
  8766 en Privada desde la subred local; bloquear en Pública y Dominio).
- [x] **Tablet:** APK instalado y emparejada por Wi-Fi (el log del agente muestra
  `live stream opened (phone, Wi-Fi)`).

## 2026-12-07: LibreHardwareMonitor (sensores de CPU/GPU)

- **Instalación:** v0.9.6 (`LibreHardwareMonitor.NET.10.zip` de la release oficial, SHA-256 verificado) en
  `D:\UTILS\LibreHardwareMonitor`, fuera del repo.
  - El ejecutable no tiene firma digital, como todas las versiones oficiales.
  - Se ejecuta como administrador.
  - El servidor web (Options › Remote Web Server › Run) escucha en el puerto 8085.
- **Firewall:** sin regla de permiso. La red no tiene acceso; PhoneBox lo lee por 127.0.0.1.
- **Verificado:** `data.json` responde 200 y `/api/state` del agente trae `cpuTemp` y `cpuPower`.
- **No arranca con Windows:** abrirlo a mano como administrador cuando se quieran esos widgets. El servidor web
  debería recordarse; si no, volver a pulsar Run.

## 2026-12-07: acceso directo del menú Inicio

- **Problema:** `tools\test-install-apk.ps1` (test original) había reescrito el `PhoneBox.lnk` real para que apuntara a una carpeta temporal.
- **Solución:** restaurado a `%LOCALAPPDATA%\PhoneBox\app\PhoneBoxAgent.exe --port 18765` y documentado en CLAUDE.md y FORK-DEVELOPMENT.md.
- [ ] **Probar en vivo:** cerrar el agente desde el icono de la bandeja y abrirlo desde Inicio → PhoneBox. Debe abrir http://127.0.0.1:18765/ y la tablet debe reconectarse.
