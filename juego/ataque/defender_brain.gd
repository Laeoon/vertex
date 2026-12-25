class_name DefenderBrain extends RefCounted
## Encapsula toda la lógica y estado del modo defensor.
## Emite señales para que juego_ataque.gd reaccione (UI, progreso, etc.).

signal defender_won(reason: String, stars: int)
signal defender_lost(reason: String)
signal message(text: String)
signal state_changed()
signal path_calculated(from: StringName, to: StringName, path: Array[StringName], cost: float)

const DEFENSIVE_PATHFINDER = preload("res://core/agents/defensive_pathfinder.gd")
const StrategicAnalyzer = preload("res://core/agents/strategic_analyzer.gd")

# ─── Estado defensor ──────────────────────────────────────────────
var firewall_cost: int = 2  # Costo de firewall (configurable por nivel)
var enemy_pos: StringName = &""
var enemy_start_node: StringName = &""
var enemy_target_node: StringName = &""
var enemy_path: Array[StringName] = []
var selected_edge: String = ""
var hovered_edge: String = ""
var defender_blocks_placed: int = 0
var defender_blocks_total_used: int = 0
var defender_blocks_per_turn: int = 2
var defender_block_duration: int = 4
var defender_max_blocks: int = 999
var node_firewalls: Dictionary = {}  # node_id -> true
var max_firewalls: int = 1
var firewall_mode: bool = false
var min_cut_analysis: Dictionary = {}

# ─── Nuevas mecánicas Blue Team (Fase 2) ───────────────────────────
var forensics_trace: float = 0.0          # 0.0 .. 100.0 (condición de victoria)
var base_trace_per_turn: float = 20.0     # +20% por turno contenido
var bonus_trace_on_divert: float = 10.0   # +10% si el atacante fue forzado a desvío o sondeo
var quarantined_nodes: Dictionary = {}    # {StringName: true} nodos en cuarentena / aislados
var quarantined_count: int = 0
var max_quarantines: int = 1
var ping_pong_mode: bool = true           # 1 acción defensiva = 1 respuesta inmediata del atacante
const GOLDEN_ANCHOR_TRACE_BONUS: float = 20.0
const RADAR_DURATION_TURNS: int = 2
const RADAR_TRACE_PENALTY: float = 5.0
var corrupted_golden_nodes: Dictionary = {}  # {StringName: true} Nodos Dorados pisados por el atacante
var corrupted_data_nodes: Dictionary = {}  # {StringName: true} Nodos de Datos pisados por el atacante
var enemy_stun_turns: int = 0
var enemy_bypasses: int = 1               # Stock de exploits del atacante hostil (Bypass)
var _initial_enemy_bypasses: int = 1
var last_exploit_used: String = ""        # Telemetría del último exploit ejecutado por la IA

# ─── Niebla de Guerra y Telemetría Oculta (Nivel 2+) ───────────────
var fog_of_war: bool = false              # Si true, la ruta roja del enemigo está oculta
var enemy_path_revealed: bool = false     # Si true, el defensor activó intercepción manual [P]
var telemetry_intercepted: bool = false   # Flag permanente: limita la partida a 2 estrellas máx
var radar_max_charges: int = 2
var radar_charges: int = 2
var radar_turns_remaining: int = 0

var _game: Node  # referencia a juego_ataque.gd
var _graph = null
var _runtime = null


func setup(game: Node, params: Dictionary) -> void:
	"""Configura el brain con referencias al juego y parámetros iniciales."""
	_game = game
	_graph = game.graph
	_runtime = game.runtime
	enemy_start_node = params.get("enemy_start", &"") as StringName
	enemy_target_node = params.get("enemy_target", &"") as StringName
	defender_blocks_per_turn = params.get("blocks_per_turn", 2)
	defender_block_duration = params.get("block_duration", 4)
	firewall_cost = params.get("firewall_cost", 2)
	max_firewalls = int(params.get("max_firewalls", 1))
	max_quarantines = int(params.get("max_quarantines", 1))
	radar_max_charges = int(params.get("radar_charges", 2))
	fog_of_war = params.get("fog_of_war", false)
	_initial_enemy_bypasses = int(params.get("enemy_bypasses", 1))


