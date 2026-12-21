class_name GameRenderer extends RefCounted

const BrandClass = preload("res://juego/ui/brand.gd")
const DefensivePathfinderClass = preload("res://core/agents/defensive_pathfinder.gd")
const CosmeticCatalogClass = preload("res://core/config/cosmetic_catalog.gd")

## Capa de rendering separada de la lógica de juego.
## Recibe un CanvasItem (Node2D) como target de dibujo y todo el estado
## como parámetros. No tiene estado propio.

var _canvas: CanvasItem
var font: Font
var font_size: int
var big_font_size: int
var small_font_size: int
var tiny_font_size: int

# Cachés de geometría/rutas para evitar recomputar O(E*N) y Dijkstra en cada frame
var _cached_hops_key: String = ""
var _cached_hops_val: int = 3
var _edge_geom_cache_key: String = ""
var _edge_geom_cache: Dictionary = {}
var _node_proximity_cache_key: String = ""
var _node_proximity_cache: Dictionary = {}
var _text_width_cache: Dictionary = {}
static var _glow_tex: Texture2D = null


static func _get_glow_tex() -> Texture2D:
	if _glow_tex != null:
		return _glow_tex
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.72), Color(1.0, 1.0, 1.0, 0.22), Color(1.0, 1.0, 1.0, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 64
	gt.height = 64
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	_glow_tex = gt
	return _glow_tex


func _measure_text_w(text: String, fs: int, fallback: float = 50.0) -> float:
	if font == null:
		return fallback
	var key: String = "%d|%s" % [fs, text]
	if _text_width_cache.has(key):
		return float(_text_width_cache[key])
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if _text_width_cache.size() > 512:
		_text_width_cache.clear()
	_text_width_cache[key] = w
	return w


func _init(
	p_canvas: CanvasItem,
	p_font: Font,
	p_font_size: int,
	p_big: int,
	p_small: int,
	p_tiny: int
) -> void:
	_canvas = p_canvas
	font = p_font
	font_size = p_font_size
	big_font_size = p_big
	small_font_size = p_small
	tiny_font_size = p_tiny


func draw_rect(rect: Rect2, color: Color, filled: bool = true, width: float = -1.0, antialiased: bool = false) -> void:
	if filled:
		_canvas.draw_rect(rect, color, true)
	else:
		_canvas.draw_rect(rect, color, false, width, antialiased)


func draw_line(from: Vector2, to: Vector2, color: Color, width: float = 1.0, antialiased: bool = false) -> void:
	_canvas.draw_line(from, to, color, width, antialiased)


func draw_circle(pos: Vector2, radius: float, color: Color, filled: bool = true, width: float = -1.0, antialiased: bool = false) -> void:
	if filled:
		_canvas.draw_circle(pos, radius, color, true)
	else:
		_canvas.draw_circle(pos, radius, color, false, width, antialiased)


func draw_polygon(points: PackedVector2Array, color: Color) -> void:
	_canvas.draw_colored_polygon(points, color)


func draw_polyline(points: PackedVector2Array, color: Color, width: float = -1.0) -> void:
	_canvas.draw_polyline(points, color, width)


func draw_string(pos: Vector2, text: String, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1, font_size_override: int = -1, color: Color = Color.WHITE) -> void:
	if font == null:
		return
	var fs: int = font_size_override if font_size_override > 0 else font_size
	_canvas.draw_string(font, pos, text, alignment, width, fs, color)


func draw_error(vp_size: Vector2, mensaje_estado: String) -> void:
	draw_rect(Rect2(20, 80, vp_size.x - 40, 40), Color(0.15, 0.02, 0.02, 0.9))
	draw_string(Vector2(30, 106), mensaje_estado, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.RED)


static func resolve_node_display_name(nid: Variant, node_cache: Dictionary) -> String:
	var s_nid := StringName(str(nid))
	if node_cache.has(s_nid):
		var res = node_cache[s_nid]
		if res != null:
			if "display_name" in res and str(res.display_name).strip_edges() != "":
				return str(res.display_name)
			elif "name" in res and str(res.name).strip_edges() != "":
				return str(res.name)
	return str(nid)


static func get_top_perk_rects(
	vp_size: Vector2,
	mode: String,
	fog_of_war: bool = false,
	telemetry_intercepted: bool = false,
	p_font: Font = null,
	p_font_size: int = 14,
	hacker_state: Dictionary = {},
	extra_context: Dictionary = {}
) -> Array[Dictionary]:
	var pills_info: Array[Dictionary] = []
	if mode == "hacker":
		var exps: Dictionary = hacker_state.get("exploits", {}) if hacker_state.has("exploits") else hacker_state
		var byp_cnt: int = exps.get("bypass", 0)
		var esc_cnt: int = exps.get("escalate", 0)
		var per_cnt: int = exps.get("persist", 0)
		var dec_cnt: int = exps.get("decoy", 0)

		pills_info.append({"id": "scan", "text": "[X] SCAN", "color": BrandClass.SUCCESS, "is_action": true})
		pills_info.append({"id": "bypass", "text": "[1] BYPASS x%d" % byp_cnt, "color": BrandClass.ACCENT, "is_action": true})
		pills_info.append({"id": "escalate", "text": "[2] ESCALATE x%d" % esc_cnt, "color": Color(0.4, 0.7, 1.0), "is_action": true})
		pills_info.append({"id": "persist", "text": "[3] PERSIST x%d" % per_cnt, "color": Color(0.9, 0.5, 1.0), "is_action": true})
		pills_info.append({"id": "decoy", "text": "[4] HONEYPOT x%d" % dec_cnt, "color": Color(1.0, 0.75, 0.0), "is_action": true})
	elif mode == "defender":
		var fw_left: int = int(extra_context.get("firewalls_left", 1))
		var q_left: int = int(extra_context.get("quarantines_left", 1))
		var rad_charges: int = int(extra_context.get("radar_charges", 2))
		var rad_turns: int = int(extra_context.get("radar_turns", 0))
		pills_info.append({"id": "edges", "text": "[1] ARISTAS", "color": BrandClass.ACCENT, "is_action": true, "disabled": false})
		pills_info.append({"id": "firewall", "text": "[2] FIREWALL (%d)" % fw_left, "color": Color(0.2, 0.7, 1.0) if fw_left > 0 else BrandClass.TEXT_DIM, "is_action": true, "disabled": fw_left <= 0})
		pills_info.append({"id": "quarantine", "text": "[3] CUARENTENA (%d)" % q_left, "color": Color(1.0, 0.75, 0.0) if q_left > 0 else BrandClass.TEXT_DIM, "is_action": true, "disabled": q_left <= 0})
		var p_label: String = "[4] RADAR %dt" % rad_turns if rad_turns > 0 else ("[4] RADAR (%d)" % rad_charges)
		var p_col: Color = BrandClass.WARNING if (rad_turns > 0 or telemetry_intercepted) else (Color("80d8ff") if rad_charges > 0 else BrandClass.TEXT_DIM)
		pills_info.append({"id": "radar", "text": p_label, "color": p_col, "is_action": true, "disabled": (rad_charges <= 0 and rad_turns <= 0)})
		var threat_hops: int = int(extra_context.get("threat_hops", 3))
		pills_info.append({"id": "soc_threat", "text": "AMENAZA: %ds" % threat_hops, "color": BrandClass.DANGER, "is_action": false, "disabled": false})
	else:
		# Heist mode
		pills_info.append({"id": "tab_neighbor", "text": "[TAB] VECINO", "color": BrandClass.SUCCESS, "is_action": true})
		var pulse_charges: int = int(extra_context.get("route_hint_charges", 2))
		var pulse_active: bool = bool(extra_context.get("show_optimal_overlay", false))
		var pulse_txt: String = "[P] PULSO ACTIVO" if pulse_active else ("[P] PULSO (%d)" % pulse_charges)
		var pulse_col: Color = BrandClass.WARNING if pulse_active else (BrandClass.ACCENT if pulse_charges > 0 else BrandClass.TEXT_DIM)
		pills_info.append({"id": "optimal_route", "text": pulse_txt, "color": pulse_col, "is_action": true})
		var alert_str: String = str(extra_context.get("ids_alert", "0%"))
		var alert_num: float = float(extra_context.get("alert_num", 0.0))
		var alert_col: Color = BrandClass.SUCCESS if alert_num <= 0.0 else (BrandClass.WARNING if alert_num < 0.3 else BrandClass.DANGER)
		pills_info.append({"id": "ids_alert", "text": "[ALERTA IDS: %s]" % alert_str, "color": alert_col, "is_action": false})
		var hops: int = int(extra_context.get("hops_to_target", 3))
		pills_info.append({"id": "distance_target", "text": "[DISTANCIA: %d SALTOS]" % hops, "color": BrandClass.ACCENT, "is_action": false})

	var pill_h := 36.0
	var gap := 8.0
	var pad_x := 20.0
	var text_widths: Array[float] = []
	var widths: Array[float] = []
	var raw_text_total := 0.0

	for p in pills_info:
		var txt: String = p["text"]
		var tw: float = 56.0
		if p_font != null:
			tw = p_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, p_font_size - 3).x
		text_widths.append(tw)
		raw_text_total += tw

	var safe_left := 415.0 if mode == "defender" else 445.0
	var safe_right := vp_size.x - (248.0 if mode == "defender" else 230.0)
	var avail_w := maxf(180.0, safe_right - safe_left)
	var count := pills_info.size()
	var total_gap := gap * float(maxi(0, count - 1))
	var total_w := raw_text_total + pad_x * float(count) + total_gap

	if total_w > avail_w and count > 0:
		gap = 4.0
		total_gap = gap * float(maxi(0, count - 1))
		var remaining_for_pad := avail_w - raw_text_total - total_gap
		pad_x = clampf(remaining_for_pad / float(count), 6.0, 20.0)
		total_w = raw_text_total + pad_x * float(count) + total_gap

	var scale_x := 1.0
	if total_w > avail_w and total_w > 0.0:
		scale_x = avail_w / total_w
		total_w = avail_w

	for i in range(count):
		widths.append((text_widths[i] + pad_x) * scale_x)

	var start_x := clampf(safe_left + (avail_w - total_w) * 0.5, safe_left, maxf(safe_left, safe_right - total_w))
	var pill_y := 8.0

	var result: Array[Dictionary] = []
	var cur_x := start_x
	for i in range(count):
		var w := widths[i]
		var rect := Rect2(cur_x, pill_y, w, pill_h)
		result.append({
			"id": pills_info[i]["id"],
			"text": pills_info[i]["text"],
			"color": pills_info[i]["color"],
			"is_action": pills_info[i].get("is_action", true),
			"disabled": bool(pills_info[i].get("disabled", false)),
			"rect": rect
		})
		cur_x += w + gap * scale_x

	return result


static func get_defender_pill_rects(
	vp_size: Vector2,
	p_font: Font,
	p_font_size: int,
	fog_of_war: bool = false,
	telemetry_intercepted: bool = false,
	extra_context: Dictionary = {}
) -> Array[Dictionary]:
	return get_top_perk_rects(vp_size, "defender", fog_of_war, telemetry_intercepted, p_font, p_font_size, {}, extra_context)


