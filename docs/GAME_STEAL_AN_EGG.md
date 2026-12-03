# Steal An Egg — Análisis Técnico Verificado (Probes 1–5)

- **Nombre**: Steal An Egg (`and Collect Rare Pets`)
- **PlaceId**: `107778070777162` | **UniverseId**: `10563114921`

## Contratos Verificados en Cliente
- **Huevos en campo (`ReplicatedStorage.Client.EggState`)**:
  - `EggState.ReadFieldEggs().Records` contiene todos los huevos vivos con `Uid`, `AreaId`, `NestId`, `AssetCategory`, `AssetScale`, `Mutations`, `BottomCFrame`, `BoundsCFrame`, `State`.
  - `EggState.CarryFieldEgg(uid, slotKey)` invoca `RF/EggWorld/AskFieldEggCarry` (`{ Uid, FirstAreaSlotKey }`). Para huevos de la primera área (`AreaEggSlotIdentity.LooksLikeFirstAreaUid(uid)`), se pasa `AreaEggSlotIdentity.SlotKey(AreaId, NestId)`.
  - Al volver a la zona segura / `PetArea` del plot propio, el servidor redime el huevo al inventario (`RE/EggWorld/FieldEggRedeemVerdict`).
- **Plantado e Incubación (`EggState` + `EggPlacementController`)**:
  - `EggState.ReadOwnerEggs(lp.UserId)` lista los huevos propios; `EggState.IsReadyToHatch(uid)` indica si está listo.
  - `EggState.WearEggTool(uid)` → `EggState.PlantEgg(uid, localCF, 0)` donde `localCF = plot.CenterPoint.CFrame:ToObjectSpace(CFrame.new(worldPos))`.
  - `EggState.BeginHatch(uid)` (`RF/EggWorld/AskHatch`) → `EggState.FinishHatch(uid)` (`RF/EggWorld/AskFinishHatch`).
- **Base, Pets y Progresión (`PlotState`, `Save`, `Remotes`)**:
  - `PlotState.ResolveLocalSlot()` / `PlotState.ResolvePlot()` resuelve el plot propio (`Workspace.Plots[slot]` con `CenterPoint`, `ToUpdate.PetArea`, `TreadmillBottom`, `SpawnPoint`).
  - `Remotes.Haul.WearBest:InvokeServer()` equipa los mejores pets.
  - `Remotes.AwayEarnings.AskCollect:InvokeServer()` cobra `PendingOfflineMoney`.
  - `Remotes.Treadmill.AskWearStill:InvokeServer()` / `AskDoff:InvokeServer()` / `AskTierRaise:InvokeServer(id)`.
  - `Remotes.Homestead.AskBaseTierRaise:FireServer()` sube de nivel la base.
- **Anti-TP (`ObbyAntiTPClientController`)**:
  - Solo vigila la región `MonsterEventMap` / `AnticheatSuspendedRegion`, no el mapa principal.
