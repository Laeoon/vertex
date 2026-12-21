class_name InputHandler extends Node

const GameRendererClass = preload("res://juego/ataque/game_renderer.gd")
## Procesa todo el input del juego y emite señales.
## Reemplaza el _input() inline en juego_ataque.gd.
##
## Señales emitidas:
##   move_requested, scan_requested, exploit_used, reset_requested,
##   return_to_menu, next_level, level_select, quit, toggle_optimal_route,
##   cycle_neighbor, defender_resolve_turn, defender_toggle_firewall,
##   defender_block_edge, defender_place_firewall,
##   defender_hover_edge, tutorial_skipped, node_targeted

signal move_requested(destino: StringName)
signal node_targeted(clicked: StringName, first_step: StringName)
signal scan_requested()
signal exploit_used(exploit_type: String)
signal reset_requested()
signal pause_toggle_requested()
signal restart_prompt_requested()
signal return_to_menu_requested()
signal next_level_requested()
signal level_select_requested()
signal quit_requested()
signal toggle_optimal_route()
signal cycle_neighbor(dir: int)
signal directional_neighbor_requested(dir: Vector2)
signal neighbor_hovered(node_id: StringName)

signal defender_resolve_turn()
signal defender_toggle_firewall()
signal defender_toggle_quarantine()
signal defender_block_edge(edge_key: String)
signal defender_place_firewall(node_id: StringName)
signal defender_quarantine_node(node_id: StringName)
signal defender_anchor_golden_node(node_id: StringName)
signal defender_extract_data_node(node_id: StringName)
signal defender_hover_edge(edge_key: String)

signal tutorial_skipped()

const SettingsManagerClass = preload("res://core/autoloads/settings_manager.gd")

enum Scheme {
	HYBRID = 0,
	KEYBOARD_ONLY = 1,
	MOUSE_ONLY = 2,
}

var input_scheme: int = Scheme.HYBRID

var game: Node:
	set(value):
		game = value
var tutorial_player = null

var game_over: bool = false
var game_won: bool = false
var defender_mode: bool = false
var hacker_mode: bool = false
var firewall_mode: bool = false
var quarantine_mode: bool = false
var _turn_locked_until: float = 0.0
var selected_neighbor: StringName = &""
var hovered_edge: String = ""
var player_pos: StringName = &""
var is_moving: bool = false
var _is_panning: bool = false
var _is_touch_panning: bool = false
var _touch_pan_index: int = -1
var _defender_context_node: StringName = &""


func _ready() -> void:
	load_input_scheme()
	var ev: Node = get_node_or_null("/root/Events")
	if ev != null and ev.has_signal("settings_changed"):
		var cb := Callable(self, "_on_settings_changed")
		if not ev.is_connected("settings_changed", cb):
			ev.connect("settings_changed", cb)


func _on_settings_changed(_section: StringName, key: StringName, value: Variant) -> void:
	if key == &"input_scheme":
		var scheme_val: int = int(value)
		if scheme_val >= Scheme.HYBRID and scheme_val <= Scheme.MOUSE_ONLY:
			set_input_scheme(scheme_val)


func set_input_scheme(scheme: int) -> void:
	input_scheme = scheme
	apply_mouse_mode()


func get_input_scheme() -> int:
	return input_scheme


func apply_mouse_mode() -> void:
	if input_scheme == Scheme.KEYBOARD_ONLY:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func load_input_scheme() -> void:
	var sm: Node = get_node_or_null("/root/SettingsManager")
	var saved: Variant
	if sm != null and sm.has_method("get_setting"):
		saved = sm.call("get_setting", "input_scheme", Scheme.HYBRID)
	else:
		saved = SettingsManagerClass.read_setting_from_disk("input_scheme")
	if saved is int and saved >= Scheme.HYBRID and saved <= Scheme.MOUSE_ONLY:
		set_input_scheme(saved)
		return
	set_input_scheme(Scheme.HYBRID)


func _screen_to_world(pos: Vector2) -> Vector2:
	if game != null:
		var pan: Vector2 = game.topology_pan if "topology_pan" in game else Vector2.ZERO
		var zoom: float = game.topology_zoom if "topology_zoom" in game else 1.0
		if zoom > 0.0:
			return (pos - pan) / zoom
	return pos


