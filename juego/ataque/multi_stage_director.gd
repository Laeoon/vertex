class_name MultiStageDirector extends RefCounted

## Director de misiones multi-grafo sin pantalla de victoria intermedia (Sector 0.1 y 0.2).
## Reutiliza `GameState.load_graph()` manteniendo `juego_ataque.gd` y `game_logic.gd` acotados.

var stages: Array = []
var stage_index: int = 0


func setup(p_stages: Array) -> void:
	stages = p_stages.duplicate(true)
	stage_index = 0


func has_next_stage() -> bool:
	return stages.size() > 1 and stage_index + 1 < stages.size()


func get_current_stage() -> Dictionary:
	if stage_index >= 0 and stage_index < stages.size():
		return stages[stage_index] as Dictionary
	return {}


func get_stage_label() -> String:
	if stages.size() <= 1:
		return ""
	return "ETAPA %d/%d" % [stage_index + 1, stages.size()]


func reset_to_first_stage(game: Node) -> void:
	if stages.is_empty() or game == null:
		return
	stage_index = 0
	var st0: Dictionary = stages[0] as Dictionary
	game.graph_path = str(st0.get("graph_path", game.graph_path))
	game.start_node = StringName(str(st0.get("start_node", "")))
	game.target_node = StringName(str(st0.get("target_node", "")))
	game.waypoints = st0.get("waypoints", []).duplicate()
	game.bonus_nodes = st0.get("bonus_nodes", []).duplicate()


func advance_stage(game: Node) -> Dictionary:
	if not has_next_stage() or game == null:
		return {}
	stage_index += 1
	var st: Dictionary = stages[stage_index] as Dictionary

	var prev_turn: int = game.turn
	var prev_cost: float = game.player_total_cost
	var prev_mp: int = game.movement_points
	var prev_bonus_visitados: Array = game.bonus_visitados.duplicate()
	var prev_noise: int = int(game.hacker_state.get("noise", 0)) if (game.hacker_mode and game.hacker_state is Dictionary) else 0
	var prev_exploits: Dictionary = {}
	if game.hacker_mode and game.hacker_state is Dictionary and game.hacker_state.get("exploits") is Dictionary:
		prev_exploits = (game.hacker_state["exploits"] as Dictionary).duplicate()
	var prev_ai_blocks: int = int(game.get("_ai_blocks_used")) if game.get("_ai_blocks_used") != null else 0

	game.graph_path = str(st.get("graph_path", game.graph_path))
	game.start_node = StringName(str(st.get("start_node", "")))
	game.target_node = StringName(str(st.get("target_node", "")))
	game.waypoints = st.get("waypoints", []).duplicate()
	game.bonus_nodes = st.get("bonus_nodes", []).duplicate()

	if game._game_state != null:
		game._game_state.load_graph()

	game.turn = prev_turn
	game.player_total_cost = prev_cost
	if "_ai_blocks_used" in game:
		game.set("_ai_blocks_used", prev_ai_blocks)
	if game.max_movement_points > 0:
		var mp_bonus: int = int(st.get("mp_bonus", 0))
		game.movement_points = mini(game.max_movement_points, prev_mp + mp_bonus)
	for b_node in prev_bonus_visitados:
		if not (b_node in game.bonus_visitados):
			game.bonus_visitados.append(b_node)
	if game.hacker_mode and game.hacker_state is Dictionary:
		game.hacker_state["noise"] = int(prev_noise * 0.65)
		if not prev_exploits.is_empty():
			var bonus_exps: Variant = st.get("bonus_exploits", {})
			if bonus_exps is Dictionary:
				for k in (bonus_exps as Dictionary).keys():
					prev_exploits[k] = int(prev_exploits.get(k, 0)) + int((bonus_exps as Dictionary)[k])
			game.hacker_state["exploits"] = prev_exploits

	var msg: String = str(st.get("message", "ETAPA %d/%d INICIADA" % [stage_index + 1, stages.size()]))
	game.mensaje_estado = msg
	return st
