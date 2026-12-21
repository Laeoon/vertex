class_name MultiDaemonController extends RefCounted

## Controlador de múltiples demonios simultáneos para Sector 0.3 (3 Daemons vs 1).
## Cada daemon cumple un rol táctico distinto:
##   - EXFIL  (sprinter): telegráfica OVERCLOCK SURGE cada 2 turnos despejados y avanza 2 saltos si su ala sigue abierta.
##   - FUZZ   (breaker): dispone de 1 carga de BYPASS para romper un bloqueo temporal (nunca atraviesa firewalls permanentes ni cuarentena).
##   - CORDON (siege): a <= 2 saltos de su salida aplica interferencia que reduce -5% el rastreo EDR por turno.

const DefensivePathfinderClass = preload("res://core/agents/defensive_pathfinder.gd")

var daemons: Array[Dictionary] = []
var phase: int = 1
var turn_counter: int = 0


func setup(p_defs: Array) -> void:
	daemons.clear()
	phase = 1
	turn_counter = 0
	for raw_d in p_defs:
		if not (raw_d is Dictionary):
			continue
		var d: Dictionary = raw_d
		var did: String = str(d.get("id", "DAEMON")).to_upper()
		var role: String = "standard"
		var bypasses: int = 0
		match did:
			"EXFIL":
				role = "sprinter"
			"FUZZ":
				role = "breaker"
				bypasses = 1
			"CORDON":
				role = "siege"
		daemons.append({
			"id": did,
			"role": role,
			"pos": StringName(str(d.get("start", ""))),
			"target": StringName(str(d.get("target", ""))),
			"color": Color(str(d.get("color", "#FF2E88"))),
			"contained": false,
			"bypasses": bypasses,
			"surge_cd": 2,
			"surge_telegraphed": false,
			"drain_per_turn": 5.0 if role == "siege" else 0.0,
		})


func is_active() -> bool:
	return daemons.size() > 0


func get_contained_count(graph: Resource, runtime: RefCounted) -> int:
	var count: int = 0
	for d: Dictionary in daemons:
		var cur: StringName = d.get("pos", &"")
		var tgt: StringName = d.get("target", &"")
		var res: Dictionary = DefensivePathfinderClass.find_path_with_cost(graph, cur, tgt, runtime)
		var reachable: bool = bool(res.get("reachable", false))
		var path: Array = res.get("path", [])
		var is_c: bool = (not reachable) or path.size() < 2
		d["contained"] = is_c
		if is_c:
			count += 1
	return count


func check_all_contained(graph: Resource, runtime: RefCounted) -> bool:
	if daemons.is_empty():
		return false
	return get_contained_count(graph, runtime) >= daemons.size()