func sync_state() -> void:
	"""Sincroniza estado desde el juego antes de procesar input."""
	if game == null:
		return
	game_over = game.game_over if "game_over" in game else false
	game_won = game.game_won if "game_won" in game else false
	defender_mode = game.defender_mode if "defender_mode" in game else false
	hacker_mode = game.hacker_mode if "hacker_mode" in game else false
	firewall_mode = game.firewall_mode if "firewall_mode" in game else false
	_turn_locked_until = game._turn_locked_until if "_turn_locked_until" in game else 0.0
	selected_neighbor = game.selected_neighbor if "selected_neighbor" in game else &""
	player_pos = game.player_pos if "player_pos" in game else &""
	is_moving = game.is_moving if "is_moving" in game else false
	tutorial_player = game.tutorial_player if "tutorial_player" in game else null
	if game != null and "defender_context_node" in game:
		_defender_context_node = game.defender_context_node


func _input(event: InputEvent) -> void:
	var qa_panel: Node = get_node_or_null("/root/QaPanel")
	if qa_panel != null and qa_panel.has_method("is_open") and bool(qa_panel.call("is_open")):
		return
	sync_state()

	# ─── Tutorial (antes de Terminal y movimiento para aislar pasos modales) ──
	if tutorial_player != null and is_instance_valid(tutorial_player) and tutorial_player.is_active:
		if event is InputEventKey and event.pressed and not (event as InputEventKey).echo:
			var k: InputEventKey = event as InputEventKey
			if k.keycode == KEY_F2 or (k.keycode == KEY_Q and k.ctrl_pressed and k.shift_pressed):
				return
			if k.keycode == KEY_ESCAPE:
				tutorial_skipped.emit()
				return
			if k.keycode in [KEY_ENTER, KEY_SPACE]:
				if not tutorial_player._waiting_for_action or tutorial_player._action_fulfilled:
					return
				if Time.get_ticks_msec() - int(tutorial_player.get("_step_entered_msec")) < 220:
					return
		if tutorial_player.is_game_paused():
			return

	# Interceptar input si la terminal está abierta o si se presiona [~] / [T] / [F1]
	if game != null and "_terminal_overlay" in game and game._terminal_overlay != null:
		if event is InputEventKey and event.pressed and not (event as InputEventKey).echo:
			var tk := (event as InputEventKey).keycode
			if tk in [KEY_QUOTELEFT, KEY_ASCIITILDE, KEY_F1]:
				game._terminal_overlay.toggle()
				game.queue_redraw()
				return
			elif tk == KEY_T and not game._terminal_overlay.is_terminal_open and not game.game_over:
				game._terminal_overlay.open()
				game.queue_redraw()
				return
		if game._terminal_overlay.is_terminal_open:
			if game._terminal_overlay.handle_input(event):
				game.queue_redraw()
				return

	# ─── Bloqueo durante movimiento interpolado ────────────────
	if is_moving:
		if event is InputEventKey and event.pressed:
			var k: InputEventKey = event as InputEventKey
			if (k.keycode == KEY_Q and not k.ctrl_pressed and not k.shift_pressed and not k.alt_pressed) or k.keycode in [KEY_ESCAPE, KEY_M, KEY_PAUSE, KEY_R]:
				pass
			else:
				return
		else:
			return

	# ─── Teclado general ──────────────────────────────────────
	if event is InputEventKey and event.pressed:
		var k: InputEventKey = event as InputEventKey

		# Zoom por teclado (+/- / PageUp/PageDown) con soporte para mantener presionado
		if k.keycode in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD, KEY_PAGEUP]:
			if game != null and game.has_method("zoom_in"):
				var center: Vector2 = game.get_viewport_rect().size / 2.0
				game.zoom_in(center)
			return
		elif k.keycode in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN]:
			if game != null and game.has_method("zoom_out"):
				var center: Vector2 = game.get_viewport_rect().size / 2.0
				game.zoom_out(center)
			return

		if k.echo:
			return

		match k.keycode:
			KEY_Q:
				if not k.ctrl_pressed and not k.shift_pressed and not k.alt_pressed:
					return_to_menu_requested.emit()
				return
			KEY_ESCAPE, KEY_M, KEY_PAUSE:
				pause_toggle_requested.emit()
				return
			KEY_R:
				if not game_over:
					restart_prompt_requested.emit()
				else:
					reset_requested.emit()
				return
			KEY_N:
				# Slice 6: siguiente nivel — sólo con la partida ganada (evita
				# saltarse niveles por accidente o tras una derrota).
				if game_over and game_won:
					next_level_requested.emit()
				return
			KEY_L:
				# Slice 6: selector de niveles — sólo al terminar la partida.
				if game_over:
					level_select_requested.emit()
				return
			KEY_P:
				var p_req: String = "radar" if defender_mode else "show_route"
				if _tutorial_blocks(p_req):
					_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
					return
				toggle_optimal_route.emit()
				return
			KEY_HOME:
				if game != null and game.has_method("reset_pan_zoom"):
					game.reset_pan_zoom()
				return
			# ─── Cámara: WASD para mover el viewport (Pan) ───
			KEY_W:
				if game != null and game.has_method("pan_by"):
					game.pan_by(Vector2(0, 45))
				return
			KEY_S:
				if game != null and game.has_method("pan_by"):
					game.pan_by(Vector2(0, -45))
				return
			KEY_A:
				if game != null and game.has_method("pan_by"):
					game.pan_by(Vector2(45, 0))
				return
			KEY_D:
				if game != null and game.has_method("pan_by"):
					game.pan_by(Vector2(-45, 0))
				return
			# ─── Selección de nodos: Flechas direccionales exclusivas ───
			KEY_UP:
				if input_scheme != Scheme.MOUSE_ONLY:
					directional_neighbor_requested.emit(Vector2.UP)
				return
			KEY_DOWN:
				if input_scheme != Scheme.MOUSE_ONLY:
					directional_neighbor_requested.emit(Vector2.DOWN)
				return
			KEY_LEFT:
				if input_scheme != Scheme.MOUSE_ONLY:
					directional_neighbor_requested.emit(Vector2.LEFT)
				return
			KEY_RIGHT:
				if input_scheme != Scheme.MOUSE_ONLY:
					directional_neighbor_requested.emit(Vector2.RIGHT)
				return
			KEY_TAB:
				cycle_neighbor.emit(1)
				return
			KEY_ENTER, KEY_SPACE:
				# Fix Enter Double-Action Bug:
				if tutorial_player != null and is_instance_valid(tutorial_player) and tutorial_player.is_active:
					if not tutorial_player._waiting_for_action or tutorial_player._action_fulfilled:
						return
				# Slice 3.8 v2: si el tutorial exige OTRA acción (ej. escanear),
				# bloquear el movimiento accidental (Tab+Enter por camino incorrecto).
				if _tutorial_blocks("move"):
					_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
					return
				if not game_over and selected_neighbor != &"" and _es_vecino_valido(selected_neighbor) and Time.get_ticks_msec() >= _turn_locked_until:
					if _tutorial_blocks_move_to(selected_neighbor):
						_mensaje_temp("[!] Tutorial: selecciona el nodo indicado antes de avanzar")
						return
					move_requested.emit(selected_neighbor)
					return
			KEY_X:
				if hacker_mode and not game_over:
					if _tutorial_blocks("scan"):
						_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
						return
					scan_requested.emit()
					return
			KEY_1:
				if hacker_mode and not game_over:
					if _tutorial_blocks("bypass"):
						_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
						return
					exploit_used.emit("bypass")
					return
			KEY_2:
				if hacker_mode and not game_over:
					if _tutorial_blocks("escalate"):
						_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
						return
					exploit_used.emit("escalate")
					return
			KEY_3:
				if hacker_mode and not game_over:
					if _tutorial_blocks("persist"):
						_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
						return
					exploit_used.emit("persist")
					return
			KEY_4:
				if hacker_mode and not game_over:
					if _tutorial_blocks("decoy"):
						_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
						return
					exploit_used.emit("decoy")
					return

	# ─── Touch Events (Touchscreen & Laptop Touch) ─────────────
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var vp_size: Vector2 = game.get_viewport_rect().size if game != null else Vector2(1280, 720)
		if st.pressed:
			if _is_tutorial_touch(st.position):
				return
			if _handle_hud_click(st.position, vp_size):
				return
			if not game_over and Time.get_ticks_msec() >= _turn_locked_until:
				if defender_mode:
					if _handle_defender_canvas_click(st.position):
						return
				else:
					if _handle_attacker_canvas_click(st.position):
						return
			# Toque en canvas vacío: iniciar pan táctil
			_is_touch_panning = true
			_touch_pan_index = st.index
			return
		else:
			if st.index == _touch_pan_index:
				_is_touch_panning = false
				_touch_pan_index = -1
			return

	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if _is_touch_panning and (sd.index == _touch_pan_index or _touch_pan_index == -1):
			if game != null and game.has_method("pan_by"):
				game.pan_by(sd.relative)
			return

	# ─── Pan & Zoom de topología (Rueda y Drag Derecho/Medio) ─
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if game != null and game.has_method("zoom_in"):
				game.zoom_in(mb.position)
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if game != null and game.has_method("zoom_out"):
				game.zoom_out(mb.position)
			return
		elif mb.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_is_panning = mb.pressed
			return

	if event is InputEventMouseMotion and _is_panning:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if game != null and game.has_method("pan_by"):
			game.pan_by(mm.relative)
		return

	# ─── Modo defensor: mouse motion ──────────────────────────
	if defender_mode and event is InputEventMouseMotion:
		if input_scheme != Scheme.KEYBOARD_ONLY:
			var edge: String = _find_edge_at_pos(event.position)
			var prev_edge: String = str(game.hovered_edge) if (game != null and "hovered_edge" in game) else ""
			if edge != prev_edge:
				defender_hover_edge.emit(edge)
		return

	# ─── Modo atacante: mouse motion ──────────────────────────
	if not defender_mode and event is InputEventMouseMotion:
		if input_scheme != Scheme.KEYBOARD_ONLY and not game_over:
			var nid: StringName = _find_node_at_pos(event.position)
			if nid != &"" and _es_vecino_valido(nid) and nid != selected_neighbor:
				selected_neighbor = nid
				neighbor_hovered.emit(nid)
		return

	# ─── Modo defensor: teclas ────────────────────────────────
	if defender_mode and event is InputEventKey and event.pressed and not (event as InputEventKey).echo:
		var k: InputEventKey = event as InputEventKey
		if k.keycode in [KEY_ENTER, KEY_SPACE] and not game_over and Time.get_ticks_msec() >= _turn_locked_until:
			if tutorial_player != null and is_instance_valid(tutorial_player) and tutorial_player.is_active:
				if _tutorial_blocks("win_level"):
					_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
					return
			var blocks_this_turn: int = 0
			if game != null and "_defender_brain" in game and game._defender_brain != null:
				blocks_this_turn = int(game._defender_brain.get("defender_blocks_placed"))
			if blocks_this_turn <= 0:
				_mensaje_temp("Bloquea una ruta o usa una herramienta antes de avanzar el turno")
				return
			defender_resolve_turn.emit()
			return

		# Tecla [1]: Modo Aristas (desactiva modos especiales)
		if k.keycode in [KEY_1, KEY_KP_1] and not game_over:
			if _tutorial_blocks("block_edge"):
				_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
				return
			quarantine_mode = false
			firewall_mode = false
			defender_toggle_quarantine.emit()
			_mensaje_temp("Modo Aristas activo [1]: Haz clic en las líneas para bloquear.")
			return

		# Tecla [2] o [F]: Modo Firewall de nodo
		if k.keycode in [KEY_2, KEY_KP_2, KEY_F] and not game_over:
			if _tutorial_blocks("firewall"):
				_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
				return
			quarantine_mode = false
			defender_toggle_firewall.emit()
			return

		# Tecla [3] o [C]: Modo Cuarentena de nodo
		if k.keycode in [KEY_3, KEY_KP_3, KEY_C] and not game_over:
			if _tutorial_blocks("quarantine"):
				_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
				return
			firewall_mode = false
			quarantine_mode = not quarantine_mode
			defender_toggle_quarantine.emit()
			return

		# Tecla [4] o [P]: Radar / Revelar ruta óptima o niebla
		if k.keycode in [KEY_4, KEY_KP_4, KEY_P] and not game_over:
			if _tutorial_blocks("radar"):
				_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
				return
			toggle_optimal_route.emit()
			return

	# ─── Click secundario (Cancelación inmediata de modos) ────
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if defender_mode and (_defender_context_node != &"" or quarantine_mode or firewall_mode):
			_defender_context_node = &""
			_sync_defender_context()
			quarantine_mode = false
			firewall_mode = false
			defender_toggle_quarantine.emit()
			_mensaje_temp("Modo especial cancelado. Volviendo a bloqueo de aristas.")
			return

	# ─── Click izquierdo ──────────────────────────────────────
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if input_scheme == Scheme.KEYBOARD_ONLY:
			return
		if game_over or Time.get_ticks_msec() < _turn_locked_until:
			return
		var click_pos: Vector2 = event.position
		var vp_size: Vector2 = game.get_viewport_rect().size if game != null else Vector2(1280, 720)

		# Evitar clics sobre UI del tutorial
		if _is_tutorial_touch(click_pos):
			return

		# Clics sobre elementos de HUD táctico / dock / cámara
		if _handle_hud_click(click_pos, vp_size):
			return

		# Defender mode: clics en canvas
		if defender_mode:
			if _handle_defender_canvas_click(click_pos):
				return
			return

		# Modo atacante: clics en canvas
		if _handle_attacker_canvas_click(click_pos):
			return


