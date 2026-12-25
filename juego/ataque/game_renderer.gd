class_name GameRenderer extends RefCounted

const BrandClass = preload("res://juego/ui/brand.gd")
const DefensivePathfinderClass = preload("res://core/agents/defensive_pathfinder.gd")
const CosmeticCatalogClass = preload("res://core/config/cosmetic_catalog.gd")
const HudRendererClass = preload("res://juego/ataque/game_renderer_hud.gd")
const WorldRendererClass = preload("res://juego/ataque/game_renderer_world.gd")
const OverlayRendererClass = preload("res://juego/ataque/game_renderer_overlays.gd")

## Fachada de rendering separada de la lógica de juego.
## Mantiene la API pública y las primitivas de dibujo/caché, delegando cada
## dominio en sub-renderers (`Hud`, `World`, `Overlays`) sin preloads circulares.

var _canvas: CanvasItem
var font: Font
var font_size: int
var big_font_size: int
var small_font_size: int
var tiny_font_size: int

var _hud: HudRendererClass
var _world: WorldRendererClass
var _overlays: OverlayRendererClass

# Cachés de rutas/texto compartidas por el facade
var _cached_hops_key: String = ""
var _cached_hops_val: int = 3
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
	_hud = HudRendererClass.new(self)
	_world = WorldRendererClass.new(self)
	_overlays = OverlayRendererClass.new(self)


# ─── Primitivas de canvas ────────────────────────────────────────────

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


# ─── Helpers estáticos (delegados) ───────────────────────────────────

static func resolve_node_display_name(nid: Variant, node_cache: Dictionary) -> String:
	return HudRendererClass.resolve_node_display_name(nid, node_cache)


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
	return HudRendererClass.get_top_perk_rects(vp_size, mode, fog_of_war, telemetry_intercepted, p_font, p_font_size, hacker_state, extra_context)


static func get_defender_pill_rects(
	vp_size: Vector2,
	p_font: Font,
	p_font_size: int,
	fog_of_war: bool = false,
	telemetry_intercepted: bool = false,
	extra_context: Dictionary = {}
) -> Array[Dictionary]:
	return HudRendererClass.get_top_perk_rects(vp_size, "defender", fog_of_war, telemetry_intercepted, p_font, p_font_size, {}, extra_context)


static func _poligono(centro: Vector2, radio: float, lados: int, rot: float = 0.0) -> PackedVector2Array:
	return WorldRendererClass.poligono(centro, radio, lados, rot)


# ─── Orquestación del frame completo ─────────────────────────────────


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


# ─── Delegación HUD ──────────────────────────────────────────────────

func draw_sub_header_ribbon(vp_size: Vector2, text: String, is_secret: bool = false) -> void:
	_hud.draw_sub_header_ribbon(vp_size, text, is_secret)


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
	_hud.draw_hud(vp_size, titulo_nivel, turn, player_pos, target, player_total_cost, _max_turns, waypoints, current_waypoint_idx, _pursuers, _alerted_nodes, movement_points, max_movement_points, _budget_display, node_cache, hacker_state, hacker_mode, is_secret, extra_hud_data)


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
	_hud.draw_defender_hud(vp_size, turn, blocks_placed, blocks_per_turn, enemy_pos, enemy_target, _max_turns, _min_cut_analysis, _blocked_edges, _node_firewalls, firewall_mode, forensics_trace, _quarantined_nodes, fog_of_war, telemetry_intercepted, quarantine_mode, node_cache, extra_hud_data)


func draw_status_bar(
	vp_size: Vector2,
	mensaje_estado: String,
	selected_neighbor: StringName,
	game_over: bool,
	game_won: bool,
	defender_mode: bool = false
) -> void:
	_hud.draw_status_bar(vp_size, mensaje_estado, selected_neighbor, game_over, game_won, defender_mode)


func draw_tactical_action_dock(d: Dictionary) -> void:
	_hud.draw_tactical_action_dock(d)


