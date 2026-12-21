class_name ProgressService extends RefCounted
## Encapsula la persistencia de progreso y el cálculo de estrellas (modo ataque).
##
## Extraído de `juego_ataque.gd` (fase-0/slice-5, tareas 5.1–5.4) siguiendo el
## patrón `AIBlocker`/`PursuitSystem`: RefCounted con referencia `_game` al
## juego. Responsable de las escrituras de progreso en tiempo de ejecución
## (estrellas, stats de victoria/derrota) hacia `user://progress.cfg` y
## `user://stats.cfg`.
##
## El menú principal y la pantalla de selección de nivel tienen sus propias
## copias de `_cargar_progreso()` — esas se consolidan en Slice 6
## (`ProgressUtil`). Este módulo cubre SOLO el lado del juego (runtime writes).
##
## Contrato conductual (equivalencia con la lógica original inline):
##   - `calculate_stars()` reproduce exactamente el cuerpo del viejo
##     `_calcular_estrellas()`: ratio de movement_points si `max_movement_points
##     > 0`, sino cost_ratio vs `STAR_THRESHOLDS` y turn_ratio vs max_turns.
##   - `save(nuevas_estrellas)` reproduce el viejo `_guardar_progreso()` +
##     tracking de stats de victoria en `user://stats.cfg`.
##   - `record_loss()` reproduce el tracking de stats de derrota que vivía en
##     `_perder()`.
##   - `load_all()` es un static helper para lecturas desde el juego (usado por
##     `_draw` para mostrar estrellas en game over).
##   - Regla E3 (nodos bonus): si el nivel declara `bonus_nodes` y el jugador
##     visitó TODOS durante la partida, `calculate_stars()` devuelve 3 como
##     PISO sobre el cálculo por par (max(calculado, 3)). Recolectarlos cuesta
##     presupuesto/turnos, así que se premia independiente del ratio.

const DefensivePathfinder = preload("res://core/agents/defensive_pathfinder.gd")
const LevelRegistryClass = preload("res://juego/system/level_registry.gd")
const HACKER_STEALTH_NOISE_MAX: int = 60
const HACKER_CRITICAL_NOISE: int = 85
const TUTORIAL_PARS: Dictionary = {
	"tutorial1": {"par_turnos": 2, "par_coste": 4.0},
	"tutorial2": {"par_turnos": 4, "par_coste": 7.0},
	"tutorial3": {"par_turnos": 5, "par_coste": 9.0},
	"tutorial6": {"par_turnos": 5, "par_coste": 12.0},
	"tut_heist_3": {"par_turnos": 5, "par_coste": 9.0},
	"tut_heist_4": {"par_turnos": 6, "par_coste": 10.0},
}

var _game: Node  # referencia a juego_ataque.gd
static var _par_cache: Dictionary = {}  # level_id -> {par_turnos, par_coste} (static lazy)


func setup(game: Node) -> void:
	"""Configura el servicio de progreso con la referencia al juego."""
	_game = game


func get_par_targets() -> Dictionary:
	return _par_del_nivel()


# ─── API pública ────────────────────────────────────────────────────

func calculate_stars() -> int:
	"""Calcula las estrellas ganadas (Heist + Hacker con sigilo)."""
	if _game == null:
		return 1

	var estrellas: int = _calculo_base()

	# Modo Hacker: 3★ exige disciplina de sigilo (ruido < 60%); alerta crítica (>= 85%) topea en 1★.
	if bool(_game.get("hacker_mode")) and _game.hacker_state is Dictionary:
		var noise: int = int(_game.hacker_state.get("noise", 0))
		if noise >= HACKER_CRITICAL_NOISE:
			estrellas = mini(estrellas, 1)
		elif noise >= HACKER_STEALTH_NOISE_MAX:
			estrellas = mini(estrellas, 2)

	# Regla E3: visitar TODOS los nodos bonus garantiza 3★ como piso —
	# max(calculado, 3) sobre cualquier rama de cálculo (par, presupuesto
	# legacy o coste óptimo).
	if not _game.bonus_nodes.is_empty() and _game.bonus_visitados.size() >= _game.bonus_nodes.size():
		estrellas = maxi(estrellas, 3)
	if bool(_game.get("route_hint_used")):
		estrellas = mini(estrellas, 2)
	return estrellas


