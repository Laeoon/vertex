class_name GameLogic
extends RefCounted

## Lógica central del turno — etapa 3 de la descomposición de juego_ataque.gd.
##
## Aporta movimiento del jugador (turno completo), victoria/derrota, cálculo
## de vecinos y selección/ciclado de vecino. El estado permanece en
## juego_ataque.gd (patrón setup(game); ver header de pursuit_system.gd).
##
## Equivalencia congelada por
## tests/ataque/_test_game_logic_equivalence.{gd,tscn}.

const DefensivePathfinderClass = preload("res://core/agents/defensive_pathfinder.gd")
const HackerMechanicsClass = preload("res://juego/system/hacker_mechanics.gd")

var _game: Node


func setup(game: Node) -> void:
	_game = game


## Puerto del viejo juego_ataque._mover_jugador().
func mover_jugador(destino: StringName) -> void:
	if destino == &"" or destino == _game.player_pos:
		return
	if not (destino in vecinos_jugador()):
		return
	var edge_key: String = "%s→%s" % [_game.player_pos, destino]
	if _game._is_blocked(edge_key):
		# Si el destino tiene persist activa, ignorar bloqueo
		if _game.hacker_mode and _game.hacker_state.get("active_persists", {}).has(str(destino)):
			GameLogger.debug("JuegoAtaque", "Persist activo en %s — ignorando bloqueo" % str(destino))
		else:
			if _game.hacker_mode:
				_game.mensaje_estado = "Ruta bloqueada por defensas. Usa Bypass [1] para forzar el paso."
			_game.selected_neighbor = destino
			_game.queue_redraw()
			return

	_game.mensaje_estado = ""
	GameLogger.debug("JuegoAtaque", "[Turno %d] Jugador: %s → %s" % [_game.turn + 1, _game.player_pos, destino])

	var edge_cost: float = 0.0
	for e in _game.graph.edges:
		if e != null and e.from_id == _game.player_pos and e.to_id == destino:
			edge_cost = e.transit_cost
			break

	if _game.hacker_mode and not _game.game_over:
		var origin_persisted: bool = _game.hacker_state.get("active_persists", {}).has(str(_game.player_pos))
		var dest_persisted: bool = _game.hacker_state.get("active_persists", {}).has(str(destino))
		if not (origin_persisted or dest_persisted):
			HackerMechanicsClass.add_noise(_game.hacker_state, HackerMechanicsClass.NOISE_MOVE_BASE)
		else:
			GameLogger.debug("JuegoAtaque", "Safe haven (persist) activo — 0 ruido de movimiento")

	if _game.max_movement_points > 0:
		# FIX: el presupuesto se paga ANTES de cruzar — si la arista cuesta más
		# de lo disponible, no hay cruce (antes el objetivo estaba exento y se
		# podía ganar con presupuesto negativo).
		if _game.movement_points < int(edge_cost):
			perder("¡Sin presupuesto de movimiento!")
			return
		_game.movement_points -= int(edge_cost)
	# FIX: el costo se contabiliza SÓLO si el cruce ocurrió — un movimiento
	# abortado por presupuesto no infla el total (y con él las estrellas).
	_game.player_total_cost += edge_cost

	_game.player_pos = destino
	if "player_trail" in _game and _game.player_trail is Array:
		_game.player_trail.append(destino)
	if _game.show_optimal_overlay:
		_game.show_optimal_overlay = false
		_game.optimal_overlay_timer = 0.0
		_game.optimal_overlay_path.clear()
	AudioManager.play_sfx("move")

	# Bonus nodes (E3): pisar un nodo bonus lo registra una sola vez. El
	# mensaje puede ser reemplazado en el mismo turno por waypoint/alarma;
	# el registro en bonus_visitados es lo que alimenta el piso de 3★
	# (ver ProgressService.calculate_stars).
	if destino in _game.bonus_nodes and not (destino in _game.bonus_visitados):
		_game.bonus_visitados.append(destino)
		if "golden_trail_active" in _game:
			_game.golden_trail_active = true
		if not _game.hacker_mode:
			if "exposure_level" in _game:
				_game.exposure_level = mini(95, int(_game.exposure_level) + 25)
			if _game.max_movement_points > 0:
				_game.movement_points += 3
			if _game.max_turns > 0:
				_game.max_turns += 1
			_game.mensaje_estado = "★ NODO DORADO (%d/%d) · +25%% exposición · +3 mov / +1 turno" % [_game.bonus_visitados.size(), _game.bonus_nodes.size()]
		else:
			_game.mensaje_estado = "★ NODO DORADO (%d/%d) · Estela dorada activa" % [_game.bonus_visitados.size(), _game.bonus_nodes.size()]
		if _game.has_method("trigger_node_feedback"):
			_game.trigger_node_feedback(destino, _game.mensaje_estado, Color("#FFD166"), "win", 1.25, 0.28)

	if "data_nodes" in _game and _game.data_nodes is Dictionary:
		var data_key: String = str(destino)
		if _game.data_nodes.has(data_key) and not (destino in _game.data_nodes_visited):
			_game.data_nodes_visited.append(destino)
			var enc_file: String = str(_game.data_nodes[data_key])
			if enc_file != "" and not _game.data_collected.has(enc_file):
				_game.data_collected.append(enc_file)
			if _game.has_method("trigger_node_feedback"):
				_game.trigger_node_feedback(destino, "◈ EXPEDIENTE CAPTURADO: %s (gana para guardar)" % enc_file, Color("#00E5FF"), "scan", 1.35, 0.14)

	_procesar_trigger_nodo(destino)

	if _game.hacker_mode and _game._hacker_logic != null:
		_game._hacker_logic.on_node_entered(destino)

	_game._pursuit_system.check_detection(_game.player_pos)


	if _game.tutorial_player != null and _game.tutorial_player.is_active:
		_game.tutorial_player.notify_moved(str(destino))

	_game.turn += 1
	if not _game.game_over:
		_procesar_eventos_alarma()

	if is_heist_free_waypoints() and _game.waypoints.size() > 0:
		var matched_wp: bool = false
		for wp in _game.waypoints:
			var wp_sn: StringName = StringName(wp)
			if _game.player_pos == wp_sn and not _game.visited_waypoints.has(wp_sn):
				_game.visited_waypoints.append(wp_sn)
				_game.current_waypoint_idx = _game.visited_waypoints.size()
				matched_wp = true
				break
		if matched_wp:
			var rem_wps: Array[StringName] = pending_waypoints()
			if rem_wps.is_empty() and _game.player_pos == _game.target_node:
				ganar()
				return
			if rem_wps.is_empty():
				_game.mensaje_estado = "Objetivos asegurados (%d/%d). Extrae en %s" % [_game.visited_waypoints.size(), _game.waypoints.size(), str(_game.target_node)]
			else:
				_game.mensaje_estado = "Objetivo %s asegurado (%d/%d) — orden libre" % [str(_game.player_pos), _game.visited_waypoints.size(), _game.waypoints.size()]
			_game.mostrar_ruta()
			if _game._ai_blocker != null:
				_game._ai_blocker.update_telegraphed_edge()
			_game.queue_redraw()
			return
		if _game.player_pos == _game.target_node:
			var pending_now: Array[StringName] = pending_waypoints()
			if pending_now.is_empty():
				ganar()
				return
			var missing_names: Array[String] = []
			for p_wp in pending_now:
				missing_names.append(str(p_wp))
			_game.mensaje_estado = "Falta recoger: %s antes de extraer" % ", ".join(missing_names)
	else:
		var target_check: StringName = _game._target_actual()
		if _game.player_pos == target_check:
			if _game.current_waypoint_idx >= 0 and _game.current_waypoint_idx < _game.waypoints.size():
				_game.current_waypoint_idx += 1
				var next: StringName = _game._target_actual()
				if _game.player_pos == next:
					ganar()
					return
				GameLogger.info("JuegoAtaque", "Waypoint %s alcanzado! Siguiente: %s" % [target_check, next])
				_game.mensaje_estado = "Waypoint alcanzado! Ve hacia %s" % next
				if _game.hacker_mode:
					var resting_on_persist: bool = _game.hacker_state.get("active_persists", {}).has(str(_game.player_pos))
					if resting_on_persist:
						HackerMechanicsClass.decay_noise(_game.hacker_state, HackerMechanicsClass.NOISE_DECAY_PER_TURN * 2)
						GameLogger.debug("JuegoAtaque", "Descansando en persist: doble decay de ruido (-%d)" % (HackerMechanicsClass.NOISE_DECAY_PER_TURN * 2))
					else:
						HackerMechanicsClass.decay_noise(_game.hacker_state)
					_game._check_hacker_consequences()
				_game.mostrar_ruta()
				if _game._ai_blocker != null:
					_game._ai_blocker.update_telegraphed_edge()
				_game.queue_redraw()
				return
			else:
				ganar()
				return

	if _game.max_turns > 0 and _game.turn >= _game.max_turns:
		perder("Te detectaron! (%d turnos maximo)" % _game.max_turns)
		return

	_game._limpiar_bloqueos_expirados()

	if _game.ai_enabled:
		_game._ai_blocker.take_turn()

	# Refrescar SIEMPRE la ruta tras el turno (slice 5): si la IA cortó la
	# ruta al waypoint, take_turn() retorna temprano sin actualizar
	# current_path — la ruta dibujada quedaba stale y guiaba al jugador (y al
	# bot) hacia sumideros. mostrar_ruta() limpia la ruta si quedó inalcanzable.
	_game.mostrar_ruta()
	if _game._ai_blocker != null:
		_game._ai_blocker.update_telegraphed_edge()

	if _game.hacker_mode and not _game.game_over:
		var resting_on_persist: bool = _game.hacker_state.get("active_persists", {}).has(str(_game.player_pos))
		if resting_on_persist:
			HackerMechanicsClass.decay_noise(_game.hacker_state, HackerMechanicsClass.NOISE_DECAY_PER_TURN * 2)
			GameLogger.debug("JuegoAtaque", "Descansando en persist: doble decay de ruido (-%d)" % (HackerMechanicsClass.NOISE_DECAY_PER_TURN * 2))
		else:
			HackerMechanicsClass.decay_noise(_game.hacker_state)

	# Revisar consecuencias de ruido/persists cada turno
	if _game.hacker_mode:
		_game._check_hacker_consequences()

	if not _game.game_over:
		var target_check_post: StringName = _game._target_actual()
		var desde_aqui: Dictionary = DefensivePathfinderClass.find_path_with_cost(_game.graph, _game.player_pos, target_check_post, _game.runtime)
		if not desde_aqui["reachable"]:
			_game.mensaje_estado = "¡Sin ruta hacia %s desde %s!" % [target_check_post, _game.player_pos]

		var vecinos: Array = vecinos_jugador()
		if vecinos.is_empty() and _game.player_pos != _game._target_actual() and not _game.game_over:
			var pending_after: Array[StringName] = pending_waypoints()
			if not pending_after.is_empty() and _game.player_pos == _game.target_node:
				perder("Debes pasar por %s primero" % str(pending_after[0]))
				return
			perder("¡Sin salida! No hay caminos accesibles desde %s" % str(_game.player_pos))
			return

		auto_select_vecino()

	_game._turn_locked_until = Time.get_ticks_msec() + 200


