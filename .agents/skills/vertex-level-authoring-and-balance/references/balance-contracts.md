# Contratos Congelados de Balance y Niveles en VERTEX

No romper estas aserciones existentes al editar niveles o reglas de estrellas:

- **`tests/ataque/_test_par_estrellas.gd`**: exige que `heist_n1` mantenga `par_turnos = 6` y `par_coste = 9.0` con umbrales `1.0x` (3★), `1.25x` turnos / `1.5x` coste (2★).
- **`tests/system/test_levels_data.gd`**: exige que `par_turnos` y `par_coste` aparezcan siempre juntos (`par_coste: 0.0` en niveles Defender), y que el inventario en disco coincida con `LevelRegistry.WORLDS`.
- **`tests/ataque/test_heist_sanity.gd`**: valida `detection_chance`, `has_firewall` y `security_spawn` exactos en `juego/nivel1/nivel1_red.tres`.
- **`tests/system/test_level_manager.gd`**: valida que `heist_n4.json` conserve la clave fallback `"eventos"` y `secret_root.json` mantenga 3 `eventos_alarma` y 12 `node_positions`.
- **`tests/system/test_defense_mechanics.gd`**: valida ciclo ping-pong de `DefenderBrain`, acumulación de `forensics_trace`, cuarentena y tope de `2★` cuando `telemetry_intercepted` es `true` bajo `fog_of_war`.
- **`tests/system/test_f2_1_loader_v2_and_acts.gd`**: valida `route_hint_used` limitando a máximo `2★`.
- **`tests/system/test_level_registry.gd`**: valida `typeof(cfg.get("difficulty")) == TYPE_INT` y `title` no vacío en todos los niveles registrados.
- **`tests/validate_levels.gd`**: valida curvas IPT ascendentes en `heist`, `hacker` y `cybersecurity`, y que Acto I de los mundos principales no supere `difficulty = 5`.
