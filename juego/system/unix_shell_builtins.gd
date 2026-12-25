class_name UnixShellBuiltins
extends RefCounted
## Comandos UNIX/POSIX y de Bóveda stateless para UnixShellEngine.
## Recibe `vfs: RefCounted` en las utilidades que acceden al sistema de archivos
## virtual para evitar preloads circulares hacia UnixShellEngine.

const VaultStoreClass = preload("res://juego/system/vault_store.gd")
const VaultModulesClass = preload("res://juego/ui/vault_modules.gd")
const BadgeRegistryClass = preload("res://juego/system/badge_registry.gd")
const ProgressUtilClass = preload("res://juego/utils/progress_util.gd")


static func parse_line_count_arg(args: Array[String], default_val: int = 10) -> int:
	for i in range(args.size()):
		if args[i] == "-n" and i + 1 < args.size():
			return maxi(1, args[i + 1].to_int())
		elif args[i].begins_with("-") and args[i].length() > 1 and args[i].substr(1).is_valid_int():
			return maxi(1, args[i].substr(1).to_int())
	return default_val


static func handle_base64(args: Array[String], vfs: RefCounted) -> Dictionary:
	var decode: bool = false
	var target: String = ""
	for a in args:
		if a == "-d" or a == "--decode":
			decode = true
		else:
			target = a
	if target.is_empty():
		return {"success": false, "output": "base64: falta argumento"}
	if decode:
		var content_to_dec: String = target
		var resolved: String = str(vfs.normalize_path(target))
		var fs_dict: Dictionary = vfs._fs as Dictionary
		if fs_dict.has(resolved) and (fs_dict[resolved] as Dictionary).get("type") == "file":
			content_to_dec = str((fs_dict[resolved] as Dictionary).get("content", ""))
		var b64: String = Marshalls.base64_to_utf8(content_to_dec.strip_edges())
		return {"success": true, "output": b64 if not b64.is_empty() else "[Error decodificación base64]"}
	return {"success": true, "output": Marshalls.utf8_to_base64(target)}


static func handle_grep(args: Array[String], vfs: RefCounted) -> Dictionary:
	var ignore_case: bool = false
	var line_number: bool = false
	var pattern: String = ""
	var file_path: String = ""
	for a in args:
		if a == "-i":
			ignore_case = true
		elif a == "-n":
			line_number = true
		elif pattern.is_empty():
			pattern = a
		elif file_path.is_empty():
			file_path = a
	if pattern.is_empty():
		return {"success": false, "output": "grep: falta patrón"}
	if file_path.is_empty():
		return {"success": false, "output": "grep: falta archivo de entrada"}
	var norm_path: String = str(vfs.normalize_path(file_path))
	var cat_res: Dictionary = vfs.cat(norm_path)
	if not bool(cat_res.get("success", false)):
		return {"success": false, "output": str(cat_res.get("error", "grep: error leyendo archivo"))}
	var lines: PackedStringArray = str(cat_res.get("content", "")).split("\n")
	var matched: Array[String] = []
	for idx in range(lines.size()):
		var l: String = lines[idx]
		var ok: bool = l.to_lower().find(pattern.to_lower()) != -1 if ignore_case else l.find(pattern) != -1
		if ok:
			matched.append("%d:%s" % [idx + 1, l] if line_number else l)
	return {"success": true, "output": "\n".join(matched)}


static func handle_find(args: Array[String], vfs: RefCounted) -> Dictionary:
	var search_dir: String = str(vfs.current_path)
	var name_pat: String = ""
	if args.size() > 0 and not args[0].begins_with("-"):
		search_dir = str(vfs.normalize_path(args[0]))
	for i in range(args.size()):
		if args[i] == "-name" and i + 1 < args.size():
			name_pat = args[i + 1]
	var results: Array[String] = []
	var fs_dict: Dictionary = vfs._fs as Dictionary
	for path_var in fs_dict.keys():
		var path: String = str(path_var)
		if path.begins_with(search_dir):
			if name_pat.is_empty() or path.get_file().match(name_pat) or path.get_file().find(name_pat) != -1:
				results.append(path)
	results.sort()
	return {"success": true, "output": "\n".join(results)}


static func handle_head_tail(args: Array[String], is_head: bool, vfs: RefCounted) -> Dictionary:
	if args.is_empty():
		return {"success": false, "output": "falta archivo"}
	var count_arg: int = parse_line_count_arg(args, 10)
	var file_arg: String = ""
	var skip_next: bool = false
	for i in range(args.size()):
		if skip_next:
			skip_next = false
			continue
		if args[i] == "-n":
			skip_next = true
			continue
		if args[i].begins_with("-") and args[i].substr(1).is_valid_int():
			continue
		file_arg = args[i]
		break
	if file_arg.is_empty():
		return {"success": false, "output": "falta archivo"}
	var cat_res: Dictionary = vfs.cat(file_arg)
	if not bool(cat_res.get("success", false)):
		return {"success": false, "output": str(cat_res.get("error", "error leyendo archivo"))}
	var lines: PackedStringArray = str(cat_res.get("content", "")).split("\n")
	var count: int = mini(count_arg, lines.size())
	if is_head:
		return {"success": true, "output": "\n".join(lines.slice(0, count))}
	var start: int = maxi(0, lines.size() - count)
	return {"success": true, "output": "\n".join(lines.slice(start, lines.size()))}