func is_heist_free_waypoints() -> bool:
	return not _game.hacker_mode and not _game.defender_mode


func pending_waypoints() -> Array[StringName]:
	var out: Array[StringName] = []
	if _game.waypoints.is_empty():
		return out
	if is_heist_free_waypoints():
		for wp in _game.waypoints:
			var wp_sn: StringName = StringName(wp)
			if not _game.visited_waypoints.has(wp_sn):
				out.append(wp_sn)
		return out
	if _game.waypoints.size() > 0 and _game.current_waypoint_idx >= 0 and _game.current_waypoint_idx < _game.waypoints.size():
		for i in range(_game.current_waypoint_idx, _game.waypoints.size()):
			out.append(StringName(_game.waypoints[i]))
	return out


func _graph_has_sensors() -> bool:
	if _game.graph == null:
		return false
	for n in _game.graph.nodes:
		if n != null and float(n.metadata.get("detection_chance", 0.0)) > 0.0:
			return true
	return false


## Puerto del viejo juego_ataque._ganar().
func ganar() -> void:
	# Si hay waypoints definidos y no se han visitado todos, perder
	var pending_win: Array[StringName] = pending_waypoints()
	if not pending_win.is_empty():
		perder("Debes pasar por %s primero" % str(pending_win[0]))
		return

	# Transición multi-grafo en vivo (Sector 0.1 y 0.2): sin pantalla de victoria intermedia
	if _game._multi_stage != null and _game._multi_stage.has_next_stage():
		_game._advance_multi_stage()
		return

	# Si hay tutorial activo, mostrar su último paso antes de abrir GameOverOverlay
	var is_tutorial_level: bool = _game.tutorial_player != null and is_instance_valid(_game.tutorial_player) and _game.tutorial_player.is_active
	if is_tutorial_level:
		if _game.tutorial_player.has_method("show_completion_step") and _game.tutorial_player.show_completion_step():
			_game._waiting_for_final_tutorial_read = true
		else:
			_game.tutorial_player.complete_tutorial()
		GameLogger.info("JuegoAtaque", "Tutorial completado al alcanzar el objetivo")

	_game.game_over = true
	_game._game_over_time = Time.get_ticks_msec() / 1000.0
	_game.game_won = true
	AudioManager.play_sfx("win")
	var target: StringName = _game._target_actual()
	var target_display: String = str(target)
	if _game.has_method("_find_node_resource"):
		var target_res: Variant = _game._find_node_resource(target)
		if target_res != null and "display_name" in target_res and not str(target_res.display_name).strip_edges().is_empty():
			target_display = str(target_res.display_name).strip_edges()
	var stars: int = _game._progress_service.calculate_stars()
	_game._progress_service.save(stars)

	if is_tutorial_level:
		_game.mensaje_estado = "Entrenamiento completado en %d turnos" % _game.turn
	else:
		_game.mensaje_estado = "Operación completada en %d turnos · Objetivo: %s" % [_game.turn, target_display]
		if "data_collected" in _game and _game.data_collected.size() > 0:
			_game.mensaje_estado += " | Expedientes: %s" % ", ".join(_game.data_collected)
	GameLogger.info("JuegoAtaque", "VICTORIA en turno %d | estrellas: %d | coste: %.1f" % [_game.turn, stars, _game.player_total_cost])
	_game.queue_redraw()
	if not is_tutorial_level and _game.has_method("trigger_victory_outro") and _game._progress_service != null:
		_game.trigger_victory_outro(_game._progress_service._level_key())