func get_star_breakdown() -> Dictionary:
	"""Devuelve el desglose legible de criterios de estrellas para UI/Overlay."""
	var stars: int = calculate_stars()
	if _game == null:
		return {"stars": stars, "summary": "", "par_turnos": 0, "par_coste": 0.0}

	var par: Dictionary = _par_del_nivel()
	var par_t: int = int(par.get("par_turnos", 0))
	var par_c: float = float(par.get("par_coste", 0.0))
	var parts: PackedStringArray = []

	if par_t > 0:
		var t_ok: bool = _game.turn <= par_t
		parts.append("Turnos: %d/%d %s" % [_game.turn, par_t, "✓" if t_ok else "✗"])
	else:
		parts.append("Turnos: %d" % _game.turn)

	if par_c > 0.0:
		var c_ok: bool = _game.player_total_cost <= par_c + 0.001
		parts.append("Coste: %.1f/%.1f %s" % [_game.player_total_cost, par_c, "✓" if c_ok else "✗"])

	if bool(_game.get("hacker_mode")) and _game.hacker_state is Dictionary:
		var noise: int = int(_game.hacker_state.get("noise", 0))
		var s_ok: bool = noise < HACKER_STEALTH_NOISE_MAX
		parts.append("Ruido: %d%%/<%d%% %s" % [noise, HACKER_STEALTH_NOISE_MAX, "✓" if s_ok else "✗"])

	if not _game.bonus_nodes.is_empty():
		var b_ok: bool = _game.bonus_visitados.size() >= _game.bonus_nodes.size()
		parts.append("Bonus: %d/%d %s" % [_game.bonus_visitados.size(), _game.bonus_nodes.size(), "★" if b_ok else "·"])

	if bool(_game.get("route_hint_used")):
		parts.append("Pista usada (máx 2★)")

	return {
		"stars": stars,
		"summary": "  ·  ".join(parts),
		"par_turnos": par_t,
		"par_coste": par_c,
	}


func _calculo_base() -> int:
	"""Cálculo clásico de estrellas sin la regla E3.

	  1. Si el nivel define par (par_turnos/par_coste en su JSON, slice 5):
	     estilo golf — jugar EN el par es 3★; coste ≤1.5×par o turnos
	     ≤1.25×par es 2★; más allá, 1★. El presupuesto deja de definir
	     estrellas (queda como restricción de supervivencia).
	  2. Si `max_movement_points > 0`: ratio de puntos restantes (legacy).
	  3. Sino: ratio de coste real vs óptimo (STAR_THRESHOLDS) y ratio de
	     turnos vs max_turns. Devuelve el mínimo de ambas categorías."""
	if _game == null:
		return 1

	var par: Dictionary = _par_del_nivel()
	if not par.is_empty():
		var cost_stars: int = 1
		if par["par_coste"] > 0:
			var cost_ratio: float = _game.player_total_cost / par["par_coste"]
			cost_stars = 3 if cost_ratio <= _game.STAR_THRESHOLDS[0] else (2 if cost_ratio <= _game.STAR_THRESHOLDS[1] else 1)
		var turn_stars: int = 3
		if par["par_turnos"] > 0:
			var turn_ratio: float = float(_game.turn) / float(par["par_turnos"])
			turn_stars = 3 if turn_ratio <= 1.0 else (2 if turn_ratio <= 1.25 else 1)
		return mini(cost_stars, turn_stars)

	if _game.max_movement_points > 0:
		var ratio: float = float(_game.movement_points) / float(_game.max_movement_points)
		if ratio >= 0.5:
			return 3
		if ratio >= 0.25:
			return 2
		return 1

	var optimal_cost: float = 0.0
	var prev: StringName = _game.start_node
	for wp in _game.waypoints:
		var seg: Dictionary = DefensivePathfinder.find_path_with_cost(_game.graph, prev, wp, null)
		if not seg["reachable"]:
			return 1
		optimal_cost += seg["cost"]
		prev = wp
	var seg_final: Dictionary = DefensivePathfinder.find_path_with_cost(_game.graph, prev, _game.target_node, null)
	if not seg_final["reachable"]:
		return 1
	optimal_cost += seg_final["cost"]

	if optimal_cost <= 0:
		return 1

	var cost_ratio: float = _game.player_total_cost / optimal_cost
	var cost_stars: int = 3 if cost_ratio <= _game.STAR_THRESHOLDS[0] else (2 if cost_ratio <= _game.STAR_THRESHOLDS[1] else 1)

	var turn_stars: int = 3
	if _game.max_turns > 0:
		var turn_ratio: float = float(_game.turn) / float(_game.max_turns)
		turn_stars = 3 if turn_ratio <= 0.5 else (2 if turn_ratio <= 0.75 else 1)

	return mini(cost_stars, turn_stars)


