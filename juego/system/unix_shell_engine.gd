class_name UnixShellEngine
extends RefCounted

## UnixShellEngine
## Motor de intérprete UNIX/POSIX virtual compartido para la terminal de VERTEX.
## Soporta ShellResult tipado, pipes (|), redirecciones (> / >>), operaciones VFS RW,
## autocompletado [TAB], telemetría táctica sobre el grafo vivo (sin penalizar
## estrellas) y cartuchos retro interactivos en /usr/games/.

const TerminalVFSClass = preload("res://juego/ui/terminal_vfs.gd")
const QaRootServiceClass = preload("res://juego/system/qa_root_service.gd")
const UnixShellBuiltinsClass = preload("res://juego/system/unix_shell_builtins.gd")
const UnixShellNetworkClass = preload("res://juego/system/unix_shell_network.gd")
const UnixShellCartridgesClass = preload("res://juego/system/unix_shell_cartridges.gd")

const ALL_COMMANDS: Array[String] = [
	"academy", "badges", "base64", "breach3d", "cat", "cd", "chmod", "clear",
	"cp", "decrypt", "echo", "find", "games", "grep", "head", "help", "history",
	"icebreaker", "ifconfig", "ip", "kill", "ls", "mkdir", "mv", "netcycle",
	"netstat", "nmap", "ping", "play", "ps", "pwd", "rm", "rogue", "scan",
	"ssh", "status", "su", "sudo", "tail", "touch", "traceroute", "uname",
	"unlock", "wc", "whoami"
]

const PROTOCOL_PORT_MAP: Dictionary = UnixShellNetworkClass.PROTOCOL_PORT_MAP


class ShellResult extends RefCounted:
	var stdout: String = ""
	var stderr: String = ""
	var exit_code: int = 0
	var cwd: String = "/home/operator"
	var side_effects: Dictionary = {}

	func combined_output() -> String:
		if stderr.is_empty():
			return stdout
		if stdout.is_empty():
			return stderr
		return stdout + "\n" + stderr


var vfs: TerminalVFS = null
var background_processes: Array[Dictionary] = []
var command_history: Array[String] = []
var context_name: StringName = &"shell"
var operator_user: String = "operator"
var host_name: String = "vertex-os"
var terminal_title: String = "VERTEX OS // TACTICAL SHELL"
var active_cartridge: String = ""
var cartridge_state: Dictionary = {}
var _game_context: Object = null


func _init(existing_vfs: TerminalVFS = null) -> void:
	if existing_vfs != null:
		vfs = existing_vfs
	else:
		vfs = TerminalVFSClass.new()
	_init_extended_vfs()
	_init_default_processes()


static func sanitize_username(raw_name: String, fallback: String = "operator") -> String:
	var clean: String = raw_name.strip_edges().to_lower().replace(" ", "_")
	var out: String = ""
	for i in range(clean.length()):
		var c: String = clean[i]
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "_" or c == "-":
			out += c
	return out if not out.is_empty() else fallback


func set_identity(user_str: String, host_str: String = "vertex-os", title_str: String = "") -> void:
	operator_user = sanitize_username(user_str, "operator")
	host_name = host_str if not host_str.is_empty() else "vertex-os"
	if not title_str.is_empty():
		terminal_title = title_str


func get_active_user() -> String:
	return "root" if (vfs != null and vfs.is_root) else operator_user


func get_prompt_string() -> String:
	var cwd: String = vfs.current_path if vfs != null else "/home/operator"
	var sym: String = "# " if (vfs != null and vfs.is_root) else "$ "
	return "%s@%s:%s%s" % [get_active_user(), host_name, cwd, sym]


func set_game_context(game_node: Object) -> void:
	_game_context = game_node
	if game_node == null:
		return
	var lvl_key: String = str(game_node.get("level_key")).to_lower() if game_node.get("level_key") != null else ""
	var ml: MainLoop = Engine.get_main_loop()
	var world_id: String = ""
	if ml is SceneTree:
		var sp: Node = (ml as SceneTree).root.get_node_or_null("SceneParams")
		if sp != null:
			if lvl_key.is_empty() and sp.get("level_key") != null:
				lvl_key = str(sp.get("level_key")).to_lower()
			if sp.get("world_id") != null:
				world_id = str(sp.get("world_id")).to_lower()
	if lvl_key.begins_with("secret") or lvl_key.begins_with("sector_0") or world_id == "secret":
		set_identity("kain", "genesis-s0", "AS-65000 // KAIN KERNEL TTY0")
	elif bool(game_node.get("defender_mode")) or world_id == "cybersecurity" or lvl_key.begins_with("cyber") or lvl_key.begins_with("defense"):
		set_identity("aeon", "cordon-soc", "CORDON-SOC // AEON DEFENSE SHELL")
	elif bool(game_node.get("hacker_mode")) or world_id == "hacker" or lvl_key.begins_with("hacker"):
		set_identity("n0x", "fuzz-rig", "FUZZ-RIG // N0X EXPLOIT SHELL")
	elif world_id == "free_ops" or lvl_key.begins_with("free_ops"):
		set_identity("zero", "sandbox-net", "VERTEX-SIM // ZERO TACTICAL SHELL")
	else:
		set_identity("vex", "exfil-deck", "EXFIL-DECK // VEX INCURSION SHELL")