func init() -> void:
	"""Inicializa el estado del modo defensor."""
	if _graph == null:
		return
	enemy_pos = enemy_start_node
	defender_blocks_placed = 0
	defender_blocks_total_used = 0
	selected_edge = ""
	hovered_edge = ""
	node_firewalls.clear()
	quarantined_nodes.clear()
	quarantined_count = 0
	corrupted_golden_nodes.clear()
	corrupted_data_nodes.clear()
	enemy_stun_turns = 0
	forensics_trace = 0.0
	firewall_mode = false
	enemy_bypasses = _initial_enemy_bypasses
	last_exploit_used = ""
	enemy_path_revealed = false
	telemetry_intercepted = false
	radar_charges = radar_max_charges
	radar_turns_remaining = 0
	calc_enemy_path()
	message.emit("🛡️ DEFENSOR — Contén al intruso. Cada bloqueo avanza el turno y el rastreo.")
	GameLogger.info("DefenderBrain", "Defensor iniciado. Enemigo en: %s, objetivo: %s" % [enemy_pos, enemy_target_node])

	# Análisis estratégico — corte mínimo
	if _graph != null and enemy_start_node != &"" and enemy_target_node != &"":
		min_cut_analysis = StrategicAnalyzer.find_min_cut(_graph, enemy_start_node, enemy_target_node)
		if not min_cut_analysis.is_empty() and not min_cut_analysis["cut_edges"].is_empty():
			GameLogger.debug("DefenderBrain", "Corte mínimo: flujo máximo = %.1f, %d aristas sugeridas" % [
				min_cut_analysis.get("max_flow", 0.0),
				min_cut_analysis["cut_edges"].size()
			])
			var edge_list: String = ""
			for ce in min_cut_analysis["cut_edges"]:
				edge_list += " %s→%s" % [ce["from_id"], ce["to_id"]]
			GameLogger.debug("DefenderBrain", "Sugeridas:%s" % edge_list)
		else:
			GameLogger.debug("DefenderBrain", "Corte mínimo: sin resultados")
	state_changed.emit()


func calc_enemy_path() -> void:
	"""Recalcula la ruta del enemigo desde su posición actual hasta su objetivo."""
	if _graph == null or enemy_pos == &"" or enemy_target_node == &"":
		return
	if enemy_pos == enemy_target_node:
		enemy_path.clear()
		return
	var result: Dictionary = DefensivePathfinder.find_path_with_cost(_graph, enemy_pos, enemy_target_node, _runtime)
	if result["reachable"] and not result["path"].is_empty():
		enemy_path = result["path"]
		GameLogger.debug("DefenderBrain", "Ruta enemiga recalculada: %s" % str(enemy_path))
		path_calculated.emit(enemy_pos, enemy_target_node, enemy_path, result.get("cost", 0.0))
	else:
		enemy_path.clear()
		GameLogger.debug("DefenderBrain", "Enemigo sin ruta hacia %s" % str(enemy_target_node))


func block_edge(edge_key: String) -> void:
	"""Bloquea una arista. Si aísla al atacante → VICTORIA."""
	if _game.game_over or defender_blocks_placed >= defender_blocks_per_turn:
		return
	if defender_blocks_total_used >= defender_max_blocks:
		message.emit("⚠ Sin recursos de bloqueo disponibles")
		return
	var parts: PackedStringArray = edge_key.split("→")
	if parts.size() != 2:
		return
	var from_n: StringName = parts[0] as StringName
	var to_n: StringName = parts[1] as StringName

	if _is_blocked(edge_key):
		message.emit("⚠ Arista ya bloqueada")
		state_changed.emit()
		return

	var target_check: StringName = enemy_target_node if enemy_target_node != &"" else _game.target_node
	var orig: float = _find_original_cost(from_n, to_n)
	if orig < 0:
		message.emit("⚠ No existe conexión de %s a %s" % [str(from_n), str(to_n)])
		return

	# Verificar si está en la ruta actual del enemigo
	var is_in_path: bool = false
	if enemy_path.size() >= 2:
		for i in enemy_path.size() - 1:
			var ek: String = "%s→%s" % [str(enemy_path[i]), str(enemy_path[i + 1])]
			if ek == edge_key:
				is_in_path = true
				break

	# Bloquear via game (shared method)
	_block_edge_in_game(edge_key, from_n, to_n)
	defender_blocks_placed += 1
	defender_blocks_total_used += 1

	# Recalcular ruta
	var old_path_size: int = enemy_path.size()
	calc_enemy_path()

	selected_edge = edge_key
	GameLogger.debug("DefenderBrain", "DEFENSOR bloquea: %s (%d totales)" % [edge_key, defender_blocks_total_used])

	if ping_pong_mode and not _is_multi_daemon_active():
		# En modo Ping-Pong (1v1), cada bloqueo resuelve inmediatamente el turno y activa al atacante
		resolve_turn()
	else:
		var remaining: int = defender_blocks_per_turn - defender_blocks_placed
		if _is_multi_daemon_active() and remaining <= 0:
			resolve_turn()
			return
		var feedback: String = "✅ Arista bloqueada"
		if is_in_path:
			feedback += " (ruta principal cortada!)"
		elif old_path_size >= 2 and (enemy_path.is_empty() or enemy_path.size() < old_path_size):
			feedback += " (ruta forzada a desvío!)"
		else:
			feedback += " (ruta alternativa)"
		if remaining > 0:
			feedback += " — Quedan %d bloqueo(s). [Enter] para resolver" % remaining
		else:
			feedback += " — [Enter] para resolver"
		message.emit(feedback)
		state_changed.emit()


