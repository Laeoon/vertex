class_name QaRootService
extends RefCounted

## QaRootService
## Servicio central de QA Root Superuser (oculto para jugadores normales).
## Lee catálogos dinámicamente desde LevelRegistry, VaultModules, CinematicRegistry
## y los JSON de tutoriales para mantenerse siempre actualizado al crecer el proyecto.

const SlotManagerClass = preload("res://juego/system/slot_manager.gd")
const ProgressUtilClass = preload("res://juego/utils/progress_util.gd")
const VaultStoreClass = preload("res://juego/system/vault_store.gd")
const VaultModulesClass = preload("res://juego/ui/vault_modules.gd")
const LevelRegistryClass = preload("res://juego/system/level_registry.gd")
const CinematicRegistryClass = preload("res://juego/system/cinematic_registry.gd")

const QA_SECRET_TOKENS: Array[String] = ["devroot", "vertex-qa"]
const GOLDEN_BOSS_IDS: Array[String] = ["heist_n5", "hacker_n5", "cyber_n4"]
const DEV_PANEL_ALWAYS_AVAILABLE: bool = false

const CANONICAL_TUTORIALS: Array[Dictionary] = [
	{"key": "tutorial1", "track": "GENERAL", "label": "General M1: Topología y Reconocimiento", "json_path": "res://juego/tutorials/data/tut1_movimiento.json"},
	{"key": "tutorial3", "track": "GENERAL", "label": "General M2: Defensa en Capas y Rutas", "json_path": "res://juego/tutorials/data/tut3_avanzado.json"},
	{"key": "tutorial2", "track": "HEIST", "label": "Heist M1: Sensores y Perímetro", "json_path": "res://juego/tutorials/data/tut2_perimetro.json"},
	{"key": "tutorial6", "track": "HEIST", "label": "Heist M2: Presupuesto y Op. Combinadas", "json_path": "res://juego/tutorials/data/tut6_combined.json"},
	{"key": "tut_hacker_1", "track": "HACKER", "label": "Hacker M1: Reconocimiento e Infiltración", "json_path": "res://juego/tutorials/data/tut_hacker_1.json"},
	{"key": "tut_hacker_2", "track": "HACKER", "label": "Hacker M2: Escalada y Telemetría", "json_path": "res://juego/tutorials/data/tut_hacker_2.json"},
	{"key": "tut_hacker_3", "track": "HACKER", "label": "Hacker M3: Persistencia y Refugio", "json_path": "res://juego/tutorials/data/tut_hacker_3.json"},
	{"key": "tut_hacker_4", "track": "HACKER", "label": "Hacker M4: Honeypots y Decepción", "json_path": "res://juego/tutorials/data/tut_hacker_4.json"},
	{"key": "tut_defensa_1", "track": "DEFENDER", "label": "Defensor M1: Contención y Ciclo Reactivo", "json_path": "res://juego/tutorials/data/tut_defensa_1.json"},
	{"key": "tut_defensa_2", "track": "DEFENDER", "label": "Defensor M2: Amenazas Avanzadas y Cuarentena", "json_path": "res://juego/tutorials/data/tut_defensa_2.json"},
]

static var _authenticated: bool = false


static func authenticate(token: String) -> bool:
	var clean: String = token.strip_edges()
	if clean in QA_SECRET_TOKENS:
		_authenticated = true
		return true
	return false


static func is_authenticated() -> bool:
	return _authenticated


static func is_dev_panel_auto_enabled() -> bool:
	return DEV_PANEL_ALWAYS_AVAILABLE or OS.is_debug_build()


static func is_panel_available() -> bool:
	return is_dev_panel_auto_enabled() or _authenticated


static func logout() -> void:
	_authenticated = false


# ─── Catálogos dinámicos (data-driven) ──────────────────────────────────────

