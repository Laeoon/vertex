extends Node

## Non-destructive 20-level headless audit harness for VERTEX.
## Measures static solvability/IPT metrics AND live active-AI simulation metrics
## across all worlds (heist, hacker, cybersecurity, secret, free_ops) and 3 policies:
##   - naive: min-hop rush (Attack/Hacker ignores mechanics; Defender blocks first path edge)
##   - heuristic: guided Dijkstra + 1 early error (Attack/Hacker); dynamic min-cut blocks (Defender)
##   - tactical: risk-aware pathing + full Hacker/Defender toolkit
##
## Invocation:
##   godot --headless res://tests/balance/_audit_all_levels.tscn -- 20

const DEFAULT_RUNS: int = 20
const SEED_BASE: int = 100
const MAX_MOVES: int = 120

const LevelRegistryClass = preload("res://juego/system/level_registry.gd")
const LevelManagerClass = preload("res://juego/system/level_manager.gd")
const ValidateLevelsClass = preload("res://tests/validate_levels.gd")
const DefensivePathfinderClass = preload("res://core/agents/defensive_pathfinder.gd")
const StrategicAnalyzerClass = preload("res://core/agents/strategic_analyzer.gd")
const ProgressUtilClass = preload("res://juego/utils/progress_util.gd")
const SlotManagerClass = preload("res://juego/system/slot_manager.gd")
const EscenaJuegoScene = preload("res://juego/ataque/escena_juego.tscn")

var _backups: Dictionary = {}


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var runs: int = DEFAULT_RUNS
	for arg in OS.get_cmdline_user_args():
		if arg.is_valid_int():
			runs = maxi(1, int(arg))

	_backup_saves()

	var world_order: Array[String] = ["heist", "hacker", "cybersecurity", "secret", "free_ops"]
	print("================================================================================")
	print("AUDIT_ALL_LEVELS | runs=%d/policy | seed_base=%d" % [runs, SEED_BASE])
	print("================================================================================")

	for world_id in world_order:
		var world_cfg: Dictionary = LevelRegistryClass.WORLDS.get(world_id, {})
		var levels: Array = world_cfg.get("levels", [])
		for idx in range(levels.size()):
			var cfg: Dictionary = levels[idx]
			var path: String = str(cfg.get("path", ""))
			var raw_data: Dictionary = _load_raw_json(path)
			var norm_data: Dictionary = LevelRegistryClass.load_level_data(path)
			if norm_data.is_empty():
				print("ERROR | %s | failed to load" % path)
				continue

			var lvl_id: String = str(norm_data.get("id", path.get_file()))
			var val_res: Dictionary = ValidateLevelsClass.validate_level_dict(norm_data, raw_data, path.get_file(), false)
			var metrics: Dictionary = val_res.get("metrics", {})
			var mode_str: String = _detect_mode(norm_data)
			var reg_diff: int = int(cfg.get("difficulty", 0))
			var json_diff: int = int(norm_data.get("difficulty", reg_diff))

			var min_hops: int = int(metrics.get("min_hops", 0))
			var min_cost: float = float(metrics.get("min_cost", 0.0))
			var min_cut: int = int(metrics.get("min_cut", 0))
			var alt_routes: int = int(metrics.get("alt_routes", 0))
			var ipt: float = float(metrics.get("ipt_score", 0.0))
			var tier: int = int(metrics.get("tier", 1))

			var max_turns: int = int(norm_data.get("max_turns", 0))
			var max_mp: int = int(norm_data.get("max_movement_points", 0))
			var par_t: int = int(norm_data.get("par_turnos", 0))
			var par_c: float = float(norm_data.get("par_coste", 0.0))
			var div_min: int = int(norm_data.get("diversidad_minima", 0))

			var turn_slack: float = ((float(max_turns - min_hops) / float(min_hops)) * 100.0) if (max_turns > 0 and min_hops > 0) else -1.0
			var mp_slack: float = ((float(max_mp) - min_cost) / min_cost * 100.0) if (max_mp > 0 and min_cost > 0.0) else -1.0

			var g_summary: Dictionary = _graph_summary(norm_data)

			print("\n--- LEVEL: %s (%s | %s) ---" % [lvl_id, world_id, mode_str])
			print("STATIC | diff=%d/%d ipt=%.1f(T%d) hops=%d cost=%.1f mc=%d alt=%d div_min=%d | max_t=%d(slack=%.0f%%) max_mp=%d(slack=%.0f%%) | par=%dt/%.1fc" % [
				reg_diff, json_diff, ipt, tier, min_hops, min_cost, min_cut, alt_routes, div_min,
				max_turns, turn_slack, max_mp, mp_slack, par_t, par_c
			])
			print("GRAPH  | nodes=%d edges=%d sec_nodes=%d wps=%d bonus=%d alarms=%d stages=%d daemons=%d | ai=%s blk/t=%d init=%s pred=%s dur=%d" % [
				int(g_summary["nodes"]), int(g_summary["edges"]), int(g_summary["sec_nodes"]),
				int(g_summary["wps"]), int(g_summary["bonus"]), int(g_summary["alarms"]),
				int(g_summary["stages"]), int(g_summary["daemons"]),
				str(bool(norm_data.get("ai_enabled", false))),
				int(norm_data.get("ai_block_per_turn", 0)),
				str(bool(norm_data.get("ai_bloquea_al_inicio", false))),
				str(bool(norm_data.get("ia_predictiva", false))),
				int(norm_data.get("block_duration", 3))
			])

			for pol in ["naive", "heuristic", "tactical"]:
				var sim: Dictionary = await _simulate_policy(norm_data, mode_str, pol, runs)
				print("SIM    | %-9s | win=%5.1f%% (%2d/%2d) | turns=%.1f(min=%d) cost=%.1f(min=%.1f) | stars=%.1f 3star=%5.1f%% | extra=%s | losses=%s" % [
					pol,
					float(sim["win_pct"]), int(sim["wins"]), int(sim["total"]),
					float(sim["avg_turns"]), int(sim["min_turns"]),
					float(sim["avg_cost"]), float(sim["min_cost"]),
					float(sim["avg_stars"]), float(sim["three_star_pct"]),
					str(sim["extra"]),
					str(sim["losses"])
				])

	_restore_saves()
	print("\n================================================================================")
	print("AUDIT_ALL_LEVELS COMPLETE")
	print("================================================================================")
	await get_tree().create_timer(0.05).timeout
	get_tree().quit(0)