func _init_extended_vfs() -> void:
	var extra_dirs: Array[String] = ["/etc/bgp", "/var/log/siem", "/srv/vault_shamir", "/proc/sector0"]
	for d in extra_dirs:
		if not vfs._fs.has(d):
			vfs._fs[d] = {"type": "dir", "root_only": false, "children": []}
	if vfs._fs.has("/proc"):
		(vfs._fs["/proc"] as Dictionary)["readonly"] = true

	_add_to_parent("/", "etc")
	_add_to_parent("/etc", "bgp")
	_add_to_parent("/", "var")
	_add_to_parent("/var", "log")
	_add_to_parent("/var/log", "siem")
	_add_to_parent("/", "srv")
	_add_to_parent("/srv", "vault_shamir")
	_add_to_parent("/", "proc")
	_add_to_parent("/proc", "sector0")

	vfs._fs["/etc/bgp/bgpd.conf"] = {
		"type": "file",
		"root_only": false,
		"content": "router bgp 65001\n bgp router-id 10.0.0.1\n neighbor 10.0.4.1 remote-as 65002\n neighbor 192.168.1.100 remote-as 65003\n network 10.0.0.0/16\n!"
	}
	_add_to_parent("/etc/bgp", "bgpd.conf")

	vfs._fs["/var/log/siem/auth.log"] = {
		"type": "file",
		"root_only": false,
		"content": "[2026-11-15 19:10:02] [SIEM] INFO: SSH login attempt from 10.0.4.1 [OK]\n[2026-11-15 19:12:44] [SIEM] WARN: Root privilege escalation test [WARN]\n[2026-11-15 19:15:10] [SIEM] ERROR: Authentication failure for user root from 192.168.1.100 [FAIL]\n[2026-11-15 19:18:22] [SIEM] INFO: Daemon heartbeat verified [OK]\n[2026-11-15 19:20:01] [SIEM] ERROR: Segment firewall breach attempt detected [FAIL]"
	}
	_add_to_parent("/var/log/siem", "auth.log")

	vfs._fs["/srv/vault_shamir/shard_manifest.b64"] = {
		"type": "file",
		"root_only": false,
		"content": "U2VjdG9yIDA6IFNoYXJkIG1hbmlmZXN0IGRlIGxhIGLDsjZkZW5hLiBDbG92ZXIgbmluZSBhdXRob3JpemVkIGZvciBrZXJuZWwgb3BlcmF0aW9uLg=="
	}
	_add_to_parent("/srv/vault_shamir", "shard_manifest.b64")

	vfs._fs["/proc/sector0/kain_trace.log"] = {
		"type": "file",
		"root_only": true,
		"readonly": true,
		"content": "[KERNEL_TRACE] Kain daemon active on PID 4096.\n[GRAPH_FLOW] Minimum cut capacity: 14.8 Gbps.\n[DAEMON] Monitoring cluster integrity and vector topology."
	}
	_add_to_parent("/proc/sector0", "kain_trace.log")

	var bin_dir: Dictionary = vfs._fs.get("/bin", {"type": "dir", "children": []})
	var bin_children: Array = bin_dir.get("children", [])
	for cmd in ALL_COMMANDS:
		if not cmd in bin_children:
			bin_children.append(cmd)
	bin_dir["children"] = bin_children


func _add_to_parent(parent_path: String, child_name: String) -> void:
	if vfs._fs.has(parent_path):
		var p: Dictionary = vfs._fs[parent_path]
		var children: Array = p.get("children", [])
		if not child_name in children:
			children.append(child_name)
			p["children"] = children


func _init_default_processes() -> void:
	background_processes = [
		{"pid": 1, "name": "systemd", "status": "Running", "user": "root"},
		{"pid": 42, "name": "vertex_core", "status": "Running", "user": "operator"},
		{"pid": 108, "name": "bgpd", "status": "Sleeping", "user": "root"},
		{"pid": 4096, "name": "kain_daemon", "status": "Active/Daemon", "user": "root"}
	]


