extends Node

## Headless unit tests for Phase A deterministic tactics:
## 1) PursuitSystem deterministic exposure meter (0..100) + safe-node cooldown
## 2) DefenderBrain deterministic path selection under fog_of_war
## 3) DefenderBrain max_firewalls limit and no turn-0 instant win
## 4) AIBlocker telegraphed_edge prediction

const PursuitSystemClass = preload("res://juego/ataque/pursuit_system.gd")
const DefenderBrainClass = preload("res://juego/ataque/defender_brain.gd")
const AIBlockerClass = preload("res://juego/ataque/ai_blocker.gd")
const NetworkGraphResourceClass = preload("res://core/network/network_graph_resource.gd")
const NetworkNodeResourceClass = preload("res://core/network/network_node_resource.gd")
const NetworkEdgeResourceClass = preload("res://core/network/network_edge_resource.gd")
const NetworkRuntimeClass = preload("res://core/network/network_runtime.gd")

var _passed: int = 0
var _failed: int = 0


class MockPursuitGame extends Node:
	var graph: NetworkGraphResource = null
	var runtime: NetworkRuntime = null
	var alerted_nodes: Array = []
	var pursuers: Array = []
	var exposure_level: int = 0
	var _pursuer_next_id: int = 1
	var pursuer_delay: int = 2
	var pursuer_speed: int = 1
	var pursuer_max: int = 4
	var hacker_mode: bool = false
	var _hacker_logic = null
	var hacker_state: Dictionary = {}
	var mensaje_estado: String = ""
	var game_over: bool = false
	var _nodes_by_id: Dictionary = {}

	func _find_node_resource(nid: StringName):
		return _nodes_by_id.get(nid, null)

	func _perder(_reason: String) -> void:
		game_over = true

	func queue_redraw() -> void:
		pass


class MockDefenseGame extends Node:
	var graph: NetworkGraphResource = null
	var runtime: NetworkRuntime = null
	var turn: int = 0
	var max_turns: int = 10
	var game_over: bool = false
	var game_won: bool = false
	var target_node: StringName = &"Core"
	var bonus_nodes: Array = []
	var bonus_visitados: Array = []
	var _blocked_edges: Dictionary = {}
	var _multi_daemon = null

	func _is_blocked(edge_key: String) -> bool:
		return _blocked_edges.has(edge_key)

	func _block_edge(edge_key: String, from_n: StringName, to_n: StringName) -> void:
		_blocked_edges[edge_key] = 3
		if runtime != null:
			runtime.set_transit_cost(from_n, to_n, INF)

	func _limpiar_bloqueos_expirados() -> void:
		var expired: Array = []
		for ek in _blocked_edges:
			_blocked_edges[ek] -= 1
			if _blocked_edges[ek] <= 0:
				expired.append(ek)
		for ek in expired:
			_blocked_edges.erase(ek)


class MockBlockerGame extends Node:
	var graph: NetworkGraphResource = null
	var runtime: NetworkRuntime = null
	var player_pos: StringName = &"Start"
	var target_node: StringName = &"Goal"
	var game_over: bool = false
	var defender_mode: bool = false
	var ai_enabled: bool = true
	var ia_predictiva: bool = false
	var ai_block_per_turn: int = 1
	var _ai_blocks_used: int = 0
	var max_ai_blocks: int = 5
	var _blocked: Dictionary = {}

	func _target_actual() -> StringName:
		return target_node

	func _is_blocked(edge_key: String) -> bool:
		return _blocked.has(edge_key)


func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("--- START TEST DETERMINISTIC TACTICS ---")
	_test_pursuit_deterministic_exposure()
	_test_defender_fog_deterministic_tiebreak()
	_test_defender_firewall_limit_and_no_instant_win()
	_test_ai_blocker_telegraph()
	print("---")
	print("Results: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		push_error("TEST DETERMINISTIC TACTICS FAILED")
	get_tree().quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % msg)
	else:
		_failed += 1
		push_error("FAIL: %s" % msg)


func _test_pursuit_deterministic_exposure() -> void:
	var g := NetworkGraphResourceClass.new()
	var n_safe := NetworkNodeResourceClass.new(); n_safe.id = &"Safe"; n_safe.metadata = {"detection_chance": 0.0}
	var n_med := NetworkNodeResourceClass.new(); n_med.id = &"Med"; n_med.metadata = {"detection_chance": 0.4}
	var n_high := NetworkNodeResourceClass.new(); n_high.id = &"High"; n_high.metadata = {"detection_chance": 0.7}
	g.nodes = [n_safe, n_med, n_high]

	var game := MockPursuitGame.new()
	game.graph = g
	game._nodes_by_id = {&"Safe": n_safe, &"Med": n_med, &"High": n_high}

	var ps := PursuitSystemClass.new()
	ps.setup(game)
	ps.reset()

	# +40% exposure, no alert yet
	ps.check_detection(&"Med")
	_assert(game.exposure_level == 40, "Med node adds deterministic +40 exposure (got %d)" % game.exposure_level)
	_assert(game.pursuers.is_empty(), "No pursuer spawned below 100 exposure")

	# Safe node cools down by -10 -> 30
	ps.check_detection(&"Safe")
	_assert(game.exposure_level == 30, "Safe node cools exposure by -10 to 30 (got %d)" % game.exposure_level)

	# +70% exposure -> reaches 100%, triggers alert deterministically and resets meter to 0
	ps.check_detection(&"High")
	_assert(game.exposure_level == 0, "Exposure resets to 0 after deterministic alert")
	_assert(game.alerted_nodes.has(&"High"), "High node marked alerted at 100 exposure")
	_assert(game.pursuers.size() == 1, "Pursuer spawned deterministically at 100 exposure")


