extends Node

## Headless verification for Hi-Bit sprite arsenal (48 PNGs), Sector 0 corrupted sprites,
## AEON canonical loadout + legacy AEGIS save migration, replay Vault mix, and per-slot persistence.

const CosmeticCatalogClass = preload("res://core/config/cosmetic_catalog.gd")
const VaultStoreClass = preload("res://juego/system/vault_store.gd")
const SlotManagerClass = preload("res://juego/system/slot_manager.gd")
const NetworkNodeResourceClass = preload("res://core/network/network_node_resource.gd")
const ProfileScript = preload("res://escenas/menu/profile.gd")

const TEST_SLOT: int = 3

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	call_deferred("_run_tests")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: " + msg)
	else:
		_failed += 1
		push_error("FAIL: " + msg)


func _run_tests() -> void:
	print("--- START TEST COSMETICS LOADOUT ---")
	SlotManagerClass.init_slots()
	var orig_slot: int = SlotManagerClass.get_active_slot()
	var vault_path: String = SlotManagerClass.get_vault_path(TEST_SLOT)
	var had_vault: bool = FileAccess.file_exists(vault_path)
	var backup_text: String = FileAccess.get_file_as_string(vault_path) if had_vault else ""

	# 1. All catalog PNGs load cleanly in headless mode with valid dimensions
	var seen_paths: Dictionary = {}
	var all_variants_ok: bool = true
	for vkey: String in CosmeticCatalogClass.ICON_VARIANTS.keys():
		var path: String = str(CosmeticCatalogClass.ICON_VARIANTS[vkey])
		var tex: Texture2D = CosmeticCatalogClass.get_sprite_texture(path)
		if tex == null or tex.get_width() <= 0:
			all_variants_ok = false
			push_error("Missing or invalid sprite variant: " + vkey)
		seen_paths[path] = true
	_assert(all_variants_ok and CosmeticCatalogClass.ICON_VARIANTS.size() >= 22, "All hardware and corrupted PNG variants load into valid Texture2D")

	var all_skins_ok: bool = true
	var all_skins_alpha_ok: bool = true
	for sk: Dictionary in CosmeticCatalogClass.NODE_SKINS:
		var path: String = str(sk.get("icon", ""))
		var tex: Texture2D = CosmeticCatalogClass.get_sprite_texture(path)
		if tex == null or tex.get_width() <= 0:
			all_skins_ok = false
			push_error("Missing or invalid player node PNG: " + str(sk.get("id", "")))
		else:
			var img: Image = tex.get_image()
			if img != null and img.get_pixel(0, 0).a >= 0.1:
				all_skins_alpha_ok = false
				push_error("Non-transparent corner on player node PNG: " + path)
		seen_paths[path] = true
	_assert(all_skins_ok and CosmeticCatalogClass.NODE_SKINS.size() == 8, "All 8 player node PNGs load cleanly")
	_assert(all_skins_alpha_ok, "All 8 player node PNGs preserve transparent corner alpha (< 0.1)")

	var all_portraits_ok: bool = true
	for op_id: String in CosmeticCatalogClass.CODEC_PORTRAITS.keys():
		var path: String = str(CosmeticCatalogClass.CODEC_PORTRAITS[op_id])
		var tex: Texture2D = CosmeticCatalogClass.get_portrait_texture(op_id)
		if tex == null or tex.get_width() <= 0:
			all_portraits_ok = false
			push_error("Missing or invalid Codec portrait PNG: " + op_id)
		seen_paths[path] = true
	_assert(all_portraits_ok and CosmeticCatalogClass.CODEC_PORTRAITS.size() == 11, "All 11 Codec portrait PNGs (operators, Act I facades, daemons, Genesis) load cleanly")

	var all_tactical_ok: bool = true
	for tkey: String in CosmeticCatalogClass.TACTICAL_SPRITES.keys():
		var path: String = str(CosmeticCatalogClass.TACTICAL_SPRITES[tkey])
		var tex: Texture2D = CosmeticCatalogClass.get_tactical_texture(tkey)
		if tex == null or tex.get_width() <= 0:
			all_tactical_ok = false
			push_error("Missing or invalid tactical PNG: " + tkey)
		else:
			var img: Image = tex.get_image()
			if img != null and img.get_pixel(0, 0).a >= 0.1:
				all_tactical_ok = false
				push_error("Non-transparent corner on tactical PNG: " + path)
		seen_paths[path] = true
	for ek: String in CosmeticCatalogClass.OPERATOR_EMBLEMS.keys():
		var path: String = str(CosmeticCatalogClass.OPERATOR_EMBLEMS[ek])
		var tex: Texture2D = CosmeticCatalogClass.get_emblem_texture(ek)
		if tex == null or tex.get_width() <= 0:
			all_tactical_ok = false
			push_error("Missing or invalid emblem PNG: " + ek)
		seen_paths[path] = true
	_assert(all_tactical_ok and seen_paths.size() == 48, "All 48 exported Hi-Bit PNG assets load with valid alpha/dimensions (unique=%d)" % seen_paths.size())

	# 2. Sector 0 corrupted fallback
	var dummy_node := NetworkNodeResourceClass.new()
	dummy_node.id = &"Dummy"
	dummy_node.node_type = NetworkNodeResourceClass.NodeType.FIREWALL
	var normal_tex: Texture2D = CosmeticCatalogClass.get_node_icon_texture(dummy_node, false)
	var corrupt_tex: Texture2D = CosmeticCatalogClass.get_node_icon_texture(dummy_node, true)
	_assert(normal_tex != null and corrupt_tex != null and normal_tex != corrupt_tex, "Sector 0 resolves distinct corrupted PNG sprite")

	# 3. First-clear enforcement (incl. AEON) vs Replay custom mix & legacy AEGIS migration
	var custom_mix: Dictionary = {
		"node_skin": "skin_phantom",
		"trail_style": "double_rail",
		"color_theme": "solar_gold",
	}
	var first_heist: Dictionary = CosmeticCatalogClass.resolve_active_loadout("heist", false, custom_mix)
	_assert(bool(first_heist.get("is_canonical_forced", false)) and str(first_heist.get("node_skin", "")) == "skin_vex" and str(first_heist.get("trail_style", "")) == "stream_purple",
		"First-clear on heist forces canonical VEX loadout")

	var first_hacker: Dictionary = CosmeticCatalogClass.resolve_active_loadout("hacker", false, custom_mix)
	_assert(bool(first_hacker.get("is_canonical_forced", false)) and str(first_hacker.get("node_skin", "")) == "skin_n0x",
		"First-clear on hacker forces canonical N0X loadout")

	var first_cyber: Dictionary = CosmeticCatalogClass.resolve_active_loadout("defender", false, custom_mix)
	_assert(bool(first_cyber.get("is_canonical_forced", false)) and str(first_cyber.get("operator_name", "")) == "AEON" and str(first_cyber.get("node_skin", "")) == "skin_aeon" and str(first_cyber.get("color_theme", "")) == "aeon_cyan",
		"First-clear on defender forces canonical AEON loadout")

	var legacy_mix: Dictionary = {
		"node_skin": "skin_aegis",
		"trail_style": "grid_cyan",
		"color_theme": "aegis_cyan",
	}
	var migrated_replay: Dictionary = CosmeticCatalogClass.resolve_active_loadout("defender", true, legacy_mix)
	_assert(str(migrated_replay.get("node_skin", "")) == "skin_aeon" and str(migrated_replay.get("color_theme", "")) == "aeon_cyan",
		"Legacy AEGIS cosmetic IDs migrate seamlessly to AEON")

	var replay_heist: Dictionary = CosmeticCatalogClass.resolve_active_loadout("heist", true, custom_mix)
	_assert(not bool(replay_heist.get("is_canonical_forced", true)) and str(replay_heist.get("node_skin", "")) == "skin_phantom" and str(replay_heist.get("trail_style", "")) == "double_rail",
		"Replay applies custom mixed Vault loadout")

	# 4. VaultStore cosmetics persistence + legacy cfg migration + Tab 06 UI controller
	SlotManagerClass.set_active_slot(TEST_SLOT)
	VaultStoreClass.save_vault({0: true}, "MenuPinned", "GamePinned", TEST_SLOT)
	VaultStoreClass.save_cosmetics(legacy_mix, TEST_SLOT)
	var loaded_legacy: Dictionary = VaultStoreClass.load_cosmetics(TEST_SLOT)
	_assert(str(loaded_legacy.get("node_skin", "")) == "skin_aeon" and str(loaded_legacy.get("color_theme", "")) == "aeon_cyan",
		"VaultStore normalizes legacy AEGIS cosmetics on load/save")

	var err: Error = VaultStoreClass.save_cosmetics(custom_mix, TEST_SLOT)
	var loaded_vault: Dictionary = VaultStoreClass.load_vault(TEST_SLOT)
	var loaded_cos: Dictionary = loaded_vault.get("cosmetics", {}) as Dictionary
	_assert(err == OK and str(loaded_cos.get("node_skin", "")) == "skin_phantom" and bool(loaded_vault.get("enc_unlocked", {}).get(0, false)),
		"VaultStore saves cosmetics without clobbering termlink/musicbox")

	var prof = ProfileScript.new()
	add_child(prof)
	prof._set_active_tab(5)
	_assert(prof._cosmetics_tab != null, "Profile builds VaultCosmeticsTab on Tab 06")
	prof._cosmetics_tab.select_category(0)
	prof._cosmetics_tab.select_item(1)
	_assert(prof._cosmetics_tab.equip_selected() and str(prof._cosmetics_tab.get_equipped_cosmetics().get("node_skin", "")) == "skin_n0x",
		"VaultCosmeticsTab equips unlocked skin and persists it")
	prof.queue_free()

	# Restore slot state
	if had_vault:
		var f := FileAccess.open(vault_path, FileAccess.WRITE)
		if f != null:
			f.store_string(backup_text)
			f.close()
	elif FileAccess.file_exists(vault_path):
		DirAccess.remove_absolute(vault_path)
	SlotManagerClass.set_active_slot(orig_slot)
	SlotManagerClass.invalidate_cache()

	print("---")
	print("Results: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		push_error("TEST COSMETICS LOADOUT FAILED")
	get_tree().quit(0 if _failed == 0 else 1)