func execute_command_line(full_line: String) -> String:
	return execute(full_line).combined_output()


func execute(full_line: String) -> ShellResult:
	var result := ShellResult.new()
	result.cwd = vfs.current_path

	var line: String = full_line.strip_edges()
	if line.is_empty():
		return result

	command_history.append(line)

	if not active_cartridge.is_empty():
		var cart_res: Dictionary = _step_cartridge(line)
		result.stdout = str(cart_res.get("output", ""))
		result.exit_code = 0 if bool(cart_res.get("success", true)) else 1
		result.side_effects = {"cartridge": active_cartridge}
		result.cwd = vfs.current_path
		_emit_cli_event(active_cartridge, result.exit_code)
		return result

	if line.find(" && ") != -1:
		var segments: PackedStringArray = line.split(" && ", false)
		var out_parts: Array[String] = []
		var last_res: ShellResult = result
		for seg_raw: String in segments:
			var seg: String = seg_raw.strip_edges()
			if seg.is_empty():
				continue
			last_res = _execute_line_unit(seg)
			if not last_res.stdout.is_empty():
				out_parts.append(last_res.stdout)
			if last_res.exit_code != 0:
				last_res.stdout = "\n".join(out_parts)
				return last_res
		last_res.stdout = "\n".join(out_parts)
		return last_res

	return _execute_line_unit(line)


func _execute_line_unit(line: String) -> ShellResult:
	var result := ShellResult.new()
	result.cwd = vfs.current_path

	var redir_split: Dictionary = _split_redirection(line)
	var pipeline_str: String = str(redir_split.get("command", line)).strip_edges()
	var redir_mode: String = str(redir_split.get("mode", ""))
	var redir_target: String = str(redir_split.get("target", ""))

	var exec_res: Dictionary = {}
	if pipeline_str.find("|") != -1:
		exec_res = _execute_pipeline(pipeline_str)
	else:
		exec_res = _execute_single(pipeline_str)

	var ok: bool = bool(exec_res.get("success", true))
	var out_text: String = str(exec_res.get("output", ""))
	result.side_effects = exec_res.get("side_effects", {}) if exec_res.get("side_effects") is Dictionary else {}

	if ok and not redir_mode.is_empty():
		if redir_target.is_empty():
			ok = false
			out_text = "bash: error de sintaxis cerca de redirección"
		else:
			var w_res: Dictionary = vfs.append_file(redir_target, out_text) if redir_mode == ">>" else vfs.write_file(redir_target, out_text)
			if bool(w_res.get("success", false)):
				result.side_effects["redirected_to"] = str(w_res.get("path", redir_target))
				out_text = ""
			else:
				ok = false
				out_text = str(w_res.get("error", "Error escribiendo redirección"))

	if ok:
		result.stdout = out_text
		result.exit_code = 0
	else:
		result.stderr = out_text
		result.exit_code = 1
	result.cwd = vfs.current_path

	var parts: Array[String] = _parse_args(pipeline_str)
	var cmd_name: String = parts[0] if parts.size() > 0 else ""
	_emit_cli_event(cmd_name, result.exit_code)
	return result


func autocomplete(partial_line: String) -> Dictionary:
	var has_trailing_space: bool = partial_line.ends_with(" ")
	var stripped: String = partial_line.strip_edges(true, false)
	if stripped.is_empty():
		return {"completed": partial_line, "matches": []}

	var raw_parts: PackedStringArray = stripped.split(" ", false)
	var parts: Array[String] = []
	for p in raw_parts:
		parts.append(p)

	if parts.size() == 1 and not has_trailing_space:
		var prefix: String = parts[0]
		var matches: Array[String] = []
		for cmd in ALL_COMMANDS:
			if cmd.begins_with(prefix):
				matches.append(cmd)
		if prefix.begins_with("/"):
			matches.append_array(_match_vfs_paths(prefix))
		matches.sort()
		var completed: String = partial_line
		if matches.size() == 1:
			completed = matches[0]
		elif matches.size() > 1:
			completed = _longest_common_prefix(matches)
		return {"completed": completed, "matches": matches}

	var cmd_tok: String = parts[0]
	var arg_prefix: String = "" if has_trailing_space else parts[parts.size() - 1]
	var base_parts: Array[String] = parts.duplicate() if has_trailing_space else parts.slice(0, parts.size() - 1)
	var matches_arg: Array[String] = []

	if cmd_tok in ["nmap", "scan", "ping", "traceroute"] and _game_context != null and _game_context.get("graph") != null:
		var graph: Variant = _game_context.get("graph")
		if graph != null and "nodes" in graph:
			for n in graph.nodes:
				if n == null:
					continue
				var nid: String = str(n.id)
				if arg_prefix.is_empty() or nid.to_lower().begins_with(arg_prefix.to_lower()):
					matches_arg.append(nid)

	for vp in _match_vfs_paths(arg_prefix):
		if not matches_arg.has(vp):
			matches_arg.append(vp)

	matches_arg.sort()
	var completed_arg: String = partial_line
	if matches_arg.size() == 1:
		completed_arg = " ".join(base_parts) + " " + matches_arg[0]
	elif matches_arg.size() > 1:
		var lcp: String = _longest_common_prefix(matches_arg)
		if lcp.length() > arg_prefix.length():
			completed_arg = " ".join(base_parts) + " " + lcp
	return {"completed": completed_arg, "matches": matches_arg}


