class_name Profile
extends Control

## Profile Controller
## Implements full interactivity for LA BÓVEDA // 5-Tab Hub using native Control containers.

const BrandClass = preload("res://juego/ui/brand.gd")
const LevelRegistryClass = preload("res://juego/system/level_registry.gd")
const ProfileRendererClass = preload("res://escenas/menu/profile_renderer.gd")
const ProgressUtilClass = preload("res://juego/utils/progress_util.gd")
const VaultStoreClass = preload("res://juego/system/vault_store.gd")
const VaultModules = preload("res://juego/ui/vault_modules.gd")
const SlotManagerClass = preload("res://juego/system/slot_manager.gd")

const PATH_UNIX_SHELL_ENGINE: String = "res://juego/system/unix_shell_engine.gd"
const PATH_TAB_BADGES: String = "res://escenas/menu/vault/vault_badges_tab.gd"
const PATH_TAB_TERMLINK: String = "res://escenas/menu/vault/vault_termlink_tab.gd"
const PATH_TAB_ACADEMIA: String = "res://escenas/menu/vault/vault_academia_tab.gd"
const PATH_ACADEMY_APP: String = "res://escenas/menu/vault/vault_academy_app.gd"
const PATH_TAB_MUSICBOX: String = "res://escenas/menu/vault/vault_musicbox_tab.gd"
const PATH_TAB_ARCADE: String = "res://escenas/menu/vault/vault_arcade_tab.gd"
const PATH_TAB_COSMETICS: String = "res://escenas/menu/vault/vault_cosmetics_tab.gd"

var font: Font
var font_size: int = 14
var big_font_size: int = 28
var _pulse: float = 0.0

var _shell_engine_inst: RefCounted = null
var _shell_engine: RefCounted:
	get:
		if _shell_engine_inst == null:
			var shell_script: Script = load(PATH_UNIX_SHELL_ENGINE) as Script
			if shell_script != null:
				_shell_engine_inst = shell_script.new()
				_sync_shell_identity()
				_sync_decrypted_dossiers_to_vfs()
		return _shell_engine_inst
var _tab_built: Array[bool] = [false, false, false, false, false, false]
var _cli_course_started: bool = false
var _badges_canvas: Control = null
var _termlink_canvas: Control = null
var _academia_canvas: Control = null
var _academy_app: RefCounted = null
var _academy_overlay: Control = null
var _eq_control: Control = null
var _arcade_control: Control = null
var _cosmetics_control: Control = null
var _badges_tab: RefCounted = null
var _termlink_tab: RefCounted = null
var _musicbox_tab: RefCounted = null
var _arcade_tab: RefCounted = null
var _cosmetics_tab: RefCounted = null
var _courses_completed: Dictionary = {}

var player_name: String = "Jugador"
var _active_tab_idx: int = 0

var _selected_badge_idx: int = 0
var _featured_badge_title: String = "ENLACE INICIAL"
var _selected_enc_idx: int = 0
var _enc_unlocked: Dictionary = {}
var _enc_attempts: int = 4
var _enc_console_lines: Array = ["VERTEX // KERNEL_LINK TERMLINK v4.08 Initialized.", "Type password or click hex candidate."]
var _enc_input_text: String = ""
var _removed_duds: Array = []

var _active_cli_course: int = 0
var _cli_course_step: int = 0
var _cli_output_lines: Array = ["VERTEX TERMINAL LAB v4.08", "Type 'help' or select course from left panel."]
var _cli_input_text: String = ""
var _cli_history: Array[String] = []
var _cli_history_idx: int = -1

var _music_filter_idx: int = 0
var _music_scroll_offset: int = 0
var _selected_music_idx: int = 0
var _pinned_menu_track: String = "Pink Bloom"
var _pinned_game_track: String = "Neon Subroutines"
var _music_is_playing: bool = true

var progress: Dictionary = {}
var _progress_cfg: ConfigFile = null
var _stats_cfg: ConfigFile = null

