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

**Pendiente (probar en vivo)**

- [ ] **Firewall y red Privada**: se canceló el aviso de UAC. Ejecutar y aceptar:
  `.\scripts\fork\setup-lan-firewall.ps1`.
  Verificar después:
  - `Get-NetConnectionProfile -InterfaceAlias Wi-Fi` muestra `Private`.
  - `Get-NetFirewallRule -Group 'PhoneBox fork'` lista 2 reglas.
- [ ] **Instalar el APK en la tablet** (`dist\PhoneBox-0.10.14.apk`) y emparejar con el segundo QR de
  <http://127.0.0.1:18765/> → General → Wi-Fi & Tailscale → *Pair a phone over Wi-Fi*.
- [ ] **Comprobar que el panel de la tablet muestra datos del PC** con el portátil y la tablet en la misma Wi-Fi.