func _match_vfs_paths(prefix: String) -> Array[String]:
	var matches: Array[String] = []
	var search_dir: String = vfs.current_path
	var leaf_prefix: String = prefix
	var display_dir: String = ""

	if prefix.contains("/"):
		var slash_idx: int = prefix.rfind("/")
		display_dir = prefix.substr(0, slash_idx + 1)
		leaf_prefix = prefix.substr(slash_idx + 1)
		var dir_part: String = "/" if display_dir == "/" else display_dir.trim_suffix("/")
		search_dir = vfs.normalize_path(dir_part)

	if not vfs._fs.has(search_dir):
		return matches
	var dir_entry: Dictionary = vfs._fs[search_dir]
	if dir_entry.get("type") != "dir":
		return matches
	if bool(dir_entry.get("root_only", false)) and not vfs.is_root:
		return matches

	for ch in dir_entry.get("children", []):
		var ch_str: String = str(ch)
		if leaf_prefix.is_empty() or ch_str.begins_with(leaf_prefix):
			var full: String = search_dir + ("/" if search_dir != "/" else "") + ch_str
			var suffix: String = "/" if (vfs._fs.has(full) and (vfs._fs[full] as Dictionary).get("type") == "dir") else ""
			matches.append(display_dir + ch_str + suffix)
	return matches


func _longest_common_prefix(items: Array[String]) -> String:
	if items.is_empty():
		return ""
	var prefix: String = items[0]
	for i in range(1, items.size()):
		var cur: String = items[i]
		while not cur.begins_with(prefix) and not prefix.is_empty():
			prefix = prefix.substr(0, prefix.length() - 1)
	return prefix


func _split_redirection(line: String) -> Dictionary:
	var in_quotes: bool = false
	var quote_char: String = ""
	for i in range(line.length()):
		var c: String = line[i]
		if (c == '"' or c == "'") and (quote_char.is_empty() or quote_char == c):
			in_quotes = not in_quotes
			quote_char = c if in_quotes else ""
		elif c == ">" and not in_quotes:
			var is_append: bool = (i + 1 < line.length() and line[i + 1] == ">")
			var cmd_part: String = line.substr(0, i).strip_edges()
			var target_part: String = line.substr(i + (2 if is_append else 1)).strip_edges()
			return {
				"command": cmd_part,
				"mode": ">>" if is_append else ">",
				"target": target_part,
			}
	return {"command": line, "mode": "", "target": ""}


func _execute_pipeline(line: String) -> Dictionary:
	var parts: PackedStringArray = line.split("|", true)
	var current_output: String = ""
	var merged_effects: Dictionary = {}
	for i in range(parts.size()):
		var sub_cmd: String = parts[i].strip_edges()
		var step_res: Dictionary = _execute_single(sub_cmd) if i == 0 else _execute_piped(sub_cmd, current_output)
		if not bool(step_res.get("success", true)):
			return step_res
		current_output = str(step_res.get("output", ""))
		if step_res.has("side_effects") and step_res["side_effects"] is Dictionary:
			merged_effects.merge(step_res["side_effects"] as Dictionary, true)
	return {"success": true, "output": current_output, "side_effects": merged_effects}


func _parse_args(cmd_line: String) -> Array[String]:
	var parts: Array[String] = []
	var current: String = ""
	var in_quotes: bool = false
	for i in range(cmd_line.length()):
		var c: String = cmd_line[i]
		if c == '"' or c == "'":
			in_quotes = not in_quotes
		elif c == " " and not in_quotes:
			if not current.is_empty():
				parts.append(current)
				current = ""
		else:
			current += c
	if not current.is_empty():
		parts.append(current)
	return parts