var stats: Dictionary = {
	"levels_completed": 0,
	"total_stars": 0,
	"play_time_seconds": 0,
	"best_streak": 0,
	"total_attempts": 0,
	"total_wins": 0,
	"total_losses": 0,
	"win_rate": 0.0,
	"levels_detail": [],
	"badges": [],
	"decrypted_enc_files": []
}

var world_progress: Dictionary = {
	"heist": {"stars": 0, "levels": []},
	"hacker": {"stars": 0, "levels": []},
	"cybersecurity": {"stars": 0, "levels": []},
}

# 2.5D Drum & _draw() Shell state (Phase B1)
var _drum_angle: float = 0.0
var _drum_target: float = 0.0
var _drum_vel: float = 0.0
var _drum_lock_flash: float = 1.0
var _active_slot: int = 1
var _hitboxes: Array[Dictionary] = []
var _idle_blink_accum: float = 0.0

# UI Container references
var _content_panel: PanelContainer
var _tab_containers: Array[Control] = []
# Tab modules are kept alive here so their signal lambdas stay valid.
var _tab_modules: Array[RefCounted] = []


func _ready() -> void:
	font = BrandClass.font_regular()
	font_size = ThemeDB.fallback_font_size
	big_font_size = font_size + 14
	_active_slot = SlotManagerClass.get_active_slot()
	_load_profile()
	_load_stats()
	_build_ui()
	
	var am = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_menu_music"):
		am.play_menu_music()

	var qa_panel: Node = get_node_or_null("/root/QaPanel")
	if qa_panel != null and qa_panel.has_signal("qa_state_changed"):
		qa_panel.qa_state_changed.connect(_on_qa_state_changed)


func _exit_tree() -> void:
	var qa_panel: Node = get_node_or_null("/root/QaPanel")
	if qa_panel != null and qa_panel.has_signal("qa_state_changed") and qa_panel.qa_state_changed.is_connected(_on_qa_state_changed):
		qa_panel.qa_state_changed.disconnect(_on_qa_state_changed)


func _on_qa_state_changed() -> void:
	_active_slot = SlotManagerClass.get_active_slot()
	_load_profile()
	_load_stats()
	if _termlink_tab != null and _termlink_tab.has_method("on_slot_changed"):
		_termlink_tab.on_slot_changed()
	if has_method("_sync_decrypted_dossiers_to_vfs"):
		call("_sync_decrypted_dossiers_to_vfs")
	if _termlink_canvas != null and is_instance_valid(_termlink_canvas):
		_termlink_canvas.queue_redraw()
	if _badges_canvas != null and is_instance_valid(_badges_canvas):
		_badges_canvas.queue_redraw()
	if _cosmetics_control != null and is_instance_valid(_cosmetics_control):
		_cosmetics_control.queue_redraw()
	if _academia_canvas != null and is_instance_valid(_academia_canvas):
		_academia_canvas.queue_redraw()
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta
	var diff: float = _drum_target - _drum_angle
	var force: float = diff * 180.0
	_drum_vel = (_drum_vel + force * delta) * exp(-13.0 * delta)
	_drum_angle += _drum_vel * delta
	_drum_lock_flash = maxf(0.0, _drum_lock_flash - delta * 2.4)

	if absf(diff) > 0.002 or absf(_drum_vel) > 0.002 or _drum_lock_flash > 0.01:
		queue_redraw()

	_idle_blink_accum += delta
	if _academy_overlay != null and is_instance_valid(_academy_overlay) and _academy_overlay.visible:
		var scr: int = _academy_app.get_screen() if _academy_app != null else -1
		# Screens 3 (EXERCISE), 5 (BOSS), 8 (SSH_LEVEL)
		if scr == 3 or scr == 5 or scr == 8:
			if _idle_blink_accum >= 0.5:
				_idle_blink_accum = 0.0
				_academy_overlay.queue_redraw()
	elif _active_tab_idx == 0 and _badges_canvas != null and is_instance_valid(_badges_canvas):
		if _idle_blink_accum >= 0.08:
			_idle_blink_accum = 0.0
			_badges_canvas.queue_redraw()
	elif _active_tab_idx == 1 and _termlink_canvas != null and is_instance_valid(_termlink_canvas):
		if _idle_blink_accum >= 0.45:
			_idle_blink_accum = 0.0
			_termlink_canvas.queue_redraw()
	elif _active_tab_idx == 2 and _academia_canvas != null and is_instance_valid(_academia_canvas):
		if _idle_blink_accum >= 0.25:
			_idle_blink_accum = 0.0
			_academia_canvas.queue_redraw()
	elif _active_tab_idx == 3 and _musicbox_tab != null:
		_musicbox_tab.tick(delta)
	elif _active_tab_idx == 4 and _arcade_tab != null:
		_arcade_tab.tick(delta)
	elif _active_tab_idx == 5 and _cosmetics_tab != null:
		_cosmetics_tab.tick(delta)