## Sub-header ribbon dedicado para telemetría secundaria / Kain ghost stream (y = 48..76)
func draw_sub_header_ribbon(vp_size: Vector2, text: String, is_secret: bool = false) -> void:
	var rib_y := 48.0
	var rib_h := 28.0
	var rib_rect := Rect2(0, rib_y, vp_size.x, rib_h)
	draw_rect(rib_rect, Color(0.05, 0.05, 0.09, 0.94))
	draw_rect(rib_rect, Color(0.16, 0.18, 0.29, 0.8), false, 1.0)

	var draw_text := text
	var tag := "[STATUS]: "
	var tag_col: Color = BrandClass.ACCENT
	if is_secret:
		tag = "[TCP_SEQ_GHOST // ARCHITECT-0]: "
		tag_col = BrandClass.WORLD_SECRET
		if draw_text == "":
			draw_text = "Infiltración en espacio de memoria del kernel. Bypass o desvío requerido."

	var tag_sz := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3)
	draw_string(Vector2(20.0, rib_y + 19.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, tag_col)
	draw_string(Vector2(20.0 + tag_sz.x, rib_y + 19.0), draw_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, BrandClass.TEXT)


## Orquestación del frame completo (P5): juego_ataque._draw() sólo hace los
## guards (brain válido, runtime/graph cargados) y delega acá con un
## diccionario de datos puro armado por GameState.frame_data() — sin
## callables ni lectura de estado del nodo juego.
func draw_frame(d: Dictionary) -> void:
	var pan: Vector2 = d.get("topology_pan", Vector2.ZERO)
	var zoom: float = d.get("topology_zoom", 1.0)
	var has_transform: bool = pan != Vector2.ZERO or not is_equal_approx(zoom, 1.0)

	var is_secret_sector: bool = str(d.get("level_key", "")).begins_with("secret") or d.get("world", "") == "secret" or str(d.get("titulo_nivel", "")).find("Sector 0") != -1 or d.node_positions.has(&"GenesisCore") or d.node_positions.has("GenesisCore")

	var mode: String = "heist"
	var mode_color := Color("#bf5af2")
	var bg_color := Color("#120918")

	if is_secret_sector:
		mode = "secret"
		mode_color = Color("#ff2a6d")
		bg_color = Color("#14080e")
	elif d.defender_mode:
		mode = "defender"
		mode_color = Color("#00d2ff")
		bg_color = Color("#081018")
	elif d.get("hacker_mode", false):
		mode = "hacker"
		mode_color = Color("#39ff88")
		bg_color = Color("#09120e")

	# BEFORE calling draw_set_transform: Full-Screen Mode Background in screen coordinates
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_fullscreen_mode_background(d.vp_size, mode, mode_color, bg_color, pan, zoom, is_secret_sector)

	# 1. Capa de topología: sujeta a pan y zoom
	if has_transform:
		_canvas.draw_set_transform(pan, 0.0, Vector2(zoom, zoom))

	# Anillos concéntricos de gravedad en torno al nodo meta en los 4 modos
	var target_node: StringName = d.brain_enemy_target if d.defender_mode else d.target
	if target_node == &"" and is_secret_sector:
		target_node = &"GenesisCore" if d.node_positions.has(&"GenesisCore") else &"HexNode_1"
	if d.node_positions.has(target_node):
		var target_pos: Vector2 = d.node_positions[target_node] as Vector2
		_draw_concentric_target_rings(target_pos, mode_color)

	var hidden_nodes: Array = d.get("hidden_nodes", [])
	var should_draw_enemy_path: bool = d.get("brain_path_revealed", true) if d.defender_mode else false
	var telegraphed_edge: String = "" if d.defender_mode else str(d.get("telegraphed_edge", ""))
	var active_loadout: Dictionary = d.get("active_loadout", {}) as Dictionary
	if bool(d.get("golden_trail_active", false)):
		active_loadout = active_loadout.duplicate()
		active_loadout["color"] = Color("#FFD166")
	var visible_trail: Array = d.get("player_trail", []) as Array
	var free_wps: bool = bool(d.get("free_order_waypoints", false))
	var vis_wps: Array = d.get("visited_waypoints", []) as Array
	draw_edges(d.graph, d.node_positions, d.blocked_edges, d.blocked_keys, visible_trail, d.node_radius, d.game_over, d.brain_hovered_edge if d.defender_mode else "", d.brain_enemy_path if should_draw_enemy_path else [], d.turn, d.unblock_flash_time, d.unblock_flash_edge, hidden_nodes, d.player_pos, d.selected_neighbor, is_secret_sector, mode, telegraphed_edge, active_loadout)
	var m_daemons: Array = d.get("multi_daemons", [])
	var has_multi_daemons: bool = not m_daemons.is_empty()
	if d.defender_mode:
		var q_mode_active: bool = d.get("quarantine_mode", false)
		var enemy_start_node: StringName = d.graph.nodes[0].id if d.graph != null and d.graph.nodes.size() > 0 else &""
		if d.get("enemy_start_node", &"") != &"":
			enemy_start_node = d.get("enemy_start_node")
		var enemy_vis: Vector2 = d.get("enemy_visual_pos", Vector2.ZERO)
		var legacy_enemy_pos: StringName = &"" if has_multi_daemons else d.brain_enemy_pos
		draw_nodes(d.graph, d.node_positions, &"", d.brain_enemy_target, [], [], d.node_radius, d.game_over, d.alerted_nodes, &"", d.scan_results, d.waypoints, -1, d.brain_firewalls, legacy_enemy_pos, d.enemy_move_flash_time, d.bonus_nodes, d.bonus_visitados, hidden_nodes, enemy_vis, false, true, legacy_enemy_pos, d.get("brain_quarantined_nodes", {}), q_mode_active, enemy_start_node, d.brain_enemy_target, is_secret_sector, active_loadout)
		if has_multi_daemons and should_draw_enemy_path:
			for mdp_raw in d.get("multi_daemon_paths", []):
				if not (mdp_raw is Dictionary):
					continue
				var mdp: Dictionary = mdp_raw
				var mpath: Array = mdp.get("path", [])
				if mpath.size() >= 2:
					var mcol: Color = mdp.get("color", BrandClass.ENEMY)
					for pi in range(mpath.size() - 1):
						var p1_v: Variant = d.node_positions.get(StringName(str(mpath[pi])), null)
						var p2_v: Variant = d.node_positions.get(StringName(str(mpath[pi + 1])), null)
						if p1_v != null and p2_v != null:
							_canvas.draw_line(p1_v as Vector2, p2_v as Vector2, BrandClass.with_alpha(mcol, 0.55), 3.0, true)
		elif should_draw_enemy_path and d.brain_enemy_path.size() >= 2:
			draw_optimal_overlay(d.brain_enemy_path, d.node_positions, d.node_radius, d.graph, hidden_nodes)
	else:
		var active_persists: Dictionary = d.get("hacker_state", {}).get("active_persists", {}) as Dictionary
		draw_nodes(d.graph, d.node_positions, d.player_pos, d.target, d.neighbors, visible_trail, d.node_radius, d.game_over, d.alerted_nodes, d.selected_neighbor, d.scan_results, d.waypoints, d.waypoint_idx, {}, &"", d.enemy_move_flash_time, d.bonus_nodes, d.bonus_visitados, hidden_nodes, d.get("player_visual_pos", Vector2.ZERO), d.get("is_moving", false), false, &"", {}, false, &"", &"", is_secret_sector, active_loadout, active_persists, vis_wps, free_wps)

	draw_pursuers(d.pursuers, d.node_positions, d.node_radius)
	# Agrupar posiciones compartidas de Daemons para separarlos radialmente sin apilarlos
	var pos_groups: Dictionary = {}
	for md_raw in m_daemons:
		if md_raw is Dictionary:
			var pk: StringName = (md_raw as Dictionary).get("pos", &"")
			if not pos_groups.has(pk):
				pos_groups[pk] = 0
			pos_groups[pk] = int(pos_groups[pk]) + 1
	var pos_seen: Dictionary = {}
	for md_raw in m_daemons:
		if not (md_raw is Dictionary):
			continue
		var md: Dictionary = md_raw
		var md_pos_key: StringName = md.get("pos", &"")
		if d.node_positions.has(md_pos_key):
			var base_pos: Vector2 = d.node_positions[md_pos_key]
			var group_sz: int = int(pos_groups.get(md_pos_key, 1))
			var slot_i: int = int(pos_seen.get(md_pos_key, 0))
			pos_seen[md_pos_key] = slot_i + 1
			var offset: Vector2 = Vector2.ZERO
			if group_sz > 1:
				var ang: float = -PI * 0.5 + TAU * (float(slot_i) / float(group_sz))
				offset = Vector2(cos(ang), sin(ang)) * 22.0
			var md_pos: Vector2 = base_pos + offset
			var md_col: Color = md.get("color", BrandClass.ENEMY)
			var is_cont: bool = bool(md.get("contained", false))
			var draw_col: Color = BrandClass.TEXT_DIM if is_cont else md_col
			var md_id_low: String = str(md.get("id", "DAEMON")).to_lower()
			var md_key: String = "daemon_exfil"
			if md_id_low.find("fuzz") != -1:
				md_key = "daemon_fuzz"
			elif md_id_low.find("cordon") != -1:
				md_key = "daemon_cordon"
			var md_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture(md_key)
			if md_tex != null:
				var m_sz: float = d.node_radius * 2.1
				_canvas.draw_circle(md_pos, d.node_radius + 5.0, BrandClass.with_alpha(draw_col, 0.22))
				_canvas.draw_texture_rect(md_tex, Rect2(md_pos - Vector2(m_sz * 0.5, m_sz * 0.6), Vector2(m_sz, m_sz)), false, BrandClass.with_alpha(Color.WHITE, 0.45 if is_cont else 1.0))
			_canvas.draw_arc(md_pos, d.node_radius + 6.0, 0.0, TAU, 24, draw_col, 2.2)
			if font != null:
				var d_tag: String = str(md.get("id", "DAEMON")) + (" [OK]" if is_cont else "")
				_canvas.draw_string(font, md_pos + Vector2(-34.0, -d.node_radius - 14.0), d_tag, HORIZONTAL_ALIGNMENT_CENTER, 68.0, 10, draw_col)
	if d.show_optimal_overlay:
		var pulse_timer: float = float(d.get("optimal_overlay_timer", 3.5))
		var pulse_alpha: float = clampf(pulse_timer / 0.8, 0.15, 1.0) if pulse_timer > 0.0 else 1.0
		draw_optimal_overlay(d.optimal_overlay_path, d.node_positions, d.node_radius, d.graph, hidden_nodes, pulse_alpha)
	if d.tutorial_player != null and d.tutorial_player.is_active:
		# Flecha guía del tutorial: en modo defensor no hay jugador.
		draw_tutorial_highlights(d.tutorial_player, d.node_positions, d.node_radius, d.tutorial_arrow_pos, d.get("neighbors", []), d.get("current_path", []))

	# Preview predictivo táctico en hover / touch (en coordenadas de topología)
	draw_predictive_hover_preview(d)

	# Nodos de Datos (.ENC), amenaza 1-salto en Nodos Dorados y ondas expansivas (coordenadas de mundo)
	var d_nodes: Dictionary = d.get("data_nodes", {}) as Dictionary
	var d_visited: Array = d.get("data_nodes_visited", [])
	for dk: Variant in d_nodes.keys():
		var dk_sn: StringName = StringName(str(dk))
		if hidden_nodes.has(dk_sn) or hidden_nodes.has(str(dk)):
			continue
		if d.node_positions.has(dk_sn):
			var dpos: Vector2 = d.node_positions[dk_sn] as Vector2
			var collected_dn: bool = (dk_sn in d_visited)
			var dn_col: Color = BrandClass.TEXT_DIM if collected_dn else Color("#00E5FF")
			var diamond_pts: PackedVector2Array = _poligono(dpos, d.node_radius + 7.0, 4)
			diamond_pts.append(diamond_pts[0])
			_canvas.draw_polyline(diamond_pts, dn_col, 1.8)
			if not collected_dn and font != null:
				_canvas.draw_string(font, dpos + Vector2(-22.0, -d.node_radius - 11.0), "[.ENC]", HORIZONTAL_ALIGNMENT_CENTER, 44.0, 9, dn_col)

	var threat_nodes: Array = d.get("golden_threat_nodes", [])
	if not threat_nodes.is_empty():
		var t_pulse: float = 0.55 + sin(Time.get_ticks_msec() * 0.012) * 0.45
		for tn_raw: Variant in threat_nodes:
			var tn: StringName = StringName(str(tn_raw))
			if d.node_positions.has(tn):
				var tpos: Vector2 = d.node_positions[tn] as Vector2
				_canvas.draw_arc(tpos, d.node_radius + 14.0, 0.0, TAU, 28, Color(1.0, 0.24, 0.34, t_pulse), 2.6)
				if font != null:
					_canvas.draw_string(font, tpos + Vector2(-34.0, d.node_radius + 20.0), "⚠ PELIGRO", HORIZONTAL_ALIGNMENT_CENTER, 68.0, 10, Color(1.0, 0.24, 0.34, t_pulse))

	for fx_raw: Variant in d.get("node_pulse_effects", []):
		if fx_raw is Dictionary:
			var fx: Dictionary = fx_raw
			var fx_pos: Vector2 = fx.get("pos", Vector2.ZERO) as Vector2
			var fx_col: Color = fx.get("color", Color("#FFD166")) as Color
			var fx_r: float = float(fx.get("radius", d.node_radius))
			var fx_a: float = clampf(float(fx.get("alpha", 0.0)), 0.0, 1.0)
			if fx_a > 0.01:
				_canvas.draw_arc(fx_pos, fx_r, 0.0, TAU, 32, Color(fx_col.r, fx_col.g, fx_col.b, fx_a), 3.0)
				_canvas.draw_arc(fx_pos, fx_r * 0.72, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, fx_a * 0.55), 1.5)

	# 2. Capa de UI fija (HUD, status bar, tutoriales, paneles)
	if has_transform:
		_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if d.defender_mode:
		var q_mode_active: bool = d.get("quarantine_mode", false)
		var threat_hops := 3
		var md_hops: int = int(d.get("multi_daemon_threat_hops", -1))
		if md_hops >= 0:
			threat_hops = md_hops
		else:
			var e_path: Array = d.get("brain_enemy_path", [])
			if e_path.size() > 1:
				threat_hops = e_path.size() - 1
		draw_defender_hud(d.vp_size, d.turn, d.brain_blocks_placed, d.brain_blocks_per_turn, d.brain_enemy_pos, d.brain_enemy_target, d.max_turns, d.brain_min_cut, d.blocked_edges, d.brain_firewalls, d.brain_firewall_mode, d.get("brain_forensics_trace", 0.0), d.get("brain_quarantined_nodes", {}), d.get("brain_fog_of_war", false), d.get("brain_telemetry_intercepted", false), q_mode_active, d.get("node_cache", {}), {
			"threat_hops": threat_hops,
			"par_turnos": int(d.get("par_turnos", 0)),
			"live_stars": int(d.get("stars", 3)),
			"firewalls_left": int(d.get("brain_firewalls_left", 1)),
			"quarantines_left": int(d.get("brain_quarantines_left", 1)),
			"radar_charges": int(d.get("brain_radar_charges", 2)),
			"radar_turns": int(d.get("brain_radar_turns", 0)),
		})
	else:
		var exp_lvl: int = int(d.get("exposure_level", 0))
		var det_num: float = clampf(float(exp_lvl) / 100.0, 0.0, 1.0)
		var det_str := "%d%%" % exp_lvl
		var alerted: Array = d.get("alerted_nodes", [])
		if str(d.player_pos) in alerted or d.pursuers.size() > 0:
			det_num = maxf(det_num, 1.0)
			det_str = "ALERTA" if d.pursuers.size() > 0 else "100%"

		var hops := int(d.get("heist_hops_to_target", 0))
		if hops <= 0:
			var opt_path: Array = d.get("optimal_overlay_path", [])
			if opt_path.size() > 1:
				hops = opt_path.size() - 1
			elif d.get("graph", null) != null and d.player_pos != &"" and d.target != &"":
				var g_ref = d.graph
				var h_key: String = "%d|%s|%s" % [g_ref.get_instance_id(), str(d.player_pos), str(d.target)]
				if h_key != _cached_hops_key:
					_cached_hops_key = h_key
					var path_res: Dictionary = DefensivePathfinderClass.find_path_with_cost(g_ref, d.player_pos, d.target, null)
					if path_res.get("reachable", false) and path_res.get("path", []).size() > 1:
						_cached_hops_val = path_res["path"].size() - 1
					else:
						_cached_hops_val = 3
				hops = _cached_hops_val
			else:
				hops = 3

		var heist_extra := {
			"ids_alert": det_str,
			"alert_num": det_num,
			"hops_to_target": hops,
			"par_turnos": int(d.get("par_turnos", 0)),
			"par_coste": float(d.get("par_coste", 0.0)),
			"live_stars": int(d.get("stars", 3)),
			"route_hint_charges": int(d.get("route_hint_charges", 2)),
			"show_optimal_overlay": bool(d.get("show_optimal_overlay", false)),
			"visited_waypoints": vis_wps,
			"free_order_waypoints": free_wps,
		}
		draw_hud(d.vp_size, d.titulo_nivel, d.turn, d.player_pos, d.target, d.player_total_cost, d.max_turns, d.waypoints, d.waypoint_idx, d.pursuers, d.alerted_nodes, d.movement_points, d.max_movement_points, d.budget_display, d.get("node_cache", {}), d.get("hacker_state", {}), d.get("hacker_mode", false), is_secret_sector, heist_extra)

	if d.mensaje_tutorial != "" and not d.game_over:
		draw_tutorial_text(d.mensaje_tutorial)
	if d.selected_neighbor != &"" and not d.game_over:
		draw_node_info_panel(d.vp_size, d.selected_neighbor, d.player_pos, d.graph, d.node_cache, is_secret_sector)

	# Menú contextual de nodo en modo Defensor (pantalla UI)
	if d.defender_mode and d.get("defender_context_node", &"") != &"":
		draw_defender_contextual_menu(d.vp_size, d.get("defender_context_node"), d.node_positions, pan, zoom)

	# Dock táctico unificado (Heist, Hacker, Defender, Cámara touch)
	draw_tactical_action_dock(d)

	# Banner táctico efímero al capturar Nodo Dorado / Expediente .ENC (espacio HUD)
	var b_timer: float = float(d.get("tactical_banner_timer", 0.0))
	var b_text: String = str(d.get("tactical_banner_text", ""))
	if b_timer > 0.0 and b_text != "" and not d.game_over and font != null:
		var b_alpha: float = clampf(b_timer / 0.5, 0.0, 1.0)
		var b_col: Color = d.get("tactical_banner_color", Color("#FFD166")) as Color
		var b_fs: int = maxi(11, font_size - 1)
		var tw: float = font.get_string_size(b_text, HORIZONTAL_ALIGNMENT_LEFT, -1, b_fs).x
		var pill_w: float = minf(d.vp_size.x - 40.0, tw + 28.0)
		var pill_x: float = (d.vp_size.x - pill_w) * 0.5
		var pill_rect := Rect2(pill_x, 68.0, pill_w, 28.0)
		_canvas.draw_rect(pill_rect, Color(0.04, 0.06, 0.11, 0.92 * b_alpha))
		_canvas.draw_rect(pill_rect, Color(b_col.r, b_col.g, b_col.b, 0.85 * b_alpha), false, 1.5)
		_canvas.draw_string(font, Vector2(pill_x + 14.0, 86.0), b_text, HORIZONTAL_ALIGNMENT_LEFT, int(pill_w - 28.0), b_fs, Color(b_col.r, b_col.g, b_col.b, b_alpha))