## Puerto del viejo juego_ataque._perder().
func perder(razon: String) -> void:
	_game.game_over = true
	_game._game_over_time = Time.get_ticks_msec() / 1000.0
	_game.game_won = false
	AudioManager.play_sfx("captured")
	if _game.has_method("add_trauma"):
		_game.add_trauma(1.0)
	_game.mensaje_estado = "PERDISTE: %s" % razon
	GameLogger.info("JuegoAtaque", "DERROTA: %s" % razon)
	# Track pérdida en estadísticas (migrado a ProgressService)
	_game._progress_service.record_loss()
	_game.queue_redraw()


## Puerto del viejo juego_ataque._vecinos_jugador().
func vecinos_jugador() -> Array:
	var neighbors: Array = _game.runtime.get_neighbors(_game.player_pos)
	var result: Array[StringName] = []
	for n in neighbors:
		var nid: StringName = n["to_id"]
		if _game.hidden_nodes.has(nid) or _game.hidden_nodes.has(String(nid)):
			continue
		var edge_key: String = "%s→%s" % [_game.player_pos, nid]
		if not _game.hacker_mode and _game._is_blocked(edge_key):
			continue
		result.append(nid)
	return result



## Puerto del viejo juego_ataque._auto_select_vecino().
func auto_select_vecino() -> void:
	var vecinos: Array = vecinos_jugador()
	if vecinos.is_empty():
		_game.selected_neighbor = &""
		return
	if _game.selected_neighbor in vecinos:
		# Si el vecino ya elegido es un callejón sin salida o bloqueado y hay ruta válida,
		# re-enfocar sobre el siguiente paso de la ruta óptima.
		var cur_ekey: String = "%s→%s" % [_game.player_pos, _game.selected_neighbor]
		if not _game._is_blocked(cur_ekey):
			return
	# Priorizar el primer salto de current_path (evita preseleccionar callejones sin salida).
	if _game.current_path.size() >= 2:
		var next_hop: StringName = StringName(_game.current_path[1])
		if next_hop in vecinos:
			var hop_ekey: String = "%s→%s" % [_game.player_pos, next_hop]
			if not _game._is_blocked(hop_ekey):
				_game.selected_neighbor = next_hop
				return
	# Fallback: priorizar un vecino sin arista bloqueada.
	for v in vecinos:
		var ekey: String = "%s→%s" % [_game.player_pos, v]
		if not _game._is_blocked(ekey):
			_game.selected_neighbor = v
			return
	_game.selected_neighbor = vecinos[0]