func _draw() -> void:
	var rank_info: Dictionary = ProfileRendererClass.get_rank_info(int(stats.get("total_stars", 0)))
	var shell_state: Dictionary = {
		"active_mode": _active_tab_idx,
		"drum_angle": _drum_angle,
		"drum_target": _drum_target,
		"drum_vel": _drum_vel,
		"drum_lock_flash": _drum_lock_flash,
		"slot_index": _active_slot,
		"player_name": player_name,
		"rank_tier": str(rank_info.get("tier", "RANGO I")),
		"total_stars": int(stats.get("total_stars", 0)),
		"featured_badge": _featured_badge_title,
		"pulse": _pulse,
	}
	_hitboxes = ProfileRendererClass.draw_boveda_shell(self, Rect2(Vector2.ZERO, size), font, shell_state)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			for hb: Dictionary in _hitboxes:
				var r: Rect2 = hb.get("rect", Rect2())
				if r.has_point(mb.position):
					var hid: String = str(hb.get("id", ""))
					if hid == "volver":
						_back_to_menu()
						accept_event()
						return
					elif hid == "slot":
						_cycle_slot()
						accept_event()
						return
					elif hid.begins_with("drum_"):
						var idx_val: int = int(hid.trim_prefix("drum_"))
						_set_active_tab(idx_val)
						accept_event()
						return
		elif mb.pressed and mb.position.x <= 316.0:
			if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_rotate_drum(1)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_rotate_drum(-1)
				accept_event()