# ─── Helpers de input que consultan al juego ─────────────────────

func _world_to_screen(pos: Vector2) -> Vector2:
	if game != null:
		var pan: Vector2 = game.topology_pan if "topology_pan" in game else Vector2.ZERO
		var zoom: float = game.topology_zoom if "topology_zoom" in game else 1.0
		return pos * zoom + pan
	return pos


func _sync_defender_context() -> void:
	if game != null:
		game.set("defender_context_node", _defender_context_node)
		if game.has_method("queue_redraw"):
			game.queue_redraw()


func _is_tutorial_touch(pos: Vector2) -> bool:
	if tutorial_player == null or not is_instance_valid(tutorial_player) or not tutorial_player.is_active:
		return false
	var vp_size: Vector2 = game.get_viewport_rect().size if game != null else Vector2(1280, 720)
	# Barra de controles del tutorial ubicada por encima del dock inferior (vp.y - 88..vp.y - 52)
	var bar_top: float = vp_size.y - 88.0
	if pos.y >= bar_top and pos.y <= vp_size.y - 52.0:
		return true
	# Panel flotante o recordatorio del tutorial
	if "_panel_rect" in tutorial_player and (tutorial_player._panel_rect as Rect2).grow(12.0).has_point(pos):
		return true
	return false


func _handle_hud_click(pos: Vector2, vp_size: Vector2) -> bool:
	# 1. Menú contextual abierto sobre un nodo (Defensor)
	if defender_mode and _defender_context_node != &"" and game != null and "node_positions" in game:
		var npos: Vector2 = game.node_positions.get(_defender_context_node, Vector2.ZERO) as Vector2
		var screen_pos: Vector2 = _world_to_screen(npos)
		var btn_fw := Rect2(screen_pos.x - 110.0, screen_pos.y - 50.0, 105.0, 36.0)
		var btn_q := Rect2(screen_pos.x + 5.0, screen_pos.y - 50.0, 115.0, 36.0)
		var btn_close := Rect2(screen_pos.x + 125.0, screen_pos.y - 50.0, 32.0, 36.0)

		if btn_fw.has_point(pos):
			var target := _defender_context_node
			_defender_context_node = &""
			_sync_defender_context()
			if _tutorial_blocks("input"):
				_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
				return true
			defender_place_firewall.emit(target)
			return true
		elif btn_q.has_point(pos):
			var target := _defender_context_node
			_defender_context_node = &""
			_sync_defender_context()
			if _tutorial_blocks("input"):
				_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
				return true
			defender_quarantine_node.emit(target)
			return true
		elif btn_close.has_point(pos):
			_defender_context_node = &""
			_sync_defender_context()
			return true
		else:
			_defender_context_node = &""
			_sync_defender_context()

	# 2. Perks / Herramientas en la Barra Superior (y <= 52.0)
	if pos.y <= 52.0:
		var current_mode := "heist"
		if defender_mode:
			current_mode = "defender"
		elif hacker_mode:
			current_mode = "hacker"

		var is_fog: bool = false
		var is_telem: bool = false
		var extra_ctx: Dictionary = {}
		if defender_mode and game != null and "_defender_brain" in game and game._defender_brain != null:
			var db = game._defender_brain
			is_fog = bool(db.get("fog_of_war"))
			is_telem = bool(db.get("telemetry_intercepted"))
			var fws: Dictionary = db.node_firewalls if "node_firewalls" in db else {}
			var max_fw: int = int(db.get("max_firewalls"))
			var q_cnt: int = int(db.get("quarantined_count"))
			var max_q: int = int(db.get("max_quarantines"))
			var ep: Array = db.enemy_path if "enemy_path" in db else []
			var md_hops: int = -1
			if "_multi_daemon" in game and game._multi_daemon != null and game._multi_daemon.is_active():
				md_hops = int(game._multi_daemon.min_hops_to_exit(game.graph, game.runtime))
			var th: int = md_hops if md_hops >= 0 else (ep.size() - 1 if ep.size() > 1 else 3)
			extra_ctx = {
				"firewalls_left": maxi(0, max_fw - fws.size()),
				"quarantines_left": maxi(0, max_q - q_cnt),
				"radar_charges": int(db.get("radar_charges")),
				"radar_turns": int(db.get("radar_turns_remaining")),
				"threat_hops": th,
			}

		var hs: Dictionary = game.hacker_state if (game != null and "hacker_state" in game and game.hacker_state != null) else {}
		var p_fnt: Font = game.font if (game != null and "font" in game) else null
		var p_fsz: int = game.font_size if (game != null and "font_size" in game) else 14

		var perk_pills := GameRendererClass.get_top_perk_rects(vp_size, current_mode, is_fog, is_telem, p_fnt, p_fsz, hs, extra_ctx)
		for p in perk_pills:
			var r: Rect2 = p["rect"]
			if r.grow(4.0).has_point(pos):
				match p["id"]:
					"scan":
						if _tutorial_blocks("scan"):
							_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
							return true
						scan_requested.emit()
						return true
					"bypass", "escalate", "persist", "decoy":
						if _tutorial_blocks(str(p["id"])):
							_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
							return true
						exploit_used.emit(p["id"])
						return true
					"edges":
						if _tutorial_blocks("block_edge"):
							_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
							return true
						quarantine_mode = false
						firewall_mode = false
						defender_toggle_quarantine.emit()
						_mensaje_temp("Modo Aristas activo [1]: Haz clic en las líneas para bloquear.")
						return true
					"firewall":
						if _tutorial_blocks("firewall"):
							_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
							return true
						quarantine_mode = false
						defender_toggle_firewall.emit()
						return true
					"quarantine":
						if _tutorial_blocks("quarantine"):
							_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
							return true
						firewall_mode = false
						quarantine_mode = not quarantine_mode
						defender_toggle_quarantine.emit()
						return true
					"radar":
						if _tutorial_blocks("radar"):
							_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
							return true
						toggle_optimal_route.emit()
						return true
					"tab_neighbor":
						cycle_neighbor.emit(1)
						return true
					"optimal_route", "distance_target":
						toggle_optimal_route.emit()
						return true
					"terminal":
						if game != null and "_terminal_overlay" in game and game._terminal_overlay != null:
							game._terminal_overlay.toggle()
							game.queue_redraw()
						return true
				return true

	# 3. Barra Inferior Táctica (y >= vp_size.y - 48.0)
	if pos.y >= vp_size.y - 48.0:
		var btn_cli := Rect2(vp_size.x - 295.0, vp_size.y - 42.0, 55.0, 38.0)
		var btn_center := Rect2(vp_size.x - 235.0, vp_size.y - 42.0, 85.0, 38.0)
		var btn_zoom_out := Rect2(vp_size.x - 145.0, vp_size.y - 42.0, 32.0, 38.0)
		var btn_zoom_in := Rect2(vp_size.x - 108.0, vp_size.y - 42.0, 32.0, 38.0)
		var btn_pause := Rect2(vp_size.x - 71.0, vp_size.y - 42.0, 55.0, 38.0)
		var confirm_w := 260.0
		if selected_neighbor != &"":
			var p_fnt: Font = game.font if (game != null and "font" in game) else null
			var p_fsz: int = game.font_size if (game != null and "font_size" in game) else 14
			var nc: Dictionary = game.node_cache if (game != null and "node_cache" in game) else {}
			var sel_display: String = GameRendererClass.resolve_node_display_name(selected_neighbor, nc)
			var m_txt := "⏭ CONFIRMAR: %s" % sel_display
			var measured_w: float = p_fnt.get_string_size(m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, p_fsz - 1).x if p_fnt != null else (float(m_txt.length()) * 8.0)
			confirm_w = maxf(260.0, measured_w + 32.0)
		var confirm_rect := Rect2((vp_size.x - confirm_w) * 0.5, vp_size.y - 42.0, confirm_w, 38.0)

		if btn_cli.has_point(pos):
			if game != null and "_terminal_overlay" in game and game._terminal_overlay != null:
				game._terminal_overlay.toggle()
				game.queue_redraw()
			return true
		elif btn_center.has_point(pos):
			if game != null and game.has_method("reset_pan_zoom"):
				game.reset_pan_zoom()
			return true
		elif btn_zoom_out.has_point(pos):
			if game != null and game.has_method("zoom_out"):
				game.zoom_out(vp_size / 2.0)
			return true
		elif btn_zoom_in.has_point(pos):
			if game != null and game.has_method("zoom_in"):
				game.zoom_in(vp_size / 2.0)
			return true
		elif btn_pause.has_point(pos):
			pause_toggle_requested.emit()
			return true
		elif selected_neighbor != &"" and not defender_mode and not game_over and confirm_rect.has_point(pos):
			if _tutorial_blocks("move"):
				_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
				return true
			if not _es_vecino_valido(selected_neighbor):
				return true
			if _tutorial_blocks_move_to(selected_neighbor):
				_mensaje_temp("[!] Tutorial: selecciona el nodo indicado antes de avanzar")
				return true
			move_requested.emit(selected_neighbor)
			return true

		# Dock inferior en modo Hacker (la barra de tutorial vive arriba en vp.y - 88..vp.y - 52, 0 solapes)
		if hacker_mode and not game_over:
			var scan_rect := Rect2(16.0, vp_size.y - 48.0, 95.0, 42.0)
			var bypass_rect := Rect2(116.0, vp_size.y - 48.0, 110.0, 42.0)
			var escalate_rect := Rect2(231.0, vp_size.y - 48.0, 120.0, 42.0)
			var persist_rect := Rect2(356.0, vp_size.y - 48.0, 115.0, 42.0)
			var decoy_rect := Rect2(476.0, vp_size.y - 48.0, 130.0, 42.0)

			if scan_rect.has_point(pos):
				if _tutorial_blocks("scan"):
					_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
					return true
				scan_requested.emit()
				return true
			elif bypass_rect.has_point(pos):
				if _tutorial_blocks("bypass"):
					_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
					return true
				exploit_used.emit("bypass")
				return true
			elif escalate_rect.has_point(pos):
				if _tutorial_blocks("escalate"):
					_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
					return true
				exploit_used.emit("escalate")
				return true
			elif persist_rect.has_point(pos):
				if _tutorial_blocks("persist"):
					_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
					return true
				exploit_used.emit("persist")
				return true
			elif decoy_rect.has_point(pos):
				if _tutorial_blocks("decoy"):
					_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
					return true
				exploit_used.emit("decoy")
				return true

	return false


