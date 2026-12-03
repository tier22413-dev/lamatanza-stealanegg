# LA MATANZA // dev h4h4hh4h4hh4 — Steal An Egg (Potassium)

Script modular para **Steal An Egg** (`PlaceId 107778070777162`, Roblox), construido sobre contratos verificados del cliente para **Potassium** (`DrawingImmediate`, `gethui`, `cloneref`, `firetouchinterest`, `Unload()` limpio).

## Ejecución rápida en Potassium

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/tier22413-dev/lamatanza-stealanegg/main/LaMatanza_StealAnEgg.lua"))()
```

Abrí/ocultá el menú con **`RightShift`** o tocando la píldora **`[LM] MENU`**.

## Tabs principales
- **EGGS**: `Auto Steal Matching Eggs` (filtro por rareza mínima, mutaciones, escala y bioma), `Auto Place Unplaced Eggs`, `Auto Hatch Ready Eggs` y botones instantáneos.
- **BASE**: `Auto Collect Plot Coins`, `Auto Collect Offline Money`, `Auto Equip Best Pets (WearBest)`, `Auto Train Treadmill`, `Auto Upgrade Base` y `Auto Upgrade Treadmill`.
- **VISUALS**: `DrawingImmediate` ESP para huevos en el mapa (color por rareza, mutaciones, escala y distancia) + Watermark.
- **PLAYER**: `WalkSpeed`, `JumpPower`, `Fly`, `Noclip`, `Anti-AFK` y teleports dinámicos a los 16 biomas.
- **CONFIG**: guardar/cargar perfil JSON (`lamatanza_stealanegg/cfg_default.json`) y `UNLOAD SCRIPT COMPLETELY`.

## Compilación y tests locales
```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
```