func _is_text_input_active() -> bool:
	if _active_tab_idx == 0 and _badges_tab != null and bool(_badges_tab._editing_alias):
		return true
	if _active_tab_idx == 2:
		return _academia_canvas != null and is_instance_valid(_academia_canvas) and _academia_canvas.has_focus()
	var vp := get_viewport()
	var focus_owner: Control = vp.gui_get_focus_owner() if vp != null else null
	return focus_owner is LineEdit


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if _academy_app != null and _academy_app.is_open():
		return
	if _active_tab_idx == 4 and _arcade_tab != null and _arcade_tab.is_playing_game():
		return

	var qa_panel: Node = get_node_or_null("/root/QaPanel")
	if qa_panel != null and qa_panel.has_method("is_open") and bool(qa_panel.call("is_open")):
		return

	var vp := get_viewport()
	var focus_owner: Control = vp.gui_get_focus_owner() if vp != null else null
	var typing: bool = _is_text_input_active()

	# Tab y PageUp/PageDown siempre giran el tambor fuera de texto activo (y en Terminal vacía)
	if ke.keycode == KEY_PAGEUP:
		if focus_owner != null:
			focus_owner.release_focus()
		_rotate_drum(-1)
		if vp != null:
			vp.set_input_as_handled()
		return
	if ke.keycode == KEY_PAGEDOWN:
		if focus_owner != null:
			focus_owner.release_focus()
		_rotate_drum(1)
		if vp != null:
			vp.set_input_as_handled()
		return
	if ke.keycode == KEY_TAB and (ke.ctrl_pressed or not typing or (_active_tab_idx == 2 and _cli_input_text.strip_edges().is_empty())):
		if focus_owner != null:
			focus_owner.release_focus()
		_rotate_drum(-1 if ke.shift_pressed else 1)
		if vp != null:
			vp.set_input_as_handled()
		return
	if ke.keycode == KEY_ESCAPE and _active_tab_idx == 2 and _academia_canvas != null and is_instance_valid(_academia_canvas) and _academia_canvas.has_focus():
		_academia_canvas.release_focus()
		_academia_canvas.queue_redraw()
		if vp != null:
			vp.set_input_as_handled()
		return
	if (ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER) and _active_tab_idx == 2 and not typing:
		if _academia_canvas != null and is_instance_valid(_academia_canvas):
			_academia_canvas.grab_focus()
			_academia_canvas.queue_redraw()
		if vp != null:
			vp.set_input_as_handled()
		return

	if typing:
		return

	# Q / E giran el tambor sin conflicto con controles internos
	if ke.keycode == KEY_Q and not ke.ctrl_pressed and not ke.shift_pressed and not ke.alt_pressed:
		_rotate_drum(-1)
		if vp != null:
			vp.set_input_as_handled()
		return
	if ke.keycode == KEY_E and not ke.ctrl_pressed and not ke.shift_pressed and not ke.alt_pressed:
		_rotate_drum(1)
		if vp != null:
			vp.set_input_as_handled()
		return

	# En Tab 4 (Arcade shelf) las teclas 1..4 lanzan cartuchos; no robarlas aquí
	if _active_tab_idx == 4:
		return

	var num_idx: int = -1
	match ke.keycode:
		KEY_1, KEY_KP_1: num_idx = 0
		KEY_2, KEY_KP_2: num_idx = 1
		KEY_3, KEY_KP_3: num_idx = 2
		KEY_4, KEY_KP_4: num_idx = 3
		KEY_5, KEY_KP_5: num_idx = 4
		KEY_6, KEY_KP_6: num_idx = 5
	if num_idx >= 0 and num_idx < _tab_containers.size():
		_set_active_tab(num_idx)
		if vp != null:
			vp.set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			var qa_panel: Node = get_node_or_null("/root/QaPanel")
			if qa_panel != null and qa_panel.has_method("is_open") and bool(qa_panel.call("is_open")):
				return
			if _academy_app != null and _academy_app.is_open():
				if ke.keycode == KEY_ESCAPE:
					if _academy_app.handle_escape():
						close_academy_app()
					accept_event()
				return
			if _active_tab_idx == 4 and _arcade_tab != null and _arcade_tab.is_playing_game():
				if ke.keycode == KEY_ESCAPE:
					_arcade_tab.exit_game()
					accept_event()
				return
			if ke.keycode == KEY_ESCAPE:
				if _active_tab_idx == 0 and _badges_tab != null and bool(_badges_tab._editing_alias):
					_badges_tab._editing_alias = false
					_save_profile()
					if _badges_canvas != null and is_instance_valid(_badges_canvas):
						_badges_canvas.queue_redraw()
					accept_event()
					return
				_back_to_menu()
				accept_event()
				return
			if not _is_text_input_active():
				if ke.keycode == KEY_UP:
					_rotate_drum(-1)
					accept_event()
				elif ke.keycode == KEY_DOWN:
					_rotate_drum(1)
					accept_event()


func _ensure_academy_app() -> void:
	if _academy_app != null:
		return
	var app_script: Script = load(PATH_ACADEMY_APP) as Script
	if app_script != null:
		_academy_app = app_script.new(self)
		_academy_overlay = _academy_app.build(self)


func open_academy_app() -> void:
	_ensure_academy_app()
	if _academy_app != null:
		_academy_app.open_app()