## Puerto del viejo juego_ataque._cycle_neighbor().
func cycle_neighbor(dir: int) -> void:
	var vecinos: Array = vecinos_jugador()
	if vecinos.size() == 0:
		_game.selected_neighbor = &""
		return
	if _game.selected_neighbor == &"" or not (_game.selected_neighbor in vecinos):
		_game.selected_neighbor = vecinos[0] if dir > 0 else vecinos[-1]
		_game.queue_redraw()
		return
	var idx: int = vecinos.find(_game.selected_neighbor)
	idx = (idx + dir) % vecinos.size()
	_game.selected_neighbor = vecinos[idx]
	_game.queue_redraw()


## Select neighbor spatially based on a directional vector (WASD / Arrow keys).
func select_neighbor_directional(dir_vector: Vector2) -> void:
	var vecinos: Array = vecinos_jugador()
	if vecinos.is_empty():
		_game.selected_neighbor = &""
		return
	var norm_dir: Vector2 = dir_vector.normalized()
	if norm_dir == Vector2.ZERO:
		return
	var ppos: Vector2 = _game.node_positions.get(_game.player_pos, Vector2.ZERO)
	var best_nid: StringName = &""
	var best_dot: float = -INF
	for nid in vecinos:
		var npos: Vector2 = _game.node_positions.get(nid, Vector2.ZERO)
		var offset: Vector2 = npos - ppos
		if offset.length_squared() > 0.0:
			var cand_dir: Vector2 = offset.normalized()
			var d: float = cand_dir.dot(norm_dir)
			if d > best_dot:
				best_dot = d
				best_nid = nid

	if best_dot > 0.2:
		_game.selected_neighbor = best_nid
		_game.queue_redraw()
	elif _game.selected_neighbor == &"" or not (_game.selected_neighbor in vecinos):
		_game.selected_neighbor = vecinos[0]
		_game.queue_redraw()