func _is_multi_daemon_active() -> bool:
	return _game != null and _game.get("_multi_daemon") != null and _game._multi_daemon.is_active()


func resolve_turn() -> void:
	"""Finaliza el turno del defensor, acumula trace EDR y mueve al atacante."""
	var is_over: bool = _game.game_over
	var cur_turn: int = _game.turn
	if is_over:
		return
	if defender_blocks_placed == 0:
		AudioManager.play_sfx("error")
		message.emit("⚠ Bloquea una ruta o usa una herramienta antes de avanzar el turno")
		state_changed.emit()
		return

	# Avanzar turno en el juego
	_game.turn = cur_turn + 1
	_limpiar_bloqueos_expirados()
	if radar_turns_remaining > 0:
		radar_turns_remaining -= 1
		if radar_turns_remaining <= 0 and fog_of_war:
			enemy_path_revealed = false

	# Acumular progreso de Trace Forense EDR
	var trace_gain: float = base_trace_per_turn
	var target_check: StringName = enemy_target_node if enemy_target_node != &"" else _game.target_node
	if _is_multi_daemon_active():
		var cc: int = _game._multi_daemon.get_contained_count(_graph, _runtime)
		trace_gain = 8.0 if cc <= 0 else (16.0 if cc == 1 else 26.0)
	else:
		var pre_path: Dictionary = DefensivePathfinder.find_path_with_cost(_graph, enemy_pos, target_check, _runtime)
		if not pre_path.get("reachable", false) or pre_path.get("path", []).size() < 2:
			# Si el atacante no tiene ruta directa libre, bonus por demorarlo/desviarlo
			trace_gain += bonus_trace_on_divert

	forensics_trace = minf(100.0, forensics_trace + trace_gain)
	GameLogger.debug("DefenderBrain", "Turno %d: Forensics Trace +%.1f%% -> %.1f%%" % [_game.turn, trace_gain, forensics_trace])

	# Chequeo de victoria por Trace Forense al 100%
	if forensics_trace >= 100.0:
		_win("¡Rastreo EDR completado! Origen del ataque neutralizado.")
		return

	move_enemy()
	if _game.game_over:
		return

	if _is_multi_daemon_active():
		if _game._multi_daemon.check_all_contained(_graph, _runtime):
			_win("¡Tríada contenida! EXFIL, FUZZ y CORDON fueron aislados del perímetro.")
			return
	else:
		# Si el atacante no puede alcanzar el objetivo Y no tiene aristas que atravesar, el asedio colapsa
		var post_check: Dictionary = DefensivePathfinder.find_path_with_cost(_graph, enemy_pos, target_check, _runtime)
		if not post_check.get("reachable", false) and enemy_bypasses <= 0:
			# Aceleración por contención absoluta sin salida
			forensics_trace = minf(100.0, forensics_trace + 25.0)
			if forensics_trace >= 100.0:
				_win("¡Atacante totalmente aislado! Rastreando y neutralizando enlace hostil.")
				return

	# Resetear estado del turno
	defender_blocks_placed = 0
	selected_edge = ""
	hovered_edge = ""
	calc_enemy_path()

	cur_turn = _game.turn
	var max_turns: int = _game.max_turns
	if max_turns > 0 and cur_turn >= max_turns:
		if enemy_pos != enemy_target_node:
			_win("¡Asedio resistido! El atacante agotó sus recursos de intrusión.")
		else:
			_lose("Atacante alcanzó %s justo a tiempo" % str(enemy_target_node))
		return

	var exploit_hint: String = " [!] ALERTA: Intruso usó BYPASS" if last_exploit_used == "bypass" else ""
	if _is_multi_daemon_active():
		var p_tag: String = " · FASE %d" % int(_game._multi_daemon.phase)
		message.emit("🛡️ Turno %d%s // TRACE EDR: %.0f%% — Contén a EXFIL, FUZZ y CORDON." % [cur_turn, p_tag, forensics_trace])
	else:
		message.emit("🛡️ Turno %d // TRACE EDR: %.0f%%%s — Selecciona arista para bloquear." % [cur_turn, forensics_trace, exploit_hint])
	state_changed.emit()