static func handle_wc(args: Array[String], vfs: RefCounted) -> Dictionary:
	if args.is_empty():
		return {"success": false, "output": "wc: falta archivo"}
	var cat_res: Dictionary = vfs.cat(args[0])
	if not bool(cat_res.get("success", false)):
		return {"success": false, "output": str(cat_res.get("error", "wc: error"))}
	var content: String = str(cat_res.get("content", ""))
	var lines: PackedStringArray = content.split("\n")
	var words: int = 0
	for l in lines:
		words += l.split(" ", false).size()
	return {"success": true, "output": "%d %d %d %s" % [lines.size(), words, content.length(), args[0]]}


static func handle_ssh(args: Array[String]) -> Dictionary:
	if args.is_empty():
		return {"success": false, "output": "Uso: ssh <usuario@host> (ver /etc/hosts)"}
	var target: String = args[0]
	if target.contains("192.168.1.100") or target.contains("kain"):
		return {
			"success": true,
			"output": "[SSH] Túnel cifrado abierto hacia kain.daemon (192.168.1.100)\n[KAIN-NODE]: 'Si estás leyendo esto, revisa /etc/sudoers.d/vertex_root y /secrets/.'\n[KAIN-NODE]: 'Los cartuchos de entrenamiento táctico viven en /usr/games/.'",
			"side_effects": {"ssh_host": "kain.daemon"}
		}
	if target.contains("10.0.0.1") or target.contains("gateway"):
		return {
			"success": true,
			"output": "[SSH] Conexión a gateway.root (AS-65000)\nBGP Neighbors: 10.0.4.1 (ESTABLISHED), 192.168.1.100 (ACTIVE/DAEMON).",
			"side_effects": {"ssh_host": "gateway.root"}
		}
	if target.contains("10.0.4.1") or target.contains("dmz"):
		return {
			"success": true,
			"output": "[SSH] dmz.firewall.internal // Reglas CORDON activas. Tráfico monitorizado.",
			"side_effects": {"ssh_host": "dmz.firewall.internal"}
		}
	return {"success": false, "output": "ssh: Could not resolve hostname '%s': Name or service not known" % target}


static func handle_decrypt(args: Array[String]) -> Dictionary:
	var vault_state: Dictionary = VaultStoreClass.load_vault()
	var unlocked: Dictionary = vault_state.get("enc_unlocked", {})
	var lines: Array[String] = ["=== ARCHIVOS .ENC EN LA BÓVEDA ==="]
	for idx in range(VaultModulesClass.ENC_FILES.size()):
		var f: Dictionary = VaultModulesClass.ENC_FILES[idx]
		var state_lbl: String = "[DESCIFRADO]" if bool(unlocked.get(idx, false)) else "[CIFRADO]"
		lines.append("  %d. %-22s %s" % [idx + 1, str(f.get("file", "")), state_lbl])
	if args.has("--list") or args.is_empty():
		return {"success": true, "output": "\n".join(lines)}
	return {"success": true, "output": "\n".join(lines) + "\nUsa La Bóveda -> Termlink .ENC o 'unlock <token>'."}


static func handle_unlock(args: Array[String], vfs: RefCounted) -> Dictionary:
	if args.is_empty():
		return {"success": false, "output": "Uso: unlock <TOKEN>"}
	var token: String = args[0].strip_edges().to_upper()
	var file_idx: int = -1
	for i: int in range(VaultModulesClass.ENC_FILES.size()):
		var entry: Dictionary = VaultModulesClass.ENC_FILES[i]
		if str(entry.get("token", "")).to_upper() == token:
			file_idx = i
			break
	if file_idx < 0:
		return {"success": false, "output": "unlock: token '%s' inválido o expirado." % token}
	var ef: Dictionary = VaultModulesClass.ENC_FILES[file_idx]
	var fname: String = str(ef.get("file", ""))
	var vault_state: Dictionary = VaultStoreClass.load_vault()
	var unlocked: Dictionary = (vault_state.get("enc_unlocked", {}) as Dictionary).duplicate()
	unlocked[file_idx] = true
	VaultStoreClass.save_vault(
		unlocked,
		str(vault_state.get("pinned_menu_track", VaultStoreClass.DEFAULT_PINNED_MENU_TRACK)),
		str(vault_state.get("pinned_game_track", VaultStoreClass.DEFAULT_PINNED_GAME_TRACK))
	)
	if not fname.is_empty():
		ProgressUtilClass.mark_enc_discovered(fname)
	var mounted_path: String = ""
	if vfs != null:
		mounted_path = str(vfs.mount_decrypted_dossier(ef))
	return {
		"success": true,
		"output": "[+] TOKEN VERIFICADO: %s desbloqueado en La Bóveda y montado en %s." % [fname, mounted_path],
		"side_effects": {"unlocked_token": token, "unlocked_file": fname, "mounted_path": mounted_path}
	}


static func handle_badges() -> Dictionary:
	var unlocked_count: int = 0
	var lines: Array[String] = ["=== INSIGNIAS REGISTRADAS (%d) ===" % BadgeRegistryClass.BADGES.size()]
	for b in BadgeRegistryClass.BADGES:
		lines.append("  - %s: %s" % [str(b.get("title", "")), str(b.get("description", ""))])
		unlocked_count += 1
	return {"success": true, "output": "\n".join(lines), "side_effects": {"badge_catalog_count": unlocked_count}}
