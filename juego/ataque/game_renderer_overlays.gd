class_name GameRendererOverlays extends RefCounted
## Sub-renderer de paneles y overlays tácticos: ficha de nodo, resaltados/retículos
## de tutorial, texto de tutorial y preview predictivo de aristas.
## Recibe referencia al facade `GameRenderer` como `RefCounted` para evitar
## preloads circulares en Godot 4.

const BrandClass = preload("res://juego/ui/brand.gd")

var _r: RefCounted


func _init(p_renderer: RefCounted) -> void:
	_r = p_renderer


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

	_r.draw_rect(panel_rect, Color(0.04, 0.05, 0.09, 0.94))
	_r.draw_rect(panel_rect, BrandClass.PANEL_BORDER, false, 1.0)
	_r.draw_line(Vector2(panel_x, panel_y), Vector2(panel_x + panel_w, panel_y), BrandClass.SUCCESS, 2.0)

	var px: float = panel_x + 12.0
	var py: float = panel_y + 18.0
	var line_h: float = 17.0

	var display_title: String = _r.resolve_node_display_name(selected_neighbor, node_cache)
	_r.draw_string(Vector2(px, py), display_title, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size, BrandClass.SUCCESS)

	var id_str := str(selected_neighbor)
	var title_w: float = _r.font.get_string_size(display_title, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size).x if _r.font else 80.0
	var id_tag: String = "#%s" % id_str
	var tag_sz: float = _r.font.get_string_size(id_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 4).x if _r.font else 40.0

	var is_redundant: bool = id_str.to_lower() == display_title.to_lower() or (title_w + tag_sz > panel_w - 24.0)
	if not is_redundant:
		_r.draw_string(Vector2(panel_x + panel_w - tag_sz - 12.0, py), id_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 4, BrandClass.TEXT_DIM)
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
	_r.draw_string(Vector2(px, py), "Coste de Salto:", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, BrandClass.TEXT_DIM)
	_r.draw_string(Vector2(px + 120, py), "%.1f" % edge_cost, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2, Color.WHITE)
	py += line_h

	# Alerta IDS
	var detect: float = meta.get("detection_chance", 0.0)
	var det_label: String = "%.0f%%" % (detect * 100.0)
	var det_color: Color = Color(0.0, 1.0, 0.5) if detect <= 0.0 else (Color(1.0, 0.8, 0.0) if detect < 0.3 else BrandClass.DANGER)
	_r.draw_string(Vector2(px, py), "Alerta IDS:", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, BrandClass.TEXT_DIM)
	_r.draw_string(Vector2(px + 120, py), det_label, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2, det_color)
	py += line_h

	if meta.has("label"):
		_r.draw_string(Vector2(px, py), str(meta["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, Color(0.6, 0.65, 0.75))
		py += line_h

	if meta.get("has_firewall", false):
		_r.draw_rect(Rect2(px - 2, py - 10, 70, 14), Color(0.0, 0.5, 0.8, 0.3))
		_r.draw_string(Vector2(px, py), "FIREWALL", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2, Color(0.0, 0.8, 1.0))
		py += line_h

	if meta.get("security_spawn", false):
		_r.draw_rect(Rect2(px - 2, py - 10, 100, 14), Color(0.8, 0.3, 0.0, 0.3))
		_r.draw_string(Vector2(px, py), "SPAWN SEGURIDAD", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2, Color(1.0, 0.5, 0.0))
		py += line_h

	# En Sector 0: segunda tarjeta compacta con la TRÍADA GENESIS (Artboard 03)
	if is_secret:
		var triad_y: float = panel_y + panel_h + 10.0
		var triad_h: float = 84.0
		var triad_rect := Rect2(panel_x, triad_y, panel_w, triad_h)
		_r.draw_rect(triad_rect, Color(0.04, 0.04, 0.08, 0.95))
		_r.draw_rect(triad_rect, BrandClass.PANEL_BORDER, false, 1.0)
		_r.draw_line(Vector2(panel_x, triad_y), Vector2(panel_x + panel_w, triad_y), BrandClass.WORLD_SECRET, 2.0)

		var ty: float = triad_y + 16.0
		_r.draw_string(Vector2(px, ty), "TRÍADA GENESIS", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, BrandClass.WORLD_SECRET)
		ty += 18.0
		_r.draw_string(Vector2(px, ty), "● DAEMON: EXFIL", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 4, Color("#bf5af2"))
		_r.draw_string(Vector2(panel_x + panel_w - 70.0, ty), "ACTIVO", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 4, BrandClass.TEXT_DIM)
		ty += 16.0
		_r.draw_string(Vector2(px, ty), "● DAEMON: FUZZ", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 4, Color("#39ff88"))
		_r.draw_string(Vector2(panel_x + panel_w - 70.0, ty), "PIVOT", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 4, BrandClass.TEXT_DIM)
		ty += 16.0
		_r.draw_string(Vector2(px, ty), "● DAEMON: CORDON", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 4, Color("#00d2ff"))
		_r.draw_string(Vector2(panel_x + panel_w - 70.0, ty), "ARMADO", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 4, BrandClass.TEXT_DIM)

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
		_r.draw_circle(pos, r, Color(color.r, color.g, color.b, 0.18))
		_r.draw_circle(pos, r, color, false, 3.0)
		var ring_r: float = r + 4.0 + sin(t * 1.4) * 3.0
		_r.draw_circle(pos, ring_r, Color(color.r, color.g, color.b, pulse * 0.5), false, 2.0)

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
				_r.draw_line(from_pos, tip, Color(0.3, 1.0, 0.6, alpha), 3.0, true)
				_r.draw_polygon(PackedVector2Array([tip, base + perp, base - perp]), Color(0.3, 1.0, 0.6, alpha))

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
		_r.draw_line(from_pos, to_pos, color, 5.0, true)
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
		max_w = maxf(max_w, _r.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.small_font_size).x)
	var plate_h: float = lines.size() * 16.0 + 10.0
	_r.draw_rect(Rect2(14, 80 - _r.small_font_size + 2, max_w + 16, plate_h), BrandClass.PANEL)
	_r.draw_rect(Rect2(14, 80 - _r.small_font_size + 2, max_w + 16, plate_h), BrandClass.accent_dim(0.25), false, 1.0)
	var py: float = 80.0
	for line in lines:
		_r.draw_string(Vector2(20, py), line, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.small_font_size, BrandClass.WARNING)
		py += 16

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
				var badge_w: float = _r.font.get_string_size(preview_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3).x + 16.0
				var badge_rect := Rect2(mid.x - badge_w / 2.0, mid.y - 14.0, badge_w, 22.0)
				_r.draw_rect(badge_rect, Color(0.12, 0.04, 0.02, 0.92))
				_r.draw_rect(badge_rect, Color(1.0, 0.4, 0.2, 0.9), false, 1.2)
				_r.draw_string(Vector2(badge_rect.position.x + 8.0, badge_rect.position.y + 15.0), preview_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, Color(1.0, 0.7, 0.4))


## Dibuja un retículo animado con halo pulsante y flecha direccional en coordenadas de topología

func _draw_target_reticle_and_arrow(pos: Vector2, label: String, sub_label: String, color: Color) -> void:
	var t: float = Time.get_ticks_msec() * 0.006
	var pulse: float = 0.55 + sin(t) * 0.35
	var r_outer: float = 34.0 + sin(t * 1.5) * 4.0
	var r_inner: float = 24.0

	# Anillos concéntricos
	_r.draw_circle(pos, r_outer, Color(color.r, color.g, color.b, pulse * 0.25), false, 2.0)
	_r.draw_circle(pos, r_inner, Color(color.r, color.g, color.b, pulse * 0.55), false, 2.5)

	# Brackets en 4 esquinas
	var b_sz: float = 28.0
	var b_arm: float = 8.0
	var b_col := Color(color.r, color.g, color.b, pulse * 0.9)
	_r.draw_line(pos + Vector2(-b_sz, -b_sz), pos + Vector2(-b_sz + b_arm, -b_sz), b_col, 2.0)
	_r.draw_line(pos + Vector2(-b_sz, -b_sz), pos + Vector2(-b_sz, -b_sz + b_arm), b_col, 2.0)
	_r.draw_line(pos + Vector2(b_sz, -b_sz), pos + Vector2(b_sz - b_arm, -b_sz), b_col, 2.0)
	_r.draw_line(pos + Vector2(b_sz, -b_sz), pos + Vector2(b_sz, -b_sz + b_arm), b_col, 2.0)
	_r.draw_line(pos + Vector2(-b_sz, b_sz), pos + Vector2(-b_sz + b_arm, b_sz), b_col, 2.0)
	_r.draw_line(pos + Vector2(-b_sz, b_sz), pos + Vector2(-b_sz, b_sz - b_arm), b_col, 2.0)
	_r.draw_line(pos + Vector2(b_sz, b_sz), pos + Vector2(b_sz - b_arm, b_sz), b_col, 2.0)
	_r.draw_line(pos + Vector2(b_sz, b_sz), pos + Vector2(b_sz, b_sz - b_arm), b_col, 2.0)

	# Flecha animada oscilante apuntando hacia abajo
	var bob: float = sin(t * 2.0) * 6.0
	var tip: Vector2 = pos + Vector2(0.0, -32.0 + bob)
	var base_l: Vector2 = pos + Vector2(-12.0, -48.0 + bob)
	var base_r: Vector2 = pos + Vector2(12.0, -48.0 + bob)
	_r.draw_polygon(PackedVector2Array([tip, base_l, base_r]), Color(color.r, color.g, color.b, pulse * 0.95))

	# Badge con texto ajustado dinámicamente al ancho real
	var l_sz: Vector2 = _r.font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var s_sz: Vector2 = _r.font.get_string_size(sub_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
	var badge_w: float = maxf(96.0, maxf(l_sz.x, s_sz.x) + 20.0)
	var badge_h: float = 30.0
	var badge_pos: Vector2 = pos + Vector2(-badge_w / 2.0, -80.0 + bob)
	_r.draw_rect(Rect2(badge_pos, Vector2(badge_w, badge_h)), Color(0.03, 0.05, 0.1, 0.92))
	_r.draw_rect(Rect2(badge_pos, Vector2(badge_w, badge_h)), Color(color.r, color.g, color.b, pulse * 0.8), false, 1.5)

	_r.draw_string(Vector2(pos.x - l_sz.x / 2.0, badge_pos.y + 13.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	_r.draw_string(Vector2(pos.x - s_sz.x / 2.0, badge_pos.y + 25.0), sub_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, color)