static func get_worlds_catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for world_id_raw in LevelRegistryClass.WORLDS.keys():
		var world_id: String = str(world_id_raw)
		var w_data: Dictionary = LevelRegistryClass.WORLDS[world_id]
		var levels_raw: Array = w_data.get("levels", [])
		var levels_list: Array[Dictionary] = []
		for i in range(levels_raw.size()):
			var lv: Dictionary = levels_raw[i]
			var p: String = str(lv.get("path", ""))
			var lid: String = p.get_file().trim_suffix(".level.json").trim_suffix(".json")
			levels_list.append({
				"id": lid,
				"name": str(lv.get("title", lv.get("name", lid))),
				"path": p,
				"idx": i,
				"world_id": world_id,
				"act": int(lv.get("act", 1)),
				"has_golden_node": lid in GOLDEN_BOSS_IDS,
			})
		out.append({
			"world_id": world_id,
			"title": str(w_data.get("title", world_id.to_upper())),
			"levels": levels_list,
		})
	return out


static func get_tutorials_catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen_keys: Dictionary = {}
	for entry: Dictionary in CANONICAL_TUTORIALS:
		var copy: Dictionary = entry.duplicate()
		out.append(copy)
		seen_keys[str(entry["key"])] = true

	# Auto-descubrir tutoriales nuevos añadidos a juego/tutorials/data/
	var dir_path: String = "res://juego/tutorials/data"
	if DirAccess.dir_exists_absolute(dir_path):
		var files: PackedStringArray = DirAccess.get_files_at(dir_path)
		files.sort()
		for fname: String in files:
			if not fname.ends_with(".json"):
				continue
			var key: String = fname.trim_suffix(".json")
			if seen_keys.has(key):
				continue
			seen_keys[key] = true
			out.append({
				"key": key,
				"track": "EXTRA",
				"label": "Tutorial: %s" % key,
				"json_path": "%s/%s" % [dir_path, fname],
			})
	return out


static func get_enc_catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(VaultModulesClass.ENC_FILES.size()):
		var item: Dictionary = VaultModulesClass.ENC_FILES[i]
		out.append({
			"idx": i,
			"file": str(item.get("file", "")),
			"title": str(item.get("title", "")),
			"password": str(item.get("password", "")),
			"act": int(item.get("act", 1)),
			"world": str(item.get("world", "global")),
		})
	return out


static func get_cinematics_catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cin: Dictionary in CinematicRegistryClass.CINEMATICS:
		out.append({
			"id": str(cin.get("id", "")),
			"title": str(cin.get("title", "")),
			"world": str(cin.get("world", "")),
			"act": int(cin.get("act", 1)),
		})
	return out


# ─── Mutaciones atómicas del Slot activo ────────────────────────────────────

static func _load_progress_cfg() -> ConfigFile:
	SlotManagerClass.init_slots()
	var sdir: String = SlotManagerClass.get_slot_dir(SlotManagerClass.get_active_slot())
	if not DirAccess.dir_exists_absolute(sdir):
		DirAccess.make_dir_recursive_absolute(sdir)
	var cfg := ConfigFile.new()
	cfg.load(SlotManagerClass.get_progress_path())
	return cfg


static func _save_progress_cfg(cfg: ConfigFile) -> void:
	cfg.save(SlotManagerClass.get_progress_path())
	SlotManagerClass.invalidate_cache()


static func _world_override_key(world_id: String) -> String:
	var w: String = world_id.strip_edges().to_lower()
	if w == "secret" or w == "sector0":
		return "sector0_override"
	return "world_" + w


static func set_world_override(world_id: String, state: String) -> void:
	var cfg: ConfigFile = _load_progress_cfg()
	var key: String = _world_override_key(world_id)
	var clean_state: String = state.strip_edges().to_lower()
	if clean_state == "unlocked" or clean_state == "locked":
		cfg.set_value("qa", key, clean_state)
	elif cfg.has_section_key("qa", key):
		cfg.erase_section_key("qa", key)
	_save_progress_cfg(cfg)