func move_enemy() -> void:
	"""Mueve al atacante con movimiento lateral adaptativo, bifurcación aleatoria y exploits reactivos."""
	if _game != null and _game.get("_multi_daemon") != null and _game._multi_daemon.is_active():
		var step_res: Dictionary = _game._multi_daemon.step_daemons(_graph, _runtime, _game)
		var drain: float = float(step_res.get("trace_drain", 0.0))
		if drain > 0.0:
			forensics_trace = maxf(0.0, forensics_trace - drain)
		if bool(step_res.get("breached", false)):
			_lose("¡Brecha crítica! Daemon %s alcanzó su pasarela de salida" % str(step_res.get("breached_id", "")))
			return
		if bool(step_res.get("all_contained", false)):
			_win("¡Tríada contenida! EXFIL, FUZZ y CORDON fueron aislados del perímetro.")
			return
		var moved_list: Array = step_res.get("moved", [])
		var ev_list: Array = step_res.get("events", [])
		var msg_3v1: String = "⚡ 3 DAEMONS: " + ", ".join(moved_list)
		if not ev_list.is_empty():
			msg_3v1 += " | " + " · ".join(ev_list)
			if _game.has_method("show_tactical_banner"):
				_game.show_tactical_banner(str(ev_list[0]), Color("#FF2A6D"))
			AudioManager.play_sfx("alert", 1.1)
		message.emit(msg_3v1)
		state_changed.emit()
		return

	if enemy_pos == &"":
		return
	if enemy_stun_turns > 0:
		enemy_stun_turns -= 1
		message.emit("⚡ ATACANTE FRENADO en %s por pulso dorado (1 turno)" % str(enemy_pos))
		state_changed.emit()
		return
	var target_check: StringName = enemy_target_node if enemy_target_node != &"" else _game.target_node
	last_exploit_used = ""

	# 1. Encontrar todos los vecinos salientes viables hacia el objetivo
	var candidate_moves: Array[Dictionary] = [] # [{to_id, cost, path}]
	for e in _graph.edges:
		if e == null or e.from_id != enemy_pos or quarantined_nodes.has(e.to_id):
			continue
		var ek: String = "%s→%s" % [e.from_id, e.to_id]
		if _is_blocked(ek):
			continue
		if _runtime != null and is_inf(_runtime.get_transit_cost(e.from_id, e.to_id)):
			continue

		var test_p: Dictionary = DefensivePathfinder.find_path_with_cost(_graph, e.to_id, target_check, _runtime)
		if test_p.get("reachable", false) and not test_p.get("path", []).is_empty():
			var total_cost: float = e.transit_cost + test_p.get("cost", 0.0)
			var sub_path: Array[StringName] = []
			sub_path.append(enemy_pos)
			for p_nid in test_p.get("path", []):
				sub_path.append(p_nid as StringName)
			candidate_moves.append({
				"to_id": e.to_id,
				"cost": total_cost,
				"path": sub_path
			})

	var next_step: StringName = &""

	if not candidate_moves.is_empty():
		# Ordenar candidatos de forma 100% determinista:
		# 1) menor coste total, 2) menos saltos, 3) desempate léxico estable por ID
		candidate_moves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var cost_a: float = float(a["cost"])
			var cost_b: float = float(b["cost"])
			if not is_equal_approx(cost_a, cost_b):
				return cost_a < cost_b
			var hops_a: int = (a["path"] as Array).size()
			var hops_b: int = (b["path"] as Array).size()
			if hops_a != hops_b:
				return hops_a < hops_b
			return String(a["to_id"]) < String(b["to_id"])
		)
		next_step = candidate_moves[0]["to_id"]
		enemy_path = candidate_moves[0]["path"]
	else:
		# 2. Movimiento Lateral (MITRE T1021): no hay ruta completa al objetivo; buscar vecino libre accesible
		var best_neighbor: StringName = &""
		var min_h_cost: float = INF

		for e in _graph.edges:
			if e == null or e.from_id != enemy_pos:
				continue
			var ek: String = "%s→%s" % [e.from_id, e.to_id]
			if _is_blocked(ek) or quarantined_nodes.has(e.to_id):
				continue
			if _runtime != null and is_inf(_runtime.get_transit_cost(e.from_id, e.to_id)):
				continue

			var test_p: Dictionary = DefensivePathfinder.find_path_with_cost(_graph, e.to_id, target_check, _runtime)
			var h_cost: float = test_p.get("cost", 99.0) if test_p.get("reachable", false) else 999.0
			if h_cost < min_h_cost:
				min_h_cost = h_cost
				best_neighbor = e.to_id

		if best_neighbor != &"":
			next_step = best_neighbor
			enemy_path = [enemy_pos, best_neighbor]
		elif enemy_bypasses > 0:
			# 3. Exploit Reactivo: si está totalmente bloqueado, usar BYPASS para romper el bloqueo más crítico
			for e in _graph.edges:
				if e == null or e.from_id != enemy_pos or quarantined_nodes.has(e.to_id):
					continue
				if node_firewalls.has(e.to_id) or node_firewalls.has(e.from_id):
					continue
				var ek: String = "%s→%s" % [e.from_id, e.to_id]
				if _is_blocked(ek):
					var is_temp_block: bool = true
					if _game != null and "blocked_edges" in _game:
						is_temp_block = _game.blocked_edges.has(ek)
					elif _game != null and "_blocked_edges" in _game:
						is_temp_block = _game._blocked_edges.has(ek)
					if not is_temp_block:
						continue
					enemy_bypasses -= 1
					last_exploit_used = "bypass"
					next_step = e.to_id
					enemy_path = [enemy_pos, e.to_id]
					if _game != null and _game.has_method("_unblock_edge"):
						_game._unblock_edge(ek)
					GameLogger.warn("DefenderBrain", "ATACANTE ejecuta EXPLOIT BYPASS en %s!" % ek)
					break

		if next_step == &"":
			# Atacante totalmente cercado y sin exploits disponibles este turno: sondea puertos
			GameLogger.debug("DefenderBrain", "ATACANTE contenido en %s. Sondeando puertos..." % enemy_pos)
			message.emit("¡ATACANTE contenido temporalmente en %s! Sondeando alternativas..." % str(enemy_pos))
			state_changed.emit()
			return

	GameLogger.debug("DefenderBrain", "ATACANTE: %s → %s (hacia %s)" % [enemy_pos, next_step, target_check])
	enemy_pos = next_step
	_corrupt_golden_if_stepped(enemy_pos)
	if _game.has_method("_on_enemy_moved"):
		_game._on_enemy_moved()
	path_calculated.emit(enemy_pos, enemy_target_node, enemy_path, 0.0)
	state_changed.emit()

	if enemy_pos == target_check:
		_lose("¡Brecha crítica! El atacante vulneró %s" % target_check)
		return
	if last_exploit_used == "bypass":
		message.emit("⚡ ¡ALERTA! Intruso usó BYPASS hacia %s" % str(enemy_pos))
	else:
		var msg_adv: String = "ATACANTE avanzó a %s — Bloquea rutas!" % str(enemy_pos)
		if not get_threatened_golden_nodes().is_empty():
			msg_adv += " ⚠ ¡ATACANTE A 1 SALTO DEL NODO DORADO!"
			AudioManager.play_sfx("alert", 1.1)
		message.emit(msg_adv)


