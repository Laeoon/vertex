extends Node

## Test Suite: Secret QA Root Superuser Service, CLI commands & Data-Driven F2/Ctrl+Shift+Q Panel

const QaRootServiceClass = preload("res://juego/system/qa_root_service.gd")
const QaPanelScript = preload("res://juego/ui/qa_panel_overlay.gd")
const UnixShellEngineClass = preload("res://juego/system/unix_shell_engine.gd")
const SlotManagerClass = preload("res://juego/system/slot_manager.gd")
const ProgressUtilClass = preload("res://juego/utils/progress_util.gd")
const VaultStoreClass = preload("res://juego/system/vault_store.gd")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("--- START TEST QA ROOT SUPERUSER ---")
	var orig_slot: int = SlotManagerClass.get_active_slot()
	QaRootServiceClass.logout()

	test_secret_hidden_before_auth()
	test_auth_via_su_and_qa_cli()
	test_slot1_sector0_lock_override()
	test_dynamic_catalogs_and_mutations()
	await test_qa_panel_open_refresh_close_and_esc()

	# Clean up test state
	SlotManagerClass.delete_slot(3)
	SlotManagerClass.set_active_slot(orig_slot)
	QaRootServiceClass.set_world_override("sector0", "")
	QaRootServiceClass.logout()

	print("---")
	print("Results: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		push_error("QA ROOT SUPERUSER SUITE FAILED")
	get_tree().quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % msg)
	else:
		_failed += 1
		push_error("FAIL: %s" % msg)


func test_secret_hidden_before_auth() -> void:
	var sh := UnixShellEngineClass.new()
	_assert(not UnixShellEngineClass.ALL_COMMANDS.has("qa"), "Command 'qa' is hidden from public ALL_COMMANDS")
	var help_out: String = sh.execute_command_line("help")
	_assert(not help_out.contains("qa help") and not help_out.contains("devroot"), "Normal 'help' does not expose secret QA commands")
	var res: UnixShellEngineClass.ShellResult = sh.execute("qa status")
	_assert(res.exit_code != 0 and res.combined_output().contains("no encontrado"), "Unauthenticated 'qa status' pretends command does not exist")
	_assert(not QaRootServiceClass.is_authenticated(), "QA session starts unauthenticated")
	_assert(not QaRootServiceClass.DEV_PANEL_ALWAYS_AVAILABLE, "DEV_PANEL_ALWAYS_AVAILABLE is false for release builds")
	_assert(QaRootServiceClass.is_panel_available() == (OS.is_debug_build() or QaRootServiceClass.is_authenticated()), "QA panel availability matches OS.is_debug_build() gate")


func test_auth_via_su_and_qa_cli() -> void:
	var sh := UnixShellEngineClass.new()
	var res := sh.execute("su devroot")
	_assert(res.exit_code == 0, "'su devroot' succeeds")
	_assert(QaRootServiceClass.is_authenticated(), "'su devroot' authenticates QA Root session")
	_assert(bool(res.side_effects.get("open_qa_panel", false)), "'su devroot' emits open_qa_panel side effect")

	var help_authed: String = sh.execute_command_line("help")
	_assert(help_authed.contains("QA ROOT ACTIVO"), "Authenticated 'help' shows QA hint")

	var qa_help := sh.execute("qa help")
	_assert(qa_help.exit_code == 0 and qa_help.stdout.contains("qa unlock"), "'qa help' lists QA commands once authenticated")

	QaRootServiceClass.logout()
	_assert(not QaRootServiceClass.is_authenticated(), "logout revokes QA auth")

	var res2 := sh.execute("qa auth vertex-qa")
	_assert(res2.exit_code == 0 and QaRootServiceClass.is_authenticated(), "'qa auth vertex-qa' authenticates cleanly")


