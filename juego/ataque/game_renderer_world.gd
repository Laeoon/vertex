class_name GameRendererWorld extends RefCounted
## Sub-renderer de mundo/topología: fondos por modo, grilla, aristas con Bézier,
## nodos Hi-Bit, perseguidores y overlay óptimo.
## Recibe referencia al facade `GameRenderer` como `RefCounted` para evitar
## preloads circulares en Godot 4.

const BrandClass = preload("res://juego/ui/brand.gd")
const CosmeticCatalogClass = preload("res://core/config/cosmetic_catalog.gd")

var _r: RefCounted

# Cachés de geometría estática para evitar O(E*N) y proximidad horizontal por frame
var _edge_geom_cache_key: String = ""
var _edge_geom_cache: Dictionary = {}
var _node_proximity_cache_key: String = ""
var _node_proximity_cache: Dictionary = {}


func _init(p_renderer: RefCounted) -> void:
	_r = p_renderer


static func poligono(centro: Vector2, radio: float, lados: int, rot: float = 0.0) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in lados:
		var a := rot + TAU * i / lados - PI / 2.0
		pts.append(centro + Vector2(cos(a), sin(a)) * radio)
	return pts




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
	_r.draw_rect(Rect2(0, 0, vp_size.x, vp_size.y), bg_color)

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
		_r.draw_line(Vector2(start_x, 0), Vector2(start_x, vp_size.y), grid_col, 1.0)
		start_x += spacing

	var start_y := fmod(pan.y, spacing)
	if start_y < 0.0:
		start_y += spacing
	while start_y <= vp_size.y:
		_r.draw_line(Vector2(0, start_y), Vector2(vp_size.x, start_y), grid_col, 1.0)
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
			_r.draw_string(Vector2(col_x, y_offset), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.2, 0.35, hex_alpha))

		var glitch_y := fmod(t * 90.0, vp_size.y)
		_r.draw_line(Vector2(0, glitch_y), Vector2(vp_size.x, glitch_y), Color(1.0, 0.1, 0.3, 0.18), 1.5)

func draw_concentric_target_rings(center: Vector2, mode_color: Color) -> void:
	var t: float = Time.get_ticks_msec() * 0.001
	var r1 := 48.0 + sin(t * 2.0) * 3.0
	var r2 := 84.0
	var r3 := 128.0
	_r.draw_circle(center, r1, Color(mode_color.r, mode_color.g, mode_color.b, 0.18), false, 1.5)
	_r.draw_circle(center, r2, Color(mode_color.r, mode_color.g, mode_color.b, 0.12), false, 1.2)
	_r.draw_circle(center, r3, Color(mode_color.r, mode_color.g, mode_color.b, 0.07), false, 1.0)


## Fondo Abisal de Kernel Panic / Glitch Void para el Sector 0 secreto (Artboard 03)

