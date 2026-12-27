extends CanvasLayer

## QaPanel (Autoload)
## Panel gráfico QA Root Superuser data-driven, oculto hasta autenticarse con
## `su devroot` o `qa auth vertex-qa` en la terminal. Una vez autenticado se abre
## o cierra desde cualquier pantalla con [F2] o [Ctrl+Shift+Q] (y cierra con [ESC]).

signal qa_state_changed

const QaRootServiceClass = preload("res://juego/system/qa_root_service.gd")
const SlotManagerClass = preload("res://juego/system/slot_manager.gd")
const ProgressUtilClass = preload("res://juego/utils/progress_util.gd")
const BrandClass = preload("res://juego/ui/brand.gd")

const BG_DARK: Color = Color(0.03, 0.05, 0.08, 0.96)
const BORDER_CYAN: Color = Color(0.0, 0.85, 0.72, 0.9)
const ACCENT_GREEN: Color = Color(0.22, 1.0, 0.55)
const ACCENT_RED: Color = Color(1.0, 0.30, 0.42)
const ACCENT_GOLD: Color = Color(1.0, 0.82, 0.25)
const ACCENT_CYAN: Color = Color(0.0, 0.85, 1.0)
const TEXT_MUTED: Color = Color(0.62, 0.70, 0.80)

const TAB_TITLES: Array[String] = [
	"MUNDOS / NIVELES",
	"TUTORIALES",
	"BOVEDA .ENC",
	"CINEMATICAS",
	"SLOTS / PARTIDA",
]

var _root_backdrop: ColorRect = null
var _panel_frame: PanelContainer = null
var _header_slot_label: Label = null
var _status_label: Label = null
var _tab_bar: HBoxContainer = null
var _tab_buttons: Array[Button] = []
var _scroll: ScrollContainer = null
var _content_box: VBoxContainer = null
var _cin_preview_layer: CanvasLayer = null
var _cin_preview_overlay: Control = null
var _ui_built: bool = false
var _mono_font: Font = null
var _btn_style_cache: Dictionary = {}
var _panel_style_cache: StyleBoxFlat = null
var _active_tab: int = 0
var _built_tab: int = -1
var _content_dirty: bool = true
var _last_slot: int = -1


var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _prev_paused: bool = false
var _paused_by_panel: bool = false


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_sync_backdrop_size):
		vp.size_changed.connect(_sync_backdrop_size)
	var tree := get_tree()
	if tree != null and not tree.node_added.is_connected(_on_tree_node_added):
		tree.node_added.connect(_on_tree_node_added)
	call_deferred("_promote_to_front")


func _exit_tree() -> void:
	if _paused_by_panel:
		var t := get_tree()
		if t != null:
			t.paused = _prev_paused
		_paused_by_panel = false
	var tree := get_tree()
	if tree != null and tree.node_added.is_connected(_on_tree_node_added):
		tree.node_added.disconnect(_on_tree_node_added)


func _on_tree_node_added(node: Node) -> void:
	var tree := get_tree()
	if tree != null and node != self and node.get_parent() == tree.root:
		call_deferred("_promote_to_front")


