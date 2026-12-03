# LA MATANZA // Potassium Playbook & Referencia Técnica (Proyectos Futuros)

Guía operativa y referencia de **Potassium** (`docs.potassium.pro`) para diseñar, inspeccionar y construir scripts en Luau sin caer en heurísticas ciegas ni bugs de runtime.

---

## 1. Flujo de Trabajo Obligatorio (De Cero a Script Funcional)

### Fase 1 — Reconocimiento Zero-Yield (`probe.lua`)
Antes de escribir lógica de farm/auto:
1. **Nunca llamar `InvokeServer` en un probe**: si el servidor valida o descarta argumentos, el thread queda colgado para siempre.
2. **Mapear estructura real**:
   - `game.PlaceId`, `game.JobId`
   - Hijos directos de `Workspace` (biomas, nidos, huevos, guardias, bases/plots, cintas/treadmills, máquinas de fusión, prompts)
   - `ReplicatedStorage` (árbol de `RemoteEvent`, `RemoteFunction`, `ModuleScript` compartidos)
   - `Players.LocalPlayer` (`leaderstats`, `Attributes`, `PlayerGui` nombres de pantallas)
3. **Pre-filtrar por bytecode antes de decompilar**:
   - `getscripts()` devuelve cientos de scripts (incluidos `PlayerModule`, `Chat`, `RbxCharacterSounds`).
   - Filtrar primero por `GetFullName()` (ignorar `playermodule`, `chat`, `rbx`, `bubble`) y buscar palabras clave en `getscriptbytecode(s)` antes de llamar a `decompile(s)`.
   - Decompilar solo los scripts relevantes para ver **nombres exactos de remotos, formato de argumentos, tablas de datos y validaciones del cliente**.

### Fase 2 — Validación de Contrato (1 mecánica por vez)
- Probar cada acción manualmente o con un snippet mínimo antes de automatizar:
  - ¿El servidor acepta `FireServer(...)` directo o valida distancia (`Magnitude`) / cooldown / estado?
  - ¿La acción requiere `fireproximityprompt` / `firetouchinterest` / `fireclickdetector` en lugar de un remoto directo?
  - ¿Qué valores cambian en `leaderstats` / `Attributes` / `PlayerGui` para confirmar éxito?

### Fase 3 — Arquitectura Modular Limpia
- Separar responsabilidades en módulos chicos y desacoplados:
  - `00_compat.lua`: detección de ejecutor, `getgenv()`, `cloneref()`, montaje seguro de UI, `Unload()` global, helpers de input/FS.
  - `01_scanner.lua`: descubrimiento dinámico de objetos/remotos del mundo (sin coordenadas hardcodeadas si se pueden leer del mapa).
  - `02_...lua`: módulos de features chicos, con estado explícito y sin bucles acoplados de 1,000+ líneas.
  - `05_ui.lua` / `06_main.lua`: UI desacoplada de la lógica de juego y ciclo de vida limpio (`Unload()`).
- **Verificación local antes de probar en vivo**:
  - `luau-analyze` (0 warnings/errors)
  - `luau-compile --null` (sintaxis/bytecode válido)
  - Tests unitarios en `luau` con mocks para la lógica pura.

---

## 2. Referencia de APIs de Potassium (`docs.potassium.pro`)

### Entorno, Scripts y Memoria
- `getgenv() -> table`: entorno global persistente del ejecutor entre ejecuciones.
- `getrenv() -> table`: entorno global del cliente Roblox.
- `getgc(includeTables?: boolean) -> {any}`: objetos vivos en el GC de Luau (`true` incluye tablas/módulos).
- `getsenv(script) -> table`: entorno de un `LocalScript` o `ModuleScript`.
- `getloadedmodules() -> {ModuleScript}`: módulos cargados en memoria.
- `getscripts() -> {LocalScript | ModuleScript}`: todos los scripts del cliente.
- `getscriptbytecode(script) -> string`: bytecode para pre-filtrado rápido.
- `decompile(script) -> string`: decompilador Luau integrado.

### Closures, Hooking y Metatables
- `hookmetamethod(obj, metamethod, hook) -> origFn`: intercepta `"__namecall"`, `"__index"`, `"__newindex"`.
- `hookfunction(target, hook) -> origFn`: reemplaza funciones Luau/C.
- `getnamecallmethod() -> string`: método invocado dentro de `__namecall`.
- `checkcaller() -> boolean`: `true` si la llamada proviene del thread del ejecutor.
- `newcclosure(fn) -> fn`: envuelve una closure Luau como C-closure.
- `islclosure(fn)` / `iscclosure(fn)`: inspección de tipo de closure.
- `getrawmetatable(obj)` / `setreadonly(tbl, bool)`: lectura y modificación de metatables protegidas.