func close_academy_app() -> void:
	if _academy_app != null:
		_academy_app.close_app()
	if _academia_canvas != null and is_instance_valid(_academia_canvas):
		_academia_canvas.grab_focus()
		_academia_canvas.queue_redraw()


func _rotate_drum(step: int) -> void:
	var count: int = ProfileRendererClass.TABS.size()
	if count <= 0:
		return
	var next_idx: int = posmod(_active_tab_idx + step, count)
	_set_active_tab(next_idx)


func _cycle_slot() -> void:
	_save_profile()
	_active_slot = (_active_slot % 3) + 1
	SlotManagerClass.set_active_slot(_active_slot)
	_load_profile()
	_sync_shell_identity()
	_load_stats()
	_sync_decrypted_dossiers_to_vfs()
	if _termlink_tab != null and _termlink_tab.has_method("on_slot_changed"):
		_termlink_tab.on_slot_changed()
	if _badges_canvas != null and is_instance_valid(_badges_canvas):
		_badges_canvas.queue_redraw()
	if _termlink_canvas != null and is_instance_valid(_termlink_canvas):
		_termlink_canvas.queue_redraw()
	_play_click_sfx()
	queue_redraw()


func _sync_decrypted_dossiers_to_vfs() -> void:
	if _shell_engine_inst == null or _shell_engine_inst.vfs == null:
		return
	var vfs_ref: TerminalVFS = _shell_engine_inst.vfs
	if vfs_ref._fs.has("/home/operator/expedientes"):
		var dir_node: Dictionary = vfs_ref._fs["/home/operator/expedientes"]
		var old_children: Array = (dir_node.get("children", []) as Array).duplicate()
		for fname in old_children:
			vfs_ref._fs.erase("/home/operator/expedientes/" + str(fname))
		dir_node["children"] = []
	for key in _enc_unlocked.keys():
		if not bool(_enc_unlocked.get(key, false)):
			continue
		var idx: int = int(key)
		if idx >= 0 and idx < VaultModules.ENC_FILES.size():
			vfs_ref.mount_decrypted_dossier(VaultModules.ENC_FILES[idx])


func _sync_shell_identity() -> void:
	if _shell_engine_inst == null:
		return
	var alias: String = _shell_engine_inst.sanitize_username(player_name, "operador")
	_shell_engine_inst.set_identity(alias, "boveda-lab", "BÓVEDA // KERNEL LAB — " + player_name.to_upper())


func _play_click_sfx() -> void:
	var am = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx("click")


func _set_active_tab(idx: int) -> void:
	_active_tab_idx = clampi(idx, 0, _tab_containers.size() - 1)
	_drum_target = float(_active_tab_idx)
	var span: float = float(ProfileRendererClass.TABS.size())
	if span > 0.0:
		while _drum_target - _drum_angle > span * 0.5:
			_drum_angle += span
		while _drum_target - _drum_angle < -span * 0.5:
			_drum_angle -= span
	_drum_lock_flash = 1.0
	_ensure_tab_built(_active_tab_idx)
	_play_click_sfx()
	for i in range(_tab_containers.size()):
		_tab_containers[i].visible = (i == _active_tab_idx)
	if _active_tab_idx == 0 and _badges_canvas != null and is_instance_valid(_badges_canvas):
		_badges_canvas.grab_focus()
	elif _active_tab_idx == 1 and _termlink_canvas != null and is_instance_valid(_termlink_canvas):
		_termlink_canvas.grab_focus()
	elif _active_tab_idx == 2:
		var vp_focus := get_viewport()
		var prev_focus: Control = vp_focus.gui_get_focus_owner() if vp_focus != null else null
		if prev_focus != null:
			prev_focus.release_focus()
	elif _active_tab_idx == 3 and _eq_control != null and is_instance_valid(_eq_control):
		_eq_control.grab_focus()
	elif _active_tab_idx == 4 and _arcade_control != null and is_instance_valid(_arcade_control):
		_arcade_control.grab_focus()
	elif _active_tab_idx == 5 and _cosmetics_control != null and is_instance_valid(_cosmetics_control):
		_cosmetics_control.grab_focus()
	queue_redraw()