func test_slot1_sector0_lock_override() -> void:
	SlotManagerClass.set_active_slot(1)
	SlotManagerClass.delete_slot(1)
	QaRootServiceClass.set_world_override("sector0", "")
	_assert(not ProgressUtilClass.is_sector0_unlocked(ProgressUtilClass.cargar_progreso()), "Clean Slot 1 starts with Sector 0 locked")

	var sh := UnixShellEngineClass.new()
	var unlock_res := sh.execute("qa unlock sector0")
	_assert(unlock_res.exit_code == 0, "'qa unlock sector0' executes cleanly")
	_assert(ProgressUtilClass.is_sector0_unlocked(ProgressUtilClass.cargar_progreso()), "QA override unlocks Sector 0")

	var lock_res := sh.execute("qa lock sector0")
	_assert(lock_res.exit_code == 0, "'qa lock sector0' executes cleanly")
	var fully_unlocked_prog: Dictionary = {
		"golden_nodes": {"heist_n5": true, "hacker_n5": true, "cyber_n4": true},
		"konami_unlocked": true,
	}
	_assert(not ProgressUtilClass.is_sector0_unlocked(fully_unlocked_prog), "QA override locks Sector 0 even with all Golden Nodes and Konami")
	_assert(not ProgressUtilClass.is_sector0_unlocked({}), "QA override locks Sector 0 even when empty dict passed")

	QaRootServiceClass.set_world_override("sector0", "")
	_assert(ProgressUtilClass.is_sector0_unlocked(fully_unlocked_prog), "Clearing override restores normal Sector 0 progression")
	_assert(not ProgressUtilClass.is_sector0_unlocked(ProgressUtilClass.cargar_progreso()), "Clearing override leaves clean Slot 1 locked")


func test_dynamic_catalogs_and_mutations() -> void:
	SlotManagerClass.set_active_slot(3)
	SlotManagerClass.delete_slot(3)

	var worlds := QaRootServiceClass.get_worlds_catalog()
	var tuts := QaRootServiceClass.get_tutorials_catalog()
	var encs := QaRootServiceClass.get_enc_catalog()
	var cins := QaRootServiceClass.get_cinematics_catalog()
	_assert(worlds.size() >= 4, "Dynamic worlds catalog loads all 4 worlds (got %d)" % worlds.size())
	_assert(tuts.size() >= 10, "Dynamic tutorials catalog loads all 10 tutorials (got %d)" % tuts.size())
	_assert(encs.size() == 11, "Dynamic .ENC catalog loads all 11 dossiers (got %d)" % encs.size())
	_assert(cins.size() >= 25, "Dynamic cinematics catalog loads all cinematics (got %d)" % cins.size())

	var sh := UnixShellEngineClass.new()
	sh.execute("qa unlock world heist")
	_assert(ProgressUtilClass.is_world_unlocked("heist", ProgressUtilClass.cargar_progreso()), "qa unlock world heist opens Heist without tutorials")
	sh.execute("qa lock world heist")
	_assert(not ProgressUtilClass.is_world_unlocked("heist", ProgressUtilClass.cargar_progreso()), "qa lock world heist locks Heist")

	sh.execute("qa unlock level heist_n1 2")
	_assert(ProgressUtilClass.get_stars("heist_n1") == 2, "qa unlock level sets 2 stars on heist_n1")
	sh.execute("qa lock level heist_n1")
	_assert(ProgressUtilClass.get_stars("heist_n1") == 0, "qa lock level clears stars on heist_n1")

	sh.execute("qa unlock golden all")
	var prog_g := ProgressUtilClass.cargar_progreso()
	_assert(ProgressUtilClass.has_golden_node("heist_n5", prog_g) and ProgressUtilClass.has_golden_node("hacker_n5", prog_g) and ProgressUtilClass.has_golden_node("cyber_n4", prog_g), "qa unlock golden all collects all 3 Golden Nodes")
	_assert(ProgressUtilClass.is_sector0_unlocked(prog_g), "Collecting all 3 Golden Nodes opens Sector 0 on Slot 3")

	sh.execute("qa unlock enc 5")
	_assert(QaRootServiceClass.is_enc_decrypted(5), "qa unlock enc 5 decrypts .ENC #5")
	sh.execute("qa lock enc 5")
	_assert(not QaRootServiceClass.is_enc_decrypted(5), "qa lock enc 5 re-locks .ENC #5")

	sh.execute("qa unlock all")
	var prog_all := ProgressUtilClass.cargar_progreso()
	var vault_all := VaultStoreClass.load_vault()
	_assert(int(prog_all.get("total_stars", 0)) >= 60, "qa unlock all populates stars across levels and tutorials")
	_assert((vault_all.get("enc_unlocked", {}) as Dictionary).size() == 11, "qa unlock all decrypts all 11 .ENC files")

	ProgressUtilClass.mark_cinematic_seen("act1_heist_intro")
	_assert(ProgressUtilClass.has_seen_cinematic("act1_heist_intro"), "Cinematic marked seen")
	sh.execute("qa lock cinematics")
	_assert(not ProgressUtilClass.has_seen_cinematic("act1_heist_intro"), "qa lock cinematics resets seen cinematics")

	sh.execute("qa reset-slot")
	_assert(int(ProgressUtilClass.cargar_progreso().get("total_stars", 0)) == 0, "qa reset-slot clears active slot progress")