func step_daemons(graph: Resource, runtime: RefCounted, game: Node = null) -> Dictionary:
	turn_counter += 1
	var moved: Array[String] = []
	var events: Array[String] = []
	var breached_id: String = ""
	var trace_drain: float = 0.0

	for d: Dictionary in daemons:
		var did: String = str(d.get("id", "DAEMON"))
		var role: String = str(d.get("role", "standard"))
		var cur: StringName = d.get("pos", &"")
		var tgt: StringName = d.get("target", &"")
		var res: Dictionary = DefensivePathfinderClass.find_path_with_cost(graph, cur, tgt, runtime)
		var reachable: bool = bool(res.get("reachable", false))
		var path: Array = res.get("path", [])

		if not reachable or path.size() < 2:
			# FUZZ (breaker): rompe 1 bloqueo temporal si NO es firewall permanente ni cuarentena
			if role == "breaker" and int(d.get("bypasses", 0)) > 0 and _try_breaker_bypass(d, graph, runtime, game):
				var post_b: StringName = d.get("pos", &"")
				moved.append("%s⇒%s" % [did, str(post_b)])
				events.append("FUZZ rompió un bloqueo temporal (%s)" % str(post_b))
				d["contained"] = false
				if post_b == tgt:
					breached_id = did
					break
				continue
			d["contained"] = true
			if role == "sprinter":
				d["surge_telegraphed"] = false
			continue

		d["contained"] = false
		var hops_to_move: int = 1

		# EXFIL (sprinter): telegrafía aceleración cada 2 turnos abiertos y salta 2 nodos si no la frenan
		if role == "sprinter":
			if bool(d.get("surge_telegraphed", false)):
				if path.size() >= 3:
					hops_to_move = 2
					events.append("EXFIL ejecutó OVERCLOCK SURGE (2 saltos)")
				d["surge_telegraphed"] = false
				d["surge_cd"] = 2
			else:
				var cd: int = int(d.get("surge_cd", 2)) - 1
				if cd <= 0:
					d["surge_telegraphed"] = true
					d["surge_cd"] = 2
					events.append("EXFIL carga OVERCLOCK (bloquea su ala el próximo turno)")
				else:
					d["surge_cd"] = cd

		var next_node: StringName = cur
		for step_i: int in range(hops_to_move):
			var idx: int = step_i + 1
			if idx >= path.size():
				break
			next_node = StringName(str(path[idx]))
			d["pos"] = next_node
			if next_node == tgt:
				break
		moved.append("%s→%s" % [did, str(next_node)])

		if next_node == tgt:
			breached_id = did
			break

		# CORDON (siege): drena rastreo EDR mientras esté cerca de su pasarela de salida
		if role == "siege":
			var rem_res: Dictionary = DefensivePathfinderClass.find_path_with_cost(graph, next_node, tgt, runtime)
			var rem_path: Array = rem_res.get("path", []) if bool(rem_res.get("reachable", false)) else []
			var rem_hops: int = maxi(0, rem_path.size() - 1)
			if bool(rem_res.get("reachable", false)) and rem_hops <= 2:
				var drain_val: float = float(d.get("drain_per_turn", 5.0))
				trace_drain += drain_val
				events.append("CORDON interfiere el rastreo EDR (-%.0f%%)" % drain_val)

	var contained_count: int = get_contained_count(graph, runtime)
	var all_contained: bool = (breached_id == "") and (contained_count >= daemons.size())
	var prev_phase: int = phase
	var min_h: int = min_hops_to_exit(graph, runtime)
	if (contained_count >= 1 or (min_h > 0 and min_h <= 2)) and phase < 2:
		phase = 2
		events.append("FASE 2: CONVERGENCIA CRÍTICA — presión máxima en pasarelas")

	return {
		"breached": breached_id != "",
		"breached_id": breached_id,
		"all_contained": all_contained,
		"moved": moved,
		"events": events,
		"trace_drain": trace_drain,
		"contained_count": contained_count,
		"phase": phase,
		"phase_changed": phase != prev_phase,
	}


func _try_breaker_bypass(d: Dictionary, graph: Resource, runtime: RefCounted, game: Node) -> bool:
	if graph == null or runtime == null or game == null:
		return false
	var cur: StringName = d.get("pos", &"")
	var brain: Variant = game.get("_defender_brain")
	var firewalls: Dictionary = brain.node_firewalls if (brain != null and "node_firewalls" in brain) else {}
	var quarantines: Dictionary = brain.quarantined_nodes if (brain != null and "quarantined_nodes" in brain) else {}
	var temp_blocks: Dictionary = {}
	if "blocked_edges" in game:
		temp_blocks = game.blocked_edges
	elif "_blocked_edges" in game:
		temp_blocks = game._blocked_edges

	for e in graph.edges:
		if e == null or e.from_id != cur:
			continue
		if firewalls.has(e.from_id) or firewalls.has(e.to_id):
			continue
		if quarantines.has(e.to_id):
			continue
		var ek: String = "%s→%s" % [e.from_id, e.to_id]
		if not temp_blocks.has(ek):
			continue
		d["bypasses"] = int(d.get("bypasses", 1)) - 1
		if game.has_method("_unblock_edge"):
			game._unblock_edge(ek)
		else:
			runtime.set_transit_cost(e.from_id, e.to_id, e.transit_cost)
			temp_blocks.erase(ek)
		d["pos"] = e.to_id
		return true
	return false


func get_active_paths(graph: Resource, runtime: RefCounted) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if graph == null or runtime == null:
		return out
	for d: Dictionary in daemons:
		var cur: StringName = d.get("pos", &"")
		var tgt: StringName = d.get("target", &"")
		var res: Dictionary = DefensivePathfinderClass.find_path_with_cost(graph, cur, tgt, runtime)
		var reachable: bool = bool(res.get("reachable", false))
		var path: Array = res.get("path", []) if reachable else []
		out.append({
			"id": str(d.get("id", "DAEMON")),
			"role": str(d.get("role", "standard")),
			"color": d.get("color", Color("#FF2E88")),
			"path": path,
			"contained": (not reachable) or path.size() < 2
		})
	return out


func min_hops_to_exit(graph: Resource, runtime: RefCounted) -> int:
	var best: int = 99
	for p: Dictionary in get_active_paths(graph, runtime):
		var path: Array = p.get("path", [])
		if path.size() >= 2:
			best = mini(best, path.size() - 1)
	return 0 if best == 99 else best