### Instancias, Cache, Propiedades y Signals
- `gethui() -> Instance`: contenedor oculto para UIs (`ScreenGui`).
- `cloneref(inst) -> Instance`: referencia proxy aislada para evadir checks de identidad.
- `cache.iscached(inst)`, `cache.replace(a, b)`, `compareinstances(a, b)`: manejo de cache y comparación real entre proxies.
- `gethiddenproperty(inst, prop)` / `sethiddenproperty(inst, prop, val)`
- `isscriptable(inst, prop)` / `setscriptable(inst, prop, bool)`
- `getcallbackvalue(inst, prop)`: obtiene callbacks internos (p.ej. `OnInvoke`).
- `getconnections(signal) -> {Connection}`: cada conexión soporta `:Enable()`, `:Disable()`, `:Fire(...)`, `:Disconnect()`.
- `firesignal(signal, ...)`: dispara conexiones Lua del signal.
- `firetouchinterest(targetPart, touchingPart, isTouching)`
- `fireproximityprompt(prompt)`
- `fireclickdetector(clickDetector, distance?)`

### Rendering (`DrawingImmediate` & `Drawing`)
- `DrawingImmediate.GetPaint(zIndex?: number) -> RBXScriptSignal`:
  - **Regla estricta**: las primitivas (`Line`, `Circle`, `FilledCircle`, `Rectangle`, `FilledRectangle`, `Triangle`, `Text`) **solo** pueden llamarse dentro del callback de `GetPaint(z):Connect(...)`. Llamarlas fuera lanza error.
- `Drawing.new(type)`: primitivas persistentes (`"Line"`, `"Text"`, `"Circle"`, `"Square"`, `"Image"`, `"Quad"`, `"Triangle"`) con `:Remove()` / `:Destroy()`.

### Input, Filesystem, Red y Utilidades
- **Input**: `keypress(vk)`, `keyrelease(vk)`, `mouse1press()`, `mouse1release()`, `isrbxactive()`.
- **Filesystem** (en workspace del ejecutor): `readfile`, `writefile`, `isfile`, `isfolder`, `makefolder`, `listfiles`, `getcustomasset`.
- **Red**: `request` / `http_request`, `WebSocket.connect(url)` (`:Send`, `:Close`, `.OnMessage`, `.OnClose`).
- **Utilidades**: `setclipboard`, `queue_on_teleport`, `setfpscap`, `identifyexecutor`, `saveinstance`, `crypt`, `debug`.
- **Simulación / Parallel Luau**: `isnetworkowner(part)`, `getactors()`, `run_on_actor(actor, fnOrCode)`.

---

## 3. Reglas Críticas y Gotchas (Errores Prohibidos)

1. **Comparación con `gethui()` / `cloneref()`**:
   - **Nunca** validar `gui.Parent == container` porque `gethui()`/`cloneref()` devuelven proxies distintos y `==` da `false` aunque haya montado bien. Verificar `ok and gui.Parent ~= nil` o `compareinstances`.
2. **No asumir nombres ni coordenadas sin probe**:
   - Nada de coordenadas mágicas ni nombres adivinados de remotos. Todo sale del `probe` + `decompile` o del escaneo dinámico en runtime.
3. **Hooks seguros**:
   - En `__namecall`, poner `if checkcaller() then return old(...) end` al principio y envolver en `newcclosure`.
4. **Re-ejecución limpia (`Unload`)**:
   - Guardar el handle en `getgenv().LaMatanza_<Proyecto>` y llamar a `Unload()` al inicio para limpiar conexiones (`RunService`, `GetPaint`, `UserInputService`), teclas presionadas y UI previa.
5. **No bloquear el hilo principal**:
   - Cualquier `InvokeServer` o espera va en `task.spawn` con guardas, nunca en `RenderStepped`/`Heartbeat` ni en la carga inicial.

---

## 4. Qué Falló en `lamatanza_stm` (Para No Repetirlo)

- `02_farm.lua` creció a ~1,450 líneas mezclando pathing, física de vehículos, coordenadas hardcodeadas y heurísticas sin haber validado el flujo real del servidor.
- Para proyectos nuevos (**Steal An Egg** y futuros), cada feature se diseña **después** de leer el `probe` real y se mantiene en módulos cortos, legibles y testeables.