## Pulso Dijkstra [P]: escaneo momentáneo (3.5s, 2 cargas) con coste táctico
## (+15% exposición o -1 mov en Heist; +10 ruido en Hacker) y tope de 2★.
func reveal_optimal_route() -> void:
	if _game.defender_mode:
		if _game._defender_brain != null:
			_game._defender_brain.toggle_fog_path()
			_game._notify_tutorial_action("radar")
		return
	if _game.show_optimal_overlay:
		_game.show_optimal_overlay = false
		_game.optimal_overlay_timer = 0.0
		_game.optimal_overlay_path.clear()
		_game.mensaje_estado = ""
		_game.queue_redraw()
		return
	if _game.route_hint_charges <= 0:
		_game.mensaje_estado = "Pulso Dijkstra agotado (0/%d cargas)" % _game.route_hint_max_charges
		_game.queue_redraw()
		return

	_game.route_hint_charges -= 1
	_game.show_optimal_overlay = true
	_game.optimal_overlay_timer = _game.OPTIMAL_OVERLAY_DURATION

	var in_tut: bool = _game.tutorial_player != null and is_instance_valid(_game.tutorial_player) and _game.tutorial_player.is_active
	var penalty_tag: String = ""
	if not in_tut:
		_game.route_hint_used = true
		if _game.hacker_mode:
			HackerMechanicsClass.add_noise(_game.hacker_state, 10)
			penalty_tag = " · +10 ruido"
		elif _graph_has_sensors():
			_game.exposure_level = mini(95, int(_game.exposure_level) + 15)
			penalty_tag = " · +15%% exposición"
		elif _game.max_movement_points > 0 and _game.movement_points > 1:
			_game.movement_points -= 1
			penalty_tag = " · -1 mov"

	refresh_optimal_overlay_path(penalty_tag)
	_game._notify_tutorial_action("show_route")
	_game.queue_redraw()


