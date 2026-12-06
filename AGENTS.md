# VERTEX (Godot 4.x / GDScript) Code Review Rules for GGA

1. **Strict Static Typing**: Enforce strict static typing in GDScript 4.x. Never assign `Object` or `Resource` instances (such as `NetworkNodeResource`) directly to untyped `Dictionary` keys or variables without safely casting or accessing `.metadata`.
2. **Zero-Hang Headless Testing**: All tests must run cleanly in headless mode. Use `call_deferred("_run_tests")`, bounded timeouts, and avoid blocking waits or waiting for physical input devices.
3. **Custom Rendering & UI Safety**: In custom `_draw()` renderers (`game_renderer.gd`, `level_select_screen.gd`, `profile_renderer.gd`, `database_renderer.gd`), draw full-screen backgrounds before applying camera transforms `draw_set_transform(pan, 0.0, Vector2(zoom, zoom))` and prevent HUD text/chip overlaps.
4. **Architecture & Localization**: Maintain clean architecture and formal neutral Spanish for canonical narrative strings alongside `es`/`en`/`pt` localization keys.

## Project Skills

- `vertex-level-authoring-and-balance` (`.agents/skills/vertex-level-authoring-and-balance/SKILL.md`): Trigger: `VERTEX level, balance level, heist, hacker, cybersecurity, par_turnos, IPT, difficulty 1..10, validate_levels`. Crear, auditar y rebalancear niveles respetando schemas v1/v2, determinismo y la escala `1..10` de 3 Actos.

## Bitácora Local

- Antes de planificar o retomar trabajo en VERTEX, consultar `.local/VERTEX_BITACORA.md` (si existe localmente; está excluida de Git) y el espejo en Engram (`project: "vertex"`, `topic_key: "vertex/bitacora-roadmap"`). Actualizar ambos al cerrar cada hito.
- **Respaldo portátil (cambio de entorno o clon limpio):** Si no existen `.local/VERTEX_BITACORA.md` ni Engram, consultar `docs/ARCHITECTURE.md` (sección 6) y `docs/NARRATIVE.md` para retomar el estado y la hoja de ruta vigentes.

## Documentación y Convenciones de Markdown

- **Cero `.md` sueltos:** No crear archivos `.md` de planes, auditorías, notas temporales o reportes dentro del repositorio.
- **Fuente única privada (local, sin subir a Git):** Todo roadmap, estado entre sesiones y métricas vive exclusivamente en `.local/VERTEX_BITACORA.md` y Engram.
- **Fuente única pública (GitHub):** Mantener únicamente `README.md`, `CREDITS.md`, `AGENTS.md`, `docs/ARCHITECTURE.md` y `docs/NARRATIVE.md` (más `design/` solo para referencias visuales activas). Toda actualización técnica o narrativa edita esos archivos existentes en lugar de crear documentos paralelos.
- **Tareas ODD:** No acumular historiales en `odd/tasks/`; si se usa un documento temporal para una feature extensa, eliminarlo al cerrar e integrar la feature.