func _execute_single(cmd_line: String) -> Dictionary:
	var parts: Array[String] = _parse_args(cmd_line)
	if parts.is_empty():
		return {"success": true, "output": ""}

	var cmd: String = parts[0]
	var args: Array[String] = parts.slice(1)

	if cmd.begins_with("/usr/games/"):
		var cid: String = cmd.get_file()
		return _start_cartridge(cid)

	match cmd:
		"help":
			var help_txt: String = "Comandos UNIX/POSIX disponibles:\n  ls [-l] [-a] [ruta] | cd [ruta] | pwd | cat <arch> | echo <txt>\n  mkdir [-p] <dir> | touch <arch> | cp <src> <dst> | mv <src> <dst> | rm [-rf] <ruta>\n  grep [-i] [-n] <pat> <arch> | find [ruta] [-name <pat>] | head / tail / wc\n  ps [aux] | kill <pid> | chmod <mod> <arch> | base64 [-d] | history\n  Tácticos: status | traceroute [nodo] | nmap <nodo> | netstat | ping <nodo>\n  Secretos & Bóveda: sudo <cmd> | ssh <host> | decrypt --list | unlock <token> | badges\n  Cartuchos Retro: games | play <breach3d|netcycle|rogue|icebreaker>\n  Redirecciones: > , >>  |  Pipes: |  |  Autocompletado: [TAB]"
			if QaRootServiceClass.is_authenticated():
				help_txt += "\n  [QA ROOT ACTIVO] qa help | qa panel | [F2] o [Ctrl+Shift+Q] Abrir panel grafico QA"
			return {"success": true, "output": help_txt}
		"pwd":
			return {"success": true, "output": vfs.current_path}
		"whoami":
			return {"success": true, "output": get_active_user()}
		"uname":
			var extra: bool = "-a" in args or "a" in args
			if extra:
				return {"success": true, "output": "Linux vertex-tactical-kernel 6.8.0-vertex-generic #1 SMP PREEMPT_DYNAMIC x86_64 GNU/Linux"}
			return {"success": true, "output": "Linux"}
		"clear":
			return {"success": true, "output": "__CLEAR__"}
		"echo":
			return {"success": true, "output": " ".join(args)}
		"history":
			var h_lines: Array[String] = []
			for idx in range(command_history.size()):
				h_lines.append("%4d  %s" % [idx + 1, command_history[idx]])
			return {"success": true, "output": "\n".join(h_lines)}
		"cd":
			var target: String = str(args[0]) if args.size() > 0 else "/home/operator"
			var res: Dictionary = vfs.cd(target)
			if bool(res.get("success", false)):
				return {"success": true, "output": ""}
			return {"success": false, "output": str(res.get("error", "Error en cd"))}
		"ls":
			var show_long: bool = false
			var show_all: bool = false
			var target_path: String = ""
			for a in args:
				if a.begins_with("-"):
					if a.find("l") != -1:
						show_long = true
					if a.find("a") != -1:
						show_all = true
				else:
					target_path = a
			var res: Dictionary = vfs.ls(target_path)
			if not bool(res.get("success", false)):
				return {"success": false, "output": str(res.get("error", "Error en ls"))}
			var raw_items: Array = res.get("items", [])
			var items: Array = []
			for it in raw_items:
				var it_name: String = str(it).trim_suffix("/")
				if not show_all and it_name.begins_with("."):
					continue
				items.append(it)
			if show_long:
				var lines: Array[String] = ["total %d" % items.size()]
				for it in items:
					var it_str: String = str(it)
					var is_dir: bool = it_str.ends_with("/")
					var clean_name: String = it_str.trim_suffix("/")
					var perm: String = "drwxr-xr-x" if is_dir else "-rw-r--r--"
					var owner: String = "root" if (clean_name in ["blueprint.txt", "kain_notes.txt", "kain_trace.log", "vex_hr_purged.dat", "aeon_biometric.sha", "dossier_unlock.tok"]) else "operator"
					lines.append("%s 1 %s %s 4096 Nov 22 21:00 %s" % [perm, owner, owner, it_str])
				return {"success": true, "output": "\n".join(lines)}
			return {"success": true, "output": "  ".join(items)}
		"cat":
			if args.is_empty():
				return {"success": false, "output": "cat: falta operando de archivo"}
			var res: Dictionary = vfs.cat(args[0])
			if bool(res.get("success", false)):
				return {"success": true, "output": str(res.get("content", ""))}
			return {"success": false, "output": str(res.get("error", "Error en cat"))}
		"mkdir":
			if args.is_empty():
				return {"success": false, "output": "mkdir: falta operando"}
			var make_p: bool = false
			var targets: Array[String] = []
			for a in args:
				if a == "-p":
					make_p = true
				else:
					targets.append(a)
			for t in targets:
				var mres: Dictionary = vfs.mkdir(t, make_p)
				if not bool(mres.get("success", false)):
					return {"success": false, "output": str(mres.get("error", "Error en mkdir"))}
			return {"success": true, "output": ""}
		"touch":
			if args.is_empty():
				return {"success": false, "output": "touch: falta operando de archivo"}
			for t in args:
				var tres: Dictionary = vfs.touch(t)
				if not bool(tres.get("success", false)):
					return {"success": false, "output": str(tres.get("error", "Error en touch"))}
			return {"success": true, "output": ""}
		"cp":
			if args.size() < 2:
				return {"success": false, "output": "cp: faltan operandos <origen> <destino>"}
			var cres: Dictionary = vfs.copy_node(args[0], args[1])
			if bool(cres.get("success", false)):
				return {"success": true, "output": ""}
			return {"success": false, "output": str(cres.get("error", "Error en cp"))}
		"mv":
			if args.size() < 2:
				return {"success": false, "output": "mv: faltan operandos <origen> <destino>"}
			var mvres: Dictionary = vfs.move_node(args[0], args[1])
			if bool(mvres.get("success", false)):
				return {"success": true, "output": ""}
			return {"success": false, "output": str(mvres.get("error", "Error en mv"))}
		"rm":
			if args.is_empty():
				return {"success": false, "output": "rm: falta operando"}
			var rec: bool = false
			var force: bool = false
			var rm_targets: Array[String] = []
			for a in args:
				if a.begins_with("-"):
					if a.contains("r") or a.contains("R"):
						rec = true
					if a.contains("f"):
						force = true
				else:
					rm_targets.append(a)
			for t in rm_targets:
				var rres: Dictionary = vfs.remove_node(t, rec, force)
				if not bool(rres.get("success", false)):
					return {"success": false, "output": str(rres.get("error", "Error en rm"))}
			return {"success": true, "output": ""}
		"grep":
			return _handle_grep(args)
		"find":
			return _handle_find(args)
		"head":
			return _handle_head_tail(args, true)
		"tail":
			return _handle_head_tail(args, false)
		"wc":
			return _handle_wc(args)
		"chmod":
			if args.size() < 2:
				return {"success": false, "output": "chmod: modo o archivo faltante"}
			var target_file: String = vfs.normalize_path(args[1])
			if vfs._fs.has(target_file):
				return {"success": true, "output": "Modo de '%s' cambiado a %s exitosamente." % [args[1], args[0]]}
			return {"success": false, "output": "chmod: no existe el archivo '%s'" % args[1]}
		"ps":
			var lines: Array[String] = ["PID TTY          TIME CMD"]
			var show_aux: bool = false
			for a in args:
				if a.find("aux") != -1 or a.find("a") != -1:
					show_aux = true
			for p in background_processes:
				var u: String = str(p.get("user", "operator"))
				var pid: String = str(p.get("pid", 1))
				var proc_name: String = str(p.get("name", "process"))
				if show_aux:
					lines.append("%s  %-8s 00:00:00 %s" % [u, pid, proc_name])
				else:
					lines.append("%5s tty1     00:00:00 %s" % [pid, proc_name])
			return {"success": true, "output": "\n".join(lines)}
		"kill":
			if args.is_empty():
				return {"success": false, "output": "kill: falta PID"}
			var pid_str: int = str(args[0]).to_int()
			var found_idx: int = -1
			for i in range(background_processes.size()):
				if int(background_processes[i].get("pid", 0)) == pid_str:
					found_idx = i
					break
			if found_idx != -1:
				background_processes.remove_at(found_idx)
				return {"success": true, "output": "[+] Proceso PID %d terminado exitosamente." % pid_str}
			return {"success": false, "output": "kill: (%d) - No such process" % pid_str}
		"base64":
			return _handle_base64(args)
		"sudo":
			if args.is_empty():
				return {"success": false, "output": "sudo: falta comando"}
			if args[0] == "-k":
				vfs.is_root = false
				return {"success": true, "output": "Credenciales root revocadas."}
			if args[0] == "-p" and args.size() >= 3:
				var pw: String = args[1]
				if not (pw in ["as65000-root", "kain99", "cyber26"]):
					return {"success": false, "output": "sudo: contraseña incorrecta"}
				vfs.is_root = true
				return _execute_single(" ".join(args.slice(2)))
			vfs.is_root = true
			return _execute_single(" ".join(args))
		"su":
			if args.size() > 0 and QaRootServiceClass.authenticate(args[0]):
				vfs.is_root = true
				return {
					"success": true,
					"output": "[+] QA ROOT SUPERUSER ACTIVADO (UID=0). Pulsa [F2] o [Ctrl+Shift+Q] en cualquier pantalla o ejecuta 'qa help'.",
					"side_effects": {"open_qa_panel": true, "reload_state": true},
				}
			if args.size() > 0 and args[0] in ["as65000-root", "kain99", "cyber26"]:
				vfs.is_root = true
				return {"success": true, "output": "[+] Sesión elevada a root (UID=0)."}
			return {"success": false, "output": "su: usa 'su <password>' o 'sudo <comando>'"}
		"qa":
			return QaRootServiceClass.execute_qa_cli(args, _game_context)
		"ssh":
			return _handle_ssh(args)
		"decrypt":
			return _handle_decrypt(args)
		"unlock":
			return _handle_unlock(args)
		"badges":
			return _handle_badges()
		"status", "ping", "nmap", "scan", "traceroute", "netstat", "ifconfig", "ip":
			return _handle_network_commands(cmd, args)
		"games":
			return {"success": true, "output": "=== CARTUCHOS /usr/games/ ===\n  /usr/games/breach3d   - Raycaster 3D ASCII por corredores del Kernel\n  /usr/games/netcycle   - Duelo de estelas de luz contra CORDON\n  /usr/games/rogue      - Roguelike ASCII de Sector 0\n  /usr/games/icebreaker - Cracker hexadecimal Mastermind\nEjecuta cualquiera por nombre (ej. 'breach3d' o 'play rogue')."}
		"play":
			if args.is_empty():
				return {"success": false, "output": "Uso: play <breach3d|netcycle|rogue|icebreaker>"}
			return _start_cartridge(args[0])
		"breach3d", "netcycle", "rogue", "icebreaker":
			return _start_cartridge(cmd)
		"academy":
			return {"success": true, "output": get_academy_banner()}
		_:
			return {"success": false, "output": "%s: comando no encontrado. Escribe 'help'." % cmd}