func _detect_mode(data: Dictionary) -> String:
	if bool(data.get("defender_mode", false)):
		return "defender"
	if bool(data.get("hacker_mode", false)):
		return "hacker"
	var stages: Variant = data.get("stages", [])
	if stages is Array and (stages as Array).size() > 1:
		return "multistage"
	return "attack"


func _graph_summary(data: Dictionary) -> Dictionary:
	var g: NetworkGraphResource = ValidateLevelsClass._resolve_graph(data)
	var nodes_c: int = g.nodes.size() if g != null else 0
	var edges_c: int = g.edges.size() if g != null else 0
	var sec_c: int = 0
	if g != null:
		for n in g.nodes:
			if n == null:
				continue
			if float(n.metadata.get("detection_chance", 0.0)) > 0.0 or bool(n.metadata.get("has_firewall", false)) or bool(n.metadata.get("is_decoy", false)):
				sec_c += 1
	var wps: Array = data.get("waypoints", []) if data.get("waypoints") is Array else []
	var bonus: Array = data.get("bonus_nodes", []) if data.get("bonus_nodes") is Array else []
	var alarms: Array = data.get("eventos_alarma", data.get("eventos", [])) if data.get("eventos_alarma", data.get("eventos", [])) is Array else []
	var stages: Array = data.get("stages", []) if data.get("stages") is Array else []
	var daemons: Array = data.get("multi_daemons", []) if data.get("multi_daemons") is Array else []
	return {
		"nodes": nodes_c,
		"edges": edges_c,
		"sec_nodes": sec_c,
		"wps": wps.size(),
		"bonus": bonus.size(),
		"alarms": alarms.size(),
		"stages": stages.size(),
		"daemons": daemons.size(),
	}


