extends Node

## Headless verification for Track 1: SVG arsenal loading, Sector 0 corrupted icons,
## canonical first-clear loadout enforcement, replay Vault mix, and per-slot persistence.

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

	# 1. All catalog SVGs load cleanly in headless mode
	var all_variants_ok: bool = true
	for vkey: String in CosmeticCatalogClass.ICON_VARIANTS.keys():
		var tex: Texture2D = CosmeticCatalogClass.get_svg_texture(str(CosmeticCatalogClass.ICON_VARIANTS[vkey]))
		if tex == null or tex.get_width() <= 0:
			all_variants_ok = false
			push_error("Missing or invalid SVG variant: " + vkey)
	_assert(all_variants_ok and CosmeticCatalogClass.ICON_VARIANTS.size() >= 22, "All hardware and corrupted SVG variants load into valid Texture2D")

	var all_skins_ok: bool = true
	for sk: Dictionary in CosmeticCatalogClass.NODE_SKINS:
		var tex: Texture2D = CosmeticCatalogClass.get_svg_texture(str(sk.get("icon", "")))
		if tex == null or tex.get_width() <= 0:
			all_skins_ok = false
			push_error("Missing or invalid skin SVG: " + str(sk.get("id", "")))
	_assert(all_skins_ok and CosmeticCatalogClass.NODE_SKINS.size() == 8, "All 8 player skin SVGs load cleanly")

	# 2. Sector 0 corrupted fallback
	var dummy_node := NetworkNodeResourceClass.new()
	dummy_node.id = &"Dummy"
	dummy_node.node_type = NetworkNodeResourceClass.NodeType.FIREWALL
	var normal_tex: Texture2D = CosmeticCatalogClass.get_node_icon_texture(dummy_node, false)
	var corrupt_tex: Texture2D = CosmeticCatalogClass.get_node_icon_texture(dummy_node, true)
	_assert(normal_tex != null and corrupt_tex != null and normal_tex != corrupt_tex, "Sector 0 resolves distinct corrupted SVG icon")

	# 3. First-clear enforcement vs Replay custom mix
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

	var replay_heist: Dictionary = CosmeticCatalogClass.resolve_active_loadout("heist", true, custom_mix)
	_assert(not bool(replay_heist.get("is_canonical_forced", true)) and str(replay_heist.get("node_skin", "")) == "skin_phantom" and str(replay_heist.get("trail_style", "")) == "double_rail",
		"Replay applies custom mixed Vault loadout")

	# 4. VaultStore cosmetics persistence + Tab 06 UI controller
	SlotManagerClass.set_active_slot(TEST_SLOT)
	VaultStoreClass.save_vault({0: true}, "MenuPinned", "GamePinned", TEST_SLOT)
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