func quarantine_node(node_id: StringName) -> void:
	"""Aisla de emergencia un nodo (Host Quarantine), cortando todas sus conexiones."""
	if _game.game_over:
		return
	if node_id == enemy_start_node or node_id == enemy_target_node:
		AudioManager.play_sfx("error")
		message.emit("⚠ No puedes aislar la entrada perimetral ni el Núcleo")
		return
	if quarantined_nodes.has(node_id):
		AudioManager.play_sfx("error")
		message.emit("⚠ Ese nodo ya está en cuarentena")
		return
	if quarantined_count >= max_quarantines:
		AudioManager.play_sfx("error")
		message.emit("⚠ Límite de cuarentenas alcanzado (%d/%d)" % [quarantined_count, max_quarantines])
		state_changed.emit()
		return
	if defender_blocks_placed >= defender_blocks_per_turn:
		AudioManager.play_sfx("error")
		message.emit("⚠ Sin acciones suficientes este turno para aislar un nodo")
		state_changed.emit()
		return
	if defender_blocks_total_used >= defender_max_blocks:
		AudioManager.play_sfx("error")
		message.emit("⚠ Sin recursos de bloqueo disponibles")
		state_changed.emit()
		return

	quarantined_nodes[node_id] = true
	quarantined_count += 1
	defender_blocks_placed += 1
	defender_blocks_total_used += 1
	AudioManager.play_sfx("quarantine")

	# Cortar todas las aristas entrantes y salientes en el runtime
	var severed: int = 0
	for e in _graph.edges:
		if e == null:
			continue
		if e.from_id == node_id or e.to_id == node_id:
			if _runtime != null:
				_runtime.set_transit_cost(e.from_id, e.to_id, INF)
			severed += 1

	calc_enemy_path()
	var feedback: String = "☣ NODO EN CUARENTENA: %s aislado de la red (%d aristas desconectadas)" % [str(node_id), severed]
	GameLogger.info("DefenderBrain", "CUARENTENA en %s: %d aristas desconectadas" % [node_id, severed])
	message.emit(feedback)
	state_changed.emit()

	if ping_pong_mode and not _is_multi_daemon_active():
		resolve_turn()
	elif _is_multi_daemon_active() and defender_blocks_placed >= defender_blocks_per_turn:
		resolve_turn()


func is_node_quarantined(node_id: StringName) -> bool:
	return quarantined_nodes.has(node_id)


## Si el atacante pisa un Nodo Dorado aún no anclado, queda corrompido y ya no
## se puede anclar.
func _corrupt_golden_if_stepped(node_id: StringName) -> void:
	if _game == null:
		return
	if "bonus_nodes" in _game and "bonus_visitados" in _game:
		if node_id in _game.bonus_nodes and not (node_id in _game.bonus_visitados) and not corrupted_golden_nodes.has(node_id):
			corrupted_golden_nodes[node_id] = true
			message.emit("☠ Nodo Dorado %s corrompido por el atacante" % str(node_id))
	if "data_nodes" in _game and _game.data_nodes is Dictionary and _game.data_nodes.has(str(node_id)):
		var d_visited: Array = _game.data_nodes_visited if "data_nodes_visited" in _game else []
		if not (node_id in d_visited) and not corrupted_data_nodes.has(node_id):
			corrupted_data_nodes[node_id] = true
			message.emit("☠ Expediente en %s destruido por el atacante" % str(node_id))


