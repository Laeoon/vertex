class_name VaultCosmeticsTab
extends RefCounted

## Pestaña 06 // ASPECTOS — Personalización combinable de Nodo, Estela y Paleta.
## En niveles ya completados (o Operaciones Libres) se aplica esta combinación;
## en primeras pasadas rige el conjunto canónico del operador.

const BrandClass = preload("res://juego/ui/brand.gd")
const CosmeticCatalogClass = preload("res://core/config/cosmetic_catalog.gd")
const VaultStoreClass = preload("res://juego/system/vault_store.gd")

const CATEGORIES: Array[String] = ["NODO", "ESTELA", "PALETA"]

var _host: Node
var _canvas: Control = null
var _cat_idx: int = 0
var _item_idx: int = 0
var _pulse: float = 0.0
var _equipped: Dictionary = {}
var _cat_rects: Array[Rect2] = []
var _item_rects: Array[Rect2] = []
var _equip_btn_rect: Rect2 = Rect2()
var _status_msg: String = ""


func _init(host: Node) -> void:
	_host = host
	_equipped = VaultStoreClass.load_cosmetics()


func build(container: Control) -> void:
	_equipped = VaultStoreClass.load_cosmetics()
	var ctrl := Control.new()
	ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctrl.focus_mode = Control.FOCUS_ALL
	ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	ctrl.draw.connect(func() -> void:
		_draw_panel(ctrl, Rect2(Vector2.ZERO, ctrl.size))
	)
	ctrl.gui_input.connect(func(ev: InputEvent) -> void:
		_on_gui_input(ctrl, ev)
	)
	_canvas = ctrl
	if _host != null:
		_host.set("_cosmetics_control", ctrl)
	container.add_child(ctrl)


func tick(delta: float) -> void:
	_pulse += delta * 2.4
	if _canvas != null and is_instance_valid(_canvas):
		_canvas.queue_redraw()


func select_category(idx: int) -> void:
	_cat_idx = clampi(idx, 0, CATEGORIES.size() - 1)
	_item_idx = 0
	_status_msg = ""
	if _canvas != null and is_instance_valid(_canvas):
		_canvas.queue_redraw()


func select_item(idx: int) -> void:
	var items: Array[Dictionary] = _get_current_items()
	if items.is_empty():
		return
	_item_idx = clampi(idx, 0, items.size() - 1)
	_status_msg = ""
	if _canvas != null and is_instance_valid(_canvas):
		_canvas.queue_redraw()


func get_equipped_cosmetics() -> Dictionary:
	return _equipped.duplicate()


func equip_selected() -> bool:
	var items: Array[Dictionary] = _get_current_items()
	if _item_idx < 0 or _item_idx >= items.size():
		return false
	var item: Dictionary = items[_item_idx]
	if not _is_unlocked(item):
		_status_msg = "BLOQUEADO: %s" % str(item.get("unlock_hint", ""))
		if _canvas != null and is_instance_valid(_canvas):
			_canvas.queue_redraw()
		return false
	var item_id: String = str(item.get("id", ""))
	match _cat_idx:
		0:
			_equipped["node_skin"] = item_id
		1:
			_equipped["trail_style"] = item_id
		2:
			_equipped["color_theme"] = item_id
	VaultStoreClass.save_cosmetics(_equipped)
	_status_msg = "EQUIPADO: %s" % str(item.get("name", item_id))
	if _canvas != null and is_instance_valid(_canvas):
		_canvas.queue_redraw()
	return true


func _get_current_items() -> Array[Dictionary]:
	match _cat_idx:
		0:
			return CosmeticCatalogClass.NODE_SKINS
		1:
			return CosmeticCatalogClass.TRAIL_STYLES
		_:
			return CosmeticCatalogClass.COLOR_THEMES


func _is_unlocked(item: Dictionary) -> bool:
	var badges: Array = []
	var total_stars: int = 0
	var enc_count: int = 0
	if _host != null and "stats" in _host:
		var st: Dictionary = _host.get("stats") as Dictionary
		badges = st.get("badges", []) as Array
		total_stars = int(st.get("total_stars", 0))
		enc_count = (st.get("decrypted_enc_files", []) as Array).size()
	return CosmeticCatalogClass.is_item_unlocked(item, badges, total_stars, enc_count)