func _back_to_menu() -> void:
	_save_profile()
	_play_click_sfx()
	var st = get_node_or_null("/root/SceneTransition")
	if st != null and st.has_method("dive_out_to_scene"):
		st.dive_out_to_scene("res://escenas/main_menu.tscn", Vector2(230.0, 54.0))
	elif st != null and st.has_method("fade_to_scene"):
		st.fade_to_scene("res://escenas/main_menu.tscn")
	elif get_tree() != null:
		get_tree().change_scene_to_file("res://escenas/main_menu.tscn")


func start_cli_course(course_idx: int) -> void:
	if course_idx < 0 or course_idx >= VaultModules.TERMINAL_ACADEMY_LESSONS.size():
		return
	_cli_course_started = true
	_active_cli_course = course_idx
	_cli_course_step = 0
	_cli_output_lines.clear()
	_sync_shell_identity()
	var lesson: Dictionary = VaultModules.TERMINAL_ACADEMY_LESSONS[course_idx]
	_cli_output_lines.append("┌──────────────────────────────────────────────────────┐")
	_cli_output_lines.append("│ BÓVEDA // KERNEL LAB — " + str(lesson.get("title", "")))
	_cli_output_lines.append("└──────────────────────────────────────────────────────┘")
	_cli_output_lines.append("Objetivo: " + str(lesson.get("objective", "")))
	var steps: Array = lesson.get("steps", [])
	if steps.size() > 0:
		_cli_output_lines.append("Paso 1: " + str(steps[0].get("instruction", "")))
	if _shell_engine != null:
		_cli_output_lines.append(_shell_engine.get_prompt_string() + "ls")
		var ls_out: String = _shell_engine.execute_command_line("ls")
		if ls_out != "":
			_cli_output_lines.append(ls_out)


func _execute_cli_command(cmd: String) -> void:
	if not _cli_course_started:
		start_cli_course(0)
	_sync_shell_identity()
	var trimmed: String = cmd.strip_edges()
	_cli_output_lines.append(_shell_engine.get_prompt_string() + trimmed)
	if trimmed == "academy":
		_cli_output_lines.append(">> ABRIENDO APP CLI: VTX-ACADEMY (PANTALLA COMPLETA)...")
		open_academy_app()
		return
	elif trimmed == "fastfetch":
		_cli_output_lines.append("OS: VertexOS 4.7 | Host: boveda-lab | User: %s | 60 FPS" % player_name)
		return
	var shell_res: UnixShellEngine.ShellResult = _shell_engine.execute(trimmed)
	var shell_out: String = shell_res.combined_output()
	if shell_out == "__CLEAR__":
		_cli_output_lines.clear()
		return
	if not shell_out.is_empty():
		_cli_output_lines.append(shell_out)
	var se: Dictionary = shell_res.side_effects
	if trimmed.to_lower().begins_with("unlock ") or bool(se.get("reload_state", false)):
		_on_qa_state_changed()
	if not se.is_empty():
		var qa_panel: Node = get_node_or_null("/root/QaPanel")
		if qa_panel != null and qa_panel.has_method("apply_shell_side_effects"):
			qa_panel.apply_shell_side_effects(se)

	var lesson: Dictionary = VaultModules.TERMINAL_ACADEMY_LESSONS[_active_cli_course]
	var steps: Array = lesson.get("steps", [])
	if _cli_course_step < steps.size():
		var expected: Dictionary = steps[_cli_course_step]
		var check_sub: String = str(expected.get("check_substr", ""))
		if check_sub == "" or trimmed.contains(check_sub):
			_cli_course_step += 1
			_cli_output_lines.append(str(expected.get("success_msg", "[✓ OK]")))
			if _cli_course_step < steps.size():
				_cli_output_lines.append(str(steps[_cli_course_step].get("instruction", "")))
			else:
				_courses_completed[_active_cli_course] = true
				_cli_output_lines.append("[✓] ¡Módulo de Academia completado!")
		else:
			_cli_output_lines.append("[!] Tip: prueba '%s' para avanzar al siguiente paso." % str(expected.get("expected_cmd", check_sub)))


