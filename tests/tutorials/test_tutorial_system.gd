extends Node

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("--- TUTORIAL SYSTEM TEST ---")

	var tutorial_scene = preload("res://juego/tutorials/tutorial_player.tscn")
	var tutorial_root = tutorial_scene.instantiate()
	get_tree().root.add_child(tutorial_root)
	var tp = tutorial_root.get_node("Control")
	await get_tree().process_frame

	# TEST 1: JSON loads
	var loaded: bool = tp.load_tutorial("res://juego/tutorials/data/tut1_movimiento.json")
	if loaded and tp.steps.size() == 8:
		print("PASS: tutorial JSON carga (8 pasos)")
		passed += 1
	else:
		print("FAIL: tutorial JSON no cargo (loaded=%s steps=%d)" % [loaded, tp.steps.size()])
		failed += 1

	# TEST 2: Start at step 0
	tp.start()
	if tp.is_active and tp.current_step_index == 0:
		print("PASS: inicia en paso 0")
		passed += 1
	else:
		print("FAIL: no inicio (active=%s step=%d)" % [tp.is_active, tp.current_step_index])
		failed += 1

	# TEST 3: Step data correct
	var step0: Dictionary = tp.steps[0]
	if step0.get("id", "") == "intro" and step0.get("pause_game", false) == true:
		print("PASS: paso 0 correcto (id=intro)")
		passed += 1
	else:
		print("FAIL: paso 0 datos: %s" % str(step0))
		failed += 1

	# TEST 4: Advance works (step 0 has no action_required)
	tp.advance()
	if tp.current_step_index == 1:
		print("PASS: advance() → paso 1")
		passed += 1
	else:
		print("FAIL: advance() fallo (step=%d)" % tp.current_step_index)
		failed += 1

	# TEST 5: Step 1 has pause
	if tp.is_game_paused():
		print("PASS: is_game_paused()=true en paso 1")
		passed += 1
	else:
		print("FAIL: is_game_paused()=false en paso 1")
		failed += 1

	# TEST 6: Step 3 has action_required="move"
	var step3: Dictionary = tp.steps[3]
	if step3.get("action_required", "") == "move":
		print("PASS: paso 3 tiene action_required=move")
		passed += 1
	else:
		print("FAIL: paso 3 action_required=%s" % step3.get("action_required"))
		failed += 1

	# TEST 7: Advance to step 2 (step 1 has no action_required)
	tp.advance()
	if tp.current_step_index == 2:
		print("PASS: advance() → paso 2")
		passed += 1
	else:
		print("FAIL: advance() a paso 2 fallo (step=%d)" % tp.current_step_index)
		failed += 1

	# Advance through step 2 (move_basics, no action_required) to step 3
	tp.advance()

	# TEST 8: Action required blocks advance at step 3 + can_perform_action
	# restringe a la acción requerida (Slice 3.8 v2)
	tp.advance()
	if tp.current_step_index == 3 and tp._waiting_for_action:
		print("PASS: action_required bloquea advance")
		passed += 1
	else:
		print("FAIL: no bloqueo (step=%d wait=%s)" % [tp.current_step_index, tp._waiting_for_action])
		failed += 1

	# TEST 9: can_perform_action permite SOLO la acción requerida
	if tp.can_perform_action("move") and not tp.can_perform_action("input") and not tp.can_perform_action("scan"):
		print("PASS: can_perform_action restringe a la acción requerida")
		passed += 1
	else:
		print("FAIL: can_perform_action (move=%s input=%s scan=%s)" % [tp.can_perform_action("move"), tp.can_perform_action("input"), tp.can_perform_action("scan")])
		failed += 1

	# TEST 10: notify_action cumple SIN avanzar (espera confirmación con Enter)
	tp.notify_action("move")
	if tp._action_fulfilled and tp.current_step_index == 3:
		print("PASS: notify_action() cumple y espera confirmación [Enter]")
		passed += 1
	else:
		print("FAIL: notify_action() (step=%d fulfilled=%s)" % [tp.current_step_index, tp._action_fulfilled])
		failed += 1

	# TEST 11: advance() tras la acción cumplida avanza a paso 4
	tp.advance()
	if tp.current_step_index == 4:
		print("PASS: advance() avanza tras acción cumplida")
		passed += 1
	else:
		print("FAIL: advance() tras acción (step=%d)" % tp.current_step_index)
		failed += 1

	# TEST 12: Highlight nodes on step with highlights (step 4: after_first_move)
	var highlights: Array = tp.get_highlight_nodes()
	if highlights.size() == 2 and highlights[0] == "Relay" and highlights[1] == "Target":
		print("PASS: get_highlight_nodes() correcto")
		passed += 1
	else:
		print("FAIL: highlights: %s (step=%d)" % [str(highlights), tp.current_step_index])
		failed += 1

	# TEST 13: Skip emits tutorial_skipped and NEVER emits tutorial_completed (no free 3★)
	var skip_completed_fired := [false]
	var skip_signal_fired := [false]
	tp.tutorial_completed.connect(func(_id: String) -> void: skip_completed_fired[0] = true)
	tp.tutorial_skipped.connect(func(_id: String) -> void: skip_signal_fired[0] = true)
	tp.skip()
	if not tp.is_active and tp.current_step_index == -1 and skip_signal_fired[0] and not skip_completed_fired[0]:
		print("PASS: skip() desactiva y NO emite tutorial_completed")
		passed += 1
	else:
		print("FAIL: skip() (active=%s step=%d skipped=%s completed=%s)" % [tp.is_active, tp.current_step_index, skip_signal_fired[0], skip_completed_fired[0]])
		failed += 1

	# TEST 13b: Specific action validation (scan rejects bypass, accepts scan)
	tp.load_tutorial("res://juego/tutorials/data/tut_hacker_1.json")
	tp.start()
	tp.go_to_step(2)
	tp.notify_action("bypass")
	var rejected_wrong: bool = not tp._action_fulfilled
	tp.notify_action("scan")
	var accepted_right: bool = tp._action_fulfilled
	if rejected_wrong and accepted_right:
		print("PASS: validación estricta de acción (scan rechaza bypass y acepta scan)")
		passed += 1
	else:
		print("FAIL: validación estricta (rejected_wrong=%s accepted_right=%s)" % [rejected_wrong, accepted_right])
		failed += 1
	tp.skip()

	# TEST 14: Load tut2
	var loaded2: bool = tp.load_tutorial("res://juego/tutorials/data/tut2_perimetro.json")
	if loaded2 and tp.steps.size() == 7:
		print("PASS: tut2 carga (7 pasos)")
		passed += 1
	else:
		print("FAIL: tut2 no cargo")
		failed += 1

	# TEST 15: Load tut3
	var loaded3: bool = tp.load_tutorial("res://juego/tutorials/data/tut3_avanzado.json")
	if loaded3 and tp.steps.size() == 9:
		print("PASS: tut3 carga (9 pasos)")
		passed += 1
	else:
		print("FAIL: tut3 no cargo")
		failed += 1

	# TEST 16: is_game_paused on active tutorial
	tp.start()
	if tp.is_game_paused():
		print("PASS: is_game_paused() en tut3")
		passed += 1
	else:
		print("FAIL: is_game_paused() fallo")
		failed += 1

	# TEST 17: Load 4 modular hacker tutorials
	var h1_ok: bool = tp.load_tutorial("res://juego/tutorials/data/tut_hacker_1.json") and tp.steps.size() >= 5
	var h2_ok: bool = tp.load_tutorial("res://juego/tutorials/data/tut_hacker_2.json") and tp.steps.size() >= 5
	var h3_ok: bool = tp.load_tutorial("res://juego/tutorials/data/tut_hacker_3.json") and tp.steps.size() >= 5
	var h4_ok: bool = tp.load_tutorial("res://juego/tutorials/data/tut_hacker_4.json") and tp.steps.size() >= 5
	if h1_ok and h2_ok and h3_ok and h4_ok:
		print("PASS: 4 módulos de hacker cargan correctamente")
		passed += 1
	else:
		print("FAIL: módulos hacker carga (h1=%s h2=%s h3=%s h4=%s)" % [h1_ok, h2_ok, h3_ok, h4_ok])
		failed += 1

	# TEST 18: TutorialsMenu track switching
	var menu_scene = preload("res://escenas/main_menu/tutorials_menu.tscn")
	var menu = menu_scene.instantiate()
	get_tree().root.add_child(menu)
	await get_tree().process_frame

	if menu.current_track == menu.Track.GENERAL and menu._get_current_lessons().size() == 2:
		print("PASS: menu inicia en track GENERAL con 2 módulos")
		passed += 1
	else:
		print("FAIL: menu inicio track=%s" % str(menu.current_track))
		failed += 1

	# Simular flecha derecha para cambiar a HEIST
	var ev_right := InputEventKey.new()
	ev_right.pressed = true
	ev_right.keycode = KEY_RIGHT
	menu._input(ev_right)
	if menu.current_track == menu.Track.HEIST and menu._get_current_lessons().size() == 4:
		print("PASS: menu cambia a HEIST con 4 módulos")
		passed += 1
	else:
		print("FAIL: menu HEIST fallo (track=%s size=%d)" % [str(menu.current_track), menu._get_current_lessons().size()])
		failed += 1

	# Cambiar a HACKER y verificar 4 módulos modulares
	menu._input(ev_right) # HACKER
	var hacker_lessons = menu._get_current_lessons()
	if menu.current_track == menu.Track.HACKER and hacker_lessons.size() == 4:
		print("PASS: menu cambia a HACKER con 4 módulos secuenciales")
		passed += 1
	else:
		print("FAIL: menu HACKER fallo (size=%d)" % hacker_lessons.size())
		failed += 1

	menu._input(ev_right) # DEFENDER
	# TEST 19: Defender track is active and exposes 4 lessons
	var def_lessons = menu._get_current_lessons()
	if menu.current_track == menu.Track.DEFENDER and def_lessons.size() == 4:
		print("PASS: menu cambia a DEFENDER con 4 módulos interactivos")
		passed += 1
	else:
		print("FAIL: menu DEFENDER fallo (size=%d)" % def_lessons.size())
		failed += 1

	# TEST 19b: Todos los nuevos tutoriales de paridad cargan limpiamente
	var all_parity_ok: bool = true
	for p_path: String in [
		"res://juego/tutorials/data/tut_heist_3.json",
		"res://juego/tutorials/data/tut_heist_4.json",
		"res://juego/tutorials/data/tut_defensa_3.json",
		"res://juego/tutorials/data/tut_defensa_4.json",
	]:
		if not tp.load_tutorial(p_path) or tp.steps.size() < 5:
			all_parity_ok = false
	if all_parity_ok:
		print("PASS: tut_heist_3/4 y tut_defensa_3/4 cargan con >= 5 pasos")
		passed += 1
	else:
		print("FAIL: alguno de los tutoriales de paridad no cargó")
		failed += 1

	# TEST 20: Tutorial launch sets SceneParams.level_key
	menu.current_track = menu.Track.GENERAL
	menu.selected_idx = 0
	SceneParams.reset()
	menu._launch(&"tutorial1")
	if SceneParams.level_key == "tutorial1":
		print("PASS: menu._launch sets SceneParams.level_key")
		passed += 1
	else:
		print("FAIL: menu._launch level_key='%s'" % SceneParams.level_key)
		failed += 1

	# TEST 21: ProgressUtil.guardar_progreso and get_stars
	var ProgressUtilClass = preload("res://juego/utils/progress_util.gd")
	ProgressUtilClass.guardar_progreso("test_tutorial_demo", 3)
	if ProgressUtilClass.get_stars("test_tutorial_demo") == 3:
		print("PASS: ProgressUtil.guardar_progreso guarda y recupera 3 estrellas")
		passed += 1
	else:
		print("FAIL: ProgressUtil.guardar_progreso fallo")
		failed += 1

	# TEST 22: Unified bottom-docked tutorial layout (zero upper graph overlap)
	var TutorialRenderClass = preload("res://juego/tutorials/tutorial_render.gd")
	var tr = TutorialRenderClass.new()
	tr.setup(ThemeDB.fallback_font)
	var vp := Vector2(1280.0, 720.0)
	var ctrl_y: float = TutorialRenderClass.get_controls_bar_y(vp)
	var fp: Dictionary = tr._floating_panel_layout(vp, "Escalate [2] te da acceso a servidores protegidos.", "top")
	var fp_rect: Rect2 = fp["rect"]
	var next_rect: Rect2 = tr._get_next_button_rect(fp_rect, vp)
	var rem: Dictionary = tr._action_reminder_layout({"action_required": "escalate", "title": "Escalate", "hint": "Pulsa [2]"}, vp, 12, false)
	var rem_rect: Rect2 = rem["rect"]
	if fp_rect.position.y > 300.0 and fp_rect.end.y <= ctrl_y and fp_rect.encloses(next_rect) and rem_rect.position.y > 300.0 and rem_rect.end.y <= ctrl_y:
		print("PASS: TutorialRender acopla tarjetas abajo con boton Siguiente interno sin tapar topologia superior")
		passed += 1
	else:
		print("FAIL: TutorialRender layout fp=%s next=%s rem=%s ctrl_y=%.1f" % [str(fp_rect), str(next_rect), str(rem_rect), ctrl_y])
		failed += 1

	# TEST 23: Regresión tut6 budget >= 14 y tut_defensa_1 enemy_bypasses == 0
	SceneParams.reset()
	menu._launch(&"tutorial6")
	var tut6_ok: bool = SceneParams.max_movement_points >= 14
	SceneParams.reset()
	menu._launch(&"tut_defensa_1")
	var def1_ok: bool = SceneParams.defender_enemy_bypasses == 0
	if tut6_ok and def1_ok:
		print("PASS: tut6 presupuesto >= 14 y tut_defensa_1 enemy_bypasses == 0")
		passed += 1
	else:
		print("FAIL: tut6_ok=%s def1_ok=%s" % [tut6_ok, def1_ok])
		failed += 1

	# TEST 24: Regresión show_completion_step() retiene último paso y can_move_to() permite desvíos
	tp.load_tutorial("res://juego/tutorials/data/tut1_movimiento.json")
	tp.start()
	var held_final: bool = tp.show_completion_step() and tp.is_active and tp.current_step_index == tp.steps.size() - 1
	tp.load_tutorial("res://juego/tutorials/data/tut3_avanzado.json")
	tp.start()
	tp.go_to_step(7) # move_to:DMZ
	var mock_g := _MockDetourGame.new()
	tp.game = mock_g
	var detour_allowed: bool = tp.can_move_to("IDS") and tp.can_move_to("DMZ")
	tp.game = null
	mock_g.free()
	if held_final and detour_allowed and tr._get_action_short_name("win_level") == "OBJETIVO":
		print("PASS: show_completion_step() retiene paso final, can_move_to() permite desvíos y win_level legible")
		passed += 1
	else:
		print("FAIL: held_final=%s detour_allowed=%s label=%s" % [held_final, detour_allowed, tr._get_action_short_name("win_level")])
		failed += 1

	# TEST 25: Regresión overflow de texto en tarjeta de tutorial (wrap a 16px == draw a 16px)
	var long_txt := "Aquí combinas tres reglas clave: nodo intermedio (DMZ), sensores de alerta y límite de 8 turnos."
	var fp_long: Dictionary = tr._floating_panel_layout(vp, long_txt, "top", 16)
	var fp_long_rect: Rect2 = fp_long["rect"]
	var fp_long_lines: Array = fp_long["lines"]
	var max_line_w: float = 0.0
	for l_str in fp_long_lines:
		var lw: float = ThemeDB.fallback_font.get_string_size(str(l_str), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		max_line_w = maxf(max_line_w, lw)
	if fp_long_lines.size() >= 2 and max_line_w <= fp_long_rect.size.x - 32.0:
		print("PASS: TutorialRender ajusta líneas a 16px dentro del ancho de la tarjeta (%.1f <= %.1f)" % [max_line_w, fp_long_rect.size.x - 32.0])
		passed += 1
	else:
		print("FAIL: TutorialRender overflow max_w=%.1f card_w=%.1f lines=%d" % [max_line_w, fp_long_rect.size.x, fp_long_lines.size()])
		failed += 1

	# TEST 26: Regresión estrellas tutorial6 y tut_heist_3 usan TUTORIAL_PARS (no 1★ legacy)
	var ProgressServiceClass = preload("res://juego/ataque/progress_service.gd")
	var ps = ProgressServiceClass.new()
	var mg := _MockStarGame.new()
	mg.level_key = "tutorial6"
	mg.turn = 4
	mg.player_total_cost = 11.0
	mg.movement_points = 3
	mg.max_movement_points = 14
	ps.setup(mg)
	var s_tut6: int = ps.calculate_stars()
	mg.level_key = "tut_heist_3"
	mg.turn = 5
	mg.player_total_cost = 9.0
	mg.movement_points = 1
	mg.max_movement_points = 12
	var s_h3: int = ps.calculate_stars()
	mg.free()
	if s_tut6 == 3 and s_h3 == 3:
		print("PASS: tutorial6 (4t/11.0c) y tut_heist_3 (5t/9.0c) otorgan 3★ vía TUTORIAL_PARS")
		passed += 1
	else:
		print("FAIL: TUTORIAL_PARS estrellas tut6=%d tut_heist_3=%d" % [s_tut6, s_h3])
		failed += 1

	menu.queue_free()
	_quit()


class _MockDetourGame extends Node:
	func _vecinos_jugador() -> Array:
		return [&"IDS"]


class _MockStarGame extends Node:
	var level_key: String = ""
	var graph_path: String = ""
	var turn: int = 0
	var max_turns: int = 12
	var player_total_cost: float = 0.0
	var movement_points: int = 0
	var max_movement_points: int = 0
	var STAR_THRESHOLDS: Array = [1.1, 1.5]
	var bonus_nodes: Array = []
	var bonus_visitados: Array = []
	var hacker_mode: bool = false
	var hacker_state: Dictionary = {}
	var route_hint_used: bool = false


func _quit() -> void:
	print("---")
	print("Results: %d passed, %d failed" % [passed, failed])
	await get_tree().create_timer(0.05).timeout
	get_tree().quit(0 if failed == 0 else 1)
