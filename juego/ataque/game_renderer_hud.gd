class_name GameRendererHud extends RefCounted
## Sub-renderer de HUD, barras, chips, pills, dock táctico y menú contextual.
## Recibe referencia al facade `GameRenderer` como `RefCounted` para evitar
## preloads circulares en Godot 4.

const BrandClass = preload("res://juego/ui/brand.gd")

var _r: RefCounted


func _init(p_renderer: RefCounted) -> void:
	_r = p_renderer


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



func draw_sub_header_ribbon(vp_size: Vector2, text: String, is_secret: bool = false) -> void:
	var rib_y := 48.0
	var rib_h := 28.0
	var rib_rect := Rect2(0, rib_y, vp_size.x, rib_h)
	_r.draw_rect(rib_rect, Color(0.05, 0.05, 0.09, 0.94))
	_r.draw_rect(rib_rect, Color(0.16, 0.18, 0.29, 0.8), false, 1.0)

	var draw_text := text
	var tag := "[STATUS]: "
	var tag_col: Color = BrandClass.ACCENT
	if is_secret:
		tag = "[TCP_SEQ_GHOST // ARCHITECT-0]: "
		tag_col = BrandClass.WORLD_SECRET
		if draw_text == "":
			draw_text = "Infiltración en espacio de memoria del kernel. Bypass o desvío requerido."

	var tag_sz: Vector2 = _r.font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3)
	_r.draw_string(Vector2(20.0, rib_y + 19.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, tag_col)
	_r.draw_string(Vector2(20.0 + tag_sz.x, rib_y + 19.0), draw_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, BrandClass.TEXT)

func _draw_numeric_chip(pos: Vector2, label: String, val_text: String, val_color: Color) -> float:
	var lbl_w: float = _r._measure_text_w(label, _r.font_size - 4, 50.0)
	var val_w: float = _r._measure_text_w(val_text, _r.font_size - 2, 40.0)
	var chip_w := lbl_w + val_w + 20.0
	var chip_rect := Rect2(pos.x, pos.y, chip_w, 32.0)
	_r.draw_rect(chip_rect, Color(1.0, 1.0, 1.0, 0.03))
	_r.draw_rect(chip_rect, BrandClass.PANEL_BORDER, false, 1.0)
	_r.draw_string(Vector2(pos.x + 8.0, pos.y + 20.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 4, BrandClass.TEXT_DIM)
	_r.draw_string(Vector2(pos.x + 8.0 + lbl_w + 6.0, pos.y + 20.0), val_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2, val_color)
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
	_r.draw_rect(Rect2(0, 0, vp_size.x, bar_h), BrandClass.PANEL_SOLID)
	_r.draw_rect(Rect2(0, bar_h - 1.5, vp_size.x, 1.5), theme_col)

	# 1. Left Cluster (x = 16.0, max width = 220.0)
	# Line 1 (y = 20): Level Title
	var title_font_size: int = int(_r.font_size) + 1
	var title_w: float = _r.font.get_string_size(titulo_nivel, HORIZONTAL_ALIGNMENT_LEFT, -1, title_font_size).x if _r.font else 120.0
	if title_w > 220.0:
		title_font_size = maxi(8, _r.font_size - 2)
	_r.draw_string(Vector2(16.0, 20.0), titulo_nivel, HORIZONTAL_ALIGNMENT_LEFT, 220.0, title_font_size, theme_col)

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
	_r.draw_string(Vector2(16.0, 38.0), sub_text, HORIZONTAL_ALIGNMENT_LEFT, 220.0, _r.font_size - 3, sub_col)

	# Divisor at x = 244.0 (stack_end_x = 236.0)
	_r.draw_line(Vector2(244.0, 10.0), Vector2(244.0, 42.0), BrandClass.PANEL_BORDER, 1.0)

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
	var top_perks := get_top_perk_rects(vp_size, perk_mode, false, false, _r.font, _r.font_size, hacker_state, extra_hud_data)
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
	var pos_lbl_w: float = _r.font.get_string_size(pos_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3).x if _r.font else 30.0
	var pos_val_w: float = _r.font.get_string_size(pos_display, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3).x if _r.font else 60.0
	var pos_total_w: float = pos_lbl_w + pos_val_w

	_r.draw_string(Vector2(vp_size.x - 16.0 - pos_total_w, 20.0), pos_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, BrandClass.TEXT_DIM)
	_r.draw_string(Vector2(vp_size.x - 16.0 - pos_total_w + pos_lbl_w, 20.0), pos_display, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, Color.WHITE)

	var meta_lbl := "META: "
	var meta_lbl_w: float = _r.font.get_string_size(meta_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2).x if _r.font else 40.0
	var meta_val_w: float = _r.font.get_string_size(target_display, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2).x if _r.font else 70.0
	var meta_total_w: float = meta_lbl_w + meta_val_w

	_r.draw_string(Vector2(vp_size.x - 16.0 - meta_total_w, 38.0), meta_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2, BrandClass.TEXT_DIM)
	_r.draw_string(Vector2(vp_size.x - 16.0 - meta_total_w + meta_lbl_w, 38.0), target_display, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2, Color("#ff4757"))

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
	_r.draw_rect(Rect2(0, 0, vp_size.x, bar_h), BrandClass.PANEL_SOLID)
	_r.draw_rect(Rect2(0, bar_h - 1.5, vp_size.x, 1.5), theme_col)

	# 1. Left Cluster (x = 16.0, max width = 220.0)
	var title_str := "Defensa Perimetral"
	var def_title_font_size: int = int(_r.font_size) + 1
	var def_title_w: float = _r.font.get_string_size(title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, def_title_font_size).x if _r.font else 120.0
	if def_title_w > 220.0:
		def_title_font_size = maxi(8, _r.font_size - 2)
	_r.draw_string(Vector2(16.0, 20.0), title_str, HORIZONTAL_ALIGNMENT_LEFT, 220.0, def_title_font_size, theme_col)

	var def_par_t: int = int(extra_hud_data.get("par_turnos", 0))
	var def_live_stars: int = int(extra_hud_data.get("live_stars", 3))
	var def_pace_stars: String = ""
	for si in range(3):
		def_pace_stars += "★" if si < def_live_stars else "☆"
	var sub_str := ("T%d/%d · %s" % [turn, def_par_t, def_pace_stars]) if def_par_t > 0 else ("T%d · %s" % [turn, def_pace_stars])
	var def_sub_col: Color = Color(1.0, 0.85, 0.25) if def_live_stars == 3 else (BrandClass.TEXT_DIM if def_live_stars == 2 else BrandClass.WARNING)
	_r.draw_string(Vector2(16.0, 38.0), sub_str, HORIZONTAL_ALIGNMENT_LEFT, 220.0, _r.font_size - 3, def_sub_col)

	# Divisor at x = 244.0 (stack_end_x = 236.0)
	_r.draw_line(Vector2(244.0, 10.0), Vector2(244.0, 42.0), BrandClass.PANEL_BORDER, 1.0)

	# Pure Numeric Chips (NO progress bars!) starting at x = 252.0
	var chip_x: float = 252.0
	var blocks_avail := maxi(0, blocks_per_turn - blocks_placed)
	var pips_str := "%d/%d" % [blocks_avail, blocks_per_turn]

	var w1 := _draw_numeric_chip(Vector2(chip_x, 10.0), "BLOQ", pips_str, BrandClass.SUCCESS if blocks_avail > 0 else BrandClass.DANGER)
	_draw_numeric_chip(Vector2(chip_x + w1 + 8.0, 10.0), "EDR", "%.0f%%" % forensics_trace, Color("#00d2ff"))

	# 2. Center Cluster: ALL Perks / Tools in Top Bar
	var top_perks := get_top_perk_rects(vp_size, "defender", fog_of_war, telemetry_intercepted, _r.font, _r.font_size, {}, extra_hud_data)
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
	var intruso_lbl_w: float = _r.font.get_string_size(intruso_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3).x if _r.font else 45.0
	var intruso_val_w: float = _r.font.get_string_size(enemy_display, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3).x if _r.font else 70.0
	var intruso_total_w := minf(right_max_w, intruso_lbl_w + intruso_val_w)
	var intruso_x := maxf(right_min_x, vp_size.x - 16.0 - intruso_total_w)
	var intruso_val_max_w := maxf(40.0, (vp_size.x - 16.0) - (intruso_x + intruso_lbl_w))

	_r.draw_string(Vector2(intruso_x, 20.0), intruso_lbl, HORIZONTAL_ALIGNMENT_LEFT, intruso_lbl_w, _r.font_size - 3, BrandClass.TEXT_DIM)
	_r.draw_string(Vector2(intruso_x + intruso_lbl_w, 20.0), enemy_display, HORIZONTAL_ALIGNMENT_LEFT, intruso_val_max_w, _r.font_size - 3, Color(1.0, 0.35, 0.25))

	var nucleo_lbl := "NÚCLEO: "
	var nucleo_lbl_w: float = _r.font.get_string_size(nucleo_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2).x if _r.font else 45.0
	var nucleo_val_w: float = _r.font.get_string_size(target_display, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2).x if _r.font else 70.0
	var nucleo_total_w := minf(right_max_w, nucleo_lbl_w + nucleo_val_w)
	var nucleo_x := maxf(right_min_x, vp_size.x - 16.0 - nucleo_total_w)
	var nucleo_val_max_w := maxf(40.0, (vp_size.x - 16.0) - (nucleo_x + nucleo_lbl_w))

	_r.draw_string(Vector2(nucleo_x, 38.0), nucleo_lbl, HORIZONTAL_ALIGNMENT_LEFT, nucleo_lbl_w, _r.font_size - 2, BrandClass.TEXT_DIM)
	_r.draw_string(Vector2(nucleo_x + nucleo_lbl_w, 38.0), target_display, HORIZONTAL_ALIGNMENT_LEFT, nucleo_val_max_w, _r.font_size - 2, Color(0.0, 0.82, 1.0))

func _draw_hud_pill(pos: Vector2, text: String, active: bool, color: Color, pulse: bool = false, forced_w: float = -1.0) -> void:
	var t_w: float = float(_r._measure_text_w(text, int(_r.font_size) - 3, 70.0))
	var pill_h := 36.0  # Altura cómoda >= 36px para touch y mouse
	var pill_w: float = forced_w if forced_w > 0.0 else (t_w + 20.0)
	var pill_rect := Rect2(pos.x, pos.y, pill_w, pill_h)

	var bg_col := BrandClass.with_alpha(color, 0.25 if active else 0.08)
	var border_col := BrandClass.with_alpha(color, 0.85 if active else 0.3)
	if active and pulse:
		var p_wave := 0.6 + sin(Time.get_ticks_msec() * 0.008) * 0.35
		border_col = BrandClass.with_alpha(color, p_wave)
		_r.draw_rect(Rect2(pos.x - 2, pos.y - 2, pill_w + 4.0, pill_h + 4.0), BrandClass.with_alpha(color, p_wave * 0.25), false, 1.5)

	_r.draw_rect(pill_rect, bg_col)
	_r.draw_rect(pill_rect, border_col, false, 1.2)
	var tx_x := pos.x + maxf(4.0, (pill_w - t_w) * 0.5)
	_r.draw_string(Vector2(tx_x, pos.y + 23.0), text, HORIZONTAL_ALIGNMENT_LEFT, maxf(16.0, pill_w - 6.0), _r.font_size - 3, color if active else BrandClass.TEXT_DIM)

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

func draw_tactical_action_dock(d: Dictionary) -> void:
	var vp_size: Vector2 = d.get("vp_size", Vector2(1280, 720))
	var bar_h: float = 44.0
	var bar_y: float = vp_size.y - bar_h

	# Fondo del dock táctico
	_r.draw_rect(Rect2(0, bar_y, vp_size.x, bar_h), BrandClass.PANEL_SOLID)
	_r.draw_rect(Rect2(0, bar_y, vp_size.x, 1.5), BrandClass.PANEL_BORDER)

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
			var measured_txt_w: float = _r.font.get_string_size(m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 1).x if _r.font else 160.0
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

	var msg_fs: int = _r.font_size - 3
	var tag_w: float = _r.font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, msg_fs).x if _r.font else 90.0
	var right_boundary := (confirm_btn_x - 20.0) if has_confirm_btn else (vp_size.x - 305.0)
	var max_msg_w := maxf(60.0, right_boundary - (16.0 + tag_w))
	var fitted_msg: String = _r._truncate_text_to_width(msg_text, max_msg_w, msg_fs)
	_r.draw_string(Vector2(16.0, bar_y + 26.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, msg_fs, tag_col)
	_r.draw_string(Vector2(16.0 + tag_w, bar_y + 26.0), fitted_msg, HORIZONTAL_ALIGNMENT_LEFT, max_msg_w, msg_fs, BrandClass.TEXT)

	# 2. Center: Prominent green confirm move button when selected_neighbor != &"" in Attacker/Hacker
	if has_confirm_btn:
		var m_btn := Rect2(confirm_btn_x, bar_y + 5.0, confirm_btn_w, 34.0)
		var pulse := 0.7 + sin(Time.get_ticks_msec() * 0.008) * 0.3
		_r.draw_rect(m_btn, Color(0.0, 0.25, 0.15, 0.95))
		_r.draw_rect(m_btn, Color(0.22, 1.0, 0.53, pulse), false, 1.5)
		var m_sz: Vector2 = _r.font.get_string_size(m_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, _r.font_size - 2) if _r.font else Vector2(120.0, 14.0)
		_r.draw_string(Vector2(m_btn.position.x + (m_btn.size.x - m_sz.x) * 0.5, bar_y + 23.0), m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2, Color.WHITE)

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
	_r.draw_rect(rect, bg_col)
	_r.draw_rect(rect, border_col, false, 1.5 if active else 1.0)
	var t_sz: Vector2 = _r.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3) if _r.font else Vector2(20.0, 12.0)
	var t_pos := Vector2(rect.position.x + (rect.size.x - t_sz.x) * 0.5, rect.position.y + rect.size.y * 0.68)
	_r.draw_string(t_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, color if active else BrandClass.TEXT_DIM)

func draw_defender_contextual_menu(vp_size: Vector2, context_node: StringName, node_positions: Dictionary, pan: Vector2, zoom: float) -> void:
	if context_node == &"" or not node_positions.has(context_node):
		return
	var npos: Vector2 = node_positions[context_node] as Vector2
	var screen_pos: Vector2 = npos * zoom + pan

	var pill_w: float = 270.0
	var pill_h: float = 46.0
	var menu_rect := Rect2(screen_pos.x - pill_w / 2.0, screen_pos.y - 60.0, pill_w, pill_h)

	# Fondo translúcido sci-fi
	_r.draw_rect(menu_rect, Color(0.02, 0.04, 0.09, 0.94))
	_r.draw_rect(menu_rect, Color(0.2, 0.7, 1.0, 0.85), false, 1.5)

	# Botón 1: FIREWALL
	var btn_fw := Rect2(menu_rect.position.x + 8.0, menu_rect.position.y + 5.0, 105.0, 36.0)
	_r.draw_rect(btn_fw, Color(0.1, 0.3, 0.6, 0.6))
	_r.draw_rect(btn_fw, Color(0.2, 0.7, 1.0, 0.9), false, 1.2)
	_r.draw_string(Vector2(btn_fw.position.x + 10.0, btn_fw.position.y + 23.0), "[2] FIREWALL", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, Color.WHITE)

	# Botón 2: CUARENTENA
	var btn_q := Rect2(menu_rect.position.x + 120.0, menu_rect.position.y + 5.0, 110.0, 36.0)
	_r.draw_rect(btn_q, Color(0.5, 0.35, 0.05, 0.6))
	_r.draw_rect(btn_q, Color(1.0, 0.75, 0.0, 0.9), false, 1.2)
	_r.draw_string(Vector2(btn_q.position.x + 8.0, btn_q.position.y + 23.0), "[3] CUARENTENA", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 3, Color.WHITE)

	# Botón 3: CERRAR
	var btn_close := Rect2(menu_rect.position.x + 236.0, menu_rect.position.y + 5.0, 26.0, 36.0)
	_r.draw_rect(btn_close, Color(0.3, 0.1, 0.1, 0.5))
	_r.draw_rect(btn_close, Color(1.0, 0.3, 0.3, 0.8), false, 1.0)
	_r.draw_string(Vector2(btn_close.position.x + 8.0, btn_close.position.y + 23.0), "✕", HORIZONTAL_ALIGNMENT_LEFT, -1, _r.font_size - 2, Color.WHITE)
