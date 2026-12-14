# VERTEX — Arquitectura Técnica

> Fuente única de verdad técnica del repositorio (**versión actual `v0.8.0`**). Para pruebas, ver `tests/runner/run_all.gd` (**58 suites headless**).

## 1. Visión General
**VERTEX** es un juego táctico de ciberseguridad y teoría de grafos desarrollado en **Godot 4.7.2 (GDScript con tipado estricto)** y renderizado procedural 2D (`GL Compatibility`) con sprites PNG Hi-Bit.

## 2. Estructura de Directorios

```text
vertex/
├── core/                  # Dominio puro, grafo, algoritmos, configuración y autoloads
│   ├── agents/            # Pathfinding defensivo, analizador estratégico, min-heap
│   ├── autoloads/         # AudioManager, SceneParams, SceneTransition, SettingsManager, LocaleManager
│   ├── config/            # CosmeticCatalog (48 PNGs Hi-Bit, retratos Codec, 8 estelas, migración AEON)
│   └── network/           # NetworkGraphResource, NetworkNodeResource, NetworkEdgeResource, NetworkRuntime
├── escenas/               # Pantallas principales (menús, selector de mundos, bóveda, pantalla de carga)
├── juego/                 # Lógica jugable y renderizado por modo
│   ├── ataque/            # Modo Heist, Hacker y Defensa (JuegoAtaque, GameState, GameRenderer, AIBlocker, PursuitSystem, DefenderBrain)
│   ├── heist/             # Niveles Heist (Acto I)
│   ├── hacker/            # Niveles Hacker (Acto I)
│   ├── cyber/             # Niveles Cybersecurity (Acto I)
│   ├── defense/           # Niveles de introducción Defensa
│   ├── secret/            # Sector 0 (precuela multi-etapa)
│   ├── free_ops/          # Operaciones libres
│   ├── system/            # LevelRegistry, LevelLoaderV2, LevelSelectScreen, ProgressUtil, SlotManager, VaultStore
│   └── ui/                # Brand, CyberBackground, CinematicOverlay, AudioSpectrumVisualizer, VaultModules
├── assets/                # Fuentes, audio y sprites PNG Hi-Bit (hardware, player_nodes, corrupted, tactical, portraits, emblems)
├── design/                # Especificaciones visuales y artboards de referencia
└── tests/                 # Suite headless automatizada (58 suites: runner/run_all.gd + validate_levels.gd)
```

## 3. Modos de Juego y Primitivas Matemáticas
- **Heist (`VEX`)**: Optimización de rutas bajo presupuesto de movimiento y presión determinista (`DefensivePathfinder` / Dijkstra + `AIBlocker` + `PursuitSystem` con exposición `0..100`).
- **Hacker (`N0X`)**: Intrusión ofensiva con mecánicas de sigilo, ruido IDS y exploits (`BYPASS`, `ESCALATE`, `PERSIST`, `HONEYPOT`, `SCAN`).
- **Cybersecurity (`AEON`)**: Defensa asimétrica por turnos (`DefenderBrain`, corte mínimo / flujo máximo Edmonds-Karp, firewalls, cuarentena y niebla de guerra).
- **Sector 0 (`KAIN`)**: Niveles especiales multi-etapa y multi-grafo encadenados (`MultiStageDirector`, `MultiDaemonController`).

## 4. Schemas de Niveles (`LevelLoaderV2`)
- Soporta formato **v1** (`*.json` + `*.tres`) y formato **v2** (`*.level.json` autocontenido).
- Todos los niveles registrados en `juego/system/level_registry.gd` deben declarar `par_turnos` y `par_coste` (`0.0` en niveles de Defensa) y validar solubilidad y curva IPT mediante `tests/validate_levels.gd`.

## 5. Verificación Headless
```bash
godot --headless --path /home/laeoon/vertex --script res://tests/runner/run_all.gd
```

## 6. Estado del Proyecto y Hoja de Ruta (Handoff `v0.8.0`)

Esta sección sirve como punto de partida autocontenido cuando se trabaja desde un entorno nuevo o sin acceso a memoria local previa (`.local/VERTEX_BITACORA.md` / Engram).

