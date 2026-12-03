# LA MATANZA // dev h4h4hh4h4hh4 — Steal An Egg (Potassium · BAC-Safe)

Script modular para **Steal An Egg** (`PlaceId 107778070777162`, Roblox), diseñado para **Potassium** con arquitectura **BAC-Safe** (navegación física real por `Humanoid:MoveTo` + `PathfindingService`, cero teleports instantáneos, cero `BodyVelocity`, cero overrides de `WalkSpeed`/`CanCollide`, un único `ScreenGui` en `gethui()`).

## Ejecución rápida en Potassium

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/tier22413-dev/lamatanza-stealanegg/main/LaMatanza_StealAnEgg.lua"))()
```

Abrí/ocultá el menú con **`RightShift`** o tocando la píldora **`[LM] MENU`**.

## Tabs principales
- **EGGS**: `Auto Steal Matching Eggs` (camina hasta el huevo esquivando guardias, llama `CarryFieldEgg` a `<= 6.5` studs y regresa por `StartArea` a tu `PetArea`), `Auto Place Unplaced Eggs` y `Auto Hatch Ready Eggs`.
- **BASE**: `Auto Collect Offline Money`, `Auto Equip Best Pets (WearBest)`, `Auto Train Treadmill` (camina a `TreadmillBottom` antes de iniciar), `Auto Upgrade Base` y `Auto Upgrade Treadmill`.
- **VISUALS**: `DrawingImmediate` ESP para huevos (color por rareza, mutaciones, escala y distancia) + Watermark.
- **NAV**: `STOP WALKING NOW`, `Walk -> My Plot` y caminata automática a cualquiera de los 16 biomas.
- **CONFIG**: guardar/cargar perfil JSON (`lamatanza_stealanegg/cfg_default.json`) y `UNLOAD SCRIPT COMPLETELY`.

## Compilación y tests locales
```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
```
