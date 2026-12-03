# Steal An Egg — Análisis Técnico & Seguridad Anti-Cheat (Probes 1–AC2)

- **Nombre**: Steal An Egg (`and Collect Rare Pets`)
- **PlaceId**: `107778070777162` | **UniverseId**: `10563114921`
- **CheaterServer**: `80978566387592` (`ReplicatedStorage.Shared.Modules.Environment`)

## Arquitectura Anti-Cheat Detectada (`CODE BAC-4512` & CheatRun)
1. **BAC (`bac.observer`) + Error 267 (`CODE BAC-4512`)**:
   - Penaliza teleports instantáneos (`hrp.CFrame = ...`), `BodyVelocity` / `BodyGyro` / `LinearVelocity` inyectados en el personaje, cambios forzados de `WalkSpeed` / `JumpPower` fuera de `WalkSpeedGovernor`, `Noclip` sobre partes del personaje (`FixCollisions` ya gestiona colisiones) y `firetouchinterest` a distancia.
2. **CheatRun / Strikes (`CmdrClient.Commands.testCheatRun`, `addStrike`, `getStrikes`)**:
   - Mide `Ground covered per walkspeed`: superar **2x** tu `WalkSpeed` legítima dispara `SustainedOverspeed` durante los robos de huevos y acumula strikes rumbo a `CheaterServer` (`80978566387592`).
3. **Barreras (`SafeZoneBarriers`, `GuardAreaGeometry`)**:
   - `WallStartCollision` bloquea atajos rectos entre la zona segura y los biomas; todo cruce debe pasar por la apertura `StartArea` / `SeparationLine` (`X ~ 545, Z ~ -363`).

## Reglas de Ingeniería Aplicadas (BAC-Safe)
- **Navegación 100% física (`Humanoid:MoveTo` + `PathfindingService`)**: cero `hrp.CFrame = ...`, cero `BodyMovers`, cero cambios a `WalkSpeed`/`JumpPower`/`CanCollide`.
- **Ruteo inteligente**: cruza siempre por `StartArea`/`SeparationLine` y esquiva guardias cercanos (`GuardAreas`) ajustando el vector de `MoveTo`.
- **Proximidad real antes de invocar remotos**: camina a `<= 6.5` studs del huevo antes de `CarryFieldEgg`, y a su `PetArea` / `TreadmillBottom` antes de plantar/eclosionar/entrenar.
- **Un único `ScreenGui` en `gethui()`** con toggles en `false` por defecto.