static func get_world_override(world_id: String) -> String:
	var cfg: ConfigFile = _load_progress_cfg()
	var key: String = _world_override_key(world_id)
	return str(cfg.get_value("qa", key, "")).strip_edges().to_lower()


static func set_level_stars(level_id: String, stars: int) -> void:
	if level_id.is_empty():
		return
	var cfg: ConfigFile = _load_progress_cfg()
	var clamped: int = clampi(stars, 0, 3)
	if clamped <= 0:
		if cfg.has_section_key("estrellas", level_id):
			cfg.erase_section_key("estrellas", level_id)
	else:
		cfg.set_value("estrellas", level_id, clamped)
	_save_progress_cfg(cfg)


static func set_golden_node(level_id: String, collected: bool) -> void:
	if level_id.is_empty():
		return
	var cfg: ConfigFile = _load_progress_cfg()
	if collected:
		cfg.set_value("golden_nodes", level_id, true)
	elif cfg.has_section_key("golden_nodes", level_id):
		cfg.erase_section_key("golden_nodes", level_id)
	_save_progress_cfg(cfg)


static func set_tutorial_done(tut_key: String, done: bool) -> void:
	set_level_stars(tut_key, 3 if done else 0)


static func set_all_tutorials(done: bool) -> void:
	var cfg: ConfigFile = _load_progress_cfg()
	for t: Dictionary in get_tutorials_catalog():
		var k: String = str(t["key"])
		if done:
			cfg.set_value("estrellas", k, 3)
		elif cfg.has_section_key("estrellas", k):
			cfg.erase_section_key("estrellas", k)
	_save_progress_cfg(cfg)


static func set_enc_discovered(enc_file: String, discovered: bool) -> void:
	if enc_file.is_empty():
		return
	var cfg: ConfigFile = _load_progress_cfg()
	if discovered:
		cfg.set_value("discovered_enc", enc_file, true)
	elif cfg.has_section_key("discovered_enc", enc_file):
		cfg.erase_section_key("discovered_enc", enc_file)
	_save_progress_cfg(cfg)


static func is_enc_decrypted(idx: int) -> bool:
	var v: Dictionary = VaultStoreClass.load_vault()
	var enc_map: Dictionary = v.get("enc_unlocked", {})
	return bool(enc_map.get(idx, false))


static func get_decrypted_enc_set() -> Dictionary:
	var v: Dictionary = VaultStoreClass.load_vault()
	var enc_map: Dictionary = v.get("enc_unlocked", {})
	var out: Dictionary = {}
	for k in enc_map.keys():
		if bool(enc_map[k]):
			out[int(k)] = true
	return out


static func set_enc_decrypted(idx: int, decrypted: bool) -> void:
	if idx < 0 or idx >= VaultModulesClass.ENC_FILES.size():
		return
	var v: Dictionary = VaultStoreClass.load_vault()
	var enc_map: Dictionary = (v.get("enc_unlocked", {}) as Dictionary).duplicate()
	if decrypted:
		enc_map[idx] = true
		var fname: String = str(VaultModulesClass.ENC_FILES[idx].get("file", ""))
		if not fname.is_empty():
			set_enc_discovered(fname, true)
	else:
		enc_map.erase(idx)
	VaultStoreClass.save_vault(
		enc_map,
		str(v.get("pinned_menu_track", VaultStoreClass.DEFAULT_PINNED_MENU_TRACK)),
		str(v.get("pinned_game_track", VaultStoreClass.DEFAULT_PINNED_GAME_TRACK))
	)


static func set_all_enc(discovered: bool, decrypted: bool) -> void:
	var cfg: ConfigFile = _load_progress_cfg()
	var v: Dictionary = VaultStoreClass.load_vault()
	var enc_map: Dictionary = {}
	for i in range(VaultModulesClass.ENC_FILES.size()):
		var fname: String = str(VaultModulesClass.ENC_FILES[i].get("file", ""))
		if discovered or decrypted:
			cfg.set_value("discovered_enc", fname, true)
		elif cfg.has_section_key("discovered_enc", fname):
			cfg.erase_section_key("discovered_enc", fname)
		if decrypted:
			enc_map[i] = true
	_save_progress_cfg(cfg)
	VaultStoreClass.save_vault(
		enc_map,
		str(v.get("pinned_menu_track", VaultStoreClass.DEFAULT_PINNED_MENU_TRACK)),
		str(v.get("pinned_game_track", VaultStoreClass.DEFAULT_PINNED_GAME_TRACK))
	)