func refresh_optimal_overlay_path(penalty_tag: String = "") -> void:
	var target: StringName = _game._target_actual()
	var result: Dictionary = DefensivePathfinderClass.find_path_with_cost(_game.graph, _game.player_pos, target, _game.runtime)
	var raw_path: Array = result.get("path", [])
	var valid_path: Array[StringName] = []
	var has_hidden: bool = false
	for nid in raw_path:
		if _game.hidden_nodes.has(nid) or _game.hidden_nodes.has(String(nid)):
			has_hidden = true
			break
		valid_path.append(StringName(nid))
	if bool(result.get("reachable", false)) and not has_hidden and valid_path.size() >= 2:
		_game.optimal_overlay_path = valid_path
		_game.mensaje_estado = "Pulso Dijkstra (%d/%d · máx 2★%s): ruta a %s" % [_game.route_hint_charges, _game.route_hint_max_charges, penalty_tag, str(target)]
	else:
		_game.optimal_overlay_path.clear()
		_game.mensaje_estado = "No hay ruta disponible"


## Puerto del body de juego_ataque._on_brain_defender_won() (P5).
func defender_won(stars: int) -> void:
	var is_tutorial_level: bool = _game.tutorial_player != null and is_instance_valid(_game.tutorial_player) and _game.tutorial_player.is_active
	if is_tutorial_level:
		if _game.tutorial_player.has_method("show_completion_step") and _game.tutorial_player.show_completion_step():
			_game._waiting_for_final_tutorial_read = true
		else:
			_game.tutorial_player.complete_tutorial()
		GameLogger.info("JuegoAtaque", "Tutorial defensivo completado al alcanzar el objetivo")
	_game.game_over = true
	_game._game_over_time = Time.get_ticks_msec() / 1000.0
	_game.game_won = true
	AudioManager.play_sfx("win")
	_game._progress_service.save(stars)
	_game.queue_redraw()
	if not is_tutorial_level and _game.has_method("trigger_victory_outro") and _game._progress_service != null:
		_game.trigger_victory_outro(_game._progress_service._level_key())