func draw_defender_contextual_menu(vp_size: Vector2, context_node: StringName, node_positions: Dictionary, pan: Vector2, zoom: float) -> void:
	_hud.draw_defender_contextual_menu(vp_size, context_node, node_positions, pan, zoom)


# ─── Delegación World ────────────────────────────────────────────────

func draw_fullscreen_mode_background(
	vp_size: Vector2,
	mode: String,
	mode_color: Color,
	bg_color: Color,
	pan: Vector2,
	zoom: float,
	is_secret_sector: bool
) -> void:
	_world.draw_fullscreen_mode_background(vp_size, mode, mode_color, bg_color, pan, zoom, is_secret_sector)


func _draw_concentric_target_rings(center: Vector2, mode_color: Color) -> void:
	_world.draw_concentric_target_rings(center, mode_color)


func _draw_kernel_void_background(vp_size: Vector2, pan: Vector2, zoom: float, _core_pos: Vector2 = Vector2(935, 272)) -> void:
	_world.draw_kernel_void_background(vp_size, pan, zoom, _core_pos)


func draw_background_grid(vp_size: Vector2, pan: Vector2 = Vector2.ZERO, zoom: float = 1.0) -> void:
	_world.draw_background_grid(vp_size, pan, zoom)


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
	_world.draw_edges(graph, node_positions, blocked_edges, blocked_keys, current_path, node_radius, game_over, hovered_edge, enemy_path, current_turn, _unblock_flash_time, _unblock_flash_edge, hidden_nodes, player_pos, selected_neighbor, is_secret_sector, mode, _telegraphed_edge, active_loadout)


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
	_world.draw_nodes(graph, node_positions, player_pos, target, neighbors, current_path, node_radius, game_over, alerted_nodes, selected_neighbor, scan_results, waypoints, current_waypoint_idx, node_firewalls, enemy_pos, _enemy_move_flash_time, bonus_nodes, bonus_visitados, hidden_nodes, player_visual_pos, is_moving, defender_mode, brain_enemy_pos, quarantined_nodes, quarantine_mode_active, enemy_start_node, enemy_target_node, is_secret_sector, active_loadout, active_persists, visited_waypoints, free_order_waypoints)


func draw_pursuers(pursuers: Array, node_positions: Dictionary, node_radius: float) -> void:
	_world.draw_pursuers(pursuers, node_positions, node_radius)


func compute_edge_curve_points(
	from_id: StringName,
	to_id: StringName,
	node_positions: Dictionary,
	node_radius: float,
	graph: NetworkGraphResource = null
) -> PackedVector2Array:
	return _world.compute_edge_curve_points(from_id, to_id, node_positions, node_radius, graph)


func draw_optimal_overlay(
	optimal_path: Array,
	node_positions: Dictionary,
	node_radius: float,
	graph: NetworkGraphResource = null,
	hidden_nodes: Array = [],
	fade_alpha: float = 1.0
) -> void:
	_world.draw_optimal_overlay(optimal_path, node_positions, node_radius, graph, hidden_nodes, fade_alpha)


# ─── Delegación Overlays ─────────────────────────────────────────────

func draw_node_info_panel(
	vp_size: Vector2,
	selected_neighbor: StringName,
	player_pos: StringName,
	graph: NetworkGraphResource,
	node_cache: Dictionary,
	is_secret: bool = false
) -> void:
	_overlays.draw_node_info_panel(vp_size, selected_neighbor, player_pos, graph, node_cache, is_secret)


func draw_tutorial_highlights(tutorial_player, node_positions: Dictionary, node_radius: float, player_pos: StringName = &"", neighbors: Array = [], current_path: Array = []) -> void:
	_overlays.draw_tutorial_highlights(tutorial_player, node_positions, node_radius, player_pos, neighbors, current_path)


func draw_tutorial_text(mensaje_tutorial: String) -> void:
	_overlays.draw_tutorial_text(mensaje_tutorial)


func draw_predictive_hover_preview(d: Dictionary) -> void:
	_overlays.draw_predictive_hover_preview(d)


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