func _simulate_policy(data: Dictionary, mode_str: String, policy: String, runs: int) -> Dictionary:
	var wins: int = 0
	var sum_turns: float = 0.0
	var min_turns: int = 9999
	var sum_cost: float = 0.0
	var min_cost: float = 999999.0
	var sum_stars: float = 0.0
	var three_stars: int = 0
	var losses: Dictionary = {}

	var sum_exploits: float = 0.0
	var sum_scans: float = 0.0
	var sum_noise: float = 0.0
	var sum_blocks: float = 0.0
	var sum_fw: float = 0.0
	var sum_quar: float = 0.0
	var sum_trace: float = 0.0

	for i in range(runs):
		seed(SEED_BASE + i)
		SceneParams.reset()
		LevelManagerClass._apply_to_scene_params(data)
		SceneParams.level_key = str(data.get("id", ""))

		var juego: Node = EscenaJuegoScene.instantiate()
		get_tree().root.add_child(juego)
		await get_tree().process_frame
		await get_tree().process_frame

		if juego.graph == null:
			losses["load_err"] = int(losses.get("load_err", 0)) + 1
			juego.queue_free()
			await get_tree().process_frame
			continue

		var moves: int = 0
		var err_done: bool = false
		while not juego.game_over and moves < MAX_MOVES:
			if mode_str == "defender":
				var acted: bool = _step_defender(juego, policy)
				if not acted:
					break
			elif mode_str == "hacker":
				var res_h: Dictionary = _step_hacker(juego, policy, moves, err_done)
				err_done = bool(res_h.get("err_done", err_done))
				if not bool(res_h.get("progressed", false)):
					break
			else:
				var res_a: Dictionary = _step_attack(juego, policy, moves, err_done)
				err_done = bool(res_a.get("err_done", err_done))
				if not bool(res_a.get("progressed", false)):
					break
			moves += 1

		if juego.game_won:
			wins += 1
			var t: int = int(juego.turn)
			var c: float = float(juego.player_total_cost)
			sum_turns += float(t)
			if t < min_turns:
				min_turns = t
			sum_cost += c
			if c < min_cost:
				min_cost = c
			var stars: int = 1
			if mode_str == "defender" and juego._defender_brain != null:
				stars = int(juego._defender_brain.calcular_estrellas())
			else:
				stars = int(juego._progress_service.calculate_stars())
			sum_stars += float(stars)
			if stars >= 3:
				three_stars += 1
		else:
			var tag: String = _classify_loss(juego, mode_str)
			losses[tag] = int(losses.get(tag, 0)) + 1

		if mode_str == "hacker" and juego.hacker_state is Dictionary:
			sum_exploits += float(juego.hacker_state.get("exploits_used", 0))
			var scanned: Variant = juego.hacker_state.get("scanned_nodes", {})
			sum_scans += float((scanned as Dictionary).size() if scanned is Dictionary else 0)
			sum_noise += float(juego.hacker_state.get("noise", 0))
		elif mode_str == "defender" and juego._defender_brain != null:
			var b = juego._defender_brain
			sum_blocks += float(b.defender_blocks_total_used)
			sum_fw += float(b.node_firewalls.size())
			sum_quar += float(b.quarantined_count)
			sum_trace += float(b.forensics_trace)

		juego.queue_free()
		await get_tree().process_frame

	var extra_str: String = "-"
	if mode_str == "hacker":
		extra_str = "exp=%.1f scan=%.1f noise=%.0f" % [sum_exploits / float(runs), sum_scans / float(runs), sum_noise / float(runs)]
	elif mode_str == "defender":
		extra_str = "blk=%.1f fw=%.1f quar=%.1f tr=%.0f%%" % [sum_blocks / float(runs), sum_fw / float(runs), sum_quar / float(runs), sum_trace / float(runs)]

	return {
		"wins": wins,
		"total": runs,
		"win_pct": 100.0 * float(wins) / float(runs),
		"avg_turns": (sum_turns / float(wins)) if wins > 0 else 0.0,
		"min_turns": min_turns if wins > 0 else 0,
		"avg_cost": (sum_cost / float(wins)) if wins > 0 else 0.0,
		"min_cost": min_cost if wins > 0 else 0.0,
		"avg_stars": (sum_stars / float(wins)) if wins > 0 else 0.0,
		"three_star_pct": (100.0 * float(three_stars) / float(runs)),
		"extra": extra_str,
		"losses": losses,
	}