func defender_anchor_golden_node(node_id: StringName) -> void:
	if _game.defender_mode and _game._defender_brain != null:
		_game._defender_brain.anchor_golden_node(node_id)


func defender_extract_data_node(node_id: StringName) -> void:
	if _game.defender_mode and _game._defender_brain != null and _game._defender_brain.has_method("extract_data_node"):
		_game._defender_brain.extract_data_node(node_id)


## Puerto del body de juego_ataque._on_brain_defender_lost() (P5).
func defender_lost() -> void:
	_game.game_over = true
	_game._game_over_time = Time.get_ticks_msec() / 1000.0
	_game.game_won = false
	AudioManager.play_sfx("lose")
	_game.queue_redraw()


## Puerto del body de juego_ataque._on_defender_block_edge() (P5): SFX y
## notificación al tutorial SÓLO si el bloqueo se aplicó de verdad (el brain
## puede rechazarlo: ya bloqueado, sin recursos, sin arista).
func defender_block_edge(edge_key: String) -> void:
	AudioManager.play_sfx("block")
	if _game._defender_brain == null:
		return
	var antes: int = _game._defender_brain.defender_blocks_total_used
	_game._defender_brain.block_edge(edge_key)
	if _game._defender_brain.defender_blocks_total_used > antes:
		_game._notify_tutorial_action("block_edge")


## Puerto del body de juego_ataque._on_defender_place_firewall() (P5):
## notifica al tutorial sólo si el firewall se colocó realmente.
func defender_place_firewall(node_id: StringName) -> void:
	if _game._defender_brain == null:
		return
	var antes: int = _game._defender_brain.defender_blocks_total_used
	_game._defender_brain.place_firewall(node_id)
	if _game._defender_brain.defender_blocks_total_used > antes:
		_game._notify_tutorial_action("firewall")


## Puerto para la acción de Cuarentena (Host Isolation):
func defender_quarantine_node(node_id: StringName) -> void:
	if _game._defender_brain == null:
		return
	var antes: int = _game._defender_brain.quarantined_count
	_game._defender_brain.quarantine_node(node_id)
	if _game._defender_brain.quarantined_count > antes:
		AudioManager.play_sfx("alert")
		_game._notify_tutorial_action("quarantine")


# ─── Escalada de alarma (E1) ────────────────────────────────────────

## Dispara los eventos vencidos tras completar un turno. La cola vive en
## `_game._eventos_pendientes`; cada evento vencido (turno <= actual) se
## aplica y se consume. Varios eventos pueden caer el mismo turno.
func _procesar_eventos_alarma() -> void:
	var i: int = _game._eventos_pendientes.size() - 1
	while i >= 0:
		var ev: Dictionary = _game._eventos_pendientes[i]
		if int(ev.get("turno", -1)) > _game.turn:
			i -= 1
			continue
		_aplicar_efecto_alarma(ev)
		_game._eventos_pendientes.remove_at(i)
		i -= 1


## Aplica UN efecto de alarma. Efectos v1: spawn_pursuer | pursuer_speed_up |
## ai_extra_block. Desconocido → warning y se descarta (datos robustos).
func _aplicar_efecto_alarma(ev: Dictionary) -> void:
	if _game.has_method("add_trauma"):
		_game.add_trauma(0.60)
	var efecto: String = str(ev.get("efecto", ""))
	match efecto:
		"spawn_pursuer":
			if _game.pursuers.size() < _game.pursuer_max:
				var spawn: StringName = _game._pursuit_system.find_spawn_node(
					_game.player_pos, null)
				_game._pursuit_system.spawn_pursuer(
					spawn, _game.pursuer_delay, _game.pursuer_speed)
				_game.mensaje_estado = "⚠ ALARMA: un nuevo perseguidor entra en la red"
			else:
				GameLogger.info("GameLogic", "spawn_pursuer ignorado: cupo lleno (%d/%d)" % [
					_game.pursuers.size(), _game.pursuer_max])
				return
		"pursuer_speed_up":
			if _game.pursuer_speed < 10:
				_game.pursuer_speed += 1
				_game.mensaje_estado = "⚠ ALARMA: los perseguidores aceleran"
			else:
				return
		"ai_extra_block":
			_game.max_ai_blocks += 1
			_game.mensaje_estado = "⚠ ALARMA: la IA recibe refuerzos de bloqueo"
		_:
			GameLogger.warn("GameLogic", "Evento de alarma desconocido: %s" % efecto)
			return
	GameLogger.info("JuegoAtaque", "Alarma turno %d: %s" % [_game.turn, efecto])