## Fondo de pantalla completa con grilla infinita que jamás se encoje con zoom out
func draw_fullscreen_mode_background(
	vp_size: Vector2,
	mode: String,
	mode_color: Color,
	bg_color: Color,
	pan: Vector2,
	zoom: float,
	is_secret_sector: bool
) -> void:
	# 1. Relleno total del viewport
	draw_rect(Rect2(0, 0, vp_size.x, vp_size.y), bg_color)

	# 2. Grilla infinita que responde a pan y zoom
	var z := zoom if zoom > 0.0 else 1.0
	var spacing: float = 48.0 * z
	while spacing < 32.0:
		spacing *= 2.0
	while spacing > 120.0:
		spacing *= 0.5

	var grid_alpha := 0.08
	var grid_col := Color(mode_color.r, mode_color.g, mode_color.b, grid_alpha)

	var start_x := fmod(pan.x, spacing)
	if start_x < 0.0:
		start_x += spacing
	while start_x <= vp_size.x:
		draw_line(Vector2(start_x, 0), Vector2(start_x, vp_size.y), grid_col, 1.0)
		start_x += spacing

	var start_y := fmod(pan.y, spacing)
	if start_y < 0.0:
		start_y += spacing
	while start_y <= vp_size.y:
		draw_line(Vector2(0, start_y), Vector2(vp_size.x, start_y), grid_col, 1.0)
		start_y += spacing

	# 3. Lluvia de memoria y escaneo para Sector 0
	if is_secret_sector:
		var t: float = Time.get_ticks_msec() * 0.001
		var hex_words: Array[String] = [
			"0xDEADBEEF", "0xC001CAFE", "0x00000000", "0xFFFFFFFF",
			"SEGFAULT", "KERNEL_PANIC", "STACK_DUMP", "NULL_PTR",
			"PAGE_FAULT", "ROOT_EXPLOIT", "MEM_CORRUPT", "0x89AB_CDEF"
		]
		var col_w: float = 140.0
		var num_cols := int(vp_size.x / col_w) + 1
		for col in range(num_cols):
			var col_x := float(col) * col_w + 10.0
			var seed_speed := 35.0 + float((col * 17) % 25)
			var y_offset := fmod((t * seed_speed) + float(col * 85), vp_size.y + 120.0) - 60.0
			var word_idx: int = (col + int(t * 0.5)) % hex_words.size()
			var text := hex_words[word_idx]
			var hex_alpha := 0.08 + sin(t * 2.0 + float(col)) * 0.04
			draw_string(Vector2(col_x, y_offset), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.2, 0.35, hex_alpha))

		var glitch_y := fmod(t * 90.0, vp_size.y)
		draw_line(Vector2(0, glitch_y), Vector2(vp_size.x, glitch_y), Color(1.0, 0.1, 0.3, 0.18), 1.5)


func _draw_concentric_target_rings(center: Vector2, mode_color: Color) -> void:
	var t: float = Time.get_ticks_msec() * 0.001
	var r1 := 48.0 + sin(t * 2.0) * 3.0
	var r2 := 84.0
	var r3 := 128.0
	draw_circle(center, r1, Color(mode_color.r, mode_color.g, mode_color.b, 0.18), false, 1.5)
	draw_circle(center, r2, Color(mode_color.r, mode_color.g, mode_color.b, 0.12), false, 1.2)
	draw_circle(center, r3, Color(mode_color.r, mode_color.g, mode_color.b, 0.07), false, 1.0)


## Fondo Abisal de Kernel Panic / Glitch Void para el Sector 0 secreto (Artboard 03)
func _draw_kernel_void_background(vp_size: Vector2, pan: Vector2, zoom: float, _core_pos: Vector2 = Vector2(935, 272)) -> void:
	draw_fullscreen_mode_background(vp_size, "secret", Color("#ff2a6d"), Color("#14080e"), pan, zoom, true)


func draw_background_grid(vp_size: Vector2, pan: Vector2 = Vector2.ZERO, zoom: float = 1.0) -> void:
	# Fondo táctico blueprint cyberpunk (plano militar con cruces e iluminación focal)
	var spacing: float = 60.0
	var grid_color: Color = Color(0.04, 0.12, 0.22, 0.40)
	var cross_color: Color = Color(0.10, 0.35, 0.55, 0.35)
	var z := zoom if zoom > 0.0 else 1.0

	var x_start: float = floor((-pan.x / z) / spacing) * spacing
	var x_end: float = ceil(((vp_size.x - pan.x) / z) / spacing) * spacing
	var y_start: float = floor((-pan.y / z) / spacing) * spacing
	var y_end: float = ceil(((vp_size.y - pan.y) / z) / spacing) * spacing

	# 1. Líneas de cuadrícula sutiles
	var x: float = x_start
	while x <= x_end:
		draw_line(Vector2(x, y_start), Vector2(x, y_end), grid_color, 1.0)
		x += spacing
	var y: float = y_start
	while y <= y_end:
		draw_line(Vector2(x_start, y), Vector2(x_end, y), grid_color, 1.0)
		y += spacing

	# 2. Cruces tácticas en las intersecciones (estilo blueprint CAD/militar)
	var cross_sz: float = 3.5
	var cy: float = y_start
	while cy <= y_end:
		var cx: float = x_start
		while cx <= x_end:
			draw_line(Vector2(cx - cross_sz, cy), Vector2(cx + cross_sz, cy), cross_color, 1.0)
			draw_line(Vector2(cx, cy - cross_sz), Vector2(cx, cy + cross_sz), cross_color, 1.0)
			cx += spacing
		cy += spacing