static func set_cinematic_seen(cin_id: String, seen: bool) -> void:
	if cin_id.is_empty():
		return
	var cfg: ConfigFile = _load_progress_cfg()
	if seen:
		cfg.set_value("seen_cinematics", cin_id, true)
	elif cfg.has_section_key("seen_cinematics", cin_id):
		cfg.erase_section_key("seen_cinematics", cin_id)
	_save_progress_cfg(cfg)


static func reset_all_cinematics() -> void:
	var cfg: ConfigFile = _load_progress_cfg()
	if cfg.has_section("seen_cinematics"):
		cfg.erase_section("seen_cinematics")
	_save_progress_cfg(cfg)


static func mark_all_cinematics_seen() -> void:
	var cfg: ConfigFile = _load_progress_cfg()
	for c: Dictionary in get_cinematics_catalog():
		cfg.set_value("seen_cinematics", str(c["id"]), true)
	_save_progress_cfg(cfg)


static func unlock_all() -> void:
	var cfg: ConfigFile = _load_progress_cfg()
	for t: Dictionary in get_tutorials_catalog():
		cfg.set_value("estrellas", str(t["key"]), 3)
	for w: Dictionary in get_worlds_catalog():
		var wid: String = str(w["world_id"])
		cfg.set_value("qa", _world_override_key(wid), "unlocked")
		for lv: Dictionary in w.get("levels", []):
			cfg.set_value("estrellas", str(lv["id"]), 3)
	for gid: String in GOLDEN_BOSS_IDS:
		cfg.set_value("golden_nodes", gid, true)
	cfg.set_value("unlocks", "konami_sector0", true)
	_save_progress_cfg(cfg)
	set_all_enc(true, true)


static func unlock_act1_only() -> void:
	var cfg: ConfigFile = _load_progress_cfg()
	for t: Dictionary in get_tutorials_catalog():
		cfg.set_value("estrellas", str(t["key"]), 3)
	for wid: String in ["heist", "hacker", "cybersecurity"]:
		cfg.set_value("qa", _world_override_key(wid), "unlocked")
	cfg.set_value("qa", "sector0_override", "locked")
	if cfg.has_section("golden_nodes"):
		cfg.erase_section("golden_nodes")
	if cfg.has_section_key("unlocks", "konami_sector0"):
		cfg.erase_section_key("unlocks", "konami_sector0")
	_save_progress_cfg(cfg)


static func reset_active_slot() -> void:
	SlotManagerClass.delete_slot(SlotManagerClass.get_active_slot())


# ─── Intérprete de comandos CLI secretos (`qa ...`) ─────────────────────────