## E4: Procesa triggers reactivos asociados a un nodo cuando es visitado.
func _procesar_trigger_nodo(nodo: StringName) -> void:
	if _game.node_triggers.is_empty():
		return
	var nodo_str: String = str(nodo)
	if not _game.node_triggers.has(nodo_str):
		return
	if nodo in _game.triggered_nodes:
		return
	_game.triggered_nodes.append(nodo)
	var trigger_data: Dictionary = _game.node_triggers[nodo_str]
	var efectos: Array = trigger_data.get("efectos", [])
	for ef in efectos:
		_aplicar_efecto_trigger(str(ef))
	if trigger_data.has("mensaje"):
		_game.mensaje_estado = str(trigger_data["mensaje"])
	_game.queue_redraw()


## Aplica UN efecto de trigger de nodo.
func _aplicar_efecto_trigger(efecto: String) -> void:
	match efecto:
		"spawn_pursuer":
			if _game.pursuers.size() < _game.pursuer_max:
				var spawn: StringName = _game._pursuit_system.find_spawn_node(_game.player_pos, null)
				_game._pursuit_system.spawn_pursuer(spawn, _game.pursuer_delay, _game.pursuer_speed)
				GameLogger.info("GameLogic", "Trigger spawn_pursuer en %s" % spawn)
		"pursuer_speed_up":
			if _game.pursuer_speed < 10:
				_game.pursuer_speed += 1
		"ai_extra_block":
			_game.max_ai_blocks += 1
		"alert_network":
			if not _game.alerted_nodes.has(_game.player_pos):
				_game.alerted_nodes.append(_game.player_pos)
		_:
			if efecto.begins_with("unlock_edge:"):
				var edge_key: String = efecto.trim_prefix("unlock_edge:")
				_game._unblock_edge(edge_key)
				GameLogger.info("GameLogic", "Trigger unlock_edge: %s" % edge_key)
			elif efecto.begins_with("block_edge:"):
				var edge_key: String = efecto.trim_prefix("block_edge:")
				var parts: PackedStringArray = edge_key.split("→")
				if parts.size() == 2:
					_game._block_edge(edge_key, parts[0] as StringName, parts[1] as StringName)
					GameLogger.info("GameLogic", "Trigger block_edge: %s" % edge_key)
			elif efecto.begins_with("reveal_node:"):
				var nid: String = efecto.trim_prefix("reveal_node:")
				_game.hidden_nodes.erase(nid)
				_game.hidden_nodes.erase(StringName(nid))
				GameLogger.info("GameLogic", "Trigger reveal_node: %s" % nid)
			elif efecto.begins_with("reveal_nodes:"):
				var list_str: String = efecto.trim_prefix("reveal_nodes:")
				for nid in list_str.split(","):
					var clean_nid := nid.strip_edges()
					_game.hidden_nodes.erase(clean_nid)
					_game.hidden_nodes.erase(StringName(clean_nid))
				GameLogger.info("GameLogic", "Trigger reveal_nodes: %s" % list_str)
			else:
				GameLogger.warn("GameLogic", "Efecto de trigger desconocido: %s" % efecto)