func _promote_to_front() -> void:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	var root := tree.root
	if get_parent() == root and get_index() != root.get_child_count() - 1:
		root.move_child(self, root.get_child_count() - 1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		_sync_backdrop_size()
		var vp := get_viewport()
		if vp != null and not vp.size_changed.is_connected(_sync_backdrop_size):
			vp.size_changed.connect(_sync_backdrop_size)


func _sync_backdrop_size() -> void:
	if _root_backdrop == null:
		return
	var vp := get_viewport()
	if vp != null:
		var s: Vector2 = vp.get_visible_rect().size
		_root_backdrop.position = Vector2.ZERO
		_root_backdrop.size = s


func get_tab_count() -> int:
	return TAB_TITLES.size()


func get_active_tab() -> int:
	return _active_tab


func set_active_tab(idx: int) -> void:
	var clamped: int = clampi(idx, 0, TAB_TITLES.size() - 1)
	if clamped != _active_tab:
		_active_tab = clamped
		_content_dirty = true
	_update_tab_button_styles()
	if _scroll != null:
		_scroll.scroll_vertical = 0
	if is_open() and (_content_dirty or _built_tab != _active_tab or _active_tab == 4):
		refresh()


func is_open() -> bool:
	return _root_backdrop != null and _root_backdrop.visible


func open() -> void:
	if not QaRootServiceClass.is_panel_available():
		return
	if QaRootServiceClass.is_dev_panel_auto_enabled() and not QaRootServiceClass.is_authenticated():
		QaRootServiceClass.authenticate("devroot")
	_promote_to_front()
	if not _ui_built:
		_build_ui()
	var was_open: bool = is_open()
	if not was_open:
		_prev_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var tree := get_tree()
		if tree != null:
			_prev_paused = tree.paused
			tree.paused = true
			_paused_by_panel = true
	_root_backdrop.visible = true
	_sync_backdrop_size()
	var cur_slot: int = SlotManagerClass.get_active_slot()
	if _content_dirty or _built_tab != _active_tab or _active_tab == 4 or _last_slot != cur_slot:
		refresh()
	else:
		_update_header_only()


func _update_header_only() -> void:
	if not _ui_built or _header_slot_label == null:
		return
	var prog: Dictionary = ProgressUtilClass.cargar_progreso()
	var active_slot: int = SlotManagerClass.get_active_slot()
	_last_slot = active_slot
	_header_slot_label.text = "SLOT %d  |  %d*" % [active_slot, int(prog.get("total_stars", 0))]


func close() -> void:
	if _root_backdrop != null:
		_root_backdrop.visible = false
	if _paused_by_panel:
		var tree := get_tree()
		if tree != null:
			tree.paused = _prev_paused
		_paused_by_panel = false
	if _prev_mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = _prev_mouse_mode
		_prev_mouse_mode = Input.MOUSE_MODE_VISIBLE


func toggle() -> void:
	if is_open():
		close()
	else:
		open()


func _input(event: InputEvent) -> void:
	if _cin_preview_overlay != null and is_instance_valid(_cin_preview_overlay):
		return

	var vp := get_viewport()
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			var is_qa_hotkey: bool = (k.keycode == KEY_F2) or (k.keycode == KEY_Q and k.ctrl_pressed and k.shift_pressed)
			if is_qa_hotkey and QaRootServiceClass.is_panel_available():
				call_deferred("toggle")
				if vp != null:
					vp.set_input_as_handled()
				return
			if is_open() and k.keycode == KEY_ESCAPE:
				call_deferred("close")
				if vp != null:
					vp.set_input_as_handled()
				return

	# Mientras el panel está abierto, consumir teclas para que no filtren a la escena inferior
	if is_open() and event is InputEventKey and vp != null:
		vp.set_input_as_handled()


func apply_shell_side_effects(side_effects: Dictionary) -> void:
	if side_effects.is_empty():
		return
	if bool(side_effects.get("close_qa_panel", false)):
		close()
	if bool(side_effects.get("reload_state", false)):
		_content_dirty = true
		if is_open():
			refresh()
		qa_state_changed.emit()
	if bool(side_effects.get("open_qa_panel", false)):
		open()
	if side_effects.has("play_cinematic"):
		preview_cinematic(str(side_effects["play_cinematic"]))
	elif side_effects.has("launch_level") and side_effects["launch_level"] is Dictionary:
		var ld: Dictionary = side_effects["launch_level"]
		close()
		_launch_level(str(ld.get("world", "heist")), int(ld.get("idx", 0)))
	elif side_effects.has("launch_tutorial"):
		close()
		_launch_tutorial(str(side_effects["launch_tutorial"]))


func _launch_level(world_id: String, idx: int) -> void:
	var lm: Script = load("res://juego/system/level_manager.gd") as Script
	if lm != null:
		lm.call("launch_level", world_id, idx)


func _launch_tutorial(json_path: String) -> void:
	var lm: Script = load("res://juego/system/level_manager.gd") as Script
	if lm != null:
		lm.call("launch_tutorial", json_path)


func preview_cinematic(cin_id: String) -> void:
	if cin_id.is_empty():
		return
	close()
	_cleanup_cinematic_preview()
	var ov_script: Script = load("res://juego/ui/cinematic_overlay.gd") as Script
	if ov_script == null:
		return
	_cin_preview_layer = CanvasLayer.new()
	_cin_preview_layer.layer = 125
	add_child(_cin_preview_layer)

	var ov: Control = ov_script.new()
	_cin_preview_layer.add_child(ov)
	ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := get_viewport()
	if vp != null:
		ov.size = vp.get_visible_rect().size
	_cin_preview_overlay = ov
	ov.cinematic_finished.connect(func(_id: String) -> void:
		_cleanup_cinematic_preview()
	)
	ov.play(cin_id)


func _cleanup_cinematic_preview() -> void:
	if _cin_preview_layer != null and is_instance_valid(_cin_preview_layer):
		_cin_preview_layer.queue_free()
	_cin_preview_layer = null
	_cin_preview_overlay = null


# ─── Construcción de UI nativa sin TabContainer ni Theme.new() ──────────────

func _build_ui() -> void:
	_ui_built = true
	_mono_font = BrandClass.font_regular()

	_root_backdrop = ColorRect.new()
	_root_backdrop.name = "QaRootBackdrop"
	_root_backdrop.color = Color(0.0, 0.0, 0.0, 0.72)
	_root_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root_backdrop.visible = false
	add_child(_root_backdrop)
	_root_backdrop.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_sync_backdrop_size()

	var margin := MarginContainer.new()
	margin.name = "QaMargin"
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	_root_backdrop.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel_frame = PanelContainer.new()
	_panel_frame.name = "QaPanelFrame"
	_panel_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _panel_style_cache == null:
		_panel_style_cache = StyleBoxFlat.new()
		_panel_style_cache.bg_color = BG_DARK
		_panel_style_cache.border_color = BORDER_CYAN
		_panel_style_cache.set_border_width_all(2)
		_panel_style_cache.set_corner_radius_all(6)
		_panel_style_cache.set_content_margin_all(14)
	_panel_frame.add_theme_stylebox_override("panel", _panel_style_cache)
	margin.add_child(_panel_frame)

	var vbox := VBoxContainer.new()
	vbox.name = "QaVBox"
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	_panel_frame.add_child(vbox)

	# Cabecera
	var header := HBoxContainer.new()
	header.name = "QaHeader"
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	var title_lbl := _make_label("VERTEX // QA ROOT SUPERUSER CONSOLE [F2 / CTRL+SHIFT+Q]", ACCENT_CYAN, 16, true)
	header.add_child(title_lbl)

	_header_slot_label = _make_label("SLOT 1  |  0*", ACCENT_GOLD, 14, false)
	header.add_child(_header_slot_label)

	header.add_child(_make_btn("REFRESCAR", ACCENT_CYAN, func() -> void:
		_content_dirty = true
		refresh()
	))
	header.add_child(_make_btn("CERRAR [ESC]", ACCENT_RED, func() -> void:
		close()
	))

	# Barra de estado
	_status_label = _make_label("Listo. Catalogos cargados dinamicamente.", ACCENT_GREEN, 12, true)
	vbox.add_child(_status_label)

	# Barra de pestanas plana (reemplaza TabContainer)
	_tab_bar = HBoxContainer.new()
	_tab_bar.name = "QaTabBar"
	_tab_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_bar.add_theme_constant_override("separation", 6)
	vbox.add_child(_tab_bar)

	_tab_buttons.clear()
	for i in range(TAB_TITLES.size()):
		var tab_i: int = i
		var t_btn := _make_btn(TAB_TITLES[i], ACCENT_CYAN, func() -> void:
			set_active_tab(tab_i)
		, i == _active_tab)
		t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tab_bar.add_child(t_btn)
		_tab_buttons.append(t_btn)

	# Unico ScrollContainer compartido con scroll horizontal deshabilitado
	_scroll = ScrollContainer.new()
	_scroll.name = "QaScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_scroll)

	var pad := MarginContainer.new()
	pad.name = "QaScrollPad"
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 8)
	_scroll.add_child(pad)

	_content_box = VBoxContainer.new()
	_content_box.name = "QaContentBox"
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 7)
	pad.add_child(_content_box)


