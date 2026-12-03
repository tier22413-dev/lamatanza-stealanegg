# LA MATANZA // Potassium Playbook & Referencia Técnica (Proyectos Futuros)

Guía operativa, referencia de **Potassium** (`docs.potassium.pro`) y reglas anti-cheat para diseñar scripts en Luau con ingeniería real.

---

## 1. Flujo de Trabajo Obligatorio (De Cero a Script Funcional)

### Fase 1 — Reconocimiento Zero-Yield + Auditoría Anti-Cheat
Antes de escribir lógica de movimiento o farm:
1. **Nunca llamar `InvokeServer` en un probe**: si el servidor descarta o espera otros args, el thread queda colgado.
2. **Mapear estructura real y scripts del cliente**:
   - `PlaceId`, `Workspace`, `ReplicatedStorage`, `ReplicatedFirst`, `LocalPlayer.PlayerScripts`, `LocalPlayer.Character`.
   - Pre-filtrar `getscripts()` con `getscriptbytecode(s)` antes de `decompile(s)`.
3. **Auditar seguridad del juego ANTES de programar movimiento/remotos**:
   - Buscar keywords: `BAC`, `Strike`, `Cheat`, `Kick`, `AntiTP`, `WalkSpeed`, `SafeZone`, `Barriers`, `BodyVelocity`, `LinearVelocity`.
   - Revisar `StarterPlayerScripts` y scripts dentro de `Character` (colisiones, pushback, gobernadores de velocidad).

### Fase 2 — Ingeniería de Movimiento y Remotos Segura
- **Prohibido teleport instantáneo (`hrp.CFrame = ...`)** en juegos con validación de desplazamiento (`BAC`, `SustainedOverspeed`, etc.):
  - Usar **`Humanoid:MoveTo` + `PathfindingService`** (física 100% legítima, `<= 1.0x WalkSpeed`, cero `BodyVelocity`/`BodyGyro`).
  - Respetar barreras y portales del mapa (`SafeZoneBarriers` / `SeparationLine`) en la ruta.
- **Prohibido `BodyVelocity`, `BodyGyro`, `WalkSpeed`/`JumpPower` override, `Noclip` manual o `firetouchinterest` a distancia**: son los primeros triggers de `ChildAdded` y `Property` checks.
- **Validar proximidad y cooldowns reales** antes de `FireServer`/`InvokeServer`.

### Fase 3 — Arquitectura Modular Limpia
- `00_compat.lua`: detección de ejecutor, `getgenv()`, `cloneref()`, montaje seguro en `gethui()`, `Unload()` global, config JSON.
- `01_game.lua`: puente tipado a los módulos reales del juego + navegador seguro (`walkRoute`).
- Módulos de features chicos (`02_eggs.lua`, `03_base.lua`, `04_esp.lua`, `05_ui.lua`, `06_main.lua`), **1 único `ScreenGui` en `gethui()`**, todos los auto-toggles en `false` por defecto.
- Verificación local: `luau-analyze` + `luau-compile --null` + tests unitarios en `luau`.

---

## 2. Referencia Rápida de APIs de Potassium (`docs.potassium.pro`)

- **Entorno & Decompiler**: `getgenv()`, `getrenv()`, `getgc(includeTables?)`, `getsenv(s)`, `getloadedmodules()`, `getscripts()`, `getscriptbytecode(s)`, `decompile(s)`.
- **Hooking & Metatables**: `hookmetamethod(obj, mm, fn)`, `hookfunction(fn, hook)`, `getnamecallmethod()`, `checkcaller()`, `newcclosure(fn)`, `islclosure`/`iscclosure`, `getrawmetatable`/`setreadonly`.
- **Instancias & Signals**: `gethui()`, `cloneref()`, `cache.iscached`/`cache.replace`/`compareinstances`, `getconnections(sig)`, `firesignal(sig, ...)`, `firetouchinterest`, `fireproximityprompt`, `fireclickdetector`.
- **Rendering**: `DrawingImmediate.GetPaint(zIndex):Connect(fn)` (solo dentro del callback) y `Drawing.new(type)`.
- **FS, Red & Utilidades**: `readfile`/`writefile`/`isfile`/`isfolder`/`makefolder`/`listfiles`/`getcustomasset`, `request`/`http_request`, `WebSocket.connect`, `setclipboard`, `queue_on_teleport`, `setfpscap`.

---

## 3. Reglas Críticas y Gotchas

1. **Proxies de `gethui()` / `cloneref()`**: nunca comparar `gui.Parent == container`; verificar `ok and gui.Parent ~= nil`.
2. **Hooks seguros**: en `__namecall`, poner `if checkcaller() then return old(...) end` y envolver en `newcclosure`.
3. **Re-ejecución limpia (`Unload`)**: desconectar `RunService`, `GetPaint`, `UIS`, cancelar rutas activas y destruir el `ScreenGui` previo.
4. **No saturar threads**: no correr `InvokeServer` dentro de `RenderStepped`/`Heartbeat`.