func _handle_defender_canvas_click(click_pos: Vector2) -> bool:
	if quarantine_mode and not game_over:
		var node_id: StringName = _find_node_at_pos_firewall(click_pos)
		if node_id != &"":
			if _tutorial_blocks("quarantine"):
				_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
				return true
			quarantine_mode = false
			defender_quarantine_node.emit(node_id)
			return true
		else:
			quarantine_mode = false
			defender_toggle_quarantine.emit()
			_mensaje_temp("Cuarentena cancelada. Haz clic en una arista para bloquear.")
			return true
	elif firewall_mode and not game_over:
		var node_id: StringName = _find_node_at_pos_firewall(click_pos)
		if node_id != &"":
			if _tutorial_blocks("firewall"):
				_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
				return true
			firewall_mode = false
			defender_place_firewall.emit(node_id)
			return true
		else:
			firewall_mode = false
			defender_toggle_firewall.emit()
			_mensaje_temp("Modo Firewall cancelado. Haz clic en una arista para bloquear.")
			return true
	else:
		# Si no hay herramienta activa, un clic en un Nodo Dorado sin asegurar ejecuta Anclaje EDR;
		# en otro nodo abre el menú contextual.
		var node_id: StringName = _find_node_at_pos(click_pos)
		if node_id != &"":
			var b_nodes: Array = game.get("bonus_nodes") if (game != null and "bonus_nodes" in game) else []
			var b_visited: Array = game.get("bonus_visitados") if (game != null and "bonus_visitados" in game) else []
			if (node_id in b_nodes) and not (node_id in b_visited):
				defender_anchor_golden_node.emit(node_id)
				return true
			var d_nodes: Dictionary = game.get("data_nodes") if (game != null and "data_nodes" in game and game.get("data_nodes") is Dictionary) else {}
			var d_visited: Array = game.get("data_nodes_visited") if (game != null and "data_nodes_visited" in game) else []
			if d_nodes.has(str(node_id)) and not (node_id in d_visited):
				defender_extract_data_node.emit(node_id)
				return true
			_defender_context_node = node_id
			_sync_defender_context()
			_mensaje_temp("Nodo seleccionado: elige Firewall o Cuarentena")
			return true

		var edge_key: String = _find_edge_at_pos(click_pos)
		if edge_key != "":
			if _tutorial_blocks("block_edge"):
				_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
				return true
			defender_block_edge.emit(edge_key)
			return true
	return false