func _execute_piped(sub_cmd: String, stdin_text: String) -> Dictionary:
	var parts: Array[String] = _parse_args(sub_cmd)
	if parts.is_empty():
		return {"success": true, "output": stdin_text}
	var cmd: String = parts[0]
	var args: Array[String] = parts.slice(1)

	if cmd == "grep":
		var ignore_case: bool = false
		var line_number: bool = false
		var pattern: String = ""
		for a in args:
			if a == "-i":
				ignore_case = true
			elif a == "-n":
				line_number = true
			elif pattern.is_empty():
				pattern = a
		if pattern.is_empty():
			return {"success": false, "output": "grep: patrón faltante"}
		var lines: PackedStringArray = stdin_text.split("\n")
		var matched_lines: Array[String] = []
		for idx in range(lines.size()):
			var l: String = lines[idx]
			var match_ok: bool = l.to_lower().find(pattern.to_lower()) != -1 if ignore_case else l.find(pattern) != -1
			if match_ok:
				matched_lines.append("%d:%s" % [idx + 1, l] if line_number else l)
		return {"success": true, "output": "\n".join(matched_lines)}
	elif cmd == "wc":
		var lines: PackedStringArray = stdin_text.split("\n")
		var word_count: int = 0
		for l in lines:
			word_count += l.split(" ", false).size()
		return {"success": true, "output": "%d %d %d" % [lines.size(), word_count, stdin_text.length()]}
	elif cmd == "head":
		var lines: PackedStringArray = stdin_text.split("\n")
		var count: int = _parse_line_count_arg(args, 10)
		return {"success": true, "output": "\n".join(lines.slice(0, mini(count, lines.size())))}
	elif cmd == "tail":
		var lines: PackedStringArray = stdin_text.split("\n")
		var count: int = _parse_line_count_arg(args, 10)
		var start: int = maxi(0, lines.size() - mini(count, lines.size()))
		return {"success": true, "output": "\n".join(lines.slice(start, lines.size()))}
	elif cmd == "base64":
		var decode: bool = ("-d" in args) or ("--decode" in args)
		var clean_in: String = stdin_text.strip_edges()
		if decode:
			var b64: String = Marshalls.base64_to_utf8(clean_in)
			return {"success": true, "output": b64 if not b64.is_empty() else "[Error decodificación base64]"}
		return {"success": true, "output": Marshalls.utf8_to_base64(clean_in)}
	return _execute_single(sub_cmd + " " + stdin_text)