func _classify_loss(juego: Node, mode_str: String) -> String:
	var msg: String = str(juego.mensaje_estado).to_lower()
	if msg.contains("presupuesto"):
		return "presupuesto"
	if msg.contains("debes pasar por"):
		return "wp_pendiente"
	if msg.contains("sin salida"):
		return "sin_salida"
	if msg.contains("turnos maximo"):
		return "max_turnos"
	if msg.contains("capturado"):
		return "capturado"
	if msg.contains("ia bloqueo"):
		return "ia_sello"
	if msg.contains("brecha") or msg.contains("vulneró") or msg.contains("alcanzó"):
		return "brecha"
	if mode_str == "defender" and not juego.game_over:
		return "timeout"
	if not juego.game_over:
		return "stall"
	return "other"


# ─── Attack / Multistage Policies ──────────────────────────────────────

func _step_attack(juego: Node, policy: String, move_n: int, err_done: bool) -> Dictionary:
	var vecinos: Array = juego._vecinos_jugador()
	if vecinos.is_empty():
		return {"progressed": false, "err_done": err_done}

	var target: StringName = juego._target_actual()
	var dest: StringName = &""

	if policy == "naive":
		var bfs_path: Array[StringName] = _bfs_min_hops(juego, juego.player_pos, target, false)
		if bfs_path.size() >= 2 and bfs_path[1] in vecinos:
			dest = bfs_path[1]
		else:
			dest = _best_neighbor_by_hops(juego, vecinos, target)
	elif policy == "heuristic":
		if not err_done and move_n < 3 and vecinos.size() >= 2:
			var bad: Array = vecinos.duplicate()
			if juego.current_path.size() >= 2:
				bad.erase(juego.current_path[1])
			if not bad.is_empty():
				dest = bad[randi() % bad.size()]
				err_done = true
		if dest == &"":
			if juego.current_path.size() >= 2 and juego.current_path[1] in vecinos:
				dest = juego.current_path[1]
			else:
				dest = vecinos[0]
	else:
		# tactical: risk-aware pathing considering pursuers & detection
		var risk_path: Array[StringName] = _find_risk_aware_path(juego, juego.player_pos, target, false)
		if risk_path.size() >= 2 and risk_path[1] in vecinos:
			dest = risk_path[1]
		elif juego.current_path.size() >= 2 and juego.current_path[1] in vecinos:
			dest = juego.current_path[1]
		else:
			dest = vecinos[0]

	if dest == &"":
		return {"progressed": false, "err_done": err_done}
	juego._mover_jugador(dest)
	return {"progressed": true, "err_done": err_done}


# ─── Hacker Policies ───────────────────────────────────────────────────