static func build_level_rows(world_id: String, progress_cfg: ConfigFile, stats_cfg: ConfigFile) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var world_data: Dictionary = LevelRegistryClass.WORLDS.get(world_id, {})
	var levels: Array = world_data.get("levels", [])
	for entry_variant in levels:
		if not (entry_variant is Dictionary):
			continue
		var entry: Dictionary = entry_variant
		var level_path: String = str(entry.get("path", ""))
		var level_id: String = level_path.get_file().trim_suffix(".json")
		if level_id.is_empty():
			continue
		var stars: int = 0
		var best_cost: float = 0.0
		if progress_cfg != null and progress_cfg.has_section("estrellas"):
			stars = maxi(0, int(progress_cfg.get_value("estrellas", level_id, 0)))
			best_cost = float(progress_cfg.get_value("estrellas", level_id + "_mejor_coste", 0.0))
		var attempts: int = 0
		if stats_cfg != null and stats_cfg.has_section("levels"):
			var wins: int = int(stats_cfg.get_value("levels", level_id + "_wins", 0))
			var losses: int = int(stats_cfg.get_value("levels", level_id + "_losses", 0))
			attempts = wins + losses
		rows.append({
			"level_id": level_id,
			"title": str(entry.get("title", level_id)),
			"stars": stars,
			"completed": stars > 0,
			"best_cost": best_cost,
			"attempts": attempts,
		})
	return rows


func _load_profile() -> void:
	var profile_data: Dictionary = VaultStoreClass.load_profile()
	player_name = str(profile_data.get("player_name", VaultStoreClass.DEFAULT_PLAYER_NAME))
	_featured_badge_title = str(profile_data.get("featured_badge", VaultStoreClass.DEFAULT_FEATURED_BADGE))

	var vault_data: Dictionary = VaultStoreClass.load_vault()
	var loaded_enc: Variant = vault_data.get("enc_unlocked", {})
	_enc_unlocked = loaded_enc.duplicate() if (loaded_enc is Dictionary) else {}
	stats["decrypted_enc_files"] = VaultStoreClass.resolve_decrypted_enc_files(_enc_unlocked)
	_pinned_menu_track = str(vault_data.get("pinned_menu_track", VaultStoreClass.DEFAULT_PINNED_MENU_TRACK))
	_pinned_game_track = str(vault_data.get("pinned_game_track", VaultStoreClass.DEFAULT_PINNED_GAME_TRACK))


func _save_profile() -> void:
	VaultStoreClass.save_profile(player_name, _featured_badge_title)
	VaultStoreClass.save_vault(_enc_unlocked, _pinned_menu_track, _pinned_game_track)
	stats["decrypted_enc_files"] = VaultStoreClass.resolve_decrypted_enc_files(_enc_unlocked)