func get_threatened_golden_nodes() -> Array[StringName]:
	var threatened: Array[StringName] = []
	if _game == null or _graph == null or enemy_pos == &"":
		return threatened
	if not ("bonus_nodes" in _game and "bonus_visitados" in _game):
		return threatened
	for e in _graph.edges:
		if e == null or e.from_id != enemy_pos:
			continue
		var ek: String = "%s→%s" % [e.from_id, e.to_id]
		if _is_blocked(ek) or quarantined_nodes.has(e.to_id):
			continue
		if _runtime != null and is_inf(_runtime.get_transit_cost(e.from_id, e.to_id)):
			continue
		if (e.to_id in _game.bonus_nodes) and not (e.to_id in _game.bonus_visitados) and not corrupted_golden_nodes.has(e.to_id):
			if not (e.to_id in threatened):
				threatened.append(e.to_id)
	return threatened


func extract_data_node(node_id: StringName) -> void:
	"""Extracción rápida de expediente .ENC en nodo no comprometido (sin gastar bloqueos ni turno)."""
	if _game == null or _game.game_over or node_id == &"":
		return
	if not ("data_nodes" in _game and _game.data_nodes is Dictionary):
		return
	var data_key: String = str(node_id)
	if not _game.data_nodes.has(data_key):
		return
	if node_id in _game.data_nodes_visited:
		message.emit("✓ Ese expediente ya fue extraído")
		return
	if node_id == enemy_pos or corrupted_data_nodes.has(node_id):
		message.emit("⚠ Expediente comprometido por el atacante: no se puede extraer")
		return
	_game.data_nodes_visited.append(node_id)
	var enc_file: String = str(_game.data_nodes[data_key])
	if enc_file != "" and not _game.data_collected.has(enc_file):
		_game.data_collected.append(enc_file)
	var msg: String = "◈ EXPEDIENTE EXTRAÍDO: %s (gana para guardar)" % enc_file
	if _game.has_method("trigger_node_feedback"):
		_game.trigger_node_feedback(node_id, msg, Color("#00E5FF"), "scan", 1.35, 0.14)
	else:
		AudioManager.play_sfx("scan")
	message.emit(msg)
	state_changed.emit()


func anchor_golden_node(node_id: StringName) -> void:
	"""Anclaje EDR activo: asegura un Nodo Dorado durante el turno del defensor."""
	if _game.game_over or node_id == &"":
		return
	if not (node_id in _game.bonus_nodes):
		return
	if node_id in _game.bonus_visitados:
		message.emit("✓ Ese Nodo Dorado ya está asegurado")
		return
	if node_id == enemy_pos or corrupted_golden_nodes.has(node_id):
		message.emit("⚠ Nodo comprometido por el atacante: no se puede anclar")
		return
	if defender_blocks_placed + 1 > defender_blocks_per_turn:
		message.emit("⚠ Sin acciones suficientes este turno para anclar el Nodo Dorado")
		return

	_game.bonus_visitados.append(node_id)
	defender_blocks_placed += 1
	defender_blocks_total_used += 1
	# Recompensa del anclaje: +20% de rastreo forense, +1 bloqueo y freno de 1 turno al atacante.
	forensics_trace = minf(100.0, forensics_trace + GOLDEN_ANCHOR_TRACE_BONUS)
	defender_max_blocks += 1
	enemy_stun_turns = 1
	var anchor_msg: String = "★ NODO DORADO ANCLADO (%d/%d): %s (+%.0f%% TRACE, +1 bloqueo, atacante frenado)" % [_game.bonus_visitados.size(), _game.bonus_nodes.size(), str(node_id), GOLDEN_ANCHOR_TRACE_BONUS]
	if _game.has_method("trigger_node_feedback"):
		_game.trigger_node_feedback(node_id, anchor_msg, Color("#FFD166"), "win", 1.25, 0.28)
	else:
		AudioManager.play_sfx("click")
	message.emit(anchor_msg)
	state_changed.emit()

	if forensics_trace >= 100.0:
		_win("¡Rastreo EDR completado! Origen del ataque neutralizado.")
		return
	if ping_pong_mode and not _is_multi_daemon_active():
		resolve_turn()
	elif _is_multi_daemon_active() and defender_blocks_placed >= defender_blocks_per_turn:
		resolve_turn()