func _step_hacker(juego: Node, policy: String, move_n: int, err_done: bool) -> Dictionary:
	var vecinos: Array = juego._vecinos_jugador()
	var target: StringName = juego._target_actual()

	if policy == "naive":
		var bfs_path: Array[StringName] = _bfs_min_hops(juego, juego.player_pos, target, false)
		var dest: StringName = &""
		if bfs_path.size() >= 2 and bfs_path[1] in vecinos:
			dest = bfs_path[1]
		elif not vecinos.is_empty():
			dest = _best_neighbor_by_hops(juego, vecinos, target)
		if dest == &"":
			return {"progressed": false, "err_done": err_done}
		juego._mover_jugador(dest)
		return {"progressed": true, "err_done": err_done}

	var hs: Dictionary = juego.hacker_state if juego.hacker_state is Dictionary else {}
	var exploits: Dictionary = hs.get("exploits", {}) if hs.get("exploits") is Dictionary else {}

	if policy == "heuristic":
		var dest: StringName = &""
		if not err_done and move_n < 3 and vecinos.size() >= 2:
			var bad: Array = vecinos.duplicate()
			if juego.current_path.size() >= 2:
				bad.erase(juego.current_path[1])
			if not bad.is_empty():
				dest = bad[randi() % bad.size()]
				err_done = true
		if dest == &"":
			if juego.current_path.size() >= 2 and juego.current_path[1] in vecinos:
				dest = juego.current_path[1]
			elif not vecinos.is_empty():
				dest = vecinos[0]

		if dest != &"" and not juego._is_blocked("%s→%s" % [juego.player_pos, dest]):
			juego._mover_jugador(dest)
			return {"progressed": true, "err_done": err_done}

		# Reactive bypass only if blocked
		if int(exploits.get("bypass", 0)) > 0:
			var clean_path: Array[StringName] = DefensivePathfinderClass.find_path(juego.graph, juego.player_pos, target)
			if clean_path.size() >= 2:
				juego.selected_neighbor = clean_path[1]
				juego._use_hacker_exploit("bypass")
				return {"progressed": true, "err_done": err_done}
		return {"progressed": false, "err_done": err_done}

	# tactical Hacker policy
	var allow_bypass: bool = int(exploits.get("bypass", 0)) > 0
	var risk_path: Array[StringName] = _find_risk_aware_path(juego, juego.player_pos, target, allow_bypass)
	var next_step: StringName = &""
	if risk_path.size() >= 2:
		next_step = risk_path[1]
	elif not vecinos.is_empty():
		next_step = vecinos[0]
	if next_step == &"":
		return {"progressed": false, "err_done": err_done}

	var noise: int = int(hs.get("noise", 0))
	var scanned: Dictionary = hs.get("scanned_nodes", {}) if hs.get("scanned_nodes") is Dictionary else {}
	var persists: Dictionary = hs.get("active_persists", {}) if hs.get("active_persists") is Dictionary else {}
	var next_res = juego._find_node_resource(next_step)
	var det_chance: float = float(next_res.metadata.get("detection_chance", 0.0)) if next_res != null else 0.0
	var is_decoy: bool = bool(next_res.metadata.get("is_decoy", false)) if next_res != null else false
	var has_fw: bool = bool(next_res.metadata.get("has_firewall", false)) if next_res != null else false
	var is_bonus: bool = (next_step in juego.bonus_nodes) and not (next_step in juego.bonus_visitados)

	# 1. Scan if risky/decoy/bonus and unscanned
	if not scanned.has(str(next_step)) and (is_decoy or is_bonus or det_chance >= 0.15) and noise <= 65:
		juego.selected_neighbor = next_step
		juego._scan_selected_node()
		noise = int(hs.get("noise", 0))

	# 2. Persist if noise is rising
	if noise >= 45 and int(exploits.get("persist", 0)) > 0 and not persists.has(str(next_step)):
		juego.selected_neighbor = next_step
		juego._use_hacker_exploit("persist")
		noise = int(hs.get("noise", 0))

	# 3. Decoy if pursuers active or blocks present
	if (not juego.pursuers.is_empty() or not juego.blocked_edges.is_empty()) and int(exploits.get("decoy", 0)) > 0 and noise <= 65 and not vecinos.is_empty():
		var decoy_target: StringName = vecinos[0]
		for v in vecinos:
			if v != next_step:
				decoy_target = v
				break
		juego.selected_neighbor = decoy_target
		juego._use_hacker_exploit("decoy")
		noise = int(hs.get("noise", 0))

	# 4. Move (via bypass/escalate/normal)
	var edge_key: String = "%s→%s" % [juego.player_pos, next_step]
	var is_blk: bool = juego._is_blocked(edge_key) and not persists.has(str(next_step))
	if is_blk:
		if int(exploits.get("bypass", 0)) > 0:
			juego.selected_neighbor = next_step
			juego._use_hacker_exploit("bypass")
			return {"progressed": true, "err_done": err_done}
		return {"progressed": false, "err_done": err_done}

	if det_chance >= 0.20 and int(exploits.get("bypass", 0)) > 0 and noise <= 65:
		juego.selected_neighbor = next_step
		juego._use_hacker_exploit("bypass")
		return {"progressed": true, "err_done": err_done}

	if has_fw and int(exploits.get("escalate", 0)) > 0 and noise <= 55:
		juego.selected_neighbor = next_step
		juego._use_hacker_exploit("escalate")
		return {"progressed": true, "err_done": err_done}

	juego._mover_jugador(next_step)
	return {"progressed": true, "err_done": err_done}