func _handle_base64(args: Array[String]) -> Dictionary:
	return UnixShellBuiltinsClass.handle_base64(args, vfs)


func _handle_grep(args: Array[String]) -> Dictionary:
	return UnixShellBuiltinsClass.handle_grep(args, vfs)


func _handle_find(args: Array[String]) -> Dictionary:
	return UnixShellBuiltinsClass.handle_find(args, vfs)


func _parse_line_count_arg(args: Array[String], default_val: int = 10) -> int:
	return UnixShellBuiltinsClass.parse_line_count_arg(args, default_val)


func _handle_head_tail(args: Array[String], is_head: bool) -> Dictionary:
	return UnixShellBuiltinsClass.handle_head_tail(args, is_head, vfs)


func reset_to_custom_vfs(custom_fs: Dictionary, start_cwd: String = "/home/operator", user_str: String = "operador", host_str: String = "vtx-lab") -> void:
	vfs._fs = custom_fs.duplicate(true)
	vfs.current_path = start_cwd
	vfs.is_root = false
	command_history.clear()
	active_cartridge = ""
	cartridge_state.clear()
	set_identity(user_str, host_str, "VTX // ACADEMY")


func _handle_wc(args: Array[String]) -> Dictionary:
	return UnixShellBuiltinsClass.handle_wc(args, vfs)


