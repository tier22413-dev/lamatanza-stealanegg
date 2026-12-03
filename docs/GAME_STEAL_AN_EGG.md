# Steal An Egg — Análisis del Juego

- **Nombre**: Steal An Egg (`and Collect Rare Pets`)
- **PlaceId**: `107778070777162` | **UniverseId**: `10563114921`

## Loop Principal Documentado
1. **Robar huevos en biomas**: entrar a biomas (`Forest`, `Abyss Ocean`, `Alien`, `Tundra`, etc.), agarrar huevos (`E` / `ProximityPrompt`) esquivando guardias NPC y llevarlos a tu base/corral (`pen`).
2. **Incubación y ciclo de 5 min**: los huevos incuban en tu base; cada 5 minutos hay un reset (~4m50s activo + 10s de noche/reset con **30x velocidad de incubación**). Huevos `Secret` / `Eternal` / `Divine` disparan anuncio en el server.
3. **Tamaño, Peso y Mutaciones**: los $/s del pet escalan con rareza, tamaño/peso del huevo y mutaciones (naturales o aplicadas).
4. **Velocidad y Progresión**: `Speed` (entrenamiento en `Treadmill` + `Trails`) desbloquea biomas avanzados y permite escapar de los guardias.
5. **Base, Pets y Fuse Machine**: recolectar cash pasivo de los pets equipados, expandir slots de base/corral y fusionar 3 pets iguales en la `Fuse Machine`.

## Qué debe confirmar `probe.lua` en vivo
- Estructura exacta de bases/plots del jugador y cómo se identifica "tu base".
- Dónde spawnean los huevos en `Workspace`, qué atributos/propiedades traen (rareza, peso, tamaño, mutación, bioma).
- Cómo funcionan los guardias (¿hitbox `Touched`, distancia, `Humanoid`, raycast?) y las puertas de velocidad de cada bioma.
- Remotos exactos en `ReplicatedStorage` para: recoger huevo, depositar en base, eclosionar, recolectar cash, entrenar en treadmill, comprar upgrades/slots, fusionar pets.