# ─── Defender Policies ─────────────────────────────────────────────────

func _step_defender(juego: Node, policy: String) -> bool:
	var b = juego._defender_brain
	if b == null or juego.game_over:
		return false

	var turn_before: int = int(juego.turn)
	var used_before: int = int(b.defender_blocks_total_used)
	var quar_before: int = int(b.quarantined_count)

	var multi_active: bool = (juego._multi_daemon != null and juego._multi_daemon.is_active())

	if policy == "tactical":
		# Anchor Golden Node if safe & available
		if not juego.bonus_nodes.is_empty():
			for bn_var in juego.bonus_nodes:
				var bn: StringName = StringName(str(bn_var))
				if not (bn in juego.bonus_visitados) and not b.corrupted_golden_nodes.has(bn) and bn != b.enemy_pos:
					if b.enemy_path.size() >= 3 or multi_active:
						juego._game_logic.defender_anchor_golden_node(bn)
						if _defender_progressed(juego, b, turn_before, used_before, quar_before):
							return true

		if multi_active:
			var acted_m: bool = _defender_tactical_multi(juego, b, turn_before, used_before, quar_before)
			if acted_m:
				return true
		else:
			# Place permanent firewall on choke node if affordable in 1 turn
			if b.firewall_cost <= b.defender_blocks_per_turn:
				var fw_node: StringName = _pick_firewall_node(juego, b)
				if fw_node != &"":
					juego._game_logic.defender_place_firewall(fw_node)
					if _defender_progressed(juego, b, turn_before, used_before, quar_before):
						return true

			# Quarantine if attacker is 1 hop from target with multiple routes
			if b.enemy_path.size() == 2:
				var q_node: StringName = _pick_quarantine_node(juego, b)
				if q_node != &"":
					juego._game_logic.defender_quarantine_node(q_node)
					if _defender_progressed(juego, b, turn_before, used_before, quar_before):
						return true

	# Min-cut edge selection for heuristic & tactical fallback
	if policy == "heuristic" or policy == "tactical":
		var mc_edge: String = _pick_min_cut_edge(juego, b, multi_active)
		if mc_edge != "":
			juego._game_logic.defender_block_edge(mc_edge)
			if _defender_progressed(juego, b, turn_before, used_before, quar_before):
				return true

	# Naive / final fallback: block first unblocked edge on enemy_path (or daemon path)
	var first_edge: String = _pick_first_path_edge(juego, b, multi_active)
	if first_edge != "":
		juego._game_logic.defender_block_edge(first_edge)
		if _defender_progressed(juego, b, turn_before, used_before, quar_before):
			return true

	# Emergency fallback: any unblocked edge in graph
	for e in juego.graph.edges:
		if e == null:
			continue
		var ek: String = "%s→%s" % [e.from_id, e.to_id]
		if not juego._is_blocked(ek):
			juego._game_logic.defender_block_edge(ek)
			if _defender_progressed(juego, b, turn_before, used_before, quar_before):
				return true

	return false


func _defender_progressed(juego: Node, b, turn_before: int, used_before: int, quar_before: int) -> bool:
	return juego.game_over or int(juego.turn) > turn_before or int(b.defender_blocks_total_used) > used_before or int(b.quarantined_count) > quar_before


func _defender_tactical_multi(juego: Node, b, turn_before: int, used_before: int, quar_before: int) -> bool:
	var daemons: Array = juego._multi_daemon.daemons
	var best_d: Dictionary = {}
	var best_len: int = 9999
	var best_path: Array = []
	for d_var in daemons:
		var d: Dictionary = d_var
		if bool(d.get("contained", false)):
			continue
		var cur: StringName = d.get("pos", &"")
		var tgt: StringName = d.get("target", &"")
		var res: Dictionary = DefensivePathfinderClass.find_path_with_cost(juego.graph, cur, tgt, juego.runtime)
		if bool(res.get("reachable", false)):
			var p: Array = res.get("path", [])
			if p.size() >= 2 and p.size() < best_len:
				best_len = p.size()
				best_d = d
				best_path = p

	if best_d.is_empty():
		return false

	# Try quarantine on hub/relay node along best_path (excluding start & target)
	for i in range(1, best_path.size() - 1):
		var nid: StringName = StringName(str(best_path[i]))
		if nid != b.enemy_start_node and nid != b.enemy_target_node and not b.quarantined_nodes.has(nid):
			juego._game_logic.defender_quarantine_node(nid)
			if _defender_progressed(juego, b, turn_before, used_before, quar_before):
				return true

	return false