### Estado actual verificado (`v0.8.0`)
- **Suites automatizadas:** **58/58 PASS** (`tests/runner/run_all.gd`, 0 errores) y auditoría de niveles (`tests/validate_levels.tscn`).
- **Contenido jugable actual:** Acto I completo (15 misiones en escala `1..5/10`: `heist_n1..n5`, `hacker_n1..n5`, `defense_n1` + `cyber_n1..n4`), Sector 0 completo (4 misiones en `5..6/10`: `secret_root` + `sector_0_1..3` con multi-etapa y 3 vs 1 real), `free_ops_01`, 10 tutoriales renovados, y La Bóveda con 6 pestañas (Insignias, Termlink `.ENC`, Terminal & `VTX-ACADEMY v2`, MusicBox FFT, Arcade `/usr/games/`, `06 // Aspectos`).
- **Lo ya integrado en `v0.8.0`:**
  - Tutoriales con tarjeta acoplada abajo, aislamiento modal de input, retículos honestos y prevención de auto-bucle.
  - Narrativa V2 100% en español neutro + Codecs automáticos al encadenar niveles con `[N] Siguiente`.
  - Heist Overhaul (Pulso Dijkstra `[P]` y checkpoints en orden libre) + Sector 0 (`0.1..0.3`) rediseñado con `transit_cost` reales, `par_turnos`/`par_coste` y motores multi-etapa / 3 vs 1 corregidos.
  - Consola QA (`F2` / `Ctrl+Shift+Q`) con pausa de escena sin lag y fixes visuales/hitboxes en todas las pantallas.

### Frentes de trabajo y prioridades
1. **En Standby (a cargo del equipo humano):** Ajustes y rediseño manual de sprites Hi-Bit. La base actual de 48 PNGs en `assets/sprites/` permanece operativa en el juego mientras los autores iteran manualmente sobre el arte.
2. **Prioridad Activa Inmediata — Cerrar Acto I + Sector 0 completos:**
   - **Historia y diálogos:** reescritura y pulido integral de narrativa y briefings en español neutro formal (`docs/NARRATIVE.md`, `juego/system/cinematic_registry.gd`, `juego/system/level_registry.gd`).
   - **Cinemáticas:** secuencia completa y enlazada de transmisiones Codec (incluyendo fachadas humanas/corporativas de Acto I y revelación de Daemons) y modo Red Vectorial para Acto I y Sector 0.
   - **Archivos `.ENC` y Termlink:** ampliar expedientes cifrados coleccionables (`juego/ui/vault_modules.gd`, `juego/ui/terminal_vfs.gd`, `juego/system/vault_store.gd`) y sus vías de obtención dentro de los niveles y consola.
   - **Pulido integral** de flujo, UX y detalles pendientes de Acto I y Sector 0.
3. **Siguientes oleadas (después de cerrar Acto I + Sector 0):**
   - **Audio y SFX:** nuevos temas musicales y efectos de sonido de retroalimentación (acciones, alertas, minijuegos).
   - **Acto II (La Colisión) y Acto III (La Reconfiguración):** diseño, autoría y balance de niveles respetando `.agents/skills/vertex-level-authoring-and-balance/SKILL.md` (schemas v1/v2, escala `1..10`, determinismo y `validate_levels.gd`).
   - **Minijuegos, Hexadecimal y Easter Egg DOOM 1993:** mejora de minijuegos existentes, mejora mecánica del minijuego hexadecimal + documentos coleccionables, y modo jugable *Kernel DOOM* a pantalla completa.

### Notas técnicas clave para continuar sin regresiones
- **Carga de sprites en headless:** `CosmeticCatalog.get_sprite_texture()` carga PNGs con `Image.load_from_file(ProjectSettings.globalize_path(res_path))` (fallback `ResourceLoader.load`) y `TEXTURE_FILTER_NEAREST`; evitar `preload()` directo sobre nuevos PNGs sin `.import` en pruebas headless.
- **Convenciones obligatorias:** tipado estricto GDScript 4.x (`AGENTS.md`), español neutro formal dentro del juego/docs, cero dependencias externas en el repositorio y **cero archivos `.md` paralelos** (todo cambio técnico o narrativo actualiza `docs/ARCHITECTURE.md` o `docs/NARRATIVE.md`).