func _draw_numeric_chip(pos: Vector2, label: String, val_text: String, val_color: Color) -> float:
	var lbl_w: float = _measure_text_w(label, font_size - 4, 50.0)
	var val_w: float = _measure_text_w(val_text, font_size - 2, 40.0)
	var chip_w := lbl_w + val_w + 20.0
	var chip_rect := Rect2(pos.x, pos.y, chip_w, 32.0)
	draw_rect(chip_rect, Color(1.0, 1.0, 1.0, 0.03))
	draw_rect(chip_rect, BrandClass.PANEL_BORDER, false, 1.0)
	draw_string(Vector2(pos.x + 8.0, pos.y + 20.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4, BrandClass.TEXT_DIM)
	draw_string(Vector2(pos.x + 8.0 + lbl_w + 6.0, pos.y + 20.0), val_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, val_color)
	return chip_w


func draw_hud(
	vp_size: Vector2,
	titulo_nivel: String,
	turn: int,
	player_pos: StringName,
	target: StringName,
	player_total_cost: float,
	_max_turns: int,
	waypoints: Array,
	current_waypoint_idx: int,
	_pursuers: Array,
	_alerted_nodes: Array,
	movement_points: int,
	max_movement_points: int,
	_budget_display: float = 0.0,
	node_cache: Dictionary = {},
	hacker_state: Dictionary = {},
	hacker_mode: bool = false,
	is_secret: bool = false,
	extra_hud_data: Dictionary = {}
) -> void:
	var bar_h: float = 52.0
	var mode := "heist"
	var theme_col: Color = BrandClass.WORLD_HEIST
	if is_secret:
		mode = "secret"
		theme_col = BrandClass.WORLD_SECRET
	elif hacker_mode:
		mode = "hacker"
		theme_col = BrandClass.WORLD_HACKER

	# Barra superior con fondo unificado
	draw_rect(Rect2(0, 0, vp_size.x, bar_h), BrandClass.PANEL_SOLID)
	draw_rect(Rect2(0, bar_h - 1.5, vp_size.x, 1.5), theme_col)

	# 1. Left Cluster (x = 16.0, max width = 220.0)
	# Line 1 (y = 20): Level Title
	var title_font_size := font_size + 1
	var title_w := font.get_string_size(titulo_nivel, HORIZONTAL_ALIGNMENT_LEFT, -1, title_font_size).x if font else 120.0
	if title_w > 220.0:
		title_font_size = maxi(8, font_size - 2)
	draw_string(Vector2(16.0, 20.0), titulo_nivel, HORIZONTAL_ALIGNMENT_LEFT, 220.0, title_font_size, theme_col)

	# Line 2 (y = 38): Subtitle con Par y ritmo de estrellas
	var par_t: int = int(extra_hud_data.get("par_turnos", 0))
	var par_c: float = float(extra_hud_data.get("par_coste", 0.0))
	var live_stars: int = int(extra_hud_data.get("live_stars", 3))
	var pace_stars: String = ""
	for si in range(3):
		pace_stars += "★" if si < live_stars else "☆"
	var sub_text := ("T%d/%d" % [turn, par_t]) if par_t > 0 else ("T%d" % turn)
	if waypoints.size() > 0:
		if bool(extra_hud_data.get("free_order_waypoints", false)):
			var done_wps: int = (extra_hud_data.get("visited_waypoints", []) as Array).size()
			sub_text += " · OBJ %d/%d" % [done_wps, waypoints.size()]
		else:
			sub_text += " · WP %d/%d" % [mini(current_waypoint_idx + 1, waypoints.size()), waypoints.size()]
	sub_text += " · %s" % pace_stars
	var sub_col: Color = BrandClass.TEXT_DIM
	if live_stars == 3:
		sub_col = Color(1.0, 0.85, 0.25)
	elif live_stars == 2:
		sub_col = BrandClass.TEXT_DIM
	else:
		sub_col = BrandClass.WARNING
	draw_string(Vector2(16.0, 38.0), sub_text, HORIZONTAL_ALIGNMENT_LEFT, 220.0, font_size - 3, sub_col)

	# Divisor at x = 244.0 (stack_end_x = 236.0)
	draw_line(Vector2(244.0, 10.0), Vector2(244.0, 42.0), BrandClass.PANEL_BORDER, 1.0)

	# Pure Numeric Chips (NO progress bars!) starting at x = 252.0
	var chip_x: float = 252.0
	var pts_col: Color = BrandClass.SUCCESS if movement_points > int(max_movement_points * 0.3) else BrandClass.WARNING
	if hacker_mode or is_secret:
		var noise: int = hacker_state.get("noise", 0)
		var noise_col: Color = BrandClass.SUCCESS
		if noise >= 85:
			noise_col = BrandClass.DANGER
		elif noise >= 60:
			noise_col = Color(1.0, 0.5, 0.0)
		elif noise >= 30:
			noise_col = BrandClass.WARNING

		var w1 := _draw_numeric_chip(Vector2(chip_x, 10.0), "PTS", "%d" % movement_points, pts_col)
		_draw_numeric_chip(Vector2(chip_x + w1 + 8.0, 10.0), "RUIDO", "%d%%" % noise, noise_col)
	else:
		var w1 := _draw_numeric_chip(Vector2(chip_x, 10.0), "PTS", "%d" % movement_points, pts_col)
		var coste_str: String = ("%.1f/%.0f" % [player_total_cost, par_c]) if par_c > 0.0 else ("%.1f" % player_total_cost)
		var coste_col: Color = Color.WHITE
		if par_c > 0.0:
			if player_total_cost <= par_c + 0.001:
				coste_col = BrandClass.SUCCESS
			elif player_total_cost <= par_c * 1.5 + 0.001:
				coste_col = BrandClass.WARNING
			else:
				coste_col = BrandClass.DANGER
		_draw_numeric_chip(Vector2(chip_x + w1 + 8.0, 10.0), "COSTE", coste_str, coste_col)

	# 2. Center Cluster: ALL Perks / Tools in Top Bar (y = 8.0, height = 36.0)
	var perk_mode: String = "hacker" if hacker_mode else "heist"
	var top_perks := get_top_perk_rects(vp_size, perk_mode, false, false, font, font_size, hacker_state, extra_hud_data)
	for p in top_perks:
		var is_act := false
		if p.get("is_action", true) == false:
			is_act = true
		elif hacker_mode:
			if p["id"] == "scan":
				is_act = true
			else:
				var exps: Dictionary = hacker_state.get("exploits", {}) if hacker_state.has("exploits") else hacker_state
				is_act = exps.get(p["id"], 0) > 0
		else:
			if p["id"] == "tab_neighbor":
				is_act = true
		_draw_hud_pill(p["rect"].position, p["text"], is_act, p["color"])

	# 3. Right Cluster (right-aligned at vp_size.x - 16.0)
	var pos_display: String = resolve_node_display_name(player_pos, node_cache)
	var target_display: String = resolve_node_display_name(target, node_cache)

	var pos_lbl := "POS: "
	var pos_lbl_w := font.get_string_size(pos_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3).x if font else 30.0
	var pos_val_w := font.get_string_size(pos_display, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3).x if font else 60.0
	var pos_total_w := pos_lbl_w + pos_val_w

	draw_string(Vector2(vp_size.x - 16.0 - pos_total_w, 20.0), pos_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, BrandClass.TEXT_DIM)
	draw_string(Vector2(vp_size.x - 16.0 - pos_total_w + pos_lbl_w, 20.0), pos_display, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, Color.WHITE)

	var meta_lbl := "META: "
	var meta_lbl_w := font.get_string_size(meta_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2).x if font else 40.0
	var meta_val_w := font.get_string_size(target_display, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2).x if font else 70.0
	var meta_total_w := meta_lbl_w + meta_val_w

	draw_string(Vector2(vp_size.x - 16.0 - meta_total_w, 38.0), meta_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, BrandClass.TEXT_DIM)
	draw_string(Vector2(vp_size.x - 16.0 - meta_total_w + meta_lbl_w, 38.0), target_display, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, Color("#ff4757"))


## Legacy helper — el panel derecho duplicado fue eliminado.
func draw_hacker_hud(_vp_size: Vector2, _hacker_state: Dictionary, _scan_results: Dictionary) -> void:
	pass


func draw_defender_hud(
	vp_size: Vector2,
	turn: int,
	blocks_placed: int,
	blocks_per_turn: int,
	enemy_pos: StringName,
	enemy_target: StringName,
	_max_turns: int,
	_min_cut_analysis: Dictionary = {},
	_blocked_edges: Dictionary = {},
	_node_firewalls: Dictionary = {},
	firewall_mode: bool = false,
	forensics_trace: float = 0.0,
	_quarantined_nodes: Dictionary = {},
	fog_of_war: bool = false,
	telemetry_intercepted: bool = false,
	quarantine_mode: bool = false,
	node_cache: Dictionary = {},
	extra_hud_data: Dictionary = {}
) -> void:
	var bar_h: float = 52.0
	var theme_col: Color = BrandClass.WORLD_CYBER

	# Barra superior con fondo unificado
	draw_rect(Rect2(0, 0, vp_size.x, bar_h), BrandClass.PANEL_SOLID)
	draw_rect(Rect2(0, bar_h - 1.5, vp_size.x, 1.5), theme_col)

	# 1. Left Cluster (x = 16.0, max width = 220.0)
	var title_str := "Defensa Perimetral"
	var def_title_font_size := font_size + 1
	var def_title_w := font.get_string_size(title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, def_title_font_size).x if font else 120.0
	if def_title_w > 220.0:
		def_title_font_size = maxi(8, font_size - 2)
	draw_string(Vector2(16.0, 20.0), title_str, HORIZONTAL_ALIGNMENT_LEFT, 220.0, def_title_font_size, theme_col)

	var def_par_t: int = int(extra_hud_data.get("par_turnos", 0))
	var def_live_stars: int = int(extra_hud_data.get("live_stars", 3))
	var def_pace_stars: String = ""
	for si in range(3):
		def_pace_stars += "★" if si < def_live_stars else "☆"
	var sub_str := ("T%d/%d · %s" % [turn, def_par_t, def_pace_stars]) if def_par_t > 0 else ("T%d · %s" % [turn, def_pace_stars])
	var def_sub_col: Color = Color(1.0, 0.85, 0.25) if def_live_stars == 3 else (BrandClass.TEXT_DIM if def_live_stars == 2 else BrandClass.WARNING)
	draw_string(Vector2(16.0, 38.0), sub_str, HORIZONTAL_ALIGNMENT_LEFT, 220.0, font_size - 3, def_sub_col)

	# Divisor at x = 244.0 (stack_end_x = 236.0)
	draw_line(Vector2(244.0, 10.0), Vector2(244.0, 42.0), BrandClass.PANEL_BORDER, 1.0)

	# Pure Numeric Chips (NO progress bars!) starting at x = 252.0
	var chip_x: float = 252.0
	var blocks_avail := maxi(0, blocks_per_turn - blocks_placed)
	var pips_str := "%d/%d" % [blocks_avail, blocks_per_turn]

	var w1 := _draw_numeric_chip(Vector2(chip_x, 10.0), "BLOQ", pips_str, BrandClass.SUCCESS if blocks_avail > 0 else BrandClass.DANGER)
	_draw_numeric_chip(Vector2(chip_x + w1 + 8.0, 10.0), "EDR", "%.0f%%" % forensics_trace, Color("#00d2ff"))

	# 2. Center Cluster: ALL Perks / Tools in Top Bar
	var top_perks := get_top_perk_rects(vp_size, "defender", fog_of_war, telemetry_intercepted, font, font_size, {}, extra_hud_data)
	var rad_turns_active: int = int(extra_hud_data.get("radar_turns", 0))
	for p in top_perks:
		var is_active := false
		var is_pulse := false
		var is_disabled := bool(p.get("disabled", false))
		if p.get("is_action", true) == false:
			is_active = true
			if p["id"] == "soc_threat":
				is_pulse = true
		else:
			match p["id"]:
				"edges":
					is_active = not firewall_mode and not quarantine_mode
				"firewall":
					is_active = firewall_mode and not is_disabled
				"quarantine":
					is_active = quarantine_mode and not is_disabled
					is_pulse = is_active
				"radar":
					is_active = rad_turns_active > 0 or telemetry_intercepted
					is_pulse = rad_turns_active > 0
		var pill_col: Color = BrandClass.TEXT_DIM if (is_disabled and not is_active) else p["color"]
		var pr: Rect2 = p["rect"]
		_draw_hud_pill(pr.position, p["text"], is_active, pill_col, is_pulse, pr.size.x)

	# 3. Right Cluster (right-aligned at vp_size.x - 16.0, clamped to >= vp_size.x - 238.0)
	var enemy_display: String = resolve_node_display_name(enemy_pos, node_cache)
	var target_display: String = resolve_node_display_name(enemy_target, node_cache)
	var right_min_x := vp_size.x - 238.0
	var right_max_w := 222.0

	var intruso_lbl := "INTRUSO: "
	var intruso_lbl_w := font.get_string_size(intruso_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3).x if font else 45.0
	var intruso_val_w := font.get_string_size(enemy_display, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3).x if font else 70.0
	var intruso_total_w := minf(right_max_w, intruso_lbl_w + intruso_val_w)
	var intruso_x := maxf(right_min_x, vp_size.x - 16.0 - intruso_total_w)
	var intruso_val_max_w := maxf(40.0, (vp_size.x - 16.0) - (intruso_x + intruso_lbl_w))

	draw_string(Vector2(intruso_x, 20.0), intruso_lbl, HORIZONTAL_ALIGNMENT_LEFT, intruso_lbl_w, font_size - 3, BrandClass.TEXT_DIM)
	draw_string(Vector2(intruso_x + intruso_lbl_w, 20.0), enemy_display, HORIZONTAL_ALIGNMENT_LEFT, intruso_val_max_w, font_size - 3, Color(1.0, 0.35, 0.25))

	var nucleo_lbl := "NÚCLEO: "
	var nucleo_lbl_w := font.get_string_size(nucleo_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2).x if font else 45.0
	var nucleo_val_w := font.get_string_size(target_display, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2).x if font else 70.0
	var nucleo_total_w := minf(right_max_w, nucleo_lbl_w + nucleo_val_w)
	var nucleo_x := maxf(right_min_x, vp_size.x - 16.0 - nucleo_total_w)
	var nucleo_val_max_w := maxf(40.0, (vp_size.x - 16.0) - (nucleo_x + nucleo_lbl_w))

	draw_string(Vector2(nucleo_x, 38.0), nucleo_lbl, HORIZONTAL_ALIGNMENT_LEFT, nucleo_lbl_w, font_size - 2, BrandClass.TEXT_DIM)
	draw_string(Vector2(nucleo_x + nucleo_lbl_w, 38.0), target_display, HORIZONTAL_ALIGNMENT_LEFT, nucleo_val_max_w, font_size - 2, Color(0.0, 0.82, 1.0))


func _draw_hud_pill(pos: Vector2, text: String, active: bool, color: Color, pulse: bool = false, forced_w: float = -1.0) -> void:
	var t_w := _measure_text_w(text, font_size - 3, 70.0)
	var pill_h := 36.0  # Altura cómoda >= 36px para touch y mouse
	var pill_w := forced_w if forced_w > 0.0 else (t_w + 20.0)
	var pill_rect := Rect2(pos.x, pos.y, pill_w, pill_h)

	var bg_col := BrandClass.with_alpha(color, 0.25 if active else 0.08)
	var border_col := BrandClass.with_alpha(color, 0.85 if active else 0.3)
	if active and pulse:
		var p_wave := 0.6 + sin(Time.get_ticks_msec() * 0.008) * 0.35
		border_col = BrandClass.with_alpha(color, p_wave)
		draw_rect(Rect2(pos.x - 2, pos.y - 2, pill_w + 4.0, pill_h + 4.0), BrandClass.with_alpha(color, p_wave * 0.25), false, 1.5)

	draw_rect(pill_rect, bg_col)
	draw_rect(pill_rect, border_col, false, 1.2)
	var tx_x := pos.x + maxf(4.0, (pill_w - t_w) * 0.5)
	draw_string(Vector2(tx_x, pos.y + 23.0), text, HORIZONTAL_ALIGNMENT_LEFT, maxf(16.0, pill_w - 6.0), font_size - 3, color if active else BrandClass.TEXT_DIM)


func draw_edges(
	graph: NetworkGraphResource,
	node_positions: Dictionary,
	blocked_edges: Dictionary,
	blocked_keys: Dictionary,
	current_path: Array,
	node_radius: float,
	game_over: bool,
	hovered_edge: String = "",
	enemy_path: Array = [],
	current_turn: int = 0,
	_unblock_flash_time: float = -1.0,
	_unblock_flash_edge: String = "",
	hidden_nodes: Array = [],
	player_pos: StringName = &"",
	selected_neighbor: StringName = &"",
	is_secret_sector: bool = false,
	mode: String = "",
	_telegraphed_edge: String = "",
	active_loadout: Dictionary = {}
) -> void:
	# Caché de geometría estática de aristas (evita O(E*N) Geometry2D + Bézier 15 pts cada frame)
	var geom_key: String = "%d|%d|%d|%.1f" % [
		graph.get_instance_id(), graph.edges.size(), node_positions.size(), node_radius
	]
	if geom_key != _edge_geom_cache_key:
		_edge_geom_cache_key = geom_key
		_edge_geom_cache.clear()
		var claves: Dictionary = {}
		for e2 in graph.edges:
			if e2 != null:
				claves["%s→%s" % [e2.from_id, e2.to_id]] = true
		for e_init in graph.edges:
			if e_init == null:
				continue
			var fp: Vector2 = node_positions.get(e_init.from_id, Vector2.ZERO) as Vector2
			var tp: Vector2 = node_positions.get(e_init.to_id, Vector2.ZERO) as Vector2
			if fp == Vector2.ZERO or tp == Vector2.ZERO:
				continue
			var ek_init: String = "%s→%s" % [e_init.from_id, e_init.to_id]
			var d_vec: Vector2 = (tp - fp).normalized()
			var tip_v: Vector2 = tp - d_vec * node_radius
			var ini_v: Vector2 = fp + d_vec * node_radius
			var cen_v: Vector2 = (fp + tp) * 0.5
			var prp_v: Vector2 = d_vec.rotated(PI / 2.0)
			var bnd: float = 0.0
			if claves.has("%s→%s" % [e_init.to_id, e_init.from_id]):
				bnd = 15.0 * (1.0 if String(e_init.from_id) < String(e_init.to_id) else -1.0)
			else:
				for other_nid in node_positions.keys():
					if other_nid != e_init.from_id and other_nid != e_init.to_id:
						var inter_pos: Vector2 = node_positions[other_nid] as Vector2
						var closest: Vector2 = Geometry2D.get_closest_point_to_segment(inter_pos, fp, tp)
						if closest.distance_to(inter_pos) < 38.0 and fp.distance_to(tp) > 80.0:
							var offset_vec := inter_pos - closest
							var cross_prod := d_vec.x * offset_vec.y - d_vec.y * offset_vec.x
							bnd = -45.0 if cross_prod >= 0.0 else 45.0
							break
			var pts: PackedVector2Array = PackedVector2Array()
			var ctrl_v: Vector2 = cen_v + prp_v * bnd * 2.0
			if absf(bnd) < 0.5:
				pts.append(ini_v)
				pts.append(tip_v)
			else:
				for s in range(15):
					var t_s := s / 14.0
					pts.append(ini_v.lerp(ctrl_v, t_s).lerp(ctrl_v.lerp(tip_v, t_s), t_s))
			var tang: Vector2 = (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized() if pts.size() >= 2 else d_vec
			var perp_t: Vector2 = tang.rotated(PI / 2.0)
			var base_f: Vector2 = tip_v - tang * 13.0
			var arrow_pts := PackedVector2Array([tip_v, base_f + perp_t * 6.0, base_f - perp_t * 6.0])
			var apex_v: Vector2 = ini_v.lerp(ctrl_v, 0.5).lerp(ctrl_v.lerp(tip_v, 0.5), 0.5) if absf(bnd) >= 0.5 else cen_v
			var too_close_v: bool = false
			for np in node_positions.values():
				if (np as Vector2).distance_to(apex_v) < 48.0:
					too_close_v = true
					break
			_edge_geom_cache[ek_init] = {
				"puntos": pts,
				"bend": bnd,
				"inicio": ini_v,
				"tip": tip_v,
				"centro": cen_v,
				"ctrl": ctrl_v,
				"arrow": arrow_pts,
				"apex": apex_v,
				"too_close": too_close_v,
				"hash_off": float(hash(ek_init) % 100) * 0.01,
			}

	var time_sec_frame: float = Time.get_ticks_msec() * 0.001

	for e in graph.edges:
		if e == null:
			continue
		if hidden_nodes.has(e.from_id) or hidden_nodes.has(e.to_id) or hidden_nodes.has(String(e.from_id)) or hidden_nodes.has(String(e.to_id)):
			continue

		var edge_key: String = "%s→%s" % [e.from_id, e.to_id]
		if not _edge_geom_cache.has(edge_key):
			continue
		var geom: Dictionary = _edge_geom_cache[edge_key]
		# P5/tarea 3: datos en lugar de callables — is_blocked_func se reemplaza
		# por el snapshot blocked_keys ({edge_key: true}, mismo criterio que
		# GameState.is_blocked) e is_in_path_func se deriva de current_path.
		var is_blocked: bool = blocked_keys.has(edge_key)
		var in_path: bool = false
		if current_path.size() >= 2:
			for i in current_path.size() - 1:
				if current_path[i] == e.from_id and current_path[i + 1] == e.to_id:
					in_path = true
					break

		# TAREA 2: Verificar si la arista está en la ruta del atacante
		var in_enemy_path: bool = false
		if enemy_path.size() >= 2:
			for i in enemy_path.size() - 1:
				if enemy_path[i] == e.from_id and enemy_path[i + 1] == e.to_id:
					in_enemy_path = true
					break

		var edge_color: Color
		var line_width: float
		var is_hovered: bool = hovered_edge != "" and hovered_edge == edge_key

		if is_blocked:
			edge_color = Color(1.0, 0.15, 0.15, 0.85)
			line_width = 3.0
		elif edge_key == _unblock_flash_edge and _unblock_flash_time > 0:
			var elapsed: float = (Time.get_ticks_msec() / 1000.0) - _unblock_flash_time
			if elapsed < 0.3:
				var alpha: float = 1.0 - (elapsed / 0.3)
				edge_color = Color(0.0, 1.0, 0.3, alpha)
				line_width = 4.0
			else:
				edge_color = Color(0.35, 0.5, 0.7, 0.9)
				line_width = 1.5
		elif in_enemy_path and not game_over:
			# TAREA 2: Arista en la ruta del atacante — naranja pulsante
			var pulse: float = 0.6 + sin(Time.get_ticks_msec() * 0.006) * 0.3
			edge_color = Color(1.0, 0.5, 0.0, 0.7 + pulse * 0.3)
			line_width = 4.0
		elif is_hovered:
			edge_color = Color(1.0, 0.6, 0.0, 0.95)
			line_width = 4.0
		elif is_secret_sector:
			# Sector 0 Triad Daemon branch coloring
			var f_str := String(e.from_id)
			var t_str := String(e.to_id)
			var upper_branch := ["NexusA", "HexNode_4", "VoidTrap"]
			var lower_branch := ["NexusB", "HexNode_5", "GenesisAntechamber"]
			var spine_branch := ["HexNode_3", "RootBastion", "HexNode_1", "HexNode_2"]

			if upper_branch.has(f_str) or upper_branch.has(t_str):
				edge_color = Color("#bf5af2")
			elif lower_branch.has(f_str) or lower_branch.has(t_str):
				edge_color = Color("#00d2ff")
			elif spine_branch.has(f_str) or spine_branch.has(t_str):
				edge_color = Color("#39ff88")
			else:
				edge_color = Color("#ff2a6d")
			line_width = 2.0
		else:
			match mode:
				"heist":
					edge_color = Color(0.75, 0.35, 0.95, 0.75)
					line_width = 2.0
				"hacker":
					edge_color = Color(0.22, 1.0, 0.53, 0.75)
					line_width = 2.0
				"defender":
					edge_color = Color(0.0, 0.82, 1.0, 0.75)
					line_width = 2.0
				_:
					edge_color = Color(0.35, 0.5, 0.7, 0.9)
					line_width = 1.8

		var puntos: PackedVector2Array = geom["puntos"]
		var bend: float = float(geom["bend"])
		var inicio: Vector2 = geom["inicio"]
		var tip: Vector2 = geom["tip"]
		var centro: Vector2 = geom["centro"]
		var ctrl: Vector2 = geom["ctrl"]

		# Sutil halo o glow temático
		draw_polyline(puntos, Color(edge_color.r, edge_color.g, edge_color.b, 0.16), line_width + 2.5)
		draw_polyline(puntos, edge_color, line_width)

		# Estela personalizada del operador en la ruta activa (current_path)
		if in_path and not is_blocked and not game_over and puntos.size() >= 2:
			var trail_col: Color = active_loadout.get("color", Color(0.0, 0.95, 1.0)) as Color
			var trail_style: String = str(active_loadout.get("trail_style", "stream_purple"))
			CosmeticCatalogClass.draw_trail_fx(_canvas, puntos, trail_style, trail_col, time_sec_frame, font, _get_glow_tex(), 1.0)

		# VFX: Pulso de fotones con halo radial viajando por aristas activas
		if not is_blocked and not game_over and puntos.size() >= 2:
			var speed_mod: float = 0.95 if in_path else 0.72
			var photon_t: float = fmod((time_sec_frame * speed_mod) + float(geom["hash_off"]), 1.0)
			var photon_pos: Vector2 = puntos[0].lerp(puntos[puntos.size() - 1], photon_t)
			if absf(bend) >= 0.5:
				photon_pos = inicio.lerp(ctrl, photon_t).lerp(ctrl.lerp(tip, photon_t), photon_t)
			var photon_col: Color = (active_loadout.get("color", Color.WHITE) as Color).lightened(0.35) if in_path else edge_color.lightened(0.35)
			var glow_t: Texture2D = _get_glow_tex()
			if glow_t != null:
				var g_sz: float = 16.0 if in_path else 11.0
				_canvas.draw_texture_rect(glow_t, Rect2(photon_pos - Vector2(g_sz * 0.5, g_sz * 0.5), Vector2(g_sz, g_sz)), false, BrandClass.with_alpha(photon_col, 0.75 if in_path else 0.45))
			draw_circle(photon_pos, 2.5 if in_path else 1.8, Color.WHITE)

		if is_blocked:
			# Chispas de desconexión perimetral alrededor del bloqueo
			for sp_i in range(3):
				var sp_angle := time_sec_frame * 3.0 + float(sp_i) * (TAU / 3.0)
				var spark_pos := centro + Vector2(cos(sp_angle), sin(sp_angle)) * 17.0
				draw_circle(spark_pos, 1.5, Color(1.0, 0.4, 0.2, 0.8))

			draw_circle(centro, 14.0, Color(0.15, 0.05, 0.05, 0.8))
			draw_circle(centro, 14.0, Color(1.0, 0.2, 0.2, 0.9), false, 2.0)
			draw_string(centro + Vector2(-5, 5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.3, 0.3, 1.0))
			# TAREA 3: Mostrar duración restante del bloqueo
			var block_data: Dictionary = blocked_edges.get(edge_key, {})
			if block_data.has("expires_at") and not block_data.get("locked", false):
				var remaining: int = int(block_data["expires_at"]) - current_turn
				if remaining > 0 and remaining < 1000:

					var dur_color: Color
					if remaining >= 4:
						dur_color = Color(0.0, 1.0, 0.5)  # verde
					elif remaining >= 2:
						dur_color = BrandClass.WARNING  # amarillo
					else:
						dur_color = BrandClass.DANGER  # rojo
					var dur_label: String = "%dt" % remaining
					draw_string(centro + Vector2(18, 5), dur_label, HORIZONTAL_ALIGNMENT_LEFT, -1, small_font_size, dur_color)
		else:
			# Punta de flecha sólida (triángulo) — precalculada en caché
			draw_polygon(geom["arrow"], edge_color)

			var show_badge: bool = false
			if (player_pos != &"" and player_pos != "") and (e.from_id == player_pos or e.to_id == player_pos or String(e.from_id) == String(player_pos) or String(e.to_id) == String(player_pos)):
				show_badge = true
			elif (selected_neighbor != &"" and selected_neighbor != "") and (e.from_id == selected_neighbor or e.to_id == selected_neighbor or String(e.from_id) == String(selected_neighbor) or String(e.to_id) == String(selected_neighbor)):
				show_badge = true
			elif hovered_edge != "" and hovered_edge == edge_key:
				show_badge = true
			elif in_path or in_enemy_path:
				show_badge = true

			if show_badge and not bool(geom["too_close"]):
				var apex: Vector2 = geom["apex"]
				var label_bg: Color = Color(0.05, 0.08, 0.14, 0.86)
				var label_text: String = str(e.protocol)
				var text_w: float = _measure_text_w(label_text, small_font_size - 1, 40.0)
				var label_pos: Vector2 = apex + Vector2(-text_w / 2.0, -10.0)
				draw_rect(Rect2(label_pos.x - 4, label_pos.y - 10, text_w + 8, 14), label_bg)
				draw_rect(Rect2(label_pos.x - 4, label_pos.y - 10, text_w + 8, 14), Color(edge_color.r, edge_color.g, edge_color.b, 0.42), false, 1.0)
				draw_string(label_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, small_font_size - 1, Color(0.82, 0.88, 0.96, 0.9))


## Polígono regular centrado en `centro` (identidad visual de nodos, E2).
static func _poligono(centro: Vector2, radio: float, lados: int, rot: float = 0.0) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in lados:
		var a := rot + TAU * i / lados - PI / 2.0
		pts.append(centro + Vector2(cos(a), sin(a)) * radio)
	return pts


func draw_nodes(
	graph: NetworkGraphResource,
	node_positions: Dictionary,
	player_pos: StringName,
	target: StringName,
	neighbors: Array,
	current_path: Array,
	node_radius: float,
	game_over: bool,
	alerted_nodes: Array,
	selected_neighbor: StringName,
	scan_results: Dictionary = {},
	waypoints: Array = [],
	current_waypoint_idx: int = 0,
	node_firewalls: Dictionary = {},
	enemy_pos: StringName = &"",
	_enemy_move_flash_time: float = -1.0,
	bonus_nodes: Array = [],
	bonus_visitados: Array = [],
	hidden_nodes: Array = [],
	player_visual_pos: Vector2 = Vector2.ZERO,
	is_moving: bool = false,
	defender_mode: bool = false,
	brain_enemy_pos: StringName = &"",
	quarantined_nodes: Dictionary = {},
	quarantine_mode_active: bool = false,
	enemy_start_node: StringName = &"",
	enemy_target_node: StringName = &"",
	is_secret_sector: bool = false,
	active_loadout: Dictionary = {},
	active_persists: Dictionary = {},
	visited_waypoints: Array = [],
	free_order_waypoints: bool = false
) -> void:
	# Identidad por tipo (E2): forma geométrica según NodeType.
	# INTERNET=doble anillo · FIREWALL=triángulo · ROUTER=círculo ·
	# SERVER=hexágono · WORKSTATION=cuadrado · DATABASE=rombo.
	var nodos_res: Dictionary = {}
	for n in graph.nodes:
		if n != null:
			nodos_res[n.id] = n

	var prox_key: String = "%d|%d" % [graph.get_instance_id() if graph != null else 0, node_positions.size()]
	if prox_key != _node_proximity_cache_key:
		_node_proximity_cache_key = prox_key
		_node_proximity_cache.clear()
		for pid_a in node_positions.keys():
			var pa: Vector2 = node_positions[pid_a] as Vector2
			var close_h: bool = false
			var higher_x: bool = false
			for pid_b in node_positions.keys():
				if pid_b == pid_a:
					continue
				var pb: Vector2 = node_positions[pid_b] as Vector2
				var dx: float = absf(pb.x - pa.x)
				var dy: float = absf(pb.y - pa.y)
				if dx > 0.1 and dx < 155.0 and dy < 32.0:
					close_h = true
					if pa.x > pb.x:
						higher_x = true
					break
			_node_proximity_cache[pid_a] = {"close": close_h, "higher_x": higher_x}

	for nid in node_positions.keys():
		var nid_str: StringName = nid as StringName
		if hidden_nodes.has(nid_str) or hidden_nodes.has(String(nid_str)):
			continue
		var pos: Vector2 = node_positions[nid] as Vector2

		var is_player: bool = nid_str == player_pos and not is_moving
		var is_dest: bool = nid_str == player_pos and is_moving
		var is_target: bool = nid_str == target
		var es_vecino: bool = nid_str in neighbors
		var in_path: bool = nid_str in current_path
		var is_bonus: bool = (nid_str in bonus_nodes) or (String(nid_str) in bonus_nodes)
		var bonus_ya_visitado: bool = (nid_str in bonus_visitados) or (String(nid_str) in bonus_visitados)
		var is_golden: bool = is_bonus and not bonus_ya_visitado

		var state_accent: Color = Color(0.38, 0.46, 0.62)
		var glow_strength: float = 0.0
		if is_player:
			state_accent = active_loadout.get("color", Color(0.0, 0.88, 1.0)) as Color
			glow_strength = 0.72
		elif is_dest:
			state_accent = Color(0.18, 0.72, 0.88)
			glow_strength = 0.45
		elif is_target:
			state_accent = Color(1.0, 0.24, 0.34)
			glow_strength = 0.68
		elif is_golden:
			state_accent = Color(1.0, 0.82, 0.16)
			glow_strength = 0.62
		elif es_vecino and not game_over:
			state_accent = Color(0.22, 0.95, 0.48)
			glow_strength = 0.55

		var node_color: Color = Color(0.05, 0.08, 0.14, 0.94).lerp(Color(state_accent.r, state_accent.g, state_accent.b, 0.94), 0.16 if glow_strength > 0.0 else 0.06)

		var radius: float = node_radius
		if is_player:
			radius += 6.0
		elif is_dest:
			radius += 4.0
		elif is_target or es_vecino or is_golden:
			radius += 3.0

		var node_res = nodos_res.get(nid_str, null)
		var tipo: int = int(node_res.node_type) if node_res != null else 3
		var forma: PackedVector2Array
		var es_circulo := false
		match tipo:
			1:
				forma = _poligono(pos, radius + 2.0, 3)
			3:
				forma = _poligono(pos, radius, 6)
			4:
				forma = _poligono(pos, radius, 4, PI / 4.0)
			5:
				forma = _poligono(pos, radius, 4)
			_:
				es_circulo = true

		if is_golden:
			var g_pulse: float = 0.5 + sin(Time.get_ticks_msec() * 0.007) * 0.3
			draw_circle(pos, radius + 6.0, Color(1.0, 0.82, 0.0, g_pulse * 0.45), false, 2.5)
			draw_circle(pos, radius + 11.0, Color(1.0, 0.82, 0.0, g_pulse * 0.2), false, 1.5)

		# Sector 0 Glitch Node: Anillos de energía en contrarrotación si es un nodo de secret_root
		if nid_str.begins_with("HexNode_") or nid_str == &"GenesisCore" or nid_str == &"RootBastion":
			var t_sec := Time.get_ticks_msec() * 0.001
			var rot1 := t_sec * 1.5
			var rot2 := -t_sec * 2.2
			var oct1 := _poligono(pos, radius + 7.0, 8, rot1)
			var oct2 := _poligono(pos, radius + 12.0, 8, rot2)
			oct1.append(oct1[0]); oct2.append(oct2[0])
			draw_polyline(oct1, Color(1.0, 0.2, 0.4, 0.45), 1.2)
			draw_polyline(oct2, Color(1.0, 0.7, 0.0, 0.30), 1.0)

		# Pre-cargar sprite Hi-Bit del nodo (o variante corrupta en Sector 0)
		var node_icon_tex: Texture2D = CosmeticCatalogClass.get_node_icon_texture(node_res, is_secret_sector)
		var is_genesis_core: bool = is_secret_sector and (nid_str == &"GenesisCore" or String(nid_str) == "GenesisCore")

		# Halo radial suave detrás del nodo (Dark-Glass Bloom)
		if glow_strength > 0.0:
			var g_tex: Texture2D = _get_glow_tex()
			if g_tex != null:
				var halo_sz: float = radius * 3.1
				_canvas.draw_texture_rect(g_tex, Rect2(pos - Vector2(halo_sz * 0.5, halo_sz * 0.5), Vector2(halo_sz, halo_sz)), false, Color(state_accent.r, state_accent.g, state_accent.b, glow_strength))

		var border_color: Color = state_accent
		if node_icon_tex != null:
			# Sombra isométrica sutil bajo el hardware + anillo táctico solo si interactivo
			_canvas.draw_circle(pos + Vector2(0.0, radius * 0.52), radius * 0.85, Color(0, 0, 0, 0.36))
			if glow_strength > 0.0:
				_canvas.draw_arc(pos, radius + 3.5, 0.0, TAU, 24, BrandClass.with_alpha(border_color, 0.55), 1.6)
			var hw_sz: float = radius * (3.0 if is_genesis_core else 2.5)
			var hw_pos: Vector2 = pos - Vector2(hw_sz * 0.5, hw_sz * 0.54)
			if is_secret_sector:
				hw_pos.x += sin(Time.get_ticks_msec() * 0.013 + pos.x * 0.1) * 1.1
			_canvas.draw_texture_rect(node_icon_tex, Rect2(hw_pos, Vector2(hw_sz, hw_sz)), false, Color.WHITE)
		else:
			# Fallback geométrico solo si no existe sprite PNG
			if es_circulo:
				draw_circle(pos + Vector2(2, 3), radius, Color(0, 0, 0, 0.4))
				draw_circle(pos, radius, node_color)
			else:
				var sombra: PackedVector2Array = PackedVector2Array()
				for p in forma:
					sombra.append(p + Vector2(2, 3))
				draw_polygon(sombra, Color(0, 0, 0, 0.4))
				draw_polygon(forma, node_color)

			if tipo == 0:
				draw_circle(pos, radius, border_color, false, 2.2)
				draw_circle(pos, radius - 5.0, BrandClass.with_alpha(border_color, 0.45), false, 1.2)
			elif es_circulo:
				draw_circle(pos, radius, border_color, false, 2.2)
				draw_circle(pos, radius - 4.0, BrandClass.with_alpha(border_color, 0.28), false, 1.0)
			else:
				var borde := forma.duplicate()
				borde.append(borde[0])
				draw_polyline(borde, border_color, 2.2)

		if nid_str in alerted_nodes:
			var pulse: float = 0.5 + sin(Time.get_ticks_msec() * 0.008) * 0.3
			draw_circle(pos, radius + 6.0, Color(1.0, 0.15, 0.0, pulse * 0.5), false, 3.0)
			draw_circle(pos, radius + 10.0, Color(1.0, 0.15, 0.0, pulse * 0.25), false, 2.0)
			# Partículas de escaneo (4 puntos rotatorios)
			var scan_angle: float = Time.get_ticks_msec() * 0.003
			for i in range(4):
				var angle: float = scan_angle + (i * PI / 2.0)
				var particle_pos: Vector2 = pos + Vector2(cos(angle), sin(angle)) * (radius + 14.0)
				draw_circle(particle_pos, 2.0, Color(1.0, 0.4, 0.0, pulse * 0.7))

		# T1: Flash de movimiento del atacante
		if nid_str == enemy_pos and _enemy_move_flash_time > 0:
			var elapsed: float = (Time.get_ticks_msec() / 1000.0) - _enemy_move_flash_time
			if elapsed < 0.3:
				var alpha: float = 1.0 - (elapsed / 0.3)
				draw_circle(pos, radius + 8.0, Color(1.0, 1.0, 1.0, alpha * 0.6), false, 3.0)

		if nid_str == selected_neighbor and not game_over:
			var sel_pulse: float = 0.6 + sin(Time.get_ticks_msec() * 0.006) * 0.3
			# Dual-ring tactical cyber reticle
			draw_circle(pos, radius + 7.0, Color(0.0, 0.95, 1.0, sel_pulse * 0.8), false, 2.5)
			draw_circle(pos, radius + 3.5, Color(1.0, 0.85, 0.2, sel_pulse * 0.5), false, 1.5)
			# 4 corner framing brackets
			var b_offset: float = radius + 9.0
			var b_arm: float = 6.0
			var bracket_color: Color = Color(0.0, 0.95, 1.0, clampf(sel_pulse * 0.9, 0.0, 1.0))
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var corner: Vector2 = pos + Vector2(sx * b_offset, sy * b_offset)
					draw_line(corner, corner + Vector2(-sx * b_arm, 0.0), bracket_color, 1.5)
					draw_line(corner, corner + Vector2(0.0, -sy * b_arm), bracket_color, 1.5)

		var label_bg_color: Color = Color(0.03, 0.03, 0.07, 0.9)
		var label_text: String = str(nid_str)
		if node_res != null:
			if String(node_res.display_name) != "":
				label_text = node_res.display_name
			elif str(node_res.metadata.get("label", "")) != "":
				label_text = str(node_res.metadata.get("label", ""))

		# Sector 0 Triad Daemon branch accenting
		if is_secret_sector:
			var s_nid := String(nid_str)
			if ["NexusA", "HexNode_4", "VoidTrap"].has(s_nid):
				border_color = Color("#bf5af2")
			elif ["NexusB", "HexNode_5", "GenesisAntechamber"].has(s_nid):
				border_color = Color("#00d2ff")
			elif ["HexNode_1", "HexNode_2", "HexNode_3", "RootBastion"].has(s_nid):
				border_color = Color("#39ff88")

		if nid_str == selected_neighbor and not game_over:
			# Merge cost delta cleanly into unified neighbor top label pill (Artboard 03)
			var transit_cost: float = 0.0
			if graph != null and graph.edges != null:
				for ed in graph.edges:
					if ed != null and ((ed.from_id == player_pos and ed.to_id == selected_neighbor) or (ed.to_id == player_pos and ed.from_id == selected_neighbor)):
						transit_cost = ed.transit_cost
						break
			if transit_cost > 0.0:
				var base_name: String = node_res.display_name if (node_res != null and String(node_res.display_name) != "") else str(nid_str)
				label_text = "%s · Δ %.1f" % [base_name, transit_cost]
				border_color = BrandClass.ACCENT

		# Sector 0 Climax Boss Node: Genesis Root Core (counter-rotating octagons)
		if is_secret_sector and (nid_str == &"GenesisCore" or nid_str == "GenesisCore"):
			var time_sec: float = Time.get_ticks_msec() * 0.001
			var poly_outer := _poligono(pos, 38.0, 8, time_sec * 0.35)
			var poly_inner := _poligono(pos, 26.0, 8, -time_sec * 0.50)
			draw_polyline(poly_outer, Color(1.0, 0.16, 0.42, 0.9), 2.2)
			draw_polyline(poly_inner, Color(1.0, 0.78, 0.34, 0.85), 1.8)
			draw_circle(pos, 16.0, Color(1.0, 0.16, 0.42, 0.45))

		var used_font_size: int = font_size
		var label_y_offset: float = 0.0

		var prox_info: Dictionary = _node_proximity_cache.get(nid, {}) as Dictionary
		var has_close_horizontal_node: bool = bool(prox_info.get("close", false))
		var is_higher_x_than_close_node: bool = bool(prox_info.get("higher_x", false))

		if label_text.length() > 16 and has_close_horizontal_node:
			used_font_size = tiny_font_size
			label_y_offset = -8.0 if is_higher_x_than_close_node else 6.0

		var text_w: float = _measure_text_w(label_text, used_font_size, label_text.length() * 8.0)
		var label_x: float = pos.x - text_w / 2.0
		var label_y: float = pos.y - radius - 8.0 + label_y_offset
		var box_h: float = 14.0 if used_font_size == tiny_font_size else 18.0
		var box_top: float = (label_y - 10.0) if used_font_size == tiny_font_size else (label_y - 14.0)
		draw_rect(Rect2(label_x - 4, box_top, text_w + 8, box_h), label_bg_color)
		draw_rect(Rect2(label_x - 4, box_top, text_w + 8, box_h), border_color, false, 1.0)
		draw_string(Vector2(label_x, label_y), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, used_font_size, Color.WHITE)

		if defender_mode:
			if nid_str == brain_enemy_pos:
				draw_string(Vector2(pos.x - 22, pos.y + radius + 16), "ATACANTE", HORIZONTAL_ALIGNMENT_LEFT, -1, tiny_font_size, Color(1.0, 0.3, 0.2))
			elif is_target:
				draw_string(Vector2(pos.x - 18, pos.y + radius + 16), "NÚCLEO", HORIZONTAL_ALIGNMENT_LEFT, -1, tiny_font_size, BrandClass.ACCENT)
		else:
			if is_player and not is_moving:
				draw_string(Vector2(pos.x - 8, pos.y + radius + 16), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, tiny_font_size, Color(0.0, 0.9, 1.0))
			elif is_target:
				draw_string(Vector2(pos.x - 18, pos.y + radius + 16), "TARGET", HORIZONTAL_ALIGNMENT_LEFT, -1, tiny_font_size, BrandClass.DANGER)
			elif es_vecino and not game_over:
				draw_string(Vector2(pos.x - 8, pos.y + radius + 16), "→", HORIZONTAL_ALIGNMENT_LEFT, -1, small_font_size, Color(0.3, 1.0, 0.4))

		# Scan indicator + Honeypot decoy sprite
		if scan_results.has(str(nid_str)):
			var scan_data: Dictionary = scan_results[str(nid_str)]
			var node_type: String = scan_data.get("node_type", "")
			var scan_color: Color
			match node_type:
				"vulnerable":
					scan_color = Color(0.0, 1.0, 0.5)
				"protected":
					scan_color = BrandClass.WARNING
				"decoy":
					scan_color = BrandClass.DANGER
					var hp_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("exploit_honeypot")
					if hp_tex != null:
						_canvas.draw_texture_rect(hp_tex, Rect2(pos + Vector2(-radius - 14.0, -radius - 14.0), Vector2(26.0, 26.0)), false, Color.WHITE)
				_:
					scan_color = BrandClass.TEXT_DIM
			draw_circle(pos, radius + 12.0, scan_color, false, 2.0)
			draw_string(Vector2(pos.x + radius + 4, pos.y - radius + 2), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, scan_color)

		# Persist exploit sprite indicator (Hacker mode)
		if active_persists.has(str(nid_str)):
			var pers_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("exploit_persist")
			if pers_tex != null:
				_canvas.draw_texture_rect(pers_tex, Rect2(pos + Vector2(-radius - 14.0, radius - 14.0), Vector2(28.0, 28.0)), false, Color.WHITE)

		# Waypoint indicator
		if waypoints.has(nid_str) or waypoints.has(String(nid_str)):
			if free_order_waypoints:
				var is_wp_done: bool = visited_waypoints.has(nid_str) or visited_waypoints.has(String(nid_str))
				if is_wp_done:
					draw_string(Vector2(pos.x - radius - 16, pos.y + 5), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, BrandClass.SUCCESS)
				else:
					draw_circle(pos, radius + 5.0, BrandClass.WARNING, false, 1.8)
					draw_string(Vector2(pos.x - radius - 16, pos.y + 5), "◇", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size + 1, BrandClass.WARNING)
			else:
				var wp_idx: int = waypoints.find(nid_str)
				if wp_idx == -1:
					wp_idx = waypoints.find(String(nid_str))
				if wp_idx >= current_waypoint_idx:
					var wp_color: Color = BrandClass.WARNING if wp_idx == current_waypoint_idx else Color(0.6, 0.55, 0.3, 0.7)
					var wp_symbol: String = "◇" if wp_idx == current_waypoint_idx else "○"
					draw_circle(pos, radius + 5.0, wp_color, false, 1.6)
					draw_string(Vector2(pos.x - radius - 16, pos.y + 5), wp_symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size + 1, wp_color)

		# Firewalled node indicator (TAREA: Defensa estratégica)
		if node_firewalls.has(nid_str):
			var shield_color: Color = Color(0.1, 0.6, 1.0, 0.9)
			var shield_radius: float = radius + 10.0
			var pulse: float = 0.5 + sin(Time.get_ticks_msec() * 0.004) * 0.2
			draw_circle(pos, shield_radius + 4.0, Color(0.0, 0.5, 1.0, pulse * 0.25), false, 3.0)
			draw_circle(pos, shield_radius, shield_color, false, 2.2)
			var fw_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("defense_shield")
			if fw_tex != null:
				_canvas.draw_texture_rect(fw_tex, Rect2(pos + Vector2(radius - 12.0, -radius - 12.0), Vector2(32.0, 32.0)), false, Color.WHITE)
			else:
				draw_string(Vector2(pos.x - 7, pos.y + 5), "FW", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, Color(0.3, 0.8, 1.0))

		# Quarantined node indicator (Fase 2 Blue Team)
		if quarantined_nodes.has(nid_str):
			var q_color: Color = Color(1.0, 0.7, 0.0, 0.9)
			var q_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("defense_quarantine")
			if q_tex != null:
				_canvas.draw_texture_rect(q_tex, Rect2(pos - Vector2(20.0, 20.0), Vector2(40.0, 40.0)), false, Color(1.0, 1.0, 1.0, 0.92))
			else:
				draw_rect(Rect2(pos.x - radius - 6.0, pos.y - radius - 6.0, (radius + 6.0) * 2.0, (radius + 6.0) * 2.0), q_color, false, 2.0)
			draw_string(Vector2(pos.x - 16, pos.y + radius + 24), "AISLADO", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4, q_color)
		elif defender_mode and quarantine_mode_active and not game_over:
			if nid_str != enemy_start_node and nid_str != enemy_target_node:
				var q_pulse: float = 0.5 + sin(Time.get_ticks_msec() * 0.006) * 0.3
				draw_circle(pos, radius + 8.0, Color(1.0, 0.75, 0.0, q_pulse * 0.5), false, 2.0)
				draw_circle(pos, radius + 13.0, Color(1.0, 0.75, 0.0, q_pulse * 0.25), false, 1.0)
				draw_string(Vector2(pos.x - 6, pos.y - radius - 4), "☣", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 1, Color(1.0, 0.85, 0.2))

		# Bonus node marker (Shamir Shard sprite)
		if nid_str in bonus_nodes:
			var shamir_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("shard_shamir")
			var b_pos: Vector2 = pos + Vector2(radius + 8.0, -radius * 0.45)
			if shamir_tex != null:
				var st_col: Color = Color(0.5, 0.5, 0.5, 0.45) if nid_str in bonus_visitados else Color.WHITE
				_canvas.draw_texture_rect(shamir_tex, Rect2(b_pos - Vector2(14.0, 14.0), Vector2(28.0, 28.0)), false, st_col)
			else:
				var bonus_color: Color = BrandClass.TEXT_DIM if nid_str in bonus_visitados else BrandClass.WARNING
				draw_polygon(_poligono(pos + Vector2(-(radius + 12.0), -(radius + 12.0)), 6.0, 4), bonus_color)

	# Token visual del jugador interpolado (Hi-Bit Player Node con flotación suave) — omitido en modo defensor
	if not defender_mode:
		var ppos: Vector2 = player_visual_pos if player_visual_pos != Vector2.ZERO else (node_positions.get(player_pos, Vector2.ZERO) as Vector2)
		if ppos != Vector2.ZERO and not game_over and player_pos != &"":
			var t_p: float = Time.get_ticks_msec() * 0.001
			var pulse: float = 0.6 + sin(t_p * 7.0) * 0.25
			var loadout_col: Color = active_loadout.get("color", Color(0.0, 0.95, 1.0)) as Color
			var g_tex: Texture2D = _get_glow_tex()
			if g_tex != null:
				var g_sz: float = node_radius * 2.8
				_canvas.draw_texture_rect(g_tex, Rect2(ppos - Vector2(g_sz * 0.5, g_sz * 0.5), Vector2(g_sz, g_sz)), false, Color(loadout_col.r, loadout_col.g, loadout_col.b, 0.55 if is_moving else 0.40))
			var ring_r: float = (node_radius + 7.0) if is_moving else (node_radius + 5.0)
			var ring_alpha: float = 0.9 if is_moving else (pulse * 0.65)
			draw_circle(ppos, ring_r, Color(loadout_col.r, loadout_col.g, loadout_col.b, ring_alpha), false, 2.4 if is_moving else 1.8)
			var skin_path: String = str(active_loadout.get("skin_icon_path", ""))
			var skin_tex: Texture2D = CosmeticCatalogClass.get_sprite_texture(skin_path) if skin_path != "" else null
			if skin_tex != null:
				var sk_sz: float = (node_radius * 2.35) if is_moving else (node_radius * 2.15)
				var bob: float = sin(t_p * 3.5) * 2.5
				var sk_pos: Vector2 = ppos - Vector2(sk_sz * 0.5, sk_sz * 0.5) + Vector2(0.0, (-9.0 if is_moving else -6.0) + bob)
				_canvas.draw_texture_rect(skin_tex, Rect2(sk_pos, Vector2(sk_sz, sk_sz)), false, Color.WHITE)
			else:
				draw_circle(ppos, 8.0 if is_moving else 7.0, Color(loadout_col.r, loadout_col.g, loadout_col.b, 0.95))
				draw_circle(ppos, 4.0 if is_moving else 3.5, Color.WHITE)
			if is_moving:
				draw_string(Vector2(ppos.x - 8, ppos.y + node_radius + 16), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, tiny_font_size, loadout_col)
	else:
		# En modo defensor, dibujamos el sprite del atacante hostil en su posición actual o interpolada
		var epos: Vector2 = player_visual_pos if player_visual_pos != Vector2.ZERO else (node_positions.get(brain_enemy_pos, Vector2.ZERO) as Vector2)
		if epos != Vector2.ZERO and not game_over and brain_enemy_pos != &"":
			var e_pulse: float = 0.6 + sin(Time.get_ticks_msec() * 0.008) * 0.3
			draw_circle(epos, node_radius + 6.0, Color(1.0, 0.2, 0.1, e_pulse * 0.7), false, 2.5)
			draw_circle(epos, node_radius + 10.0, Color(1.0, 0.2, 0.1, e_pulse * 0.3), false, 1.5)
			var atk_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("attacker_intruder")
			if atk_tex != null:
				var atk_sz: float = node_radius * 2.35
				_canvas.draw_texture_rect(atk_tex, Rect2(epos - Vector2(atk_sz * 0.5, atk_sz * 0.62), Vector2(atk_sz, atk_sz)), false, Color.WHITE)
			else:
				draw_circle(epos, 6.0, Color(1.0, 0.2, 0.1, 0.95))


func draw_pursuers(pursuers: Array, node_positions: Dictionary, node_radius: float) -> void:
	for p in pursuers:
		var pos: Vector2 = node_positions.get(p["pos"], Vector2.ZERO) as Vector2
		if pos == Vector2.ZERO:
			continue
		var active: bool = p["active"]
		var color: Color = Color(1.0, 0.1, 0.0, 0.95) if active else Color(0.9, 0.55, 0.05, 0.85)
		var p_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("pursuer_active" if active else "pursuer_charging")
		if p_tex != null:
			var p_sz: float = node_radius * 2.15
			_canvas.draw_circle(pos, node_radius + 4.0, BrandClass.with_alpha(color, 0.28), false, 1.8)
			_canvas.draw_texture_rect(p_tex, Rect2(pos - Vector2(p_sz * 0.5, p_sz * 0.6), Vector2(p_sz, p_sz)), false, Color.WHITE)
		else:
			var s: float = 10.0
			draw_rect(Rect2(pos.x - s, pos.y - s, s * 2, s * 2), color)
			draw_rect(Rect2(pos.x - s, pos.y - s, s * 2, s * 2), Color(1.0, 0.9, 0.0, 0.9) if active else Color(1.0, 0.7, 0.2, 0.5), false, 2.0)
		var p_text: String = "P%d" % p["id"]
		var tw: float = font.get_string_size(p_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny_font_size).x
		draw_rect(Rect2(pos.x + node_radius * 0.6, pos.y - node_radius - 6.0, tw + 6, 14), Color(0.1, 0.02, 0.0, 0.9))
		draw_string(pos + Vector2(node_radius * 0.6 + 3.0, -node_radius + 4.0), p_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny_font_size, color)


func compute_edge_curve_points(
	from_id: StringName,
	to_id: StringName,
	node_positions: Dictionary,
	node_radius: float,
	graph: NetworkGraphResource = null
) -> PackedVector2Array:
	var puntos := PackedVector2Array()
	var from_pos: Vector2 = node_positions.get(from_id, Vector2.ZERO) as Vector2
	var to_pos: Vector2 = node_positions.get(to_id, Vector2.ZERO) as Vector2
	if from_pos == Vector2.ZERO or to_pos == Vector2.ZERO:
		return puntos
	var seg_vec: Vector2 = to_pos - from_pos
	var seg_len: float = seg_vec.length()
	if seg_len <= node_radius * 2.0:
		return puntos
	var dir: Vector2 = seg_vec / seg_len
	var inicio: Vector2 = from_pos + dir * node_radius
	var tip: Vector2 = to_pos - dir * node_radius
	var centro: Vector2 = (from_pos + to_pos) * 0.5
	var perp: Vector2 = dir.rotated(PI * 0.5)

	var has_reverse: bool = false
	if graph != null:
		for e2 in graph.edges:
			if e2 != null and e2.from_id == to_id and e2.to_id == from_id:
				has_reverse = true
				break

	var bend: float = 0.0
	if has_reverse:
		bend = 15.0 * (1.0 if String(from_id) < String(to_id) else -1.0)
	else:
		for other_nid in node_positions.keys():
			if other_nid != from_id and other_nid != to_id:
				var inter_pos: Vector2 = node_positions[other_nid] as Vector2
				var closest: Vector2 = Geometry2D.get_closest_point_to_segment(inter_pos, from_pos, to_pos)
				if closest.distance_to(inter_pos) < 38.0 and seg_len > 80.0:
					var offset_vec: Vector2 = inter_pos - closest
					var cross_prod: float = dir.x * offset_vec.y - dir.y * offset_vec.x
					bend = -45.0 if cross_prod >= 0.0 else 45.0
					break

	if absf(bend) < 0.5:
		puntos.append(inicio)
		puntos.append(tip)
	else:
		var ctrl: Vector2 = centro + perp * bend * 2.0
		for s in range(15):
			var t: float = float(s) / 14.0
			puntos.append(inicio.lerp(ctrl, t).lerp(ctrl.lerp(tip, t), t))
	return puntos


func draw_optimal_overlay(
	optimal_path: Array,
	node_positions: Dictionary,
	node_radius: float,
	graph: NetworkGraphResource = null,
	hidden_nodes: Array = [],
	fade_alpha: float = 1.0
) -> void:
	if optimal_path.size() < 2:
		return
	var pulse: float = (0.5 + sin(Time.get_ticks_msec() * 0.005) * 0.3) * clampf(fade_alpha, 0.0, 1.0)
	var a: float = clampf(fade_alpha, 0.0, 1.0)

	# 1. 3-pass Neon Green route lines following exact edge curves
	for i in range(optimal_path.size() - 1):
		var from_id: StringName = StringName(optimal_path[i])
		var to_id: StringName = StringName(optimal_path[i + 1])
		if hidden_nodes.has(from_id) or hidden_nodes.has(to_id) or hidden_nodes.has(String(from_id)) or hidden_nodes.has(String(to_id)):
			continue
		var edge_key: String = "%s→%s" % [from_id, to_id]
		var pts: PackedVector2Array = PackedVector2Array()
		if _edge_geom_cache.has(edge_key):
			var cached_geom: Dictionary = _edge_geom_cache[edge_key] as Dictionary
			if cached_geom.has("puntos"):
				pts = cached_geom["puntos"] as PackedVector2Array
		if pts.is_empty():
			pts = compute_edge_curve_points(from_id, to_id, node_positions, node_radius, graph)
		if pts.size() < 2:
			continue

		# 3-pass Neon Green (#39ff88 / Color(0.22, 1.0, 0.53)) route line:
		draw_polyline(pts, Color(0.1, 1.0, 0.45, 0.24 * pulse), 10.0)
		draw_polyline(pts, Color(0.2, 1.0, 0.55, 0.55 * pulse), 5.0)
		draw_polyline(pts, Color(0.4, 1.0, 0.65, 0.95 * a), 2.5)

		# Animated directional chevrons / photon pulses traveling along exact curve
		var progress: float = fmod((Time.get_ticks_msec() * 0.0012) + float(i) * 0.25, 1.0)
		var f_idx: float = progress * float(pts.size() - 1)
		var seg_idx: int = clampi(int(floorf(f_idx)), 0, pts.size() - 2)
		var local_t: float = f_idx - float(seg_idx)
		var travel_pos: Vector2 = pts[seg_idx].lerp(pts[seg_idx + 1], local_t)
		var dir: Vector2 = (pts[seg_idx + 1] - pts[seg_idx]).normalized()
		var normal: Vector2 = Vector2(-dir.y, dir.x)
		var chev_tip := travel_pos + dir * 6.0
		var chev_left := travel_pos - dir * 4.0 + normal * 4.5
		var chev_right := travel_pos - dir * 4.0 - normal * 4.5
		draw_circle(travel_pos, 4.0, Color(0.1, 1.0, 0.45, 0.3 * pulse))
		draw_circle(travel_pos, 2.0, Color(0.8, 1.0, 0.9, 0.95))
		draw_line(chev_left, chev_tip, Color(0.35, 1.0, 0.65, 0.9), 2.0)
		draw_line(chev_right, chev_tip, Color(0.35, 1.0, 0.65, 0.9), 2.0)

	# 2. Node highlights along optimal_path with crisp neon green rings and step numbers
	for i in range(optimal_path.size()):
		var node_id: StringName = optimal_path[i] as StringName
		var pos: Vector2 = node_positions.get(node_id, Vector2.ZERO) as Vector2
		if pos == Vector2.ZERO:
			continue
		var is_start: bool = i == 0
		var is_end: bool = i == optimal_path.size() - 1

		var ring_col := Color(0.22, 1.0, 0.53, 0.85)
		if is_start:
			ring_col = Color(0.0, 0.95, 1.0, 0.9)
		elif is_end:
			ring_col = Color(1.0, 0.3, 0.3, 0.9)
		draw_circle(pos, node_radius + 9.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.22 * pulse))
		draw_circle(pos, node_radius + 9.0, ring_col, false, 2.0)
		draw_circle(pos, node_radius + 13.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.3 * pulse), false, 1.2)

		var step_str := str(i + 1)
		var badge_pos := pos + Vector2(node_radius + 7.0, -node_radius - 5.0)
		draw_circle(badge_pos, 9.0, Color(0.04, 0.15, 0.08, 0.92))
		draw_circle(badge_pos, 9.0, Color(0.22, 1.0, 0.53, 0.85), false, 1.2)
		var num_w: float = _measure_text_w(step_str, tiny_font_size, 7.0)
		draw_string(Vector2(badge_pos.x - num_w * 0.5, badge_pos.y + 4.0), step_str, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny_font_size, Color(0.85, 1.0, 0.9))