func _update_tab_button_styles() -> void:
	for i in range(_tab_buttons.size()):
		var b: Button = _tab_buttons[i]
		if b != null and is_instance_valid(b):
			_apply_btn_style(b, ACCENT_CYAN, i == _active_tab)


func _apply_btn_style(b: Button, accent: Color, active: bool) -> void:
	var style_key: String = "%s_%s" % [accent.to_html(false), "1" if active else "0"]
	var pair: Array = _btn_style_cache.get(style_key, [])
	if pair.is_empty():
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(accent.r, accent.g, accent.b, 0.28 if active else 0.10)
		sb.border_color = accent if active else Color(accent.r, accent.g, accent.b, 0.55)
		sb.set_border_width_all(2 if active else 1)
		sb.set_corner_radius_all(4)
		sb.set_content_margin_all(5)
		var sb_h: StyleBoxFlat = sb.duplicate()
		sb_h.bg_color = Color(accent.r, accent.g, accent.b, 0.36)
		pair = [sb, sb_h]
		_btn_style_cache[style_key] = pair
	b.add_theme_stylebox_override("normal", pair[0])
	b.add_theme_stylebox_override("hover", pair[1])
	b.add_theme_color_override("font_color", Color.WHITE if active else accent)


func _make_label(text: String, color: Color, fsize: int, expand: bool = true) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", fsize)
	if _mono_font != null:
		lbl.add_theme_font_override("font", _mono_font)
	if expand:
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return lbl