func _handle_attacker_canvas_click(click_pos: Vector2) -> bool:
	var clicked_node: StringName = _find_node_at_pos(click_pos)
	if clicked_node == &"" or clicked_node == player_pos:
		return false
	if _es_vecino_valido(clicked_node):
		if _tutorial_blocks("move"):
			_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
			return true
		if _tutorial_blocks_move_to(clicked_node):
			_mensaje_temp("[!] Tutorial: selecciona el nodo indicado antes de avanzar")
			return true
		selected_neighbor = clicked_node
		move_requested.emit(clicked_node)
		return true
	else:
		if _tutorial_blocks("move"):
			_mensaje_temp("[!] Tutorial: completa la acción indicada en el recordatorio primero")
			return true
		var path_to: Array[StringName] = _pathfind_to(player_pos, clicked_node)
		if path_to.size() >= 2:
			var first_step: StringName = path_to[1] as StringName
			var ekey: String = "%s→%s" % [player_pos, first_step]
			if not _is_edge_blocked(ekey):
				if _tutorial_blocks_move_to(first_step):
					_mensaje_temp("[!] Tutorial: selecciona el nodo indicado antes de avanzar")
					return true
				node_targeted.emit(clicked_node, first_step)
				return true
	return false


func _find_edge_at_pos(pos: Vector2) -> String:
	"""Delega a _edge_en_posicion del juego."""
	if game == null or not game.has_method("_edge_en_posicion"):
		return ""
	return game._edge_en_posicion(_screen_to_world(pos))