func draw_node_info_panel(
	vp_size: Vector2,
	selected_neighbor: StringName,
	player_pos: StringName,
	graph: NetworkGraphResource,
	node_cache: Dictionary,
	is_secret: bool = false
) -> void:
	# P5/tarea 3: datos en lugar de callable — el cache {id: NodeResource}
	# poblado en GameState.load_graph() reemplaza a find_node_res_func.
	var node_res = node_cache.get(selected_neighbor)
	if node_res == null:
		return

	var panel_w: float = 232.0
	var panel_h: float = 108.0
	var panel_x: float = vp_size.x - 245.0
	var panel_y: float = 82.0
	var panel_rect: Rect2 = Rect2(panel_x, panel_y, panel_w, panel_h)

	draw_rect(panel_rect, Color(0.04, 0.05, 0.09, 0.94))
	draw_rect(panel_rect, BrandClass.PANEL_BORDER, false, 1.0)
	draw_line(Vector2(panel_x, panel_y), Vector2(panel_x + panel_w, panel_y), BrandClass.SUCCESS, 2.0)

	var px: float = panel_x + 12.0
	var py: float = panel_y + 18.0
	var line_h: float = 17.0

	var display_title: String = resolve_node_display_name(selected_neighbor, node_cache)
	draw_string(Vector2(px, py), display_title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, BrandClass.SUCCESS)

	var id_str := str(selected_neighbor)
	var title_w := font.get_string_size(display_title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if font else 80.0
	var id_tag: String = "#%s" % id_str
	var tag_sz := font.get_string_size(id_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4).x if font else 40.0

	var is_redundant: bool = id_str.to_lower() == display_title.to_lower() or (title_w + tag_sz > panel_w - 24.0)
	if not is_redundant:
		draw_string(Vector2(panel_x + panel_w - tag_sz - 12.0, py), id_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4, BrandClass.TEXT_DIM)
	py += line_h + 2.0

	var meta: Dictionary = node_res.metadata
	var edge_cost: float = 0.0
	if graph != null and graph.edges != null:
		for e in graph.edges:
			if e != null:
				if (e.from_id == player_pos and e.to_id == selected_neighbor) or (e.to_id == player_pos and e.from_id == selected_neighbor):
					edge_cost = e.transit_cost
					break

	# Coste de Salto
	draw_string(Vector2(px, py), "Coste de Salto:", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, BrandClass.TEXT_DIM)
	draw_string(Vector2(px + 120, py), "%.1f" % edge_cost, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, Color.WHITE)
	py += line_h

	# Alerta IDS
	var detect: float = meta.get("detection_chance", 0.0)
	var det_label: String = "%.0f%%" % (detect * 100.0)
	var det_color: Color = Color(0.0, 1.0, 0.5) if detect <= 0.0 else (Color(1.0, 0.8, 0.0) if detect < 0.3 else BrandClass.DANGER)
	draw_string(Vector2(px, py), "Alerta IDS:", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, BrandClass.TEXT_DIM)
	draw_string(Vector2(px + 120, py), det_label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, det_color)
	py += line_h

	if meta.has("label"):
		draw_string(Vector2(px, py), str(meta["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, Color(0.6, 0.65, 0.75))
		py += line_h

	if meta.get("has_firewall", false):
		draw_rect(Rect2(px - 2, py - 10, 70, 14), Color(0.0, 0.5, 0.8, 0.3))
		draw_string(Vector2(px, py), "FIREWALL", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, Color(0.0, 0.8, 1.0))
		py += line_h

	if meta.get("security_spawn", false):
		draw_rect(Rect2(px - 2, py - 10, 100, 14), Color(0.8, 0.3, 0.0, 0.3))
		draw_string(Vector2(px, py), "SPAWN SEGURIDAD", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, Color(1.0, 0.5, 0.0))
		py += line_h

	# En Sector 0: segunda tarjeta compacta con la TRÍADA GENESIS (Artboard 03)
	if is_secret:
		var triad_y: float = panel_y + panel_h + 10.0
		var triad_h: float = 84.0
		var triad_rect := Rect2(panel_x, triad_y, panel_w, triad_h)
		draw_rect(triad_rect, Color(0.04, 0.04, 0.08, 0.95))
		draw_rect(triad_rect, BrandClass.PANEL_BORDER, false, 1.0)
		draw_line(Vector2(panel_x, triad_y), Vector2(panel_x + panel_w, triad_y), BrandClass.WORLD_SECRET, 2.0)

		var ty: float = triad_y + 16.0
		draw_string(Vector2(px, ty), "TRÍADA GENESIS", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, BrandClass.WORLD_SECRET)
		ty += 18.0
		draw_string(Vector2(px, ty), "● DAEMON: EXFIL", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4, Color("#bf5af2"))
		draw_string(Vector2(panel_x + panel_w - 70.0, ty), "ACTIVO", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4, BrandClass.TEXT_DIM)
		ty += 16.0
		draw_string(Vector2(px, ty), "● DAEMON: FUZZ", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4, Color("#39ff88"))
		draw_string(Vector2(panel_x + panel_w - 70.0, ty), "PIVOT", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4, BrandClass.TEXT_DIM)
		ty += 16.0
		draw_string(Vector2(px, ty), "● DAEMON: CORDON", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4, Color("#00d2ff"))
		draw_string(Vector2(panel_x + panel_w - 70.0, ty), "ARMADO", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4, BrandClass.TEXT_DIM)


func _resolve_node_pos(node_positions: Dictionary, nid: Variant) -> Variant:
	var sn: StringName = StringName(str(nid))
	if node_positions.has(sn):
		return node_positions[sn]
	var s: String = str(nid)
	if node_positions.has(s):
		return node_positions[s]
	return null


func draw_tutorial_highlights(tutorial_player, node_positions: Dictionary, node_radius: float, player_pos: StringName = &"", neighbors: Array = [], current_path: Array = []) -> void:
	## Railes visuales del tutorial (Slice 3.8 v2 / v0.8.0):
	##   Rail 1 — nodos destacados con anillo pulsante.
	##   Rail 3 — flecha hacia el siguiente salto clickable real (nunca miente
	##            "CLIC AQUÍ" sobre nodos a 2+ saltos ni sobre acciones de tecla).
	if tutorial_player == null or not tutorial_player.is_active:
		return
	var idx: int = tutorial_player.current_step_index
	if idx < 0 or idx >= tutorial_player.steps.size():
		return
	var step: Dictionary = tutorial_player.steps[idx]

	var is_action_step: bool = false
	var ar: Variant = step.get("action_required", "")
	var action_str: String = "" if ar == null else str(ar)
	if action_str != "":
		is_action_step = true

	var highlight_nodes: Array = step.get("highlight_nodes", [])
	for nid in highlight_nodes:
		var pos_v: Variant = _resolve_node_pos(node_positions, nid)
		if pos_v == null:
			continue
		var pos: Vector2 = pos_v as Vector2
		var r: float = node_radius + (16.0 if is_action_step else 10.0)
		var t: float = Time.get_ticks_msec() * 0.005
		var pulse: float = 0.5 + sin(t) * 0.3
		var color: Color
		if is_action_step:
			color = Color(0.3, 1.0, 0.6, 0.55 + pulse * 0.45)
		else:
			color = Color(0.0, 0.9, 1.0, pulse)
		draw_circle(pos, r, Color(color.r, color.g, color.b, 0.18))
		draw_circle(pos, r, color, false, 3.0)
		var ring_r: float = r + 4.0 + sin(t * 1.4) * 3.0
		draw_circle(pos, ring_r, Color(color.r, color.g, color.b, pulse * 0.5), false, 2.0)

	var is_move_action: bool = (action_str == "move" or action_str.begins_with("move_to:"))
	var is_node_click_action: bool = is_move_action or action_str in ["quarantine", "firewall"]
	var highlight_edges: Array = step.get("highlight_edges", [])
	var is_edge_action: bool = is_action_step and (action_str == "block_edge" or (not highlight_edges.is_empty() and highlight_nodes.is_empty()))

	# Resolver el nodo objetivo real clickable para flecha y retículo en acciones de movimiento:
	# si el nodo destacado está a 2+ saltos, apuntar al primer salto válido de current_path.
	var clickable_target: StringName = &""
	var is_intermediate_hop: bool = false
	if is_move_action:
		for nid in highlight_nodes:
			var sn: StringName = StringName(str(nid))
			if sn != player_pos and sn in neighbors:
				clickable_target = sn
				break
		if clickable_target == &"" and current_path.size() >= 2:
			var hop: StringName = StringName(str(current_path[1]))
			if hop in neighbors:
				clickable_target = hop
				is_intermediate_hop = true

	# Rail 3: flecha desde la posición del jugador al siguiente salto clickable
	if is_move_action and player_pos != &"" and clickable_target != &"":
		var from_v: Variant = _resolve_node_pos(node_positions, player_pos)
		var to_v: Variant = _resolve_node_pos(node_positions, clickable_target)
		if from_v != null and to_v != null:
			var from_pos: Vector2 = from_v as Vector2
			var to_pos: Vector2 = to_v as Vector2
			if from_pos != to_pos:
				var t2: float = Time.get_ticks_msec() * 0.004
				var alpha: float = 0.55 + sin(t2) * 0.35
				var dir: Vector2 = (to_pos - from_pos).normalized()
				var tip: Vector2 = to_pos - dir * (node_radius + 20.0)
				var base: Vector2 = tip - dir * 26.0
				var perp: Vector2 = Vector2(-dir.y, dir.x) * 9.0
				draw_line(from_pos, tip, Color(0.3, 1.0, 0.6, alpha), 3.0, true)
				draw_polygon(PackedVector2Array([tip, base + perp, base - perp]), Color(0.3, 1.0, 0.6, alpha))

	for edge_key in highlight_edges:
		var parts: PackedStringArray = str(edge_key).split("→")
		if parts.size() != 2:
			continue
		var from_ev: Variant = _resolve_node_pos(node_positions, parts[0])
		var to_ev: Variant = _resolve_node_pos(node_positions, parts[1])
		if from_ev == null or to_ev == null:
			continue
		var from_pos: Vector2 = from_ev as Vector2
		var to_pos: Vector2 = to_ev as Vector2
		var pulse: float = 0.6 + sin(Time.get_ticks_msec() * 0.006) * 0.3
		var color: Color = Color(0.0, 0.9, 1.0, pulse)
		draw_line(from_pos, to_pos, color, 5.0, true)
		if is_edge_action:
			var mid: Vector2 = (from_pos + to_pos) / 2.0
			_draw_target_reticle_and_arrow(mid, "▼ ARISTA", "CLIC AQUÍ", color)

	# Retículos honestos solo en pasos de acción (nunca en pasos informativos ni win_level)
	if is_action_step and not is_edge_action and action_str != "win_level":
		if is_move_action:
			if clickable_target != &"":
				var pos_c: Variant = _resolve_node_pos(node_positions, clickable_target)
				if pos_c != null:
					var lbl: String = "▼ SIGUIENTE PASO" if is_intermediate_hop else "▼ OBJETIVO"
					_draw_target_reticle_and_arrow(pos_c as Vector2, lbl, "CLIC AQUÍ", Color(0.3, 1.0, 0.6))
		elif is_node_click_action:
			for nid in highlight_nodes:
				var pos_v: Variant = _resolve_node_pos(node_positions, nid)
				if pos_v != null:
					_draw_target_reticle_and_arrow(pos_v as Vector2, "▼ OBJETIVO", "CLIC AQUÍ", Color(0.3, 1.0, 0.6))
		else:
			# Acciones de herramienta por teclado/HUD: mostrar tecla real en vez de "CLIC AQUÍ"
			var tool_lbl: String = "▼ ACCIÓN"
			var tool_sub: String = "USA BARRA SUPERIOR"
			match action_str:
				"scan":
					tool_lbl = "▼ ESCANEAR"
					tool_sub = "PULSA [X]"
				"bypass":
					tool_lbl = "▼ BYPASS"
					tool_sub = "PULSA [1]"
				"escalate":
					tool_lbl = "▼ ESCALATE"
					tool_sub = "PULSA [2]"
				"persist":
					tool_lbl = "▼ PERSIST"
					tool_sub = "PULSA [3]"
				"decoy", "honeypot":
					tool_lbl = "▼ DECOY"
					tool_sub = "PULSA [4]"
				"show_route":
					tool_lbl = "▼ RUTA ÓPTIMA"
					tool_sub = "PULSA [P]"
				"radar":
					tool_lbl = "▼ RADAR"
					tool_sub = "PULSA [4]"
			for nid in highlight_nodes:
				if player_pos != &"" and str(nid) == str(player_pos) and highlight_nodes.size() > 1:
					continue
				var pos_v: Variant = _resolve_node_pos(node_positions, nid)
				if pos_v != null:
					_draw_target_reticle_and_arrow(pos_v as Vector2, tool_lbl, tool_sub, Color(0.0, 0.9, 1.0))


func draw_tutorial_text(mensaje_tutorial: String) -> void:
	# Placa de fondo (Capa 1): el texto del tutorial pisa el tablero — sin
	# placa es ilegible sobre aristas/nodos claros.
	var lines: PackedStringArray = mensaje_tutorial.split("\n")
	var max_w: float = 0.0
	for line in lines:
		max_w = maxf(max_w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, small_font_size).x)
	var plate_h: float = lines.size() * 16.0 + 10.0
	draw_rect(Rect2(14, 80 - small_font_size + 2, max_w + 16, plate_h), BrandClass.PANEL)
	draw_rect(Rect2(14, 80 - small_font_size + 2, max_w + 16, plate_h), BrandClass.accent_dim(0.25), false, 1.0)
	var py: float = 80.0
	for line in lines:
		draw_string(Vector2(20, py), line, HORIZONTAL_ALIGNMENT_LEFT, -1, small_font_size, BrandClass.WARNING)
		py += 16


func draw_status_bar(
	vp_size: Vector2,
	mensaje_estado: String,
	selected_neighbor: StringName,
	game_over: bool,
	game_won: bool,
	defender_mode: bool = false
) -> void:
	# Wrapper para mantener compatibilidad si se invoca directamente
	var d := {
		"vp_size": vp_size,
		"mensaje_estado": mensaje_estado,
		"selected_neighbor": selected_neighbor,
		"game_over": game_over,
		"game_won": game_won,
		"defender_mode": defender_mode,
		"hacker_mode": false,
		"movement_points": 0,
	}
	draw_tactical_action_dock(d)


## Dock Táctico Inferior Unificado (Artboard 04: Status izq | Confirm centro | Controles der)
func draw_tactical_action_dock(d: Dictionary) -> void:
	var vp_size: Vector2 = d.get("vp_size", Vector2(1280, 720))
	var bar_h: float = 44.0
	var bar_y: float = vp_size.y - bar_h

	# Fondo del dock táctico
	draw_rect(Rect2(0, bar_y, vp_size.x, bar_h), BrandClass.PANEL_SOLID)
	draw_rect(Rect2(0, bar_y, vp_size.x, 1.5), BrandClass.PANEL_BORDER)

	var is_secret_sector: bool = str(d.get("level_key", "")).begins_with("secret") or d.get("world", "") == "secret" or str(d.get("titulo_nivel", "")).find("Sector 0") != -1 or d.node_positions.has(&"GenesisCore") or d.node_positions.has("GenesisCore")

	# Measure confirm button if active
	var has_confirm_btn := false
	var confirm_btn_w := 260.0
	var confirm_btn_x := (vp_size.x - 260.0) * 0.5
	var m_txt := ""
	var sel_display := ""
	if not d.get("defender_mode", false) and not d.get("game_over", false):
		var sel_n: StringName = d.get("selected_neighbor", &"")
		if sel_n != &"":
			has_confirm_btn = true
			sel_display = resolve_node_display_name(sel_n, d.get("node_cache", {}))
			m_txt = "⏭ CONFIRMAR: %s" % sel_display
			var measured_txt_w: float = font.get_string_size(m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 1).x if font else 160.0
			confirm_btn_w = maxf(260.0, measured_txt_w + 32.0)
			confirm_btn_x = (vp_size.x - confirm_btn_w) * 0.5

	# 1. Left Cluster: Single status / operator log line
	var tag := "[EXFIL // VEX]: "
	var tag_col: Color = BrandClass.WORLD_HEIST
	var def_msg := "Tu turno: elige un nodo adyacente."

	if is_secret_sector:
		tag = "[TCP_SEQ_GHOST // KAIN]: "
		tag_col = BrandClass.WORLD_SECRET
		def_msg = "Ruta bloqueada: usa [1] BYPASS o pivota por Celda Gamma."
	elif d.defender_mode:
		tag = "[CORDON // AEON]: "
		tag_col = BrandClass.WORLD_CYBER
		def_msg = "Contén al intruso bloqueando enlaces o nodos."
	elif d.get("hacker_mode", false):
		tag = "[FUZZ // N0X]: "
		tag_col = BrandClass.WORLD_HACKER
		def_msg = "Ruta bloqueada: usa herramientas arriba o pivota."

	var msg_text: String = d.get("mensaje_estado", "")
	if msg_text == "" or msg_text.begins_with("Ve hacia"):
		msg_text = def_msg

	var msg_fs: int = font_size - 3
	var tag_w := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, msg_fs).x if font else 90.0
	var right_boundary := (confirm_btn_x - 20.0) if has_confirm_btn else (vp_size.x - 305.0)
	var max_msg_w := maxf(60.0, right_boundary - (16.0 + tag_w))
	var fitted_msg: String = _truncate_text_to_width(msg_text, max_msg_w, msg_fs)
	draw_string(Vector2(16.0, bar_y + 26.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, msg_fs, tag_col)
	draw_string(Vector2(16.0 + tag_w, bar_y + 26.0), fitted_msg, HORIZONTAL_ALIGNMENT_LEFT, max_msg_w, msg_fs, BrandClass.TEXT)

	# 2. Center: Prominent green confirm move button when selected_neighbor != &"" in Attacker/Hacker
	if has_confirm_btn:
		var m_btn := Rect2(confirm_btn_x, bar_y + 5.0, confirm_btn_w, 34.0)
		var pulse := 0.7 + sin(Time.get_ticks_msec() * 0.008) * 0.3
		draw_rect(m_btn, Color(0.0, 0.25, 0.15, 0.95))
		draw_rect(m_btn, Color(0.22, 1.0, 0.53, pulse), false, 1.5)
		var m_sz := font.get_string_size(m_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size - 2) if font else Vector2(120.0, 14.0)
		draw_string(Vector2(m_btn.position.x + (m_btn.size.x - m_sz.x) * 0.5, bar_y + 23.0), m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, Color.WHITE)

	# 3. Right Cluster: [~] CLI, [⟲ CENTRAR], [-], [+], [⏸]
	var btn_y := bar_y + 5.0
	var btn_h := 34.0
	_draw_dock_button(Rect2(vp_size.x - 295.0, btn_y, 55.0, btn_h), "[~] CLI", Color("00e5ff"))
	_draw_dock_button(Rect2(vp_size.x - 235.0, btn_y, 85.0, btn_h), "[⟲ CENTRAR]", Color(0.3, 0.7, 0.9))
	_draw_dock_button(Rect2(vp_size.x - 145.0, btn_y, 32.0, btn_h), "[-]", Color(0.3, 0.7, 0.9))
	_draw_dock_button(Rect2(vp_size.x - 108.0, btn_y, 32.0, btn_h), "[+]", Color(0.3, 0.7, 0.9))
	_draw_dock_button(Rect2(vp_size.x - 71.0, btn_y, 55.0, btn_h), "[⏸]", BrandClass.WARNING)


func _draw_dock_button(rect: Rect2, text: String, color: Color, active: bool = false) -> void:
	var bg_col := BrandClass.with_alpha(color, 0.22 if active else 0.08)
	var border_col := BrandClass.with_alpha(color, 0.85 if active else 0.35)
	draw_rect(rect, bg_col)
	draw_rect(rect, border_col, false, 1.5 if active else 1.0)
	var t_sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3) if font else Vector2(20.0, 12.0)
	var t_pos := Vector2(rect.position.x + (rect.size.x - t_sz.x) * 0.5, rect.position.y + rect.size.y * 0.68)
	draw_string(t_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, color if active else BrandClass.TEXT_DIM)


## Menú contextual de nodo en modo Defensor (Blue Team)
func draw_defender_contextual_menu(vp_size: Vector2, context_node: StringName, node_positions: Dictionary, pan: Vector2, zoom: float) -> void:
	if context_node == &"" or not node_positions.has(context_node):
		return
	var npos: Vector2 = node_positions[context_node] as Vector2
	var screen_pos: Vector2 = npos * zoom + pan

	var pill_w: float = 270.0
	var pill_h: float = 46.0
	var menu_rect := Rect2(screen_pos.x - pill_w / 2.0, screen_pos.y - 60.0, pill_w, pill_h)

	# Fondo translúcido sci-fi
	draw_rect(menu_rect, Color(0.02, 0.04, 0.09, 0.94))
	draw_rect(menu_rect, Color(0.2, 0.7, 1.0, 0.85), false, 1.5)

	# Botón 1: FIREWALL
	var btn_fw := Rect2(menu_rect.position.x + 8.0, menu_rect.position.y + 5.0, 105.0, 36.0)
	draw_rect(btn_fw, Color(0.1, 0.3, 0.6, 0.6))
	draw_rect(btn_fw, Color(0.2, 0.7, 1.0, 0.9), false, 1.2)
	draw_string(Vector2(btn_fw.position.x + 10.0, btn_fw.position.y + 23.0), "[2] FIREWALL", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, Color.WHITE)

	# Botón 2: CUARENTENA
	var btn_q := Rect2(menu_rect.position.x + 120.0, menu_rect.position.y + 5.0, 110.0, 36.0)
	draw_rect(btn_q, Color(0.5, 0.35, 0.05, 0.6))
	draw_rect(btn_q, Color(1.0, 0.75, 0.0, 0.9), false, 1.2)
	draw_string(Vector2(btn_q.position.x + 8.0, btn_q.position.y + 23.0), "[3] CUARENTENA", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, Color.WHITE)

	# Botón 3: CERRAR
	var btn_close := Rect2(menu_rect.position.x + 236.0, menu_rect.position.y + 5.0, 26.0, 36.0)
	draw_rect(btn_close, Color(0.3, 0.1, 0.1, 0.5))
	draw_rect(btn_close, Color(1.0, 0.3, 0.3, 0.8), false, 1.0)
	draw_string(Vector2(btn_close.position.x + 8.0, btn_close.position.y + 23.0), "✕", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, Color.WHITE)


## Previsualización predictiva en hover / touch sobre nodo adyacente o arista
func draw_predictive_hover_preview(d: Dictionary) -> void:
	if d.get("game_over", false):
		return

	# Modo Atacante: el coste ya está integrado en la píldora superior del nodo vecino
	# (Celda Alfa · Δ 1.0) para garantizar cero superposición.
	# Modo Defensor: Preview sobre arista hovered
	if d.get("defender_mode", false):
		var h_edge: String = d.get("brain_hovered_edge", "")
		if h_edge != "":
			var parts := h_edge.split("→")
			if parts.size() == 2 and d.node_positions.has(parts[0]) and d.node_positions.has(parts[1]):
				var pA: Vector2 = d.node_positions[parts[0]] as Vector2
				var pB: Vector2 = d.node_positions[parts[1]] as Vector2
				var mid: Vector2 = (pA + pB) / 2.0
				var preview_text := "[ BLOQUEAR ARISTA (-1) ]"
				var badge_w := font.get_string_size(preview_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3).x + 16.0
				var badge_rect := Rect2(mid.x - badge_w / 2.0, mid.y - 14.0, badge_w, 22.0)
				draw_rect(badge_rect, Color(0.12, 0.04, 0.02, 0.92))
				draw_rect(badge_rect, Color(1.0, 0.4, 0.2, 0.9), false, 1.2)
				draw_string(Vector2(badge_rect.position.x + 8.0, badge_rect.position.y + 15.0), preview_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, Color(1.0, 0.7, 0.4))


## Dibuja un retículo animado con halo pulsante y flecha direccional en coordenadas de topología
func _draw_target_reticle_and_arrow(pos: Vector2, label: String, sub_label: String, color: Color) -> void:
	var t: float = Time.get_ticks_msec() * 0.006
	var pulse: float = 0.55 + sin(t) * 0.35
	var r_outer: float = 34.0 + sin(t * 1.5) * 4.0
	var r_inner: float = 24.0

	# Anillos concéntricos
	draw_circle(pos, r_outer, Color(color.r, color.g, color.b, pulse * 0.25), false, 2.0)
	draw_circle(pos, r_inner, Color(color.r, color.g, color.b, pulse * 0.55), false, 2.5)

	# Brackets en 4 esquinas
	var b_sz: float = 28.0
	var b_arm: float = 8.0
	var b_col := Color(color.r, color.g, color.b, pulse * 0.9)
	draw_line(pos + Vector2(-b_sz, -b_sz), pos + Vector2(-b_sz + b_arm, -b_sz), b_col, 2.0)
	draw_line(pos + Vector2(-b_sz, -b_sz), pos + Vector2(-b_sz, -b_sz + b_arm), b_col, 2.0)
	draw_line(pos + Vector2(b_sz, -b_sz), pos + Vector2(b_sz - b_arm, -b_sz), b_col, 2.0)
	draw_line(pos + Vector2(b_sz, -b_sz), pos + Vector2(b_sz, -b_sz + b_arm), b_col, 2.0)
	draw_line(pos + Vector2(-b_sz, b_sz), pos + Vector2(-b_sz + b_arm, b_sz), b_col, 2.0)
	draw_line(pos + Vector2(-b_sz, b_sz), pos + Vector2(-b_sz, b_sz - b_arm), b_col, 2.0)
	draw_line(pos + Vector2(b_sz, b_sz), pos + Vector2(b_sz - b_arm, b_sz), b_col, 2.0)
	draw_line(pos + Vector2(b_sz, b_sz), pos + Vector2(b_sz, b_sz - b_arm), b_col, 2.0)

	# Flecha animada oscilante apuntando hacia abajo
	var bob: float = sin(t * 2.0) * 6.0
	var tip: Vector2 = pos + Vector2(0.0, -32.0 + bob)
	var base_l: Vector2 = pos + Vector2(-12.0, -48.0 + bob)
	var base_r: Vector2 = pos + Vector2(12.0, -48.0 + bob)
	draw_polygon(PackedVector2Array([tip, base_l, base_r]), Color(color.r, color.g, color.b, pulse * 0.95))

	# Badge con texto ajustado dinámicamente al ancho real
	var l_sz := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var s_sz := font.get_string_size(sub_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
	var badge_w: float = maxf(96.0, maxf(l_sz.x, s_sz.x) + 20.0)
	var badge_h: float = 30.0
	var badge_pos: Vector2 = pos + Vector2(-badge_w / 2.0, -80.0 + bob)
	draw_rect(Rect2(badge_pos, Vector2(badge_w, badge_h)), Color(0.03, 0.05, 0.1, 0.92))
	draw_rect(Rect2(badge_pos, Vector2(badge_w, badge_h)), Color(color.r, color.g, color.b, pulse * 0.8), false, 1.5)

	draw_string(Vector2(pos.x - l_sz.x / 2.0, badge_pos.y + 13.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	draw_string(Vector2(pos.x - s_sz.x / 2.0, badge_pos.y + 25.0), sub_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, color)


func _truncate_text_to_width(text: String, max_w: float, fsize: int) -> String:
	if font == null or text.is_empty():
		return text
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x <= max_w:
		return text
	var ellipsis: String = "..."
	var ell_w: float = font.get_string_size(ellipsis, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var budget: float = maxf(0.0, max_w - ell_w)
	var trimmed: String = text
	while trimmed.length() > 1 and font.get_string_size(trimmed, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > budget:
		trimmed = trimmed.left(trimmed.length() - 1)
	return trimmed.strip_edges(false, true) + ellipsis

## El game over (victoria/derrota) ya no se dibuja acá: lo lleva GameOverOverlay
## (capa 2b) a pantalla completa. draw_defender_game_over se eliminó al pasar
## TODO el contenido al overlay. frame_data() sigue exponiendo los campos.