static func execute_qa_cli(args: Array[String], _game_ctx: Object = null) -> Dictionary:
	if args.is_empty():
		if not _authenticated:
			return {"success": false, "output": "bash: qa: comando no encontrado"}
		return {
			"success": true,
			"output": "[QA ROOT] Abriendo panel gráfico QA [F2]...",
			"side_effects": {"open_qa_panel": true},
		}

	var sub: String = args[0].to_lower()

	if sub == "auth":
		if args.size() < 2:
			return {"success": false, "output": "qa auth: falta token de autorización."}
		if authenticate(args[1]):
			return {
				"success": true,
				"output": "[+] QA ROOT SUPERUSER ACTIVADO (Slot %d).\n    Pulsa [F2] o [Ctrl+Shift+Q] en cualquier pantalla o ejecuta 'qa panel' / 'qa help'." % SlotManagerClass.get_active_slot(),
				"side_effects": {"open_qa_panel": true, "reload_state": true},
			}
		return {"success": false, "output": "qa auth: token inválido."}

	if not _authenticated:
		return {"success": false, "output": "bash: qa: comando no encontrado"}

	match sub:
		"logout":
			logout()
			return {"success": true, "output": "[-] Sesión QA ROOT cerrada.", "side_effects": {"close_qa_panel": true}}
		"panel":
			return {
				"success": true,
				"output": "[QA ROOT] Panel interactivo abierto [F2 / Ctrl+Shift+Q].",
				"side_effects": {"open_qa_panel": true},
			}
		"help":
			return {
				"success": true,
				"output": "=== QA ROOT SUPERUSER (SECRETO) ===\n  [F2], [Ctrl+Shift+Q] o qa panel  — Abrir/cerrar panel visual QA\n  qa status                       — Estado del Slot activo\n  qa unlock all|act1|sector0      — Desbloquear todo / solo Acto I / Sector 0\n  qa unlock world <id>            — Desbloquear mundo (heist|hacker|cybersecurity|secret)\n  qa unlock level <id> [1..3]     — Asignar estrellas a nivel\n  qa unlock tuts | tut <key>      — Completar todos o un tutorial\n  qa unlock golden <id|all>       — Activar Nodo(s) Dorado(s)\n  qa unlock enc <idx|all>         — Descubrir y descifrar .ENC\n  qa lock sector0|world <id>      — Bloquear mundo (incluso con Nodos Dorados)\n  qa lock level <id>|tuts|golden|enc|cinematics\n  qa slot <1|2|3>                 — Cambiar de Slot activo\n  qa reset-slot                   — Limpiar Slot activo\n  qa play <level_id|tut_key>      — Lanzar nivel o tutorial directo\n  qa cin <cinematic_id>           — Reproducir cualquier cinemática\n  qa logout                       — Revocar sesión QA",
			}
		"status":
			var prog: Dictionary = ProgressUtilClass.cargar_progreso()
			var v: Dictionary = VaultStoreClass.load_vault()
			var lines: Array[String] = [
				"=== QA STATUS // SLOT %d ===" % SlotManagerClass.get_active_slot(),
				"  Estrellas totales: %d" % int(prog.get("total_stars", 0)),
				"  Mundos: heist=%s | hacker=%s | cyber=%s | sector0=%s" % [
					"OPEN" if ProgressUtilClass.is_world_unlocked("heist", prog) else "LOCKED",
					"OPEN" if ProgressUtilClass.is_world_unlocked("hacker", prog) else "LOCKED",
					"OPEN" if ProgressUtilClass.is_world_unlocked("cybersecurity", prog) else "LOCKED",
					"OPEN" if ProgressUtilClass.is_sector0_unlocked(prog) else "LOCKED",
				],
				"  Nodos Dorados: %d/3 | .ENC descubiertos: %d/%d | .ENC descifrados: %d/%d" % [
					(prog.get("golden_nodes", {}) as Dictionary).size(),
					(prog.get("discovered_enc", {}) as Dictionary).size(),
					VaultModulesClass.ENC_FILES.size(),
					(v.get("enc_unlocked", {}) as Dictionary).size(),
					VaultModulesClass.ENC_FILES.size(),
				],
				"  Cinemáticas vistas: %d/%d" % [
					(prog.get("seen_cinematics", {}) as Dictionary).size(),
					CinematicRegistryClass.CINEMATICS.size(),
				],
			]
			return {"success": true, "output": "\n".join(lines)}
		"slot":
			if args.size() < 2:
				return {"success": false, "output": "qa slot: indica 1, 2 o 3."}
			var sid: int = int(args[1])
			if sid < 1 or sid > SlotManagerClass.TOTAL_SLOTS:
				return {"success": false, "output": "qa slot: rango válido 1..3."}
			SlotManagerClass.set_active_slot(sid)
			return {"success": true, "output": "[QA] Slot activo cambiado a Slot %d." % sid, "side_effects": {"reload_state": true}}
		"reset-slot":
			reset_active_slot()
			return {"success": true, "output": "[QA] Slot %d limpiado por completo." % SlotManagerClass.get_active_slot(), "side_effects": {"reload_state": true}}
		"unlock":
			return _cli_unlock(args.slice(1))
		"lock":
			return _cli_lock(args.slice(1))
		"play":
			if args.size() < 2:
				return {"success": false, "output": "qa play: indica un level_id o tut_key."}
			return _cli_play(args[1])
		"cin":
			if args.size() < 2:
				return {"success": false, "output": "qa cin: indica un cinematic_id."}
			var cid: String = args[1]
			if CinematicRegistryClass.get_cinematic(cid).is_empty():
				return {"success": false, "output": "qa cin: cinemática desconocida '%s'." % cid}
			return {"success": true, "output": "[QA] Reproduciendo cinemática '%s'..." % cid, "side_effects": {"play_cinematic": cid}}
		_:
			return {"success": false, "output": "qa: subcomando desconocido '%s'. Usa 'qa help'." % sub}