func _find_node_at_pos(pos: Vector2) -> StringName:
	"""Delega a _nodo_en_posicion del juego."""
	if game == null or not game.has_method("_nodo_en_posicion"):
		return &""
	return game._nodo_en_posicion(_screen_to_world(pos))


func _find_node_at_pos_firewall(pos: Vector2) -> StringName:
	"""Delega a _nodo_en_posicion_firewall del juego."""
	if game == null or not game.has_method("_nodo_en_posicion_firewall"):
		return &""
	return game._nodo_en_posicion_firewall(_screen_to_world(pos))


func _es_vecino_valido(nid: StringName) -> bool:
	"""Delega a _vecinos_jugador del juego."""
	if game == null or not game.has_method("_vecinos_jugador"):
		return false
	var vecinos: Array = game._vecinos_jugador()
	return nid in vecinos


func _is_edge_blocked(ekey: String) -> bool:
	"""Delega a _is_blocked del juego."""
	if game == null or not game.has_method("_is_blocked"):
		return false
	return game._is_blocked(ekey)


const DefensivePathfinder = preload("res://core/agents/defensive_pathfinder.gd")

func _pathfind_to(from_id: StringName, to_id: StringName) -> Array[StringName]:
	"""Pathfinding usando DefensivePathfinder con el grafo/runtime del juego.

	Antes este método pasaba `null` como grafo a `find_path`, lo que hacía que
	siempre devolviera [] (los clics en nodos no-vecinos nunca generaban una
	ruta al primer paso). Ahora valida `game.graph` y `game.runtime` y usa
	`find_path_with_cost` para respetar bloqueos/firewalls activos.
	Devuelve [] y registra un error si las referencias no son válidas.
	(fase-0/slice-1, tarea 1.1)"""
	# Guard contra grafo/runtime nulo o freed: sin ellos no hay pathfinding
	# seguro. La evaluación cortocircuita (||) para no tocar .graph si game
	# ya es inválido.
	if game == null or not is_instance_valid(game) \
			or not is_instance_valid(game.graph) or not is_instance_valid(game.runtime):
		push_error("InputHandler._pathfind_to: game/graph/runtime inválido — no se puede calcular la ruta")
		return []
	var resultado: Dictionary = DefensivePathfinder.find_path_with_cost(
		game.graph, from_id, to_id, game.runtime)
	if not resultado.get("reachable", false):
		return []
	return resultado["path"]


func _mensaje_temp(texto: String) -> void:
	"""Establece mensaje de estado temporal."""
	if game == null:
		return
	game.set("mensaje_estado", texto)
	if game.has_method("queue_redraw"):
		game.queue_redraw()


func _tutorial_blocks(action_type: String) -> bool:
	"""True si el tutorial está activo e impide ejecutar `action_type` ahora mismo."""
	if tutorial_player == null or not is_instance_valid(tutorial_player) or not tutorial_player.is_active:
		return false
	return not tutorial_player.can_perform_action(action_type)


func _tutorial_blocks_move_to(dest_node: StringName) -> bool:
	if tutorial_player == null or not is_instance_valid(tutorial_player) or not tutorial_player.is_active:
		return false
	if tutorial_player.has_method("can_move_to"):
		return not bool(tutorial_player.call("can_move_to", str(dest_node)))
	return not tutorial_player.can_perform_action("move")