func test_qa_panel_open_refresh_close_and_esc() -> void:
	var panel: CanvasLayer = QaPanelScript.new()
	add_child(panel)
	_assert(not panel.is_open(), "QaPanel starts hidden")

	QaRootServiceClass.authenticate("devroot")
	panel.open()
	_assert(panel.is_open(), "QaPanel opens cleanly when authenticated")
	_assert(panel.get_tab_count() == 5, "QaPanel builds all 5 interactive tabs without TabContainer")

	# ESC closes panel cleanly (deferred from _input)
	var esc_ev := InputEventKey.new()
	esc_ev.pressed = true
	esc_ev.keycode = KEY_ESCAPE
	panel._input(esc_ev)
	await get_tree().process_frame
	_assert(not panel.is_open(), "ESC closes QaPanel")

	# F9 must NOT toggle QaPanel (avoids Godot Editor debugger breakpoint conflict)
	var f9_ev := InputEventKey.new()
	f9_ev.pressed = true
	f9_ev.keycode = KEY_F9
	panel._input(f9_ev)
	await get_tree().process_frame
	_assert(not panel.is_open(), "F9 is unbound and does not toggle QaPanel")

	# F2 toggles panel open when authenticated
	var f2_ev := InputEventKey.new()
	f2_ev.pressed = true
	f2_ev.keycode = KEY_F2
	panel._input(f2_ev)
	await get_tree().process_frame
	_assert(panel.is_open(), "F2 opens QaPanel when authenticated")

	# Ctrl+Shift+Q toggles panel closed when authenticated
	var csq_ev := InputEventKey.new()
	csq_ev.pressed = true
	csq_ev.keycode = KEY_Q
	csq_ev.ctrl_pressed = true
	csq_ev.shift_pressed = true
	panel._input(csq_ev)
	await get_tree().process_frame
	_assert(not panel.is_open(), "Ctrl+Shift+Q closes QaPanel when authenticated")

	# Dev mode: F2 opens QaPanel even right after logout (no terminal login required until v1.0)
	QaRootServiceClass.logout()
	_assert(not QaRootServiceClass.is_authenticated(), "logout clears explicit auth flag")
	panel._input(f2_ev)
	await get_tree().process_frame
	_assert(panel.is_open(), "F2 opens QaPanel directly in dev mode without terminal login")
	_assert(get_tree().paused, "QaPanel pauses underlying scene tree while open to eliminate redraw lag")

	# World catalog exposes real level titles (not raw file IDs)
	var w_cat: Array[Dictionary] = QaRootServiceClass.get_worlds_catalog()
	var first_lvl_name: String = ""
	if not w_cat.is_empty():
		var lvls: Array = w_cat[0].get("levels", [])
		if not lvls.is_empty():
			first_lvl_name = str(lvls[0].get("name", ""))
	_assert(first_lvl_name != "" and first_lvl_name != "heist_n1", "QA worlds catalog displays human level titles (got '%s')" % first_lvl_name)

	# All canonical tutorial JSON paths exist on disk (no dead tutorial1/2/3/6.json)
	var all_tut_paths_ok: bool = true
	for t_row in QaRootServiceClass.CANONICAL_TUTORIALS:
		var jp: String = str(t_row.get("json_path", ""))
		if not FileAccess.file_exists(jp):
			all_tut_paths_ok = false
	_assert(all_tut_paths_ok, "All CANONICAL_TUTORIALS json_path entries exist on disk")

	panel.close()
	_assert(not get_tree().paused, "QaPanel.close() restores unpaused scene tree")
	panel.queue_free()