func draw_kernel_void_background(vp_size: Vector2, pan: Vector2, zoom: float, _core_pos: Vector2 = Vector2(935, 272)) -> void:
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
		_r.draw_line(Vector2(x, y_start), Vector2(x, y_end), grid_color, 1.0)
		x += spacing
	var y: float = y_start
	while y <= y_end:
		_r.draw_line(Vector2(x_start, y), Vector2(x_end, y), grid_color, 1.0)
		y += spacing

	# 2. Cruces tácticas en las intersecciones (estilo blueprint CAD/militar)
	var cross_sz: float = 3.5
	var cy: float = y_start
	while cy <= y_end:
		var cx: float = x_start
		while cx <= x_end:
			_r.draw_line(Vector2(cx - cross_sz, cy), Vector2(cx + cross_sz, cy), cross_color, 1.0)
			_r.draw_line(Vector2(cx, cy - cross_sz), Vector2(cx, cy + cross_sz), cross_color, 1.0)
			cx += spacing
		cy += spacing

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
		_r.draw_polyline(puntos, Color(edge_color.r, edge_color.g, edge_color.b, 0.16), line_width + 2.5)
		_r.draw_polyline(puntos, edge_color, line_width)

		# Estela personalizada del operador en la ruta activa (current_path)
		if in_path and not is_blocked and not game_over and puntos.size() >= 2:
			var trail_col: Color = active_loadout.get("color", Color(0.0, 0.95, 1.0)) as Color
			var trail_style: String = str(active_loadout.get("trail_style", "stream_purple"))
			CosmeticCatalogClass.draw_trail_fx(_r._canvas, puntos, trail_style, trail_col, time_sec_frame, _r.font, _r._get_glow_tex(), 1.0)

		# VFX: Pulso de fotones con halo radial viajando por aristas activas
		if not is_blocked and not game_over and puntos.size() >= 2:
			var speed_mod: float = 0.95 if in_path else 0.72
			var photon_t: float = fmod((time_sec_frame * speed_mod) + float(geom["hash_off"]), 1.0)
			var photon_pos: Vector2 = puntos[0].lerp(puntos[puntos.size() - 1], photon_t)
			if absf(bend) >= 0.5:
				photon_pos = inicio.lerp(ctrl, photon_t).lerp(ctrl.lerp(tip, photon_t), photon_t)
			var photon_col: Color = (active_loadout.get("color", Color.WHITE) as Color).lightened(0.35) if in_path else edge_color.lightened(0.35)
			var glow_t: Texture2D = _r._get_glow_tex()
			if glow_t != null:
				var g_sz: float = 16.0 if in_path else 11.0
				_r._canvas.draw_texture_rect(glow_t, Rect2(photon_pos - Vector2(g_sz * 0.5, g_sz * 0.5), Vector2(g_sz, g_sz)), false, BrandClass.with_alpha(photon_col, 0.75 if in_path else 0.45))
			_r.draw_circle(photon_pos, 2.5 if in_path else 1.8, Color.WHITE)

		if is_blocked:
			# Chispas de desconexión perimetral alrededor del bloqueo
			for sp_i in range(3):
				var sp_angle := time_sec_frame * 3.0 + float(sp_i) * (TAU / 3.0)
				var spark_pos := centro + Vector2(cos(sp_angle), sin(sp_angle)) * 17.0
				_r.draw_circle(spark_pos, 1.5, Color(1.0, 0.4, 0.2, 0.8))

			_r.draw_circle(centro, 14.0, Color(0.15, 0.05, 0.05, 0.8))
			_r.draw_circle(centro, 14.0, Color(1.0, 0.2, 0.2, 0.9), false, 2.0)
			_r.draw_string(centro + Vector2(-5, 5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size, Color(1.0, 0.3, 0.3, 1.0))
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
					_r.draw_string(centro + Vector2(18, 5), dur_label, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.small_font_size, dur_color)
		else:
			# Punta de flecha sólida (triángulo) — precalculada en caché
			_r.draw_polygon(geom["arrow"], edge_color)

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
				var text_w: float = _r._measure_text_w(label_text, _r.small_font_size - 1, 40.0)
				var label_pos: Vector2 = apex + Vector2(-text_w / 2.0, -10.0)
				_r.draw_rect(Rect2(label_pos.x - 4, label_pos.y - 10, text_w + 8, 14), label_bg)
				_r.draw_rect(Rect2(label_pos.x - 4, label_pos.y - 10, text_w + 8, 14), Color(edge_color.r, edge_color.g, edge_color.b, 0.42), false, 1.0)
				_r.draw_string(label_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.small_font_size - 1, Color(0.82, 0.88, 0.96, 0.9))


## Polígono regular centrado en `centro` (identidad visual de nodos, E2).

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
				forma = poligono(pos, radius + 2.0, 3)
			3:
				forma = poligono(pos, radius, 6)
			4:
				forma = poligono(pos, radius, 4, PI / 4.0)
			5:
				forma = poligono(pos, radius, 4)
			_:
				es_circulo = true

		if is_golden:
			var g_pulse: float = 0.5 + sin(Time.get_ticks_msec() * 0.007) * 0.3
			_r.draw_circle(pos, radius + 6.0, Color(1.0, 0.82, 0.0, g_pulse * 0.45), false, 2.5)
			_r.draw_circle(pos, radius + 11.0, Color(1.0, 0.82, 0.0, g_pulse * 0.2), false, 1.5)

		# Sector 0 Glitch Node: Anillos de energía en contrarrotación si es un nodo de secret_root
		if nid_str.begins_with("HexNode_") or nid_str == &"GenesisCore" or nid_str == &"RootBastion":
			var t_sec := Time.get_ticks_msec() * 0.001
			var rot1 := t_sec * 1.5
			var rot2 := -t_sec * 2.2
			var oct1 := poligono(pos, radius + 7.0, 8, rot1)
			var oct2 := poligono(pos, radius + 12.0, 8, rot2)
			oct1.append(oct1[0]); oct2.append(oct2[0])
			_r.draw_polyline(oct1, Color(1.0, 0.2, 0.4, 0.45), 1.2)
			_r.draw_polyline(oct2, Color(1.0, 0.7, 0.0, 0.30), 1.0)

		# Pre-cargar sprite Hi-Bit del nodo (o variante corrupta en Sector 0)
		var node_icon_tex: Texture2D = CosmeticCatalogClass.get_node_icon_texture(node_res, is_secret_sector)
		var is_genesis_core: bool = is_secret_sector and (nid_str == &"GenesisCore" or String(nid_str) == "GenesisCore")

		# Halo radial suave detrás del nodo (Dark-Glass Bloom)
		if glow_strength > 0.0:
			var g_tex: Texture2D = _r._get_glow_tex()
			if g_tex != null:
				var halo_sz: float = radius * 3.1
				_r._canvas.draw_texture_rect(g_tex, Rect2(pos - Vector2(halo_sz * 0.5, halo_sz * 0.5), Vector2(halo_sz, halo_sz)), false, Color(state_accent.r, state_accent.g, state_accent.b, glow_strength))

		var border_color: Color = state_accent
		if node_icon_tex != null:
			# Sombra isométrica sutil bajo el hardware + anillo táctico solo si interactivo
			_r._canvas.draw_circle(pos + Vector2(0.0, radius * 0.52), radius * 0.85, Color(0, 0, 0, 0.36))
			if glow_strength > 0.0:
				_r._canvas.draw_arc(pos, radius + 3.5, 0.0, TAU, 24, BrandClass.with_alpha(border_color, 0.55), 1.6)
			var hw_sz: float = radius * (3.0 if is_genesis_core else 2.5)
			var hw_pos: Vector2 = pos - Vector2(hw_sz * 0.5, hw_sz * 0.54)
			if is_secret_sector:
				hw_pos.x += sin(Time.get_ticks_msec() * 0.013 + pos.x * 0.1) * 1.1
			_r._canvas.draw_texture_rect(node_icon_tex, Rect2(hw_pos, Vector2(hw_sz, hw_sz)), false, Color.WHITE)
		else:
			# Fallback geométrico solo si no existe sprite PNG
			if es_circulo:
				_r.draw_circle(pos + Vector2(2, 3), radius, Color(0, 0, 0, 0.4))
				_r.draw_circle(pos, radius, node_color)
			else:
				var sombra: PackedVector2Array = PackedVector2Array()
				for p in forma:
					sombra.append(p + Vector2(2, 3))
				_r.draw_polygon(sombra, Color(0, 0, 0, 0.4))
				_r.draw_polygon(forma, node_color)

			if tipo == 0:
				_r.draw_circle(pos, radius, border_color, false, 2.2)
				_r.draw_circle(pos, radius - 5.0, BrandClass.with_alpha(border_color, 0.45), false, 1.2)
			elif es_circulo:
				_r.draw_circle(pos, radius, border_color, false, 2.2)
				_r.draw_circle(pos, radius - 4.0, BrandClass.with_alpha(border_color, 0.28), false, 1.0)
			else:
				var borde := forma.duplicate()
				borde.append(borde[0])
				_r.draw_polyline(borde, border_color, 2.2)

		if nid_str in alerted_nodes:
			var pulse: float = 0.5 + sin(Time.get_ticks_msec() * 0.008) * 0.3
			_r.draw_circle(pos, radius + 6.0, Color(1.0, 0.15, 0.0, pulse * 0.5), false, 3.0)
			_r.draw_circle(pos, radius + 10.0, Color(1.0, 0.15, 0.0, pulse * 0.25), false, 2.0)
			# Partículas de escaneo (4 puntos rotatorios)
			var scan_angle: float = Time.get_ticks_msec() * 0.003
			for i in range(4):
				var angle: float = scan_angle + (i * PI / 2.0)
				var particle_pos: Vector2 = pos + Vector2(cos(angle), sin(angle)) * (radius + 14.0)
				_r.draw_circle(particle_pos, 2.0, Color(1.0, 0.4, 0.0, pulse * 0.7))

		# T1: Flash de movimiento del atacante
		if nid_str == enemy_pos and _enemy_move_flash_time > 0:
			var elapsed: float = (Time.get_ticks_msec() / 1000.0) - _enemy_move_flash_time
			if elapsed < 0.3:
				var alpha: float = 1.0 - (elapsed / 0.3)
				_r.draw_circle(pos, radius + 8.0, Color(1.0, 1.0, 1.0, alpha * 0.6), false, 3.0)

		if nid_str == selected_neighbor and not game_over:
			var sel_pulse: float = 0.6 + sin(Time.get_ticks_msec() * 0.006) * 0.3
			# Dual-ring tactical cyber reticle
			_r.draw_circle(pos, radius + 7.0, Color(0.0, 0.95, 1.0, sel_pulse * 0.8), false, 2.5)
			_r.draw_circle(pos, radius + 3.5, Color(1.0, 0.85, 0.2, sel_pulse * 0.5), false, 1.5)
			# 4 corner framing brackets
			var b_offset: float = radius + 9.0
			var b_arm: float = 6.0
			var bracket_color: Color = Color(0.0, 0.95, 1.0, clampf(sel_pulse * 0.9, 0.0, 1.0))
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var corner: Vector2 = pos + Vector2(sx * b_offset, sy * b_offset)
					_r.draw_line(corner, corner + Vector2(-sx * b_arm, 0.0), bracket_color, 1.5)
					_r.draw_line(corner, corner + Vector2(0.0, -sy * b_arm), bracket_color, 1.5)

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
			var poly_outer := poligono(pos, 38.0, 8, time_sec * 0.35)
			var poly_inner := poligono(pos, 26.0, 8, -time_sec * 0.50)
			_r.draw_polyline(poly_outer, Color(1.0, 0.16, 0.42, 0.9), 2.2)
			_r.draw_polyline(poly_inner, Color(1.0, 0.78, 0.34, 0.85), 1.8)
			_r.draw_circle(pos, 16.0, Color(1.0, 0.16, 0.42, 0.45))

		var used_font_size: int = _r.font_size
		var label_y_offset: float = 0.0

		var prox_info: Dictionary = _node_proximity_cache.get(nid, {}) as Dictionary
		var has_close_horizontal_node: bool = bool(prox_info.get("close", false))
		var is_higher_x_than_close_node: bool = bool(prox_info.get("higher_x", false))

		if label_text.length() > 16 and has_close_horizontal_node:
			used_font_size = _r.tiny_font_size
			label_y_offset = -8.0 if is_higher_x_than_close_node else 6.0

		var text_w: float = _r._measure_text_w(label_text, used_font_size, label_text.length() * 8.0)
		var label_x: float = pos.x - text_w / 2.0
		var label_y: float = pos.y - radius - 8.0 + label_y_offset
		var box_h: float = 14.0 if used_font_size == _r.tiny_font_size else 18.0
		var box_top: float = (label_y - 10.0) if used_font_size == _r.tiny_font_size else (label_y - 14.0)
		_r.draw_rect(Rect2(label_x - 4, box_top, text_w + 8, box_h), label_bg_color)
		_r.draw_rect(Rect2(label_x - 4, box_top, text_w + 8, box_h), border_color, false, 1.0)
		_r.draw_string(Vector2(label_x, label_y), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, used_font_size, Color.WHITE)

		if defender_mode:
			if nid_str == brain_enemy_pos:
				_r.draw_string(Vector2(pos.x - 22, pos.y + radius + 16), "ATACANTE", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.tiny_font_size, Color(1.0, 0.3, 0.2))
			elif is_target:
				_r.draw_string(Vector2(pos.x - 18, pos.y + radius + 16), "NÚCLEO", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.tiny_font_size, BrandClass.ACCENT)
		else:
			if is_player and not is_moving:
				_r.draw_string(Vector2(pos.x - 8, pos.y + radius + 16), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.tiny_font_size, Color(0.0, 0.9, 1.0))
			elif is_target:
				_r.draw_string(Vector2(pos.x - 18, pos.y + radius + 16), "TARGET", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.tiny_font_size, BrandClass.DANGER)
			elif es_vecino and not game_over:
				_r.draw_string(Vector2(pos.x - 8, pos.y + radius + 16), "→", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.small_font_size, Color(0.3, 1.0, 0.4))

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
						_r._canvas.draw_texture_rect(hp_tex, Rect2(pos + Vector2(-radius - 14.0, -radius - 14.0), Vector2(26.0, 26.0)), false, Color.WHITE)
				_:
					scan_color = BrandClass.TEXT_DIM
			_r.draw_circle(pos, radius + 12.0, scan_color, false, 2.0)
			_r.draw_string(Vector2(pos.x + radius + 4, pos.y - radius + 2), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size, scan_color)

		# Persist exploit sprite indicator (Hacker mode)
		if active_persists.has(str(nid_str)):
			var pers_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("exploit_persist")
			if pers_tex != null:
				_r._canvas.draw_texture_rect(pers_tex, Rect2(pos + Vector2(-radius - 14.0, radius - 14.0), Vector2(28.0, 28.0)), false, Color.WHITE)

		# Waypoint indicator
		if waypoints.has(nid_str) or waypoints.has(String(nid_str)):
			if free_order_waypoints:
				var is_wp_done: bool = visited_waypoints.has(nid_str) or visited_waypoints.has(String(nid_str))
				if is_wp_done:
					_r.draw_string(Vector2(pos.x - radius - 16, pos.y + 5), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size, BrandClass.SUCCESS)
				else:
					_r.draw_circle(pos, radius + 5.0, BrandClass.WARNING, false, 1.8)
					_r.draw_string(Vector2(pos.x - radius - 16, pos.y + 5), "◇", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size + 1, BrandClass.WARNING)
			else:
				var wp_idx: int = waypoints.find(nid_str)
				if wp_idx == -1:
					wp_idx = waypoints.find(String(nid_str))
				if wp_idx >= current_waypoint_idx:
					var wp_color: Color = BrandClass.WARNING if wp_idx == current_waypoint_idx else Color(0.6, 0.55, 0.3, 0.7)
					var wp_symbol: String = "◇" if wp_idx == current_waypoint_idx else "○"
					_r.draw_circle(pos, radius + 5.0, wp_color, false, 1.6)
					_r.draw_string(Vector2(pos.x - radius - 16, pos.y + 5), wp_symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size + 1, wp_color)

		# Firewalled node indicator (TAREA: Defensa estratégica)
		if node_firewalls.has(nid_str):
			var shield_color: Color = Color(0.1, 0.6, 1.0, 0.9)
			var shield_radius: float = radius + 10.0
			var pulse: float = 0.5 + sin(Time.get_ticks_msec() * 0.004) * 0.2
			_r.draw_circle(pos, shield_radius + 4.0, Color(0.0, 0.5, 1.0, pulse * 0.25), false, 3.0)
			_r.draw_circle(pos, shield_radius, shield_color, false, 2.2)
			var fw_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("defense_shield")
			if fw_tex != null:
				_r._canvas.draw_texture_rect(fw_tex, Rect2(pos + Vector2(radius - 12.0, -radius - 12.0), Vector2(32.0, 32.0)), false, Color.WHITE)
			else:
				_r.draw_string(Vector2(pos.x - 7, pos.y + 5), "FW", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2, Color(0.3, 0.8, 1.0))

		# Quarantined node indicator (Fase 2 Blue Team)
		if quarantined_nodes.has(nid_str):
			var q_color: Color = Color(1.0, 0.7, 0.0, 0.9)
			var q_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("defense_quarantine")
			if q_tex != null:
				_r._canvas.draw_texture_rect(q_tex, Rect2(pos - Vector2(20.0, 20.0), Vector2(40.0, 40.0)), false, Color(1.0, 1.0, 1.0, 0.92))
			else:
				_r.draw_rect(Rect2(pos.x - radius - 6.0, pos.y - radius - 6.0, (radius + 6.0) * 2.0, (radius + 6.0) * 2.0), q_color, false, 2.0)
			_r.draw_string(Vector2(pos.x - 16, pos.y + radius + 24), "AISLADO", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 4, q_color)
		elif defender_mode and quarantine_mode_active and not game_over:
			if nid_str != enemy_start_node and nid_str != enemy_target_node:
				var q_pulse: float = 0.5 + sin(Time.get_ticks_msec() * 0.006) * 0.3
				_r.draw_circle(pos, radius + 8.0, Color(1.0, 0.75, 0.0, q_pulse * 0.5), false, 2.0)
				_r.draw_circle(pos, radius + 13.0, Color(1.0, 0.75, 0.0, q_pulse * 0.25), false, 1.0)
				_r.draw_string(Vector2(pos.x - 6, pos.y - radius - 4), "☣", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 1, Color(1.0, 0.85, 0.2))

		# Bonus node marker (Shamir Shard sprite)
		if nid_str in bonus_nodes:
			var shamir_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("shard_shamir")
			var b_pos: Vector2 = pos + Vector2(radius + 8.0, -radius * 0.45)
			if shamir_tex != null:
				var st_col: Color = Color(0.5, 0.5, 0.5, 0.45) if nid_str in bonus_visitados else Color.WHITE
				_r._canvas.draw_texture_rect(shamir_tex, Rect2(b_pos - Vector2(14.0, 14.0), Vector2(28.0, 28.0)), false, st_col)
			else:
				var bonus_color: Color = BrandClass.TEXT_DIM if nid_str in bonus_visitados else BrandClass.WARNING
				_r.draw_polygon(poligono(pos + Vector2(-(radius + 12.0), -(radius + 12.0)), 6.0, 4), bonus_color)

	# Token visual del jugador interpolado (Hi-Bit Player Node con flotación suave) — omitido en modo defensor
	if not defender_mode:
		var ppos: Vector2 = player_visual_pos if player_visual_pos != Vector2.ZERO else (node_positions.get(player_pos, Vector2.ZERO) as Vector2)
		if ppos != Vector2.ZERO and not game_over and player_pos != &"":
			var t_p: float = Time.get_ticks_msec() * 0.001
			var pulse: float = 0.6 + sin(t_p * 7.0) * 0.25
			var loadout_col: Color = active_loadout.get("color", Color(0.0, 0.95, 1.0)) as Color
			var g_tex: Texture2D = _r._get_glow_tex()
			if g_tex != null:
				var g_sz: float = node_radius * 2.8
				_r._canvas.draw_texture_rect(g_tex, Rect2(ppos - Vector2(g_sz * 0.5, g_sz * 0.5), Vector2(g_sz, g_sz)), false, Color(loadout_col.r, loadout_col.g, loadout_col.b, 0.55 if is_moving else 0.40))
			var ring_r: float = (node_radius + 7.0) if is_moving else (node_radius + 5.0)
			var ring_alpha: float = 0.9 if is_moving else (pulse * 0.65)
			_r.draw_circle(ppos, ring_r, Color(loadout_col.r, loadout_col.g, loadout_col.b, ring_alpha), false, 2.4 if is_moving else 1.8)
			var skin_path: String = str(active_loadout.get("skin_icon_path", ""))
			var skin_tex: Texture2D = CosmeticCatalogClass.get_sprite_texture(skin_path) if skin_path != "" else null
			if skin_tex != null:
				var sk_sz: float = (node_radius * 2.35) if is_moving else (node_radius * 2.15)
				var bob: float = sin(t_p * 3.5) * 2.5
				var sk_pos: Vector2 = ppos - Vector2(sk_sz * 0.5, sk_sz * 0.5) + Vector2(0.0, (-9.0 if is_moving else -6.0) + bob)
				_r._canvas.draw_texture_rect(skin_tex, Rect2(sk_pos, Vector2(sk_sz, sk_sz)), false, Color.WHITE)
			else:
				_r.draw_circle(ppos, 8.0 if is_moving else 7.0, Color(loadout_col.r, loadout_col.g, loadout_col.b, 0.95))
				_r.draw_circle(ppos, 4.0 if is_moving else 3.5, Color.WHITE)
			if is_moving:
				_r.draw_string(Vector2(ppos.x - 8, ppos.y + node_radius + 16), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.tiny_font_size, loadout_col)
	else:
		# En modo defensor, dibujamos el sprite del atacante hostil en su posición actual o interpolada
		var epos: Vector2 = player_visual_pos if player_visual_pos != Vector2.ZERO else (node_positions.get(brain_enemy_pos, Vector2.ZERO) as Vector2)
		if epos != Vector2.ZERO and not game_over and brain_enemy_pos != &"":
			var e_pulse: float = 0.6 + sin(Time.get_ticks_msec() * 0.008) * 0.3
			_r.draw_circle(epos, node_radius + 6.0, Color(1.0, 0.2, 0.1, e_pulse * 0.7), false, 2.5)
			_r.draw_circle(epos, node_radius + 10.0, Color(1.0, 0.2, 0.1, e_pulse * 0.3), false, 1.5)
			var atk_tex: Texture2D = CosmeticCatalogClass.get_tactical_texture("attacker_intruder")
			if atk_tex != null:
				var atk_sz: float = node_radius * 2.35
				_r._canvas.draw_texture_rect(atk_tex, Rect2(epos - Vector2(atk_sz * 0.5, atk_sz * 0.62), Vector2(atk_sz, atk_sz)), false, Color.WHITE)
			else:
				_r.draw_circle(epos, 6.0, Color(1.0, 0.2, 0.1, 0.95))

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
			_r._canvas.draw_circle(pos, node_radius + 4.0, BrandClass.with_alpha(color, 0.28), false, 1.8)
			_r._canvas.draw_texture_rect(p_tex, Rect2(pos - Vector2(p_sz * 0.5, p_sz * 0.6), Vector2(p_sz, p_sz)), false, Color.WHITE)
		else:
			var s: float = 10.0
			_r.draw_rect(Rect2(pos.x - s, pos.y - s, s * 2, s * 2), color)
			_r.draw_rect(Rect2(pos.x - s, pos.y - s, s * 2, s * 2), Color(1.0, 0.9, 0.0, 0.9) if active else Color(1.0, 0.7, 0.2, 0.5), false, 2.0)
		var p_text: String = "P%d" % p["id"]
		var tw: float = _r.font.get_string_size(p_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.tiny_font_size).x
		_r.draw_rect(Rect2(pos.x + node_radius * 0.6, pos.y - node_radius - 6.0, tw + 6, 14), Color(0.1, 0.02, 0.0, 0.9))
		_r.draw_string(pos + Vector2(node_radius * 0.6 + 3.0, -node_radius + 4.0), p_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.tiny_font_size, color)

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
		_r.draw_polyline(pts, Color(0.1, 1.0, 0.45, 0.24 * pulse), 10.0)
		_r.draw_polyline(pts, Color(0.2, 1.0, 0.55, 0.55 * pulse), 5.0)
		_r.draw_polyline(pts, Color(0.4, 1.0, 0.65, 0.95 * a), 2.5)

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
		_r.draw_circle(travel_pos, 4.0, Color(0.1, 1.0, 0.45, 0.3 * pulse))
		_r.draw_circle(travel_pos, 2.0, Color(0.8, 1.0, 0.9, 0.95))
		_r.draw_line(chev_left, chev_tip, Color(0.35, 1.0, 0.65, 0.9), 2.0)
		_r.draw_line(chev_right, chev_tip, Color(0.35, 1.0, 0.65, 0.9), 2.0)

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
		_r.draw_circle(pos, node_radius + 9.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.22 * pulse))
		_r.draw_circle(pos, node_radius + 9.0, ring_col, false, 2.0)
		_r.draw_circle(pos, node_radius + 13.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.3 * pulse), false, 1.2)

		var step_str := str(i + 1)
		var badge_pos := pos + Vector2(node_radius + 7.0, -node_radius - 5.0)
		_r.draw_circle(badge_pos, 9.0, Color(0.04, 0.15, 0.08, 0.92))
		_r.draw_circle(badge_pos, 9.0, Color(0.22, 1.0, 0.53, 0.85), false, 1.2)
		var num_w: float = _r._measure_text_w(step_str, _r.tiny_font_size, 7.0)
		_r.draw_string(Vector2(badge_pos.x - num_w * 0.5, badge_pos.y + 4.0), step_str, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.tiny_font_size, Color(0.85, 1.0, 0.9))
