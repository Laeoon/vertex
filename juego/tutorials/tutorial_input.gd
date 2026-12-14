class_name TutorialInput
extends Node

## Input del tutorial — P3 de la descomposición de tutorial_player.gd,
## al estilo de juego/ataque/input_handler.gd.
##
## Traduce el teclado y el hover del mouse a acciones semánticas del
## tutorial y emite señales; el nodo tutorial_player las conecta a sus
## delegates del logic/glossary. También posee el estado de tooltips
## (texto, objetivo, timer y hotspots): update_hover(delta) lo actualiza
## (lo llama el player desde _process) y el renderer lee tooltip_text para
## dibujar el globito. Nada externo consumía las viejas vars _tooltip_*.
##
## El player se referencia sin tipo (patrón const preload + var sin tipo
## del proyecto). Verificación: compilación + suite + test_tutorial_system.

signal previous_requested()
signal skip_requested()
signal toggle_step_index_requested()
signal toggle_glossary_requested()
signal hint_requested()
signal help_toggled()
signal next_requested()

var player = null
var render = null

# Estado de tooltips porte de tutorial_player.gd
var tooltip_text: String = ""
var _tooltip_target: String = ""
var _tooltip_timer: float = 0.0
var _tooltip_delay: float = 0.5
var _tooltip_buttons: Array[Dictionary] = []


func setup(p_player, p_render) -> void:
	player = p_player
	render = p_render