func _handle_ssh(args: Array[String]) -> Dictionary:
	return UnixShellBuiltinsClass.handle_ssh(args)


func _handle_decrypt(args: Array[String]) -> Dictionary:
	return UnixShellBuiltinsClass.handle_decrypt(args)


func _handle_unlock(args: Array[String]) -> Dictionary:
	return UnixShellBuiltinsClass.handle_unlock(args, vfs)


func _handle_badges() -> Dictionary:
	return UnixShellBuiltinsClass.handle_badges()


func _handle_network_commands(cmd: String, args: Array[String]) -> Dictionary:
	return UnixShellNetworkClass.handle_command(cmd, args, _game_context)


func _start_cartridge(cid: String) -> Dictionary:
	return UnixShellCartridgesClass.start(self, cid)


func _step_cartridge(input_line: String) -> Dictionary:
	return UnixShellCartridgesClass.step(self, input_line)


func _emit_cli_event(cmd_name: String, exit_code: int) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var ev_node: Node = (ml as SceneTree).root.get_node_or_null("Events")
		if ev_node != null and ev_node.has_signal("cli_command_executed"):
			ev_node.emit_signal("cli_command_executed", cmd_name, exit_code, context_name)


func get_academy_banner() -> String:
	return "=== ACADEMIA DE TERMINAL UNIX VERTEX ===\n" + \
		"Módulos disponibles:\n" + \
		"  1. Navegación: 'ls', 'cd', 'pwd', 'cat'\n" + \
		"  2. Filtrado Forense: 'grep', pipes '|'\n" + \
		"  3. Procesos y Permisos: 'ps', 'kill', 'chmod'\n" + \
		"  4. Esteganografía y Redes: 'base64 -d', 'nmap', 'ping'\n" + \
		"Escribe 'academy check <modulo>' para verificar tu progreso."


func get_academy_modules() -> Array:
	return [
		{"id": 1, "title": "Módulo 1: Navegación ls/cd/pwd/cat", "desc": "Explora el directorio /home/operator y lee readme.txt"},
		{"id": 2, "title": "Módulo 2: Filtrado Forense con grep y pipes |", "desc": "Filtra fallos en auth.log usando pipes: cat /var/log/siem/auth.log | grep FAIL"},
		{"id": 3, "title": "Módulo 3: Procesos ps/kill y Permisos chmod", "desc": "Lista procesos con ps y modifica permisos con chmod"},
		{"id": 4, "title": "Módulo 4: Esteganografía base64 y Auditoría de Red", "desc": "Decodifica el manifiesto de Shamir con base64 -d /srv/vault_shamir/shard_manifest.b64"}
	]


func check_academy_step(module_idx: int, command_str: String, _output_str: String) -> bool:
	match module_idx:
		1:
			return command_str.begins_with("ls") or command_str.begins_with("cd") or command_str.begins_with("cat")
		2:
			return command_str.find("grep") != -1 or command_str.find("|") != -1
		3:
			return command_str.find("ps") != -1 or command_str.find("chmod") != -1 or command_str.find("kill") != -1
		4:
			return command_str.find("base64") != -1 or command_str.find("nmap") != -1 or command_str.find("ping") != -1
		_:
			return false