func _make_btn(text: String, accent: Color, callback: Callable, active: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	if _mono_font != null:
		b.add_theme_font_override("font", _mono_font)
	_apply_btn_style(b, accent, active)
	b.pressed.connect(callback)
	return b


func _clear_content() -> void:
	if _content_box == null:
		return
	for c in _content_box.get_children():
		_content_box.remove_child(c)
		c.queue_free()


func _notify_mutated(msg: String) -> void:
	if _status_label != null:
		_status_label.text = "[QA] " + msg
	_content_dirty = true
	refresh()
	qa_state_changed.emit()


# ─── Refresco dinámico de la pestaña activa ─────────────────────────────────

func refresh() -> void:
	if not _ui_built:
		return
	_update_header_only()
	_update_tab_button_styles()
	var prog: Dictionary = ProgressUtilClass.cargar_progreso()
	_content_dirty = false
	_built_tab = _active_tab
	_clear_content()

	match _active_tab:
		0:
			_rebuild_worlds_tab(prog)
		1:
			_rebuild_tutorials_tab(prog)
		2:
			_rebuild_enc_tab(prog)
		3:
			_rebuild_cinematics_tab(prog)
		4:
			_rebuild_slots_tab()


func _rebuild_worlds_tab(prog: Dictionary) -> void:
	var worlds: Array[Dictionary] = QaRootServiceClass.get_worlds_catalog()
	var qa_ovs: Dictionary = prog.get("qa_overrides", {}) as Dictionary

	for w: Dictionary in worlds:
		var wid: String = str(w["world_id"])
		var title: String = str(w["title"])
		var unlocked: bool = ProgressUtilClass.is_world_unlocked(wid, prog)
		var ov_key: String = "sector0_override" if (wid == "secret" or wid == "sector0") else ("world_" + wid)
		var ov: String = str(qa_ovs.get(ov_key, ""))

		var w_row := HBoxContainer.new()
		w_row.add_theme_constant_override("separation", 8)
		_content_box.add_child(w_row)

		var ov_tag: String = (" [QA:%s]" % ov.to_upper()) if not ov.is_empty() else " [AUTO]"
		var lbl := _make_label(
			"> %s (%s) - %s%s" % [title, wid, "ABIERTO" if unlocked else "BLOQUEADO", ov_tag],
			ACCENT_GREEN if unlocked else ACCENT_RED,
			14,
			true
		)
		w_row.add_child(lbl)

		w_row.add_child(_make_btn("ABRIR", ACCENT_GREEN, func() -> void:
			QaRootServiceClass.set_world_override(wid, "unlocked")
			_notify_mutated("Mundo '%s' forzado ABIERTO." % wid)
		, ov == "unlocked"))
		w_row.add_child(_make_btn("BLOQUEAR", ACCENT_RED, func() -> void:
			QaRootServiceClass.set_world_override(wid, "locked")
			_notify_mutated("Mundo '%s' forzado BLOQUEADO." % wid)
		, ov == "locked"))
		w_row.add_child(_make_btn("AUTO", TEXT_MUTED, func() -> void:
			QaRootServiceClass.set_world_override(wid, "")
			_notify_mutated("Override QA limpiado para '%s'." % wid)
		, ov.is_empty()))

		var levels: Array = w.get("levels", [])
		for lv_raw in levels:
			var lv: Dictionary = lv_raw
			var lid: String = str(lv["id"])
			var lname: String = str(lv["name"])
			var lidx: int = int(lv["idx"])
			var stars: int = int(prog.get(lid, 0))
			var has_gold_slot: bool = bool(lv.get("has_golden_node", false))
			var gold_ok: bool = ProgressUtilClass.has_golden_node(lid, prog)

			var l_row := HBoxContainer.new()
			l_row.add_theme_constant_override("separation", 6)
			_content_box.add_child(l_row)

			l_row.add_child(_make_label("   [%s] %s" % [lid, lname], Color(0.85, 0.90, 0.96), 12, true))

			for s_val in range(4):
				var s_txt: String = "0*" if s_val == 0 else ("%d*" % s_val)
				var s_col: Color = TEXT_MUTED if s_val == 0 else ACCENT_GOLD
				l_row.add_child(_make_btn(s_txt, s_col, func() -> void:
					QaRootServiceClass.set_level_stars(lid, s_val)
					_notify_mutated("Nivel '%s' -> %d*." % [lid, s_val])
				, stars == s_val))

			if has_gold_slot:
				l_row.add_child(_make_btn("ORO: %s" % ("SI" if gold_ok else "NO"), ACCENT_GOLD, func() -> void:
					QaRootServiceClass.set_golden_node(lid, not gold_ok)
					_notify_mutated("Nodo Dorado '%s' -> %s." % [lid, "ACTIVO" if not gold_ok else "QUITADO"])
				, gold_ok))

			l_row.add_child(_make_btn("JUGAR", ACCENT_CYAN, func() -> void:
				close()
				_launch_level(wid, lidx)
			))

		_content_box.add_child(HSeparator.new())


func _rebuild_tutorials_tab(prog: Dictionary) -> void:
	var bulk := HBoxContainer.new()
	bulk.add_theme_constant_override("separation", 8)
	_content_box.add_child(bulk)

	bulk.add_child(_make_btn("COMPLETAR TODOS LOS TUTORIALES", ACCENT_GREEN, func() -> void:
		QaRootServiceClass.set_all_tutorials(true)
		_notify_mutated("Todos los tutoriales completados (3*).")
	))
	bulk.add_child(_make_btn("RESETEAR TODOS LOS TUTORIALES", ACCENT_RED, func() -> void:
		QaRootServiceClass.set_all_tutorials(false)
		_notify_mutated("Todos los tutoriales reseteados.")
	))

	for t: Dictionary in QaRootServiceClass.get_tutorials_catalog():
		var tkey: String = str(t["key"])
		var tlabel: String = str(t["label"])
		var tpath: String = str(t["json_path"])
		var done: bool = int(prog.get(tkey, 0)) > 0

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_content_box.add_child(row)

		row.add_child(_make_label("[%s] %s (%s)" % [str(t["track"]), tlabel, tkey], ACCENT_GREEN if done else Color(0.82, 0.86, 0.92), 12, true))

		row.add_child(_make_btn("ESTADO: %s" % ("COMPLETADO" if done else "PENDIENTE"), ACCENT_GREEN if done else TEXT_MUTED, func() -> void:
			QaRootServiceClass.set_tutorial_done(tkey, not done)
			_notify_mutated("Tutorial '%s' -> %s." % [tkey, "COMPLETADO" if not done else "PENDIENTE"])
		, done))
		row.add_child(_make_btn("LANZAR", ACCENT_CYAN, func() -> void:
			close()
			_launch_tutorial(tpath)
		))


func _rebuild_enc_tab(prog: Dictionary) -> void:
	var bulk := HBoxContainer.new()
	bulk.add_theme_constant_override("separation", 8)
	_content_box.add_child(bulk)

	bulk.add_child(_make_btn("DESCUBRIR TODOS", ACCENT_CYAN, func() -> void:
		QaRootServiceClass.set_all_enc(true, false)
		_notify_mutated("Todos los .ENC marcados como descubiertos.")
	))
	bulk.add_child(_make_btn("DESCIFRAR TODOS", ACCENT_GREEN, func() -> void:
		QaRootServiceClass.set_all_enc(true, true)
		_notify_mutated("Todos los .ENC descubiertos y descifrados.")
	))
	bulk.add_child(_make_btn("BLOQUEAR TODOS", ACCENT_RED, func() -> void:
		QaRootServiceClass.set_all_enc(false, false)
		_notify_mutated("Todos los .ENC bloqueados.")
	))

	var decrypted_set: Dictionary = QaRootServiceClass.get_decrypted_enc_set()
	for enc: Dictionary in QaRootServiceClass.get_enc_catalog():
		var idx: int = int(enc["idx"])
		var fname: String = str(enc["file"])
		var title: String = str(enc["title"])
		var act_num: int = int(enc["act"])
		var discovered: bool = ProgressUtilClass.has_enc_discovered(fname, prog)
		var decrypted: bool = decrypted_set.has(idx)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_content_box.add_child(row)

		row.add_child(_make_label("#%02d [A%d] %s - %s" % [idx, act_num, fname, title], ACCENT_GREEN if decrypted else (ACCENT_CYAN if discovered else TEXT_MUTED), 12, true))

		row.add_child(_make_btn("DESCUBIERTO: %s" % ("SI" if discovered else "NO"), ACCENT_CYAN, func() -> void:
			QaRootServiceClass.set_enc_discovered(fname, not discovered)
			_notify_mutated("%s descubierto -> %s." % [fname, str(not discovered)])
		, discovered))
		row.add_child(_make_btn("DESCIFRADO: %s" % ("SI" if decrypted else "NO"), ACCENT_GREEN, func() -> void:
			QaRootServiceClass.set_enc_decrypted(idx, not decrypted)
			_notify_mutated("%s descifrado -> %s." % [fname, str(not decrypted)])
		, decrypted))


func _rebuild_cinematics_tab(prog: Dictionary) -> void:
	var bulk := HBoxContainer.new()
	bulk.add_theme_constant_override("separation", 8)
	_content_box.add_child(bulk)

	bulk.add_child(_make_btn("MARCAR TODAS VISTAS", ACCENT_GREEN, func() -> void:
		QaRootServiceClass.mark_all_cinematics_seen()
		_notify_mutated("Todas las cinematicas marcadas como vistas.")
	))
	bulk.add_child(_make_btn("RESETEAR VISTAS (VER DE NUEVO)", ACCENT_GOLD, func() -> void:
		QaRootServiceClass.reset_all_cinematics()
		_notify_mutated("Historial de cinematicas vistas limpiado.")
	))

	for c: Dictionary in QaRootServiceClass.get_cinematics_catalog():
		var cid: String = str(c["id"])
		var title: String = str(c["title"])
		var seen: bool = ProgressUtilClass.has_seen_cinematic(cid, prog)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_content_box.add_child(row)

		row.add_child(_make_label("[%s] %s" % [cid, title], Color(0.86, 0.90, 0.96), 12, true))

		row.add_child(_make_btn("VISTA: %s" % ("SI" if seen else "NO"), ACCENT_GREEN if seen else TEXT_MUTED, func() -> void:
			QaRootServiceClass.set_cinematic_seen(cid, not seen)
			_notify_mutated("Cinematica '%s' vista -> %s." % [cid, str(not seen)])
		, seen))
		row.add_child(_make_btn("VER", ACCENT_CYAN, func() -> void:
			preview_cinematic(cid)
		))


func _rebuild_slots_tab() -> void:
	var cur_slot: int = SlotManagerClass.get_active_slot()

	_content_box.add_child(_make_label("GESTION DE SLOTS Y PRESETS RAPIDOS", ACCENT_CYAN, 14, true))

	var slot_row := HBoxContainer.new()
	slot_row.add_theme_constant_override("separation", 8)
	_content_box.add_child(slot_row)
	for sid in range(1, SlotManagerClass.TOTAL_SLOTS + 1):
		slot_row.add_child(_make_btn("SLOT %d" % sid, ACCENT_GOLD, func() -> void:
			SlotManagerClass.set_active_slot(sid)
			_notify_mutated("Slot activo cambiado a SLOT %d." % sid)
		, cur_slot == sid))

	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 8)
	_content_box.add_child(preset_row)

	preset_row.add_child(_make_btn("UNLOCK ALL (100%)", ACCENT_GREEN, func() -> void:
		QaRootServiceClass.unlock_all()
		_notify_mutated("SLOT %d desbloqueado al 100%%." % SlotManagerClass.get_active_slot())
	))
	preset_row.add_child(_make_btn("SOLO ACTO I (S0 BLOQUEADO)", ACCENT_GOLD, func() -> void:
		QaRootServiceClass.unlock_act1_only()
		_notify_mutated("SLOT %d: Acto I abierto, Sector 0 bloqueado." % SlotManagerClass.get_active_slot())
	))
	preset_row.add_child(_make_btn("RESETEAR SLOT ACTIVO", ACCENT_RED, func() -> void:
		QaRootServiceClass.reset_active_slot()
		_notify_mutated("SLOT %d reseteado desde cero." % SlotManagerClass.get_active_slot())
	))
	preset_row.add_child(_make_btn("CERRAR SESION QA", TEXT_MUTED, func() -> void:
		QaRootServiceClass.logout()
		close()
	))

	_content_box.add_child(HSeparator.new())
	_content_box.add_child(_make_label("ACCIONES EN PARTIDA (LIVE)", ACCENT_CYAN, 14, true))

	var game_node: Node = _find_active_game_node()
	if game_node == null:
		_content_box.add_child(_make_label("No hay una partida activa en este momento. Lanza cualquier nivel para habilitar controles en vivo.", TEXT_MUTED, 12, true))
		return

	var live_row := HBoxContainer.new()
	live_row.add_theme_constant_override("separation", 8)
	_content_box.add_child(live_row)

	live_row.add_child(_make_btn("+50 MOVIMIENTOS", ACCENT_GREEN, func() -> void:
		if game_node.get("max_movement_points") != null:
			game_node.set("max_movement_points", int(game_node.get("max_movement_points")) + 50)
		if game_node.get("movement_points") != null:
			game_node.set("movement_points", int(game_node.get("movement_points")) + 50)
		if game_node.has_method("queue_redraw"):
			game_node.queue_redraw()
		_notify_mutated("+50 puntos de movimiento agregados.")
	))
	live_row.add_child(_make_btn("RUIDO / ALERTA 0%", ACCENT_CYAN, func() -> void:
		var hs: Variant = game_node.get("hacker_state")
		if hs is Dictionary:
			(hs as Dictionary)["noise"] = 0
		if game_node.get("exposure_level") != null:
			game_node.set("exposure_level", 0)
		if game_node.has_method("queue_redraw"):
			game_node.queue_redraw()
		_notify_mutated("Ruido y exposicion reiniciados a 0%.")
	))
	live_row.add_child(_make_btn("RECOGER ORO + .ENC", ACCENT_GOLD, func() -> void:
		var b_nodes: Variant = game_node.get("bonus_nodes")
		var b_vis: Variant = game_node.get("bonus_visitados")
		if b_nodes is Array and b_vis is Array:
			for bn in b_nodes:
				if not (b_vis as Array).has(bn):
					(b_vis as Array).append(bn)
		var lkey: String = str(game_node.get("level_key")) if game_node.get("level_key") != null else ""
		if not lkey.is_empty():
			ProgressUtilClass.mark_golden_node_collected(lkey)
		var d_nodes: Variant = game_node.get("data_nodes")
		if d_nodes is Dictionary:
			for k in (d_nodes as Dictionary).keys():
				ProgressUtilClass.mark_enc_discovered(str((d_nodes as Dictionary)[k]))
		if game_node.has_method("queue_redraw"):
			game_node.queue_redraw()
		_notify_mutated("Nodo Dorado y .ENC del nivel asegurados.")
	))
	live_row.add_child(_make_btn("GANAR NIVEL YA", ACCENT_GREEN, func() -> void:
		close()
		var gl: Variant = game_node.get("_game_logic")
		if gl != null and gl.has_method("ganar"):
			gl.call("ganar")
		elif game_node.has_method("_ganar"):
			game_node.call("_ganar")
	))
	live_row.add_child(_make_btn("REINICIAR NIVEL", ACCENT_RED, func() -> void:
		close()
		if game_node.has_method("reset_state"):
			game_node.call("reset_state")
		elif game_node.has_method("_reiniciar"):
			game_node.call("_reiniciar")
	))


func _find_active_game_node() -> Node:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	var cur := tree.current_scene
	if cur.get("player_pos") != null and cur.get("graph") != null:
		return cur
	for c in cur.get_children():
		if c.get("player_pos") != null and c.get("graph") != null:
			return c
	return null