func _pick_firewall_node(juego: Node, b) -> StringName:
	if b.enemy_path.size() < 3:
		return &""
	for i in range(1, b.enemy_path.size() - 1):
		var nid: StringName = b.enemy_path[i]
		if nid == b.enemy_pos or nid == b.enemy_target_node or b.node_firewalls.has(nid):
			continue
		var has_unblocked_in: bool = false
		for e in juego.graph.edges:
			if e != null and e.to_id == nid and not juego._is_blocked("%s→%s" % [e.from_id, e.to_id]):
				has_unblocked_in = true
				break
		if has_unblocked_in:
			return nid
	return &""


func _pick_quarantine_node(juego: Node, b) -> StringName:
	if b.enemy_path.size() < 3:
		return &""
	for i in range(1, b.enemy_path.size() - 1):
		var nid: StringName = b.enemy_path[i]
		if nid != b.enemy_start_node and nid != b.enemy_target_node and not b.quarantined_nodes.has(nid):
			return nid
	return &""


func _pick_min_cut_edge(juego: Node, b, multi_active: bool) -> String:
	var src: StringName = b.enemy_pos
	var tgt: StringName = b.enemy_target_node
	if multi_active:
		var best_len: int = 9999
		for d_var in juego._multi_daemon.daemons:
			var d: Dictionary = d_var
			if bool(d.get("contained", false)):
				continue
			var ds: StringName = d.get("pos", &"")
			var dt: StringName = d.get("target", &"")
			var res: Dictionary = DefensivePathfinderClass.find_path_with_cost(juego.graph, ds, dt, juego.runtime)
			if bool(res.get("reachable", false)):
				var p: Array = res.get("path", [])
				if p.size() >= 2 and p.size() < best_len:
					best_len = p.size()
					src = ds
					tgt = dt

	if src == &"" or tgt == &"" or src == tgt:
		return ""
	var mc: Dictionary = StrategicAnalyzerClass.find_min_cut(juego.graph, src, tgt)
	var cut_edges: Array = mc.get("cut_edges", [])
	for ce_var in cut_edges:
		var ce: Dictionary = ce_var
		var ek: String = "%s→%s" % [str(ce.get("from_id", "")), str(ce.get("to_id", ""))]
		if not juego._is_blocked(ek):
			return ek
	return ""


func _pick_first_path_edge(juego: Node, b, multi_active: bool) -> String:
	if multi_active:
		for d_var in juego._multi_daemon.daemons:
			var d: Dictionary = d_var
			if bool(d.get("contained", false)):
				continue
			var res: Dictionary = DefensivePathfinderClass.find_path_with_cost(juego.graph, d.get("pos", &""), d.get("target", &""), juego.runtime)
			var p: Array = res.get("path", [])
			if p.size() >= 2:
				var ek: String = "%s→%s" % [str(p[0]), str(p[1])]
				if not juego._is_blocked(ek):
					return ek
		return ""

	if b.enemy_path.size() >= 2:
		var ek: String = "%s→%s" % [str(b.enemy_path[0]), str(b.enemy_path[1])]
		if not juego._is_blocked(ek):
			return ek
	return ""


# ─── Graph Search Helpers ──────────────────────────────────────────────

func _bfs_min_hops(juego: Node, start: StringName, target: StringName, allow_blocked: bool) -> Array[StringName]:
	if start == target:
		return [start]
	var queue: Array[StringName] = [start]
	var parent: Dictionary = {start: &""}
	var head: int = 0
	while head < queue.size():
		var cur: StringName = queue[head]
		head += 1
		if cur == target:
			break
		for e in juego.graph.edges:
			if e == null or e.from_id != cur:
				continue
			var nxt: StringName = e.to_id
			if juego.hidden_nodes.has(nxt) or juego.hidden_nodes.has(String(nxt)):
				continue
			if not allow_blocked and juego._is_blocked("%s→%s" % [cur, nxt]):
				continue
			if not parent.has(nxt):
				parent[nxt] = cur
				queue.append(nxt)
	if not parent.has(target):
		return []
	var rev: Array[StringName] = []
	var cur_n: StringName = target
	while cur_n != &"":
		rev.append(cur_n)
		cur_n = parent[cur_n]
	rev.reverse()
	return rev


