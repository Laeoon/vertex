---
name: vertex-level-authoring-and-balance
description: "Trigger: VERTEX level, balance level, heist, hacker, cybersecurity, par_turnos, IPT, difficulty 1..10, validate_levels. Crear, auditar y rebalancear niveles de VERTEX respetando schemas v1/v2, determinismo y curva de 3 Actos."
license: Apache-2.0
metadata:
  author: laeoon
  version: "1.0"
---

## Activation Contract

Cargar al crear, auditar o rebalancear niveles de VERTEX en `heist`, `hacker`, `cybersecurity`, `secret` o `free_ops`, o al calibrar dificultad, objetivos `par_*` y estrellas.

## Hard Rules

- **Schemas y Registro:** Mantener compatibilidad total con `LevelLoaderV2` (v1 `*.json` + `.tres` y v2 `*.level.json`) y registrar cada nivel en `juego/system/level_registry.gd`. Declarar siempre `par_turnos` junto con `par_coste` (`par_coste: 0.0` en niveles Defender; `test_levels_data.gd` falla si falta uno).
- **Escala Realista `1..10` (3 Actos):** Acto I (`heist`, `hacker`, `cybersecurity`) en `1..5/10` (`5/10` jefes de Acto I); Sector 0 en `5..6/10`; Acto II en `4..7/10`; Acto III en `6..10/10` (`10/10` exclusivo del jefe final). Marcar jefes con `"is_boss": true` (nunca atar música de jefe a `difficulty`).
- **Doctrina Determinista:** Exposición determinista `0..100` en `PursuitSystem` (`-10` en nodos seguros); desempate determinista en `DefenderBrain` bajo `fog_of_war`; `max_firewalls = 1` sin victoria instantánea en turno 0; `min_cut >= 2` (o exploit viable) cuando la IA bloquea; sigilo `noise < 60%` para `3★` en Hacker.
- **Separación Espacial y Copy:** Mantener separación mínima de `24.0 px` entre nodos (celdas únicas en v2) y redactar textos canónicos en español neutro formal sin modismos ni regionalismos.
- **Preservar Contratos Congelados:** Antes de editar niveles existentes, verificar `references/balance-contracts.md`.

## Decision Gates

| Situación | Acción |
|---|---|
| Softlock por `ai_blocker` (`min_cut < 2`) | Garantizar `min_cut >= 2` o exploit `Persist`/`Bypass` alcanzable |
| Nivel trivial por rush directo | Ajustar costes/ruido/waypoints antes de rediseñar el grafo completo |
| Nivel de Defender nuevo o modificado | Incluir `"par_turnos"` > 0 y `"par_coste": 0.0` |
| Nuevo nivel jefe | Añadir `"is_boss": true` en `level_registry.gd` y respetar techo del Acto |

## Execution Steps

1. Editar el archivo de nivel (`.json` / `.tres` / `.level.json`) y su entrada en `juego/system/level_registry.gd` con tipado estricto y español neutro.
2. Ejecutar el validador estático y de curvas: `timeout 20 godot --headless --path /home/laeoon/vertex res://tests/validate_levels.tscn`.
3. Ejecutar el auditor con IA activa: `timeout 120 godot --headless --path /home/laeoon/vertex res://tests/balance/_audit_all_levels.tscn`.
4. Verificar estrellas y suite completa: `timeout 20 godot --headless --path /home/laeoon/vertex res://tests/ataque/_test_par_estrellas.tscn` y `godot --headless --path /home/laeoon/vertex --script res://tests/runner/run_all.gd`.

## Output Contract

Devolver:
- Cambios aplicados por nivel/parámetro y su justificación táctica.
- Tabla comparativa de métricas (`IPT`, `min_cut`, `par`, tasa de victoria ingenua vs. táctica).
- Resultado exacto de `validate_levels.tscn`, `_test_par_estrellas.tscn` y `run_all.gd`.

## References

- `references/balance-contracts.md` — contratos congelados por suites de regresión de VERTEX.