func _on_gui_input(ctrl: Control, ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			ctrl.grab_focus()
			for i: int in range(_cat_rects.size()):
				if _cat_rects[i].has_point(mb.position):
					select_category(i)
					ctrl.accept_event()
					return
			for j: int in range(_item_rects.size()):
				if _item_rects[j].has_point(mb.position):
					if _item_idx == j:
						equip_selected()
					else:
						select_item(j)
					ctrl.accept_event()
					return
			if _equip_btn_rect.has_point(mb.position):
				equip_selected()
				ctrl.accept_event()
				return
	elif ev is InputEventKey:
		var ke := ev as InputEventKey
		if not ke.pressed or ke.echo:
			return
		var items: Array[Dictionary] = _get_current_items()
		match ke.keycode:
			KEY_LEFT:
				select_category((_cat_idx - 1 + CATEGORIES.size()) % CATEGORIES.size())
				ctrl.accept_event()
			KEY_RIGHT:
				select_category((_cat_idx + 1) % CATEGORIES.size())
				ctrl.accept_event()
			KEY_UP:
				if not items.is_empty():
					select_item((_item_idx - 1 + items.size()) % items.size())
				ctrl.accept_event()
			KEY_DOWN:
				if not items.is_empty():
					select_item((_item_idx + 1) % items.size())
				ctrl.accept_event()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				equip_selected()
				ctrl.accept_event()


func _draw_panel(canvas: CanvasItem, rect: Rect2) -> void:
	var font: Font = BrandClass.font_regular()
	var fs: int = 14
	var small_fs: int = 12
	var accent: Color = CosmeticCatalogClass.get_theme_color(str(_equipped.get("color_theme", "vex_purple")))

	# Fondo y marco del panel
	canvas.draw_rect(rect, BrandClass.with_alpha(BrandClass.PANEL_SOLID, 0.92))
	canvas.draw_rect(rect, BrandClass.with_alpha(accent, 0.45), false, 1.5)

	var pad: float = 20.0
	canvas.draw_string(font, Vector2(pad, pad + 18.0), "06 // ASPECTOS Y ESTELAS DEL OPERADOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, accent)
	canvas.draw_string(font, Vector2(pad, pad + 38.0), "Primera pasada: conjunto canónico obligatorio · Repetir niveles: mezcla libre", HORIZONTAL_ALIGNMENT_LEFT, -1, small_fs, BrandClass.TEXT_DIM)

	# Selector de categorías
	_cat_rects.clear()
	var cat_y: float = pad + 52.0
	var cat_w: float = 130.0
	var cat_h: float = 30.0
	for i: int in range(CATEGORIES.size()):
		var cr := Rect2(pad + float(i) * (cat_w + 10.0), cat_y, cat_w, cat_h)
		_cat_rects.append(cr)
		var is_sel: bool = (i == _cat_idx)
		canvas.draw_rect(cr, BrandClass.with_alpha(accent, 0.28 if is_sel else 0.08))
		canvas.draw_rect(cr, accent if is_sel else BrandClass.with_alpha(BrandClass.TEXT_DIM, 0.4), false, 1.5 if is_sel else 1.0)
		canvas.draw_string(font, Vector2(cr.position.x + 16.0, cr.position.y + 20.0), CATEGORIES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, small_fs + 1, Color.WHITE if is_sel else BrandClass.TEXT_DIM)

	# Lista de ítems (izquierda) y Preview en vivo (derecha)
	var list_x: float = pad
	var list_y: float = cat_y + cat_h + 16.0
	var split_x: float = rect.size.x * 0.54
	var list_w: float = maxf(240.0, split_x - pad - 14.0)
	var row_h: float = 44.0

	var items: Array[Dictionary] = _get_current_items()
	_item_rects.clear()
	var equipped_id: String = str(_equipped.get(["node_skin", "trail_style", "color_theme"][_cat_idx], ""))

	for j: int in range(items.size()):
		var item: Dictionary = items[j]
		var rr := Rect2(list_x, list_y + float(j) * (row_h + 6.0), list_w, row_h)
		if rr.position.y + rr.size.y > rect.size.y - 36.0:
			break
		_item_rects.append(rr)
		var unlocked: bool = _is_unlocked(item)
		var is_cur: bool = (j == _item_idx)
		var is_eq: bool = (str(item.get("id", "")) == equipped_id)

		var row_bg := BrandClass.with_alpha(accent, 0.22) if is_cur else Color(0.08, 0.10, 0.14, 0.85)
		canvas.draw_rect(rr, row_bg)
		var border_col := accent if is_cur else (BrandClass.SUCCESS if is_eq else BrandClass.with_alpha(BrandClass.PANEL_BORDER, 0.6))
		canvas.draw_rect(rr, border_col, false, 1.5 if is_cur else 1.0)

		# Mini preview ícono o swatch
		var icon_center := Vector2(rr.position.x + 22.0, rr.position.y + row_h * 0.5)
		if _cat_idx == 0:
			var tex: Texture2D = CosmeticCatalogClass.get_svg_texture(str(item.get("icon", "")))
			if tex != null:
				var tint: Color = accent if unlocked else Color(0.45, 0.48, 0.55, 0.6)
				canvas.draw_texture_rect(tex, Rect2(icon_center - Vector2(11, 11), Vector2(22, 22)), false, tint)
		elif _cat_idx == 2:
			var sw_col: Color = item.get("color", Color.WHITE) as Color
			canvas.draw_circle(icon_center, 9.0, sw_col if unlocked else BrandClass.with_alpha(sw_col, 0.35))
			canvas.draw_circle(icon_center, 9.0, Color.WHITE, false, 1.0)
		else:
			canvas.draw_line(icon_center + Vector2(-10, 0), icon_center + Vector2(10, 0), accent if unlocked else BrandClass.TEXT_DIM, 2.5)

		var title_col := Color.WHITE if unlocked else BrandClass.TEXT_DIM
		canvas.draw_string(font, Vector2(rr.position.x + 44.0, rr.position.y + 19.0), str(item.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, list_w - 130.0, fs, title_col)
		var sub_txt: String = str(item.get("desc", "")) if unlocked else ("BLOQUEADO · " + str(item.get("unlock_hint", "")))
		canvas.draw_string(font, Vector2(rr.position.x + 44.0, rr.position.y + 35.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, list_w - 130.0, small_fs - 1, BrandClass.TEXT_DIM if unlocked else BrandClass.WARNING)

		if is_eq:
			canvas.draw_string(font, Vector2(rr.position.x + rr.size.x - 84.0, rr.position.y + 26.0), "[EQUIPADO]", HORIZONTAL_ALIGNMENT_LEFT, -1, small_fs - 1, BrandClass.SUCCESS)

	# Panel derecho: Preview en vivo
	var prev_rect := Rect2(split_x, list_y, rect.size.x - split_x - pad, rect.size.y - list_y - pad)
	canvas.draw_rect(prev_rect, Color(0.04, 0.06, 0.10, 0.92))
	canvas.draw_rect(prev_rect, BrandClass.with_alpha(accent, 0.4), false, 1.2)
	canvas.draw_string(font, Vector2(prev_rect.position.x + 16.0, prev_rect.position.y + 24.0), "[ VISTA PREVIA EN VIVO ]", HORIZONTAL_ALIGNMENT_LEFT, -1, small_fs, accent)

	var p_center := Vector2(prev_rect.position.x + prev_rect.size.x * 0.68, prev_rect.position.y + prev_rect.size.y * 0.42)
	var p_start := Vector2(prev_rect.position.x + 42.0, p_center.y + 24.0)
	var trail_id: String = str(_equipped.get("trail_style", "stream_purple"))

	# Preview de estela
	canvas.draw_line(p_start, p_center, BrandClass.with_alpha(accent, 0.25), 6.0)
	if trail_id == "grid_cyan" or trail_id == "double_rail":
		var nrm := (p_center - p_start).normalized()
		var perp := Vector2(-nrm.y, nrm.x) * 3.5
		canvas.draw_line(p_start + perp, p_center + perp, accent, 1.5)
		canvas.draw_line(p_start - perp, p_center - perp, accent, 1.5)
	elif trail_id == "dashed_neon" or trail_id == "crimson_pulse" or trail_id == "glitch_green":
		for seg: int in range(6):
			var t0: float = float(seg) / 6.0
			var t1: float = t0 + 0.09
			canvas.draw_line(p_start.lerp(p_center, t0), p_start.lerp(p_center, t1), accent, 2.5)
	else:
		canvas.draw_line(p_start, p_center, accent, 2.6)

	var pkt_t: float = fmod(_pulse * 0.35, 1.0)
	canvas.draw_circle(p_start.lerp(p_center, pkt_t), 3.5, Color.WHITE)

	# Nodo origen y nodo jugador equipado
	canvas.draw_circle(p_start, 14.0, Color(0.12, 0.16, 0.22))
	canvas.draw_circle(p_start, 14.0, BrandClass.with_alpha(accent, 0.7), false, 1.5)

	var pulse_r: float = 34.0 + sin(_pulse * 2.0) * 3.0
	canvas.draw_circle(p_center, pulse_r, BrandClass.with_alpha(accent, 0.14))
	canvas.draw_circle(p_center, 30.0, Color(0.06, 0.10, 0.15))
	canvas.draw_circle(p_center, 30.0, accent, false, 2.2)

	var skin_path: String = CosmeticCatalogClass.get_skin_icon_path(str(_equipped.get("node_skin", "skin_vex")))
	var skin_tex: Texture2D = CosmeticCatalogClass.get_svg_texture(skin_path, 3.0)
	if skin_tex != null:
		canvas.draw_texture_rect(skin_tex, Rect2(p_center - Vector2(18, 18), Vector2(36, 36)), false, accent)

	# Botón equipar y estado
	var btn_y: float = prev_rect.position.y + prev_rect.size.y - 54.0
	_equip_btn_rect = Rect2(prev_rect.position.x + 16.0, btn_y, prev_rect.size.x - 32.0, 36.0)
	canvas.draw_rect(_equip_btn_rect, BrandClass.with_alpha(accent, 0.25))
	canvas.draw_rect(_equip_btn_rect, accent, false, 1.5)
	canvas.draw_string(font, Vector2(_equip_btn_rect.position.x + 18.0, _equip_btn_rect.position.y + 23.0), "[ ENTER ] EQUIPAR SELECCIÓN", HORIZONTAL_ALIGNMENT_LEFT, -1, small_fs + 1, Color.WHITE)

	if _status_msg != "":
		canvas.draw_string(font, Vector2(prev_rect.position.x + 16.0, btn_y - 12.0), _status_msg, HORIZONTAL_ALIGNMENT_LEFT, prev_rect.size.x - 32.0, small_fs, BrandClass.SUCCESS if _status_msg.begins_with("EQUIPADO") else BrandClass.WARNING)