func save(nuevas_estrellas: int) -> void:
	"""Guarda estrellas y stats de victoria (portado de `_guardar_progreso`).

	Actualiza `user://progress.cfg` solo si `nuevas_estrellas` supera el
	récord previo. Registra victoria en `user://stats.cfg`."""
	if _game == null:
		return
	var key: String = _level_key()

	# Progreso (estrellas)
	var cfg: ConfigFile = ConfigFile.new()
	var prog_path := ProgressUtil.get_progress_file_path()
	var err: int = cfg.load(prog_path)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		GameLogger.error("ProgressService", "Error cargando progress: %d" % err)
	var prev: int = cfg.get_value("estrellas", key, 0)
	if nuevas_estrellas > prev:
		cfg.set_value("estrellas", key, nuevas_estrellas)
		cfg.set_value("estrellas", key + "_mejor_coste", _game.player_total_cost)
		cfg.save(prog_path)
		SlotManager.invalidate_cache()
		GameLogger.info("ProgressService", "Progreso guardado: %s → %d estrellas" % [key, nuevas_estrellas])
		if prev > 0:
			_game.mensaje_estado += " (nuevo record!)"

	# Estadísticas extendidas
	var stats_cfg := ConfigFile.new()
	var stats_path := SlotManager.get_stats_path()
	stats_cfg.load(stats_path)
	var wins: int = stats_cfg.get_value("stats", "total_wins", 0)
	stats_cfg.set_value("stats", "total_wins", wins + 1)

	# Track per-level wins
	var level_wins: int = stats_cfg.get_value("levels", key + "_wins", 0)
	stats_cfg.set_value("levels", key + "_wins", level_wins + 1)

	stats_cfg.set_value("stats", "best_streak", maxi(stats_cfg.get_value("stats", "best_streak", 0), 1))
	stats_cfg.save(stats_path)

	# Persistir Nodo Dorado si se aseguraron todos los bonus_nodes del nivel
	if _game.bonus_nodes.size() > 0 and _game.bonus_visitados.size() >= _game.bonus_nodes.size():
		ProgressUtil.mark_golden_node_collected(key)

	# Persistir expedientes .ENC recolectados solo al ganar la misión
	if "data_collected" in _game and _game.data_collected is Array:
		for enc_item in _game.data_collected:
			var enc_file: String = str(enc_item)
			if not enc_file.is_empty():
				ProgressUtil.mark_enc_discovered(enc_file)

	# Auto-descubrir expedientes clasificados de Sector 0 al superar cada misión
	const SECTOR0_ENC_REWARDS: Dictionary = {
		"secret_root": ["SEC_0_KERNEL_SNAPSHOT.enc"],
		"sector_0_1": ["DOSSIER_KAIN.enc"],
		"sector_0_2": ["DAEMON_EXFIL.enc"],
		"sector_0_3": ["DAEMON_FUZZ.enc", "DAEMON_CORDON.enc"],
	}
	if SECTOR0_ENC_REWARDS.has(key):
		var rewards: Array = SECTOR0_ENC_REWARDS[key]
		for reward_file in rewards:
			ProgressUtil.mark_enc_discovered(str(reward_file))


func record_loss() -> void:
	"""Registra derrota en stats (portado del tracking en `_perder`)."""
	if _game == null:
		return
	var stats_cfg := ConfigFile.new()
	var stats_path := SlotManager.get_stats_path()
	stats_cfg.load(stats_path)
	var losses: int = stats_cfg.get_value("stats", "total_losses", 0)
	stats_cfg.set_value("stats", "total_losses", losses + 1)
	var key: String = _level_key()
	var level_losses: int = stats_cfg.get_value("levels", key + "_losses", 0)
	stats_cfg.set_value("levels", key + "_losses", level_losses + 1)
	stats_cfg.set_value("stats", "total_attempts", stats_cfg.get_value("stats", "total_attempts", 0) + 1)
	stats_cfg.save(stats_path)


static func load_all() -> Dictionary:
	"""Carga todo el progreso guardado (portado de `_cargar_progreso`).

	Devuelve `{level_key: estrellas}` excluyendo las claves `_mejor_coste`."""
	return ProgressUtil.cargar_progreso()


# ─── Helpers internos ───────────────────────────────────────────────

## Par del nivel actual (slice 5): {par_turnos, par_coste} leído del JSON del
## nivel vía LevelRegistry (cacheado — calculate_stars corre por frame).
## Vacío si el nivel no define par (fallback a la lógica legacy).
func _par_del_nivel() -> Dictionary:
	var key: String = _level_key()
	if key == "":
		return {}
	if not _par_cache.has(key):
		var loc: Dictionary = LevelRegistryClass.find_level(key)
		var entry: Dictionary = {}
		if not loc.is_empty():
			var cfg: Dictionary = loc.get("config", {})
			var path: String = str(cfg.get("path", ""))
			if path != "":
				var data: Dictionary = LevelRegistryClass.load_level_data(path)
				if data.has("par_turnos") or data.has("par_coste"):
					entry = {
						"par_turnos": int(data.get("par_turnos", 0)),
						"par_coste": float(data.get("par_coste", 0.0)),
					}
		if entry.is_empty() and TUTORIAL_PARS.has(key):
			entry = TUTORIAL_PARS[key]
		_par_cache[key] = entry
	return _par_cache[key]


func _level_key() -> String:
	"""Devuelve la clave del nivel actual (portado de `_level_key`).

	Usa `_game.level_key` (poblado desde `SceneParams.level_key` en
	`_ready` del juego) si está definido; sino deriva del nombre del
	archivo del grafo."""
	if _game.level_key != "":
		return _game.level_key
	var path: String = _game.graph_path
	return path.get_file().trim_suffix(".tres")