func _best_neighbor_by_hops(juego: Node, vecinos: Array, target: StringName) -> StringName:
	var best_n: StringName = vecinos[0]
	var best_len: int = 99999
	for v_var in vecinos:
		var v: StringName = v_var
		var p: Array[StringName] = _bfs_min_hops(juego, v, target, false)
		if not p.is_empty() and p.size() < best_len:
			best_len = p.size()
			best_n = v
	return best_n


func _find_risk_aware_path(juego: Node, start: StringName, target: StringName, allow_bypass_blocks: bool) -> Array[StringName]:
	if start == target:
		return [start]
	var dist: Dictionary = {start: 0.0}
	var parent: Dictionary = {}
	var unvisited: Array[StringName] = []
	for n in juego.graph.nodes:
		if n != null:
			unvisited.append(n.id)

	var pursuer_nodes: Dictionary = {}
	for p_var in juego.pursuers:
		var p: Dictionary = p_var
		pursuer_nodes[StringName(str(p.get("pos", "")))] = true

	while not unvisited.is_empty():
		var u: StringName = &""
		var best_d: float = INF
		for cand in unvisited:
			var d: float = float(dist.get(cand, INF))
			if d < best_d:
				best_d = d
				u = cand
		if u == &"" or is_inf(best_d):
			break
		unvisited.erase(u)
		if u == target:
			break

		for e in juego.graph.edges:
			if e == null or e.from_id != u:
				continue
			var v: StringName = e.to_id
			if juego.hidden_nodes.has(v) or juego.hidden_nodes.has(String(v)):
				continue
			var ek: String = "%s→%s" % [u, v]
			var is_blk: bool = juego._is_blocked(ek)
			if is_blk and not allow_bypass_blocks:
				continue
			var w: float = e.transit_cost
			if is_blk:
				w += 8.0
			var v_res = juego._find_node_resource(v)
			if v_res != null:
				w += float(v_res.metadata.get("detection_chance", 0.0)) * 3.0
				if bool(v_res.metadata.get("is_decoy", false)):
					w += 5.0
			if pursuer_nodes.has(v):
				w += 20.0
			var alt_d: float = best_d + w
			if alt_d < float(dist.get(v, INF)):
				dist[v] = alt_d
				parent[v] = u

	if not parent.has(target):
		return []
	var path: Array[StringName] = []
	var cur: StringName = target
	while cur != &"":
		path.append(cur)
		cur = parent.get(cur, &"")
	path.reverse()
	return path


# ─── Utilities & Save Isolation ────────────────────────────────────────

func _load_raw_json(path: String) -> Dictionary:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed as Dictionary if (parsed is Dictionary) else {}


func _backup_saves() -> void:
	_backups.clear()
	var paths: Array[String] = [
		ProgressUtilClass.get_progress_file_path(),
		SlotManagerClass.get_stats_path(),
		"user://progress.cfg",
		"user://stats.cfg",
	]
	for p in paths:
		if _backups.has(p):
			continue
		if FileAccess.file_exists(p):
			var f: FileAccess = FileAccess.open(p, FileAccess.READ)
			if f != null:
				_backups[p] = {"existed": true, "content": f.get_as_text()}
				f.close()
		else:
			_backups[p] = {"existed": false, "content": ""}


func _restore_saves() -> void:
	for p in _backups.keys():
		var info: Dictionary = _backups[p]
		if bool(info.get("existed", false)):
			var f: FileAccess = FileAccess.open(p, FileAccess.WRITE)
			if f != null:
				f.store_string(str(info.get("content", "")))
				f.close()
		else:
			var abs_p: String = ProjectSettings.globalize_path(str(p))
			if FileAccess.file_exists(str(p)):
				DirAccess.remove_absolute(abs_p)
	SlotManagerClass.invalidate_cache()