## Puerto del viejo tutorial_player._input() (solo teclado).
func _input(event: InputEvent) -> void:
	if player == null:
		return
	var qa_panel: Node = get_node_or_null("/root/QaPanel")
	if qa_panel != null and qa_panel.has_method("is_open") and bool(qa_panel.call("is_open")):
		return
	var glossary_open: bool = player._glossary != null and player._glossary.is_open()
	if not player.is_active and not glossary_open:
		return

	# Si el Glosario está abierto, consumir navegación y cierre para no mover el tablero
	if glossary_open:
		if event is InputEventKey and event.pressed:
			var gk: InputEventKey = event as InputEventKey
			var vp_h: float = player.get_viewport_rect().size.y
			match gk.keycode:
				KEY_DOWN, KEY_PAGEDOWN:
					player._glossary.scroll_by(48.0, vp_h)
					player.queue_redraw()
					get_viewport().set_input_as_handled()
					return
				KEY_UP, KEY_PAGEUP:
					player._glossary.scroll_by(-48.0, vp_h)
					player.queue_redraw()
					get_viewport().set_input_as_handled()
					return
				KEY_ESCAPE, KEY_G:
					if not gk.echo:
						toggle_glossary_requested.emit()
						player.queue_redraw()
					get_viewport().set_input_as_handled()
					return
		return

	if event is InputEventKey and event.pressed:
		var k: InputEventKey = event as InputEventKey
		# Dejar pasar atajos globales de QA (F2 / Ctrl+Shift+Q) sin tragarlos
		if k.keycode == KEY_F2 or (k.keycode == KEY_Q and k.ctrl_pressed and k.shift_pressed):
			return
		if k.echo:
			if player.is_game_paused():
				get_viewport().set_input_as_handled()
			return
		match k.keycode:
			KEY_LEFT, KEY_BACKSPACE:
				previous_requested.emit()
				get_viewport().set_input_as_handled()
				return
			KEY_ESCAPE:
				if player._show_step_index:
					toggle_step_index_requested.emit()
				elif player._show_help_overlay:
					help_toggled.emit()
				else:
					skip_requested.emit()
				get_viewport().set_input_as_handled()
				return
			KEY_I:
				toggle_step_index_requested.emit()
				_tooltip_reset()
				get_viewport().set_input_as_handled()
				return
			KEY_G:
				toggle_glossary_requested.emit()
				_tooltip_reset()
				get_viewport().set_input_as_handled()
				return
			KEY_H:
				if player._waiting_for_action:
					hint_requested.emit()
				else:
					help_toggled.emit()
				get_viewport().set_input_as_handled()
				return
			KEY_ENTER, KEY_SPACE:
				# En pasos de acción solo avanza si la acción YA se cumplió; si no,
				# deja pasar al juego SOLO tras un cooldown breve de 220ms para evitar
				# que pulsaciones rápidas de Enter al leer disparen un movimiento accidental.
				if player._waiting_for_action:
					if player._action_fulfilled:
						next_requested.emit()
						get_viewport().set_input_as_handled()
					elif Time.get_ticks_msec() - int(player._step_entered_msec) < 220:
						get_viewport().set_input_as_handled()
				else:
					next_requested.emit()
					get_viewport().set_input_as_handled()
				return
		# Si el tutorial pausa el tablero (paso informativo o acción ya cumplida),
		# consumir cualquier otra tecla para impedir fugas hacia InputHandler.
		if player.is_game_paused():
			get_viewport().set_input_as_handled()
			return

	# Clic con mouse o Tap táctil en botones del tutorial
	var is_click := false
	var click_pos := Vector2.ZERO
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		is_click = true
		click_pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		is_click = true
		click_pos = event.position

	if is_click:
		var vp_size: Vector2 = player.get_viewport_rect().size

		# 0. Si el índice de pasos [I] está abierto, permitir clic directo en cualquier paso
		if player._show_step_index and render != null and render.has_method("get_step_index_item_rects"):
			var item_rects: Array = render.get_step_index_item_rects(vp_size, player.steps.size())
			for idx: int in range(item_rects.size()):
				var ir: Rect2 = item_rects[idx]
				if ir.has_point(click_pos):
					player.go_to_step(idx)
					player._show_step_index = false
					player.queue_redraw()
					get_viewport().set_input_as_handled()
					return

		# 1. Botón siguiente (en pasos informativos)
		if not player._waiting_for_action:
			var btn_rect: Rect2 = render._get_next_button_rect(player._panel_rect, vp_size)
			if btn_rect.grow(10.0).has_point(click_pos):
				next_requested.emit()
				get_viewport().set_input_as_handled()
				return
		else:
			# En pasos de acción, si ya se cumplió, clic en el panel o botón continuar avanza
			if player._action_fulfilled:
				var panel_r: Rect2 = player._panel_rect
				if panel_r.grow(12.0).has_point(click_pos):
					next_requested.emit()
					get_viewport().set_input_as_handled()
					return

		# 2. Botones de barra inferior (Anterior, Saltar, Índice, Glosario, Pista)
		var pill_rects: Array = []
		if render != null and render.has_method("get_controls_pill_rects"):
			pill_rects = render.get_controls_pill_rects(vp_size)
		for p in pill_rects:
			var r: Rect2 = p["rect"]
			if r.grow(4.0).has_point(click_pos):
				match p["id"]:
					"previous":
						previous_requested.emit()
						get_viewport().set_input_as_handled()
						return
					"skip":
						skip_requested.emit()
						get_viewport().set_input_as_handled()
						return
					"index":
						toggle_step_index_requested.emit()
						get_viewport().set_input_as_handled()
						return
					"glossary":
						toggle_glossary_requested.emit()
						get_viewport().set_input_as_handled()
						return
					"hint":
						if player._waiting_for_action:
							hint_requested.emit()
						else:
							help_toggled.emit()
						get_viewport().set_input_as_handled()
						return

		# Si el tutorial pausa el tablero (leyendo texto o esperando [Enter] tras cumplir acción),
		# bloquear clics/taps sobre nodos y botones del tablero para evitar movimientos accidentales.
		if player.is_game_paused():
			get_viewport().set_input_as_handled()
			return


## Puerto de los viejos tutorial_player._update_tooltip_buttons() y
## _check_tooltip_hover(): reconstruye los hotspots (geometría del render) y
## actualiza el texto del tooltip según el hover del mouse.
func update_hover(delta: float) -> void:
	if player == null or render == null:
		return
	_tooltip_buttons = render._build_tooltip_buttons(player.get_viewport_rect().size, player._waiting_for_action, player._panel_rect)

	var mouse_pos: Vector2 = player.get_viewport().get_mouse_position()
	var found: String = ""
	for btn in _tooltip_buttons:
		var r: Rect2 = btn["rect"]
		if r.has_point(mouse_pos):
			found = btn["text"]
			break

	if found != _tooltip_target:
		_tooltip_target = found
		_tooltip_timer = 0.0
		tooltip_text = ""

	if _tooltip_target != "":
		_tooltip_timer += delta
		if _tooltip_timer >= _tooltip_delay:
			tooltip_text = _tooltip_target
	else:
		tooltip_text = ""
		_tooltip_target = ""


func _tooltip_reset() -> void:
	tooltip_text = ""