func _load_stats() -> void:
	progress = ProgressUtilClass.cargar_progreso()
	_progress_cfg = ConfigFile.new()
	var completed_levels: int = 0
	var total_stars: int = int(progress.get("total_stars", 0))
	if _progress_cfg.load(ProgressUtilClass.get_progress_file_path()) == OK and _progress_cfg.has_section("estrellas"):
		for key: String in _progress_cfg.get_section_keys("estrellas"):
			if key.ends_with("_mejor_coste") or key == "total_stars":
				continue
			if int(_progress_cfg.get_value("estrellas", key, 0)) > 0:
				completed_levels += 1
	stats["levels_completed"] = completed_levels
	stats["total_stars"] = total_stars

	_stats_cfg = VaultStoreClass.load_stats_cfg()
	var summary: Dictionary = VaultStoreClass.load_stats_summary()
	stats["play_time_seconds"] = int(summary.get("play_time_seconds", 0))
	stats["best_streak"] = int(summary.get("best_streak", 0))
	stats["total_attempts"] = int(summary.get("total_attempts", 0))
	stats["total_wins"] = int(summary.get("total_wins", 0))
	stats["total_losses"] = int(summary.get("total_losses", 0))
	stats["win_rate"] = float(summary.get("win_rate", 0.0))

	for world_id: String in world_progress.keys():
		var rows: Array[Dictionary] = build_level_rows(world_id, _progress_cfg, _stats_cfg)
		var world_stars: int = 0
		for row: Dictionary in rows:
			world_stars += int(row.get("stars", 0))
		world_progress[world_id] = {"stars": world_stars, "levels": rows}


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_content_panel = PanelContainer.new()
	_content_panel.anchor_left = 0.0
	_content_panel.anchor_top = 0.0
	_content_panel.anchor_right = 1.0
	_content_panel.anchor_bottom = 1.0
	_content_panel.offset_left = 324.0
	_content_panel.offset_top = 54.0
	_content_panel.offset_right = -16.0
	_content_panel.offset_bottom = -16.0
	_content_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_content_panel)

	var content_margin := MarginContainer.new()
	content_margin.add_theme_constant_override("margin_left", 0)
	content_margin.add_theme_constant_override("margin_top", 0)
	content_margin.add_theme_constant_override("margin_right", 0)
	content_margin.add_theme_constant_override("margin_bottom", 0)
	_content_panel.add_child(content_margin)

	for tab_i in range(ProfileRendererClass.TABS.size()):
		var tc := Control.new()
		tc.set_anchors_preset(Control.PRESET_FULL_RECT)
		tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tc.visible = (tab_i == 0)
		content_margin.add_child(tc)
		_tab_containers.append(tc)
	_ensure_tab_built(0)
	queue_redraw()


func _ensure_tab_built(tab_idx: int) -> void:
	if tab_idx < 0 or tab_idx >= _tab_containers.size():
		return
	if _tab_built[tab_idx]:
		return
	_tab_built[tab_idx] = true
	_build_tab_content(tab_idx, _tab_containers[tab_idx])



func _build_tab_content(tab_idx: int, container: Control) -> void:
	var tab_path: String = ""
	match tab_idx:
		0: tab_path = PATH_TAB_BADGES
		1: tab_path = PATH_TAB_TERMLINK
		2:
			if not _cli_course_started:
				start_cli_course(0)
			tab_path = PATH_TAB_ACADEMIA
		3: tab_path = PATH_TAB_MUSICBOX
		4: tab_path = PATH_TAB_ARCADE
		5: tab_path = PATH_TAB_COSMETICS
	if tab_path == "":
		return
	var tab_script: Script = load(tab_path) as Script
	if tab_script == null:
		return
	var tab_inst: RefCounted = tab_script.new(self)
	_tab_modules.append(tab_inst)
	if tab_idx == 0:
		_badges_tab = tab_inst
	elif tab_idx == 1:
		_termlink_tab = tab_inst
	elif tab_idx == 3:
		_musicbox_tab = tab_inst
	elif tab_idx == 4:
		_arcade_tab = tab_inst
	elif tab_idx == 5:
		_cosmetics_tab = tab_inst
	tab_inst.build(container)


func update_featured_badge_label() -> void:
	queue_redraw()

func _build_tab_cosmeticos(container: Control) -> void:
	var ctrl := Control.new()
	ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctrl.draw.connect(func() -> void:
		ProfileRendererClass.draw_cosmetics_maintenance(ctrl, Rect2(Vector2.ZERO, ctrl.size), font, font_size, big_font_size, _pulse)
	)
	_cosmetics_control = ctrl
	container.add_child(ctrl)