func place_firewall(node_id: StringName) -> void:
	"""Coloca un firewall PERMANENTE en un nodo."""
	if _game.game_over:
		return
	if node_id == enemy_pos or node_id == enemy_target_node:
		AudioManager.play_sfx("error")
		message.emit("⚠ No puedes poner firewall donde está el atacante o su objetivo")
		return
	if node_firewalls.has(node_id):
		AudioManager.play_sfx("error")
		message.emit("⚠ Ese nodo ya tiene firewall")
		return
	if node_firewalls.size() >= max_firewalls:
		AudioManager.play_sfx("error")
		message.emit("⚠ Límite de cortafuegos alcanzado (%d/%d)" % [node_firewalls.size(), max_firewalls])
		return
	if node_id == &"":
		return

	if defender_blocks_placed + firewall_cost > defender_blocks_per_turn:
		AudioManager.play_sfx("error")
		message.emit("⚠ Un firewall cuesta %d bloqueos — no te alcanzan (tienes %d/%d este turno)" % [firewall_cost, defender_blocks_per_turn - defender_blocks_placed, defender_blocks_per_turn])
		return
	if defender_blocks_total_used + firewall_cost > defender_max_blocks:
		AudioManager.play_sfx("error")
		message.emit("⚠ Sin presupuesto para más bloqueos")
		return

	# Bloquear TODAS las aristas entrantes al nodo permanentemente
	var edges_blocked: int = 0
	for e in _graph.edges:
		if e == null:
			continue
		if e.to_id != node_id:
			continue
		var ek: String = "%s→%s" % [e.from_id, e.to_id]
		if _is_blocked(ek):
			continue
		_runtime.set_transit_cost(e.from_id, e.to_id, INF)
		node_firewalls[node_id] = true
		edges_blocked += 1

	if edges_blocked == 0:
		AudioManager.play_sfx("error")
		message.emit("⚠ No hay aristas entrantes que bloquear en %s" % str(node_id))
		return

	defender_blocks_placed += firewall_cost
	defender_blocks_total_used += firewall_cost
	AudioManager.play_sfx("firewall")

	calc_enemy_path()

	var remaining: int = defender_blocks_per_turn - defender_blocks_placed
	var feedback: String = "🧱 Firewall plantado en %s (%d aristas selladas)" % [str(node_id), edges_blocked]
	if remaining > 0:
		feedback += " — Quedan %d bloqueo(s). [Enter] para resolver" % remaining
	else:
		feedback += " — [Enter] para resolver"
	GameLogger.debug("DefenderBrain", "FIREWALL en %s: %d aristas bloqueadas permanentemente" % [node_id, edges_blocked])
	message.emit(feedback)
	if _game != null and _game.has_method("_notify_tutorial_action"):
		_game._notify_tutorial_action("firewall")
	state_changed.emit()

	if ping_pong_mode and not _is_multi_daemon_active():
		resolve_turn()
	elif _is_multi_daemon_active() and defender_blocks_placed >= defender_blocks_per_turn:
		resolve_turn()


func reveal_enemy_path() -> void:
	"""Permite al jugador interceptar la ruta enemiga temporalmente con cargas limitadas y coste EDR."""
	if radar_charges <= 0:
		AudioManager.play_sfx("error")
		message.emit("⚠ Radar táctico sin cargas (0/%d)" % radar_max_charges)
		state_changed.emit()
		return
	var in_tut: bool = _game != null and _game.get("tutorial_player") != null and is_instance_valid(_game.tutorial_player) and _game.tutorial_player.is_active
	radar_charges -= 1
	radar_turns_remaining = RADAR_DURATION_TURNS
	enemy_path_revealed = true
	AudioManager.play_sfx("radar")
	if not in_tut:
		telemetry_intercepted = true
		forensics_trace = maxf(0.0, forensics_trace - RADAR_TRACE_PENALTY)
		message.emit("📡 RADAR ACTIVO (%dt · %d/%d): -%.0f%% EDR [MÁX 2★]" % [radar_turns_remaining, radar_charges, radar_max_charges, RADAR_TRACE_PENALTY])
	else:
		message.emit("📡 RADAR TÁCTICO (%dt · %d/%d): Ruta revelada (sin penalización en entrenamiento)" % [radar_turns_remaining, radar_charges, radar_max_charges])
	if _game != null and _game.has_method("_notify_tutorial_action"):
		_game._notify_tutorial_action("radar")
	state_changed.emit()


func is_enemy_path_revealed() -> bool:
	if not fog_of_war:
		return true
	return enemy_path_revealed


func toggle_fog_path() -> void:
	if not fog_of_war:
		return
	if not enemy_path_revealed:
		reveal_enemy_path()
	else:
		enemy_path_revealed = false
		message.emit("🛡️ Modo discreto reanudado")
		state_changed.emit()


func toggle_firewall_mode() -> void:
	firewall_mode = not firewall_mode
	if firewall_mode:
		message.emit("🔥 MODO CORTARRUEGOS: haz clic en un NODO para plantar firewall permanente (costo: %d bloqueos)" % firewall_cost)
	else:
		message.emit("🛡️ MODO BLOQUEO: haz clic en una ARISTA para bloquear temporalmente")
	state_changed.emit()


