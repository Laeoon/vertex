# VERTEX — Arquitectura Técnica

> Fuente única de verdad técnica del repositorio. Para pruebas, ver `tests/runner/run_all.gd`.

## 1. Visión General
**VERTEX** es un juego táctico de ciberseguridad y teoría de grafos desarrollado en **Godot 4.x (GDScript con tipado estricto)** y renderizado procedural 2D (`GL Compatibility`).

## 2. Estructura de Directorios

```text
vertex/
├── core/                  # Dominio puro, grafo, algoritmos y autoloads
│   ├── agents/            # Pathfinding defensivo, analizador estratégico, min-heap
│   ├── autoloads/         # AudioManager, SceneParams, SceneTransition, SettingsManager, LocaleManager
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
│   ├── system/            # LevelRegistry, LevelLoaderV2, LevelSelectScreen, ProgressUtil, SlotManager
│   └── ui/                # Brand, CyberBackground, CinematicOverlay, AudioSpectrumVisualizer
├── assets/                # Fuentes, audio y recursos gráficos
├── design/                # Especificaciones visuales y artboards de referencia
└── tests/                 # Suite headless automatizada (runner/run_all.gd + validate_levels.gd)
```

## 3. Modos de Juego y Primitivas Matemáticas
- **Heist (`VEX`)**: Optimización de rutas bajo presupuesto de movimiento y presión determinista (`DefensivePathfinder` / Dijkstra + `AIBlocker` + `PursuitSystem` con exposición `0..100`).
- **Hacker (`N0X`)**: Intrusión ofensiva con mecánicas de sigilo, ruido IDS y exploits (`BYPASS`, `ESCALATE`, `PERSIST`, `HONEYPOT`, `SCAN`).
- **Cybersecurity (`AEGIS`)**: Defensa asimétrica por turnos (`DefenderBrain`, corte mínimo / flujo máximo Edmonds-Karp, firewalls, cuarentena y niebla de guerra).
- **Sector 0 (`KAIN`)**: Niveles especiales multi-etapa y multi-grafo encadenados (`MultiStageDirector`, `MultiDaemonController`).

## 4. Schemas de Niveles (`LevelLoaderV2`)
- Soporta formato **v1** (`*.json` + `*.tres`) y formato **v2** (`*.level.json` autocontenido).
- Todos los niveles registrados en `juego/system/level_registry.gd` deben declarar `par_turnos` y `par_coste` (`0.0` en niveles de Defensa) y validar solubilidad y curva IPT mediante `tests/validate_levels.gd`.

## 5. Verificación Headless
```bash
godot --headless --path /home/laeoon/vertex --script res://tests/runner/run_all.gd
```