static func _cli_unlock(args: Array[String]) -> Dictionary:
	if args.is_empty():
		return {"success": false, "output": "qa unlock: falta objetivo (all|act1|sector0|world|level|tuts|tut|golden|enc)."}
	var what: String = args[0].to_lower()
	match what:
		"all":
			unlock_all()
			return {"success": true, "output": "[QA] TODO desbloqueado en Slot %d." % SlotManagerClass.get_active_slot(), "side_effects": {"reload_state": true}}
		"act1":
			unlock_act1_only()
			return {"success": true, "output": "[QA] Solo Acto I desbloqueado (Sector 0 bloqueado).", "side_effects": {"reload_state": true}}
		"sector0", "secret":
			set_world_override("sector0", "unlocked")
			return {"success": true, "output": "[QA] Sector 0 forzado ABIERTO.", "side_effects": {"reload_state": true}}
		"world":
			if args.size() < 2:
				return {"success": false, "output": "qa unlock world <heist|hacker|cybersecurity|secret>"}
			set_world_override(args[1], "unlocked")
			return {"success": true, "output": "[QA] Mundo '%s' forzado ABIERTO." % args[1], "side_effects": {"reload_state": true}}
		"level":
			if args.size() < 2:
				return {"success": false, "output": "qa unlock level <id> [1..3]"}
			var stars: int = clampi(int(args[2]) if args.size() >= 3 else 3, 1, 3)
			set_level_stars(args[1], stars)
			return {"success": true, "output": "[QA] Nivel '%s' -> %d★." % [args[1], stars], "side_effects": {"reload_state": true}}
		"tuts":
			set_all_tutorials(true)
			return {"success": true, "output": "[QA] Todos los tutoriales completados (3★).", "side_effects": {"reload_state": true}}
		"tut":
			if args.size() < 2:
				return {"success": false, "output": "qa unlock tut <tut_key>"}
			set_tutorial_done(args[1], true)
			return {"success": true, "output": "[QA] Tutorial '%s' completado." % args[1], "side_effects": {"reload_state": true}}
		"golden":
			var target: String = args[1] if args.size() >= 2 else "all"
			if target == "all":
				for gid: String in GOLDEN_BOSS_IDS:
					set_golden_node(gid, true)
				return {"success": true, "output": "[QA] Los 3 Nodos Dorados activados.", "side_effects": {"reload_state": true}}
			set_golden_node(target, true)
			return {"success": true, "output": "[QA] Nodo Dorado '%s' activado." % target, "side_effects": {"reload_state": true}}
		"enc":
			var target: String = args[1] if args.size() >= 2 else "all"
			if target == "all":
				set_all_enc(true, true)
				return {"success": true, "output": "[QA] Todos los .ENC descubiertos y descifrados.", "side_effects": {"reload_state": true}}
			var idx: int = int(target)
			set_enc_decrypted(idx, true)
			return {"success": true, "output": "[QA] .ENC #%d descubierto y descifrado." % idx, "side_effects": {"reload_state": true}}
		_:
			return {"success": false, "output": "qa unlock: objetivo desconocido '%s'." % what}