func set_hovered_edge(edge: String) -> void:
	hovered_edge = edge
	state_changed.emit()


func calcular_estrellas() -> int:
	return int(get_star_breakdown().get("stars", 1))


func get_star_breakdown() -> Dictionary:
	"""Calcula estrellas del modo Defensor con criterios explícitos y medibles."""
	var turn: int = int(_game.turn) if _game != null else 0
	var max_turns: int = int(_game.max_turns) if _game != null else 10
	var par_turnos: int = maxi(4, int(round(float(max_turns) * 0.6)))
	if _game != null and _game.get("_progress_service") != null and _game._progress_service.has_method("get_par_targets"):
		var par_data: Dictionary = _game._progress_service.get_par_targets()
		if int(par_data.get("par_turnos", 0)) > 0:
			par_turnos = int(par_data["par_turnos"])
	var par_bloques: int = maxi(4, par_turnos + 1)

	var res: int = 1
	var turns_3_ok: bool = turn <= par_turnos
	var blocks_3_ok: bool = defender_blocks_total_used <= par_bloques
	var turns_2_ok: bool = turn <= int(ceil(float(par_turnos) * 1.35))
	var blocks_2_ok: bool = defender_blocks_total_used <= int(ceil(float(par_bloques) * 1.5))

	var is_tut_quarantine: bool = _game != null and (str(_game.get("level_key")) == "tut_defensa_2" or str(_game.get("tutorial_path")).ends_with("tut_defensa_2.json"))
	var max_q_3stars: int = 1 if is_tut_quarantine else 0

	if turns_3_ok and blocks_3_ok and quarantined_count <= max_q_3stars:
		res = 3
	elif turns_2_ok and blocks_2_ok and quarantined_count <= maxi(1, max_q_3stars):
		res = 2
	else:
		res = 1

	# Anclar todos los nodos dorados rescata +1★ (máx 3★)
	var bonus_all: bool = false
	if _game != null and "bonus_nodes" in _game and "bonus_visitados" in _game:
		var bn: Array = _game.bonus_nodes
		var bv: Array = _game.bonus_visitados
		if not bn.is_empty() and bv.size() >= bn.size():
			bonus_all = true
			res = mini(3, res + 1)

	# Si se interceptó la telemetría bajo niebla de guerra, el tope es 2 estrellas
	if telemetry_intercepted:
		res = mini(res, 2)

	var parts: PackedStringArray = []
	parts.append("Turnos: %d/%d %s" % [turn, par_turnos, "✓" if turns_3_ok else "✗"])
	parts.append("Bloqueos: %d/%d %s" % [defender_blocks_total_used, par_bloques, "✓" if blocks_3_ok else "✗"])
	if quarantined_count > max_q_3stars:
		parts.append("Cuarentenas: %d ✗" % quarantined_count)
	else:
		parts.append("Cuarentenas: %d ✓" % quarantined_count)
	if bonus_all:
		parts.append("Nodo Dorado ★")
	if telemetry_intercepted:
		parts.append("Radar usado (máx 2★)")

	return {
		"stars": res,
		"summary": "  ·  ".join(parts),
		"par_turnos": par_turnos,
		"par_bloques": par_bloques,
	}


# ─── Helpers internos ─────────────────────────────────────────────

func _is_blocked(edge_key: String) -> bool:
	if _game == null or not _game.has_method("_is_blocked"):
		return false
	return _game._is_blocked(edge_key)


func _block_edge_in_game(edge_key: String, from_n: StringName, to_n: StringName) -> void:
	if _game == null or not _game.has_method("_block_edge"):
		return
	_game._block_edge(edge_key, from_n, to_n)


func _limpiar_bloqueos_expirados() -> void:
	if _game == null or not _game.has_method("_limpiar_bloqueos_expirados"):
		return
	_game._limpiar_bloqueos_expirados()


func _find_original_cost(from_n: StringName, to_n: StringName) -> float:
	for e in _graph.edges:
		if e != null and e.from_id == from_n and e.to_id == to_n:
			return e.transit_cost
	return -1.0


func _win(reason: String) -> void:
	var stars: int = calcular_estrellas()
	var star_str: String = ""
	for i in range(3):
		star_str += "★" if i < stars else "☆"
	var msg: String = "✅ VICTORIA DEFENSIVA: %s  %s" % [reason, star_str]
	GameLogger.info("DefenderBrain", "VICTORIA DEFENSIVA: %s | estrellas: %d" % [reason, stars])
	defender_won.emit(reason, stars)
	message.emit(msg)
	state_changed.emit()


func _lose(reason: String) -> void:
	var msg: String = "DERROTA: %s" % reason
	GameLogger.info("DefenderBrain", "DERROTA: %s" % reason)
	defender_lost.emit(reason)
	message.emit(msg)
	state_changed.emit()