func _test_defender_fog_deterministic_tiebreak() -> void:
	# Symmetric diamond: Internet -> Alpha -> Core (cost 2) and Internet -> Beta -> Core (cost 2)
	var g := NetworkGraphResourceClass.new()
	var n_in := NetworkNodeResourceClass.new(); n_in.id = &"Internet"
	var n_b := NetworkNodeResourceClass.new(); n_b.id = &"Beta"
	var n_a := NetworkNodeResourceClass.new(); n_a.id = &"Alpha"
	var n_c := NetworkNodeResourceClass.new(); n_c.id = &"Core"
	g.nodes = [n_in, n_b, n_a, n_c]

	var e1 := NetworkEdgeResourceClass.new(); e1.from_id = &"Internet"; e1.to_id = &"Beta"; e1.transit_cost = 1.0
	var e2 := NetworkEdgeResourceClass.new(); e2.from_id = &"Beta"; e2.to_id = &"Core"; e2.transit_cost = 1.0
	var e3 := NetworkEdgeResourceClass.new(); e3.from_id = &"Internet"; e3.to_id = &"Alpha"; e3.transit_cost = 1.0
	var e4 := NetworkEdgeResourceClass.new(); e4.from_id = &"Alpha"; e4.to_id = &"Core"; e4.transit_cost = 1.0
	g.edges = [e1, e2, e3, e4]

	# Run 5 times with different seeds; must ALWAYS pick Alpha deterministically
	var all_alpha: bool = true
	for run_idx in range(5):
		seed(100 + run_idx * 37)
		var game := MockDefenseGame.new()
		game.graph = g
		game.runtime = NetworkRuntimeClass.new(g)
		var brain := DefenderBrainClass.new()
		brain.setup(game, {
			"enemy_start": &"Internet",
			"enemy_target": &"Core",
			"blocks_per_turn": 2,
			"block_duration": 3,
			"fog_of_war": true
		})
		brain.init()
		brain.move_enemy()
		if brain.enemy_pos != &"Alpha":
			all_alpha = false
			break
	_assert(all_alpha, "DefenderBrain under fog_of_war picks deterministic Alpha across 5 different RNG seeds")


func _test_defender_firewall_limit_and_no_instant_win() -> void:
	var g := NetworkGraphResourceClass.new()
	var n_in := NetworkNodeResourceClass.new(); n_in.id = &"Internet"
	var n_mid := NetworkNodeResourceClass.new(); n_mid.id = &"Mid"
	var n_aux := NetworkNodeResourceClass.new(); n_aux.id = &"Aux"
	var n_c := NetworkNodeResourceClass.new(); n_c.id = &"Core"
	g.nodes = [n_in, n_mid, n_aux, n_c]

	var e1 := NetworkEdgeResourceClass.new(); e1.from_id = &"Internet"; e1.to_id = &"Mid"; e1.transit_cost = 1.0
	var e2 := NetworkEdgeResourceClass.new(); e2.from_id = &"Mid"; e2.to_id = &"Core"; e2.transit_cost = 1.0
	var e3 := NetworkEdgeResourceClass.new(); e3.from_id = &"Internet"; e3.to_id = &"Aux"; e3.transit_cost = 2.0
	g.edges = [e1, e2, e3]

	var game := MockDefenseGame.new()
	game.graph = g
	game.runtime = NetworkRuntimeClass.new(g)
	var brain := DefenderBrainClass.new()
	brain.setup(game, {
		"enemy_start": &"Internet",
		"enemy_target": &"Core",
		"blocks_per_turn": 2,
		"block_duration": 3,
		"firewall_cost": 2,
		"max_firewalls": 1
	})
	brain.init()

	# Placing firewall on Mid cuts route to Core, should NOT instant-win at turn 0
	brain.place_firewall(&"Mid")
	_assert(brain.node_firewalls.has(&"Mid"), "First firewall placed on Mid")
	_assert(not game.game_won, "Firewall does not instant-win on turn 0")

	# Attempting second firewall respects max_firewalls = 1
	brain.place_firewall(&"Aux")
	_assert(not brain.node_firewalls.has(&"Aux"), "Second firewall rejected when max_firewalls=1")


func _test_ai_blocker_telegraph() -> void:
	var g := NetworkGraphResourceClass.new()
	var n_s := NetworkNodeResourceClass.new(); n_s.id = &"Start"
	var n_a := NetworkNodeResourceClass.new(); n_a.id = &"A"
	var n_b := NetworkNodeResourceClass.new(); n_b.id = &"B"
	var n_g := NetworkNodeResourceClass.new(); n_g.id = &"Goal"
	g.nodes = [n_s, n_a, n_b, n_g]

	var e1 := NetworkEdgeResourceClass.new(); e1.from_id = &"Start"; e1.to_id = &"A"; e1.transit_cost = 1.0
	var e2 := NetworkEdgeResourceClass.new(); e2.from_id = &"A"; e2.to_id = &"Goal"; e2.transit_cost = 1.0
	var e3 := NetworkEdgeResourceClass.new(); e3.from_id = &"Start"; e3.to_id = &"B"; e3.transit_cost = 2.0
	var e4 := NetworkEdgeResourceClass.new(); e4.from_id = &"B"; e4.to_id = &"Goal"; e4.transit_cost = 2.0
	g.edges = [e1, e2, e3, e4]

	var game := MockBlockerGame.new()
	game.graph = g
	game.runtime = NetworkRuntimeClass.new(g)

	var blocker := AIBlockerClass.new()
	blocker.setup(game)
	var edge: String = blocker.update_telegraphed_edge()
	_assert(edge == "A→Goal", "AIBlocker telegraphs downstream non-isolating edge A→Goal (got '%s')" % edge)