static func _cli_lock(args: Array[String]) -> Dictionary:
	if args.is_empty():
		return {"success": false, "output": "qa lock: falta objetivo (sector0|world|level|tuts|tut|golden|enc|cinematics)."}
	var what: String = args[0].to_lower()
	match what:
		"sector0", "secret":
			set_world_override("sector0", "locked")
			return {"success": true, "output": "[QA] Sector 0 forzado BLOQUEADO (incluso con Nodos Dorados).", "side_effects": {"reload_state": true}}
		"world":
			if args.size() < 2:
				return {"success": false, "output": "qa lock world <heist|hacker|cybersecurity|secret>"}
			set_world_override(args[1], "locked")
			return {"success": true, "output": "[QA] Mundo '%s' forzado BLOQUEADO." % args[1], "side_effects": {"reload_state": true}}
		"level":
			if args.size() < 2:
				return {"success": false, "output": "qa lock level <id>"}
			set_level_stars(args[1], 0)
			return {"success": true, "output": "[QA] Estrellas borradas para '%s'." % args[1], "side_effects": {"reload_state": true}}
		"tuts":
			set_all_tutorials(false)
			return {"success": true, "output": "[QA] Todos los tutoriales reseteados.", "side_effects": {"reload_state": true}}
		"tut":
			if args.size() < 2:
				return {"success": false, "output": "qa lock tut <tut_key>"}
			set_tutorial_done(args[1], false)
			return {"success": true, "output": "[QA] Tutorial '%s' reseteado." % args[1], "side_effects": {"reload_state": true}}
		"golden":
			var target: String = args[1] if args.size() >= 2 else "all"
			if target == "all":
				for gid: String in GOLDEN_BOSS_IDS:
					set_golden_node(gid, false)
				return {"success": true, "output": "[QA] Nodos Dorados borrados.", "side_effects": {"reload_state": true}}
			set_golden_node(target, false)
			return {"success": true, "output": "[QA] Nodo Dorado '%s' borrado." % target, "side_effects": {"reload_state": true}}
		"enc":
			var target: String = args[1] if args.size() >= 2 else "all"
			if target == "all":
				set_all_enc(false, false)
				return {"success": true, "output": "[QA] Todos los .ENC bloqueados.", "side_effects": {"reload_state": true}}
			var idx: int = int(target)
			if idx >= 0 and idx < VaultModulesClass.ENC_FILES.size():
				set_enc_decrypted(idx, false)
				set_enc_discovered(str(VaultModulesClass.ENC_FILES[idx].get("file", "")), false)
			return {"success": true, "output": "[QA] .ENC #%d bloqueado." % idx, "side_effects": {"reload_state": true}}
		"cinematics":
			reset_all_cinematics()
			return {"success": true, "output": "[QA] Todas las cinemáticas marcadas como NO VISTAS.", "side_effects": {"reload_state": true}}
		_:
			return {"success": false, "output": "qa lock: objetivo desconocido '%s'." % what}


static func _cli_play(target_id: String) -> Dictionary:
	for t: Dictionary in get_tutorials_catalog():
		if str(t["key"]) == target_id:
			return {
				"success": true,
				"output": "[QA] Lanzando tutorial '%s'..." % target_id,
				"side_effects": {"launch_tutorial": str(t["json_path"])},
			}
	var found: Dictionary = LevelRegistryClass.find_level(target_id)
	if not found.is_empty():
		return {
			"success": true,
			"output": "[QA] Lanzando nivel '%s'..." % target_id,
			"side_effects": {"launch_level": {"world": str(found["world"]), "idx": int(found["idx"])}},
		}
	return {"success": false, "output": "qa play: no se encontró nivel o tutorial '%s'." % target_id}
