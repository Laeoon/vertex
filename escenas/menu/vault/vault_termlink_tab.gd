extends RefCounted

## Tab 02 // TERMLINK .ENC: Volcado de Memoria + Coincidencias Posicionales + Visor de Expedientes.
## Optimizado con caché de matriz/texto y renderizado 100% _draw() sobre un único nodo Control.

const ProfileRendererClass = preload("res://escenas/menu/profile_renderer.gd")
const VaultModules = preload("res://juego/ui/vault_modules.gd")
const ProgressUtilClass = preload("res://juego/utils/progress_util.gd")

const MAX_VISIBLE_CARDS: int = 4

const WORD_POOL: Array[String] = [
	"DIJKSTRA", "TOPOLOGY", "DEADLOCK", "FIREWALL",
	"BACKBONE", "HYPERVIS", "SHAMIRKY", "ZEROTRST",
	"PROTOCOL", "SYNDICAT", "MAINFRAM", "SENTINEL",
	"CHECKSUM", "GATEWAYX", "DATAGRAM", "OVERFLOW",
	"SNAPSHOT", "PAYLOADS", "ROUTINGS", "NETMASKS",
	"SUBNETS0", "KERBEROS", "CRYPTKEY", "HONEYPOT",
	"CIPHERED", "HEXADUMP", "BACKDOOR", "SHELLCOD",
	"ROOTKITS", "EXPLOITS", "KERNELOS", "DAEMONIC",
	"CENTINEL", "CONSORCI", "ARBITRAJ", "BIFURCAR",
	"SECRECY0", "VECTORAL", "PACKETTX", "SWITCHED",
	"VLANTRNK", "QUARANTN", "TRACELOG", "AUDITKEY",
	"HARDENED", "BYPASSED", "ESCALATE", "PERSISTS",
]
const TERMLINK_TRAPS: Array[String] = ["(#?$!)", "[+-=]", "{@%~^}", "<=-_!>", "(^*&)", "[~$#@]"]
const NOISE_CHARS: String = "!@#$%^&*_+-=|;:,.?/"

var p: Control
var _canvas: Control = null
var _view_mode: String = "HEX" # "HEX" | "DOSSIER"
var _hover_char: String = ""
var _hover_type: String = ""
var _last_hover_sig: String = ""
var _last_likeness: Dictionary = {} # { "word": String, "score": int, "mask": Array[bool] }
var _mouse_pos: Vector2 = Vector2(-1.0, -1.0)
var _hitboxes: Array[Dictionary] = []
var _remix_nonce: int = 0
var _list_scroll: int = 0

var _cached_mem_key: String = ""
var _cached_mem_cols: Array = []
var _cached_dossier_key: String = ""
var _cached_dossier_lines: Array[String] = []
var _mono_checked: bool = false
var _is_mono_font: bool = false


func _init(profile: Control) -> void:
	p = profile


func build(container: Control) -> void:
	var ctrl := Control.new()
	ctrl.name = "TermlinkDrawCanvas"
	ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctrl.focus_mode = Control.FOCUS_CLICK
	ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	ctrl.draw.connect(_on_draw)
	ctrl.gui_input.connect(_on_gui_input)
	container.add_child(ctrl)
	_canvas = ctrl
	p._termlink_canvas = ctrl
	_ensure_valid_selection()


func on_slot_changed() -> void:
	_list_scroll = 0
	_remix_nonce = 0
	_cached_mem_key = ""
	_cached_dossier_key = ""
	_ensure_valid_selection()


func is_file_visible(idx: int) -> bool:
	if idx < 0 or idx >= VaultModules.ENC_FILES.size():
		return false
	var ef: Dictionary = VaultModules.ENC_FILES[idx]
	if str(ef.get("tier", "act1")) != "sector0":
		return true
	if bool(p._enc_unlocked.get(idx, false)):
		return true
	var fname: String = str(ef.get("file", ""))
	if ProgressUtilClass.has_enc_discovered(fname, p.progress):
		return true
	return ProgressUtilClass.is_sector0_unlocked(p.progress)


func is_file_acquired(idx: int) -> bool:
	if idx < 0 or idx >= VaultModules.ENC_FILES.size():
		return false
	var ef: Dictionary = VaultModules.ENC_FILES[idx]
	if bool(ef.get("starter", false)):
		return true
	if bool(p._enc_unlocked.get(idx, false)):
		return true
	var fname: String = str(ef.get("file", ""))
	if ProgressUtilClass.has_enc_discovered(fname, p.progress):
		return true
	var src_level: String = str(ef.get("source_level", ""))
	if not src_level.is_empty() and int(p.progress.get(src_level, 0)) > 0:
		return true
	return false


func get_visible_file_indices() -> Array[int]:
	var act1_indices: Array[int] = []
	var s0_indices: Array[int] = []
	for i: int in range(VaultModules.ENC_FILES.size()):
		if not is_file_visible(i):
			continue
		var ef: Dictionary = VaultModules.ENC_FILES[i]
		if str(ef.get("tier", "act1")) == "sector0":
			s0_indices.append(i)
		else:
			act1_indices.append(i)
	var ordered: Array[int] = []
	ordered.append_array(act1_indices)
	ordered.append_array(s0_indices)
	return ordered


func _ensure_valid_selection() -> void:
	var visible_indices: Array[int] = get_visible_file_indices()
	if visible_indices.is_empty():
		return
	if not visible_indices.has(p._selected_enc_idx):
		var pick: int = visible_indices[0]
		for idx: int in visible_indices:
			if is_file_acquired(idx):
				pick = idx
				break
		p._selected_enc_idx = pick
	_view_mode = "DOSSIER" if bool(p._enc_unlocked.get(p._selected_enc_idx, false)) else "HEX"
	_list_scroll = clampi(_list_scroll, 0, maxi(0, visible_indices.size() - MAX_VISIBLE_CARDS))


static func compute_likeness_mask(word_a: String, word_b: String) -> Array[bool]:
	var mask: Array[bool] = []
	var n: int = mini(word_a.length(), word_b.length())
	for i: int in range(word_b.length()):
		mask.append(i < n and word_a[i] == word_b[i])
	return mask


static func find_token_at_char(row_data: Dictionary, char_idx: int) -> Dictionary:
	var tokens: Array = row_data.get("tokens", [])
	for tok: Dictionary in tokens:
		var s: int = int(tok.get("start", -1))
		var e: int = int(tok.get("end", -1))
		if char_idx >= s and char_idx <= e:
			return tok
	return {}


static func _select_decoys(target_pass: String, file_idx: int, remix_nonce: int) -> Array[String]:
	var candidates: Array[String] = []
	for w: String in WORD_POOL:
		if w != target_pass and w.length() == target_pass.length():
			candidates.append(w)

	var seed_val: int = 1337 + file_idx * 97 + remix_nonce * 7919
	# Fisher-Yates deterministic shuffle
	for i: int in range(candidates.size() - 1, 0, -1):
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var j: int = seed_val % (i + 1)
		var tmp: String = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	# Prioritize a balanced mix: some words sharing positional letters + some distinct decoys
	var near: Array[String] = []
	var far: Array[String] = []
	for w: String in candidates:
		var score: int = VaultModules.compute_likeness(w, target_pass)
		if score >= 1:
			near.append(w)
		else:
			far.append(w)

	var chosen: Array[String] = []
	for w: String in near:
		if chosen.size() >= 6:
			break
		chosen.append(w)
	for w: String in far:
		if chosen.size() >= 10:
			break
		chosen.append(w)
	for w: String in candidates:
		if chosen.size() >= 10:
			break
		if not chosen.has(w):
			chosen.append(w)
	return chosen


static func build_camo_memory(file_idx: int, removed_duds: Array, remix_nonce: int = 0) -> Array:
	var enc_files: Array[Dictionary] = VaultModules.ENC_FILES
	var target_pass: String = "DIJKSTRA"
	if file_idx >= 0 and file_idx < enc_files.size():
		target_pass = str(enc_files[file_idx].get("pass", "DIJKSTRA"))

	var decoys: Array[String] = _select_decoys(target_pass, file_idx, remix_nonce)
	var seed_val: int = 1337 + file_idx * 97 + remix_nonce * 7919

	var row_words: Array[Dictionary] = [{}, {}]
	if file_idx == 0 and remix_nonce == 0:
		row_words[0] = {1: target_pass, 4: decoys[0], 7: decoys[1], 10: decoys[2], 13: decoys[3], 15: decoys[4]}
		row_words[1] = {2: decoys[5], 5: decoys[6], 8: decoys[7], 11: decoys[8], 14: decoys[9]}
	else:
		var slots: Array[Array] = [
			[0, 1], [0, 4], [0, 7], [0, 10], [0, 13], [0, 15],
			[1, 2], [1, 5], [1, 8], [1, 11], [1, 14],
		]
		for i: int in range(slots.size() - 1, 0, -1):
			seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
			var j: int = seed_val % (i + 1)
			var tmp: Array = slots[i]
			slots[i] = slots[j]
			slots[j] = tmp
		var all_words: Array[String] = [target_pass]
		all_words.append_array(decoys)
		for i: int in range(mini(slots.size(), all_words.size())):
			var s_pair: Array = slots[i]
			row_words[int(s_pair[0])][int(s_pair[1])] = all_words[i]

	var row_traps: Array[Dictionary] = [
		{2: TERMLINK_TRAPS[0], 6: TERMLINK_TRAPS[1], 12: TERMLINK_TRAPS[2]},
		{0: TERMLINK_TRAPS[3], 6: TERMLINK_TRAPS[4], 12: TERMLINK_TRAPS[5]},
	]

	var cols: Array = [[], []]
	for c: int in range(2):
		var base_addr: int = 0x7F40 if c == 0 else 0x8740
		for r: int in range(16):
			var addr: String = "0x%04X" % (base_addr + r * 8)
			var chars: Array[String] = []
			for i: int in range(16):
				seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
				chars.append(NOISE_CHARS[seed_val % NOISE_CHARS.length()])

			var tokens: Array[Dictionary] = []
			if row_words[c].has(r):
				var w: String = str(row_words[c][r])
				seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
				var start: int = seed_val % maxi(1, 16 - w.length())
				var dead: bool = removed_duds.has(w)
				for k: int in range(w.length()):
					chars[start + k] = "." if dead else w[k]
				if not dead:
					tokens.append({"start": start, "end": start + w.length() - 1, "text": w, "type": "word"})
			elif row_traps[c].has(r):
				var tr: String = str(row_traps[c][r])
				seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
				var start: int = seed_val % maxi(1, 16 - tr.length())
				var trap_key: String = "%d:%d" % [c, r]
				var dead: bool = removed_duds.has(trap_key)
				for k: int in range(tr.length()):
					chars[start + k] = "." if dead else tr[k]
				if not dead:
					tokens.append({"start": start, "end": start + tr.length() - 1, "text": tr, "type": "trap", "key": trap_key})

			cols[c].append({"addr": addr, "chars": chars, "tokens": tokens})
	return cols


func _get_cached_memory(file_idx: int) -> Array:
	var key: String = "%d:%d:%d" % [file_idx, p._removed_duds.size(), _remix_nonce]
	if key != _cached_mem_key or _cached_mem_cols.is_empty():
		_cached_mem_key = key
		_cached_mem_cols = build_camo_memory(file_idx, p._removed_duds, _remix_nonce)
	return _cached_mem_cols


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_mouse_pos = mm.position
		var sig: String = _compute_hover_signature(_mouse_pos)
		if sig != _last_hover_sig:
			_last_hover_sig = sig
			if _canvas != null:
				_canvas.queue_redraw()
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			var vis: Array[int] = get_visible_file_indices()
			if vis.is_empty():
				return
			var cur_pos: int = vis.find(p._selected_enc_idx)
			if ke.keycode == KEY_S:
				var next_pos: int = mini(vis.size() - 1, maxi(0, cur_pos) + 1)
				_select_file(vis[next_pos])
				if next_pos >= _list_scroll + MAX_VISIBLE_CARDS:
					_list_scroll = next_pos - MAX_VISIBLE_CARDS + 1
				_canvas.accept_event()
				return
			elif ke.keycode == KEY_W:
				var prev_pos: int = maxi(0, (cur_pos if cur_pos >= 0 else 0) - 1)
				_select_file(vis[prev_pos])
				if prev_pos < _list_scroll:
					_list_scroll = prev_pos
				_canvas.accept_event()
				return
			elif ke.keycode == KEY_R and is_file_acquired(p._selected_enc_idx):
				_reset_memory(true)
				_canvas.accept_event()
				return
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_DOWN or mb.button_index == MOUSE_BUTTON_WHEEL_UP):
			if mb.position.x <= 258.0 and mb.position.y <= 252.0:
				var vis_count: int = get_visible_file_indices().size()
				var max_sc: int = maxi(0, vis_count - MAX_VISIBLE_CARDS)
				if max_sc > 0:
					_list_scroll = clampi(_list_scroll + (1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, max_sc)
					if _canvas != null:
						_canvas.queue_redraw()
					_canvas.accept_event()
					return
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_pos = mb.position
			for i: int in range(_hitboxes.size() - 1, -1, -1):
				var hb: Dictionary = _hitboxes[i]
				var r: Rect2 = hb.get("rect", Rect2())
				if r.has_point(mb.position):
					var hid: String = str(hb.get("id", ""))
					if hid.begins_with("tl_file_"):
						_select_file(int(hid.trim_prefix("tl_file_")))
						return
					elif hid == "tl_scroll_up":
						_list_scroll = maxi(0, _list_scroll - 1)
						p._play_click_sfx()
						if _canvas != null:
							_canvas.queue_redraw()
						return
					elif hid == "tl_scroll_down":
						var max_sc2: int = maxi(0, get_visible_file_indices().size() - MAX_VISIBLE_CARDS)
						_list_scroll = mini(max_sc2, _list_scroll + 1)
						p._play_click_sfx()
						if _canvas != null:
							_canvas.queue_redraw()
						return
					elif hid == "tl_reset":
						_reset_memory(true)
						return
					elif hid == "tl_view_hex":
						_view_mode = "HEX"
						p._play_click_sfx()
						if _canvas != null:
							_canvas.queue_redraw()
						return
					elif hid == "tl_view_dos":
						_view_mode = "DOSSIER"
						p._play_click_sfx()
						if _canvas != null:
							_canvas.queue_redraw()
						return
					elif hid.begins_with("tl_tok_"):
						var tok_type: String = str(hb.get("tok_type", ""))
						var tok_text: String = str(hb.get("tok_text", ""))
						var tok_key: String = str(hb.get("tok_key", ""))
						if tok_type == "word":
							_guess_word(tok_text)
						elif tok_type == "trap":
							_trigger_trap(tok_text, tok_key)
						return


func _compute_hover_signature(mpos: Vector2) -> String:
	for i: int in range(_hitboxes.size() - 1, -1, -1):
		var hb: Dictionary = _hitboxes[i]
		var r: Rect2 = hb.get("rect", Rect2())
		if r.has_point(mpos):
			return str(hb.get("id", ""))
	if _canvas == null or _view_mode == "DOSSIER" or not is_file_acquired(p._selected_enc_idx):
		return ""
	var sz: Vector2 = _canvas.size
	var left_w: float = 258.0
	var hx: float = left_w + 14.0
	var hw: float = maxf(320.0, sz.x - hx)
	var rh: float = sz.y
	var char_w: float = 9.5
	var row_h: float = minf(28.0, (rh - 148.0) / 16.0)
	var start_y: float = 114.0
	var col_step: float = minf(226.0, (hw - 200.0) * 0.5)
	for c: int in range(2):
		var data_x: float = hx + 18.0 + float(c) * col_step + 54.0
		if mpos.x >= data_x and mpos.x < data_x + 16.0 * char_w:
			var r_idx: int = int(floor((mpos.y - (start_y - 13.0)) / row_h))
			if r_idx >= 0 and r_idx < 16:
				var ci: int = int(floor((mpos.x - data_x) / char_w))
				return "cell_%d_%d_%d" % [c, r_idx, ci]
	return ""


func _select_file(idx: int) -> void:
	p._selected_enc_idx = clampi(idx, 0, VaultModules.ENC_FILES.size() - 1)
	_view_mode = "DOSSIER" if p._enc_unlocked.has(p._selected_enc_idx) else "HEX"
	_remix_nonce = 0
	_reset_memory(false)


func _reset_memory(remix: bool = true) -> void:
	if remix:
		_remix_nonce += 1
	p._enc_attempts = 4
	p._removed_duds.clear()
	_cached_mem_key = ""
	_last_likeness.clear()
	var ef: Dictionary = VaultModules.ENC_FILES[p._selected_enc_idx]
	p._enc_console_lines = [
		"> MONTADO: %s" % str(ef.get("file", "")),
		"> PRUEBA UNA CLAVE O USA SIGNOS [..]",
	]
	p._play_click_sfx()
	if _canvas != null:
		_canvas.queue_redraw()


func _play_sfx(sfx_name: String) -> void:
	if p == null:
		return
	var am: Node = p.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx(sfx_name)


func _guess_word(word: String) -> void:
	if not is_file_acquired(p._selected_enc_idx) or p._enc_attempts <= 0 or p._enc_unlocked.has(p._selected_enc_idx):
		return
	var ef: Dictionary = VaultModules.ENC_FILES[p._selected_enc_idx]
	var target_pass: String = str(ef.get("pass", "DIJKSTRA"))
	p._play_click_sfx()

	if word == target_pass:
		p._enc_unlocked[p._selected_enc_idx] = true
		_play_sfx("win")
		var fname: String = str(ef.get("file", ""))
		if not fname.is_empty():
			ProgressUtilClass.mark_enc_discovered(fname)
		_view_mode = "DOSSIER"
		p._enc_console_lines.append("> %s" % word)
		p._enc_console_lines.append("> ACCESO CONCEDIDO")
		_last_likeness = {"word": word, "score": target_pass.length(), "mask": compute_likeness_mask(word, target_pass)}
		_mount_dossier_in_vfs(ef)
		p._save_profile()
		if p._badges_canvas != null and is_instance_valid(p._badges_canvas):
			p._badges_canvas.queue_redraw()
	else:
		var score: int = VaultModules.compute_likeness(word, target_pass)
		var mask: Array[bool] = compute_likeness_mask(word, target_pass)
		_last_likeness = {"word": word, "score": score, "mask": mask}
		p._enc_attempts = maxi(0, p._enc_attempts - 1)
		p._enc_console_lines.append("> %s" % word)
		p._enc_console_lines.append("> CLAVE INCORRECTA")
		p._enc_console_lines.append("> COINCIDENCIAS: %d/%d" % [score, target_pass.length()])
		if p._enc_attempts <= 0:
			_play_sfx("alert")
			p._enc_console_lines.append("> BLOQUEO! PULSA [NUEVA MEMORIA]")
		else:
			_play_sfx("error")
	if _canvas != null:
		_canvas.queue_redraw()


func _trigger_trap(tok_text: String, tok_key: String) -> void:
	if not is_file_acquired(p._selected_enc_idx) or p._enc_attempts <= 0 or p._enc_unlocked.has(p._selected_enc_idx):
		return
	p._play_click_sfx()
	p._removed_duds.append(tok_key)
	_cached_mem_key = ""
	var ef: Dictionary = VaultModules.ENC_FILES[p._selected_enc_idx]
	var target_pass: String = str(ef.get("pass", "DIJKSTRA"))
	var decoys: Array[String] = _select_decoys(target_pass, p._selected_enc_idx, _remix_nonce)
	var dud: String = ""
	for w: String in decoys:
		if w != target_pass and not p._removed_duds.has(w):
			dud = w
			break
	if dud != "" and (p._enc_attempts >= 2 or randf() > 0.35):
		p._removed_duds.append(dud)
		_play_sfx("scan")
		p._enc_console_lines.append("> %s" % tok_text)
		p._enc_console_lines.append("> SEÑUELO ELIMINADO: %s" % dud)
	else:
		p._enc_attempts = 4
		_play_sfx("confirm")
		p._enc_console_lines.append("> %s" % tok_text)
		p._enc_console_lines.append("> INTENTOS RECARGADOS (4/4)")
	if _canvas != null:
		_canvas.queue_redraw()


func _mount_dossier_in_vfs(ef: Dictionary) -> void:
	if p._shell_engine == null or p._shell_engine.vfs == null:
		return
	p._shell_engine.vfs.mount_decrypted_dossier(ef)


func _count_active_traps(mem_cols: Array) -> int:
	var cnt: int = 0
	for col: Variant in mem_cols:
		if not (col is Array):
			continue
		for row_data: Variant in (col as Array):
			if not (row_data is Dictionary):
				continue
			for tok: Variant in (row_data as Dictionary).get("tokens", []):
				if tok is Dictionary and str((tok as Dictionary).get("type", "")) == "trap":
					cnt += 1
	return cnt


func _on_draw() -> void:
	if _canvas == null:
		return
	var sz: Vector2 = _canvas.size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return

	_hitboxes.clear()
	var font: Font = p.font
	var rw: float = sz.x
	var rh: float = sz.y
	var left_w: float = 258.0

	# Left panel: Scrollable .ENC Files + Metadata + Reset
	_ensure_valid_selection()
	var enc_files: Array[Dictionary] = VaultModules.ENC_FILES
	var visible_indices: Array[int] = get_visible_file_indices()
	var total_vis: int = visible_indices.size()
	var max_scroll: int = maxi(0, total_vis - MAX_VISIBLE_CARDS)
	_list_scroll = clampi(_list_scroll, 0, max_scroll)

	var decrypted_vis: int = 0
	for v_idx: int in visible_indices:
		if bool(p._enc_unlocked.get(v_idx, false)):
			decrypted_vis += 1
	ProfileRendererClass._draw_shell_panel(_canvas, Rect2(0.0, 0.0, left_w, rh), font, "expedientes.enc (%d/%d)" % [decrypted_vis, total_vis], Color("#39FF88"))

	var has_scroll: bool = total_vis > MAX_VISIBLE_CARDS
	var card_w: float = left_w - (32.0 if has_scroll else 24.0)
	var end_slot: int = mini(total_vis, _list_scroll + MAX_VISIBLE_CARDS)
	for slot_i: int in range(_list_scroll, end_slot):
		var idx: int = visible_indices[slot_i]
		var ef: Dictionary = enc_files[idx]
		var row_slot: int = slot_i - _list_scroll
		var fy: float = 26.0 + float(row_slot) * 51.0
		var sel: bool = (p._selected_enc_idx == idx)
		var unlocked: bool = bool(p._enc_unlocked.get(idx, false))
		var acquired: bool = is_file_acquired(idx)
		var card_r := Rect2(12.0, fy, card_w, 45.0)
		var border_col: Color = Color("#39FF88") if sel else (Color("#1F2B3D") if acquired else Color("#18202E"))
		var bg_col: Color = Color("#102420") if sel else (Color("#0B111B") if acquired else Color("#080C12"))
		_canvas.draw_rect(card_r, bg_col)
		_canvas.draw_rect(card_r, border_col, false, 1.0)
		if font != null:
			if acquired:
				_canvas.draw_string(font, Vector2(20.0, fy + 17.0), str(ef.get("file", "")), HORIZONTAL_ALIGNMENT_LEFT, int(card_w - 16.0), 10, Color("#39FF88") if sel else Color("#EAECF5"))
				_canvas.draw_string(font, Vector2(20.0, fy + 34.0), "[✓ DESCIFRADO]" if unlocked else "[🔒 CIFRADO AES-512]", HORIZONTAL_ALIGNMENT_LEFT, int(card_w - 16.0), 10, Color("#00E5FF") if unlocked else Color("#FFC857"))
			else:
				_canvas.draw_string(font, Vector2(20.0, fy + 17.0), "[ ? SEÑAL NO ADQUIRIDA ]", HORIZONTAL_ALIGNMENT_LEFT, int(card_w - 16.0), 10, Color("#FFC857") if sel else Color("#586882"))
				_canvas.draw_string(font, Vector2(20.0, fy + 34.0), "SECTOR %02d // BUSCAR [.ENC]" % (slot_i + 1), HORIZONTAL_ALIGNMENT_LEFT, int(card_w - 16.0), 9, Color("#4D5D73"))
		_hitboxes.append({"id": "tl_file_%d" % idx, "rect": card_r})

	if has_scroll:
		# Right-edge scrollbar track + thumb
		var sb_x: float = left_w - 14.0
		var sb_top: float = 26.0
		var sb_h: float = 198.0
		_canvas.draw_rect(Rect2(sb_x, sb_top, 4.0, sb_h), Color("#111B28"))
		var thumb_h: float = maxf(24.0, sb_h * (float(MAX_VISIBLE_CARDS) / float(total_vis)))
		var thumb_y: float = sb_top + (sb_h - thumb_h) * (float(_list_scroll) / float(maxi(1, max_scroll)))
		_canvas.draw_rect(Rect2(sb_x, thumb_y, 4.0, thumb_h), Color("#39FF88"))
		# Compact scroll controls row cleanly above METADATOS (y=230..247)
		var up_r := Rect2(12.0, 230.0, 32.0, 16.0)
		var dn_r := Rect2(left_w - 44.0, 230.0, 32.0, 16.0)
		ProfileRendererClass._draw_shell_pill(_canvas, up_r, font, "▲", _list_scroll > 0, Color("#39FF88") if _list_scroll > 0 else Color("#2B394D"))
		ProfileRendererClass._draw_shell_pill(_canvas, dn_r, font, "▼", _list_scroll < max_scroll, Color("#39FF88") if _list_scroll < max_scroll else Color("#2B394D"))
		if _list_scroll > 0:
			_hitboxes.append({"id": "tl_scroll_up", "rect": up_r})
		if _list_scroll < max_scroll:
			_hitboxes.append({"id": "tl_scroll_down", "rect": dn_r})
		if font != null:
			_canvas.draw_string(font, Vector2(54.0, 242.0), "↕ %d-%d de %d (rueda)" % [_list_scroll + 1, end_slot, total_vis], HORIZONTAL_ALIGNMENT_LEFT, int(left_w - 108.0), 9, Color("#7A869E"))

	var cur_file: Dictionary = enc_files[clampi(p._selected_enc_idx, 0, enc_files.size() - 1)]
	var cur_unlocked: bool = bool(p._enc_unlocked.get(p._selected_enc_idx, false))
	var cur_acquired: bool = is_file_acquired(p._selected_enc_idx)
	var meta_y: float = 256.0
	ProfileRendererClass._draw_shell_panel(_canvas, Rect2(12.0, meta_y, left_w - 24.0, 148.0), font, "METADATOS", Color("#2F4563"), Color("#080E16"))
	if font != null:
		var metas: Array = [
			["PESO :", str(cur_file.get("weight", "48.4 KB")) if cur_acquired else "---", Color("#EAECF5")],
			["CIFR :", str(cur_file.get("cipher", "AES-512")) if cur_acquired else "DESCONOCIDO", Color("#00E5FF") if cur_acquired else Color("#586882")],
			["HASH :", str(cur_file.get("hash", "0x9F4A")) if cur_acquired else "0x????..????", Color("#7A869E")],
			["CLAS :", str(cur_file.get("classification", "")) if cur_acquired else "SEÑAL OCULTA", Color("#FFC857") if cur_acquired else Color("#586882")],
			["RUTA :", "/home/operator/expedientes/", Color("#39FF88")],
		]
		for i: int in range(metas.size()):
			var m: Array = metas[i]
			_canvas.draw_string(font, Vector2(22.0, meta_y + 28.0 + float(i) * 22.0), str(m[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#7A869E"))
			_canvas.draw_string(font, Vector2(66.0, meta_y + 28.0 + float(i) * 22.0), str(m[1]), HORIZONTAL_ALIGNMENT_LEFT, int(left_w - 88.0), 10, m[2])

	var locked_out: bool = (cur_acquired and p._enc_attempts <= 0 and not cur_unlocked)
	var reset_rect := Rect2(12.0, 418.0, left_w - 24.0, 28.0)
	var reset_lbl: String = "↺ NUEVA MEMORIA (REMEZCLAR)" if locked_out else "↺ NUEVA MEMORIA"
	var reset_col: Color = Color("#FF2E88") if locked_out else (Color("#39FF88") if cur_acquired else Color("#2B394D"))
	ProfileRendererClass._draw_shell_pill(_canvas, reset_rect, font, reset_lbl, locked_out, reset_col)
	if cur_acquired:
		_hitboxes.append({"id": "tl_reset", "rect": reset_rect})

	# Right panel: Signal-Locked Hint, Termlink Memory Dump, or Classified Dossier
	var hx: float = left_w + 14.0
	var hw: float = maxf(320.0, rw - hx)
	ProfileRendererClass._draw_shell_panel(_canvas, Rect2(hx, 0.0, hw, rh), font, "KERNEL_LINK v4.08 // VOLCADO DE MEMORIA", Color("#39FF88"), Color("#050B09"))

	if not cur_acquired:
		var sy: float = 52.0
		ProfileRendererClass._draw_shell_panel(_canvas, Rect2(hx + 24.0, sy, hw - 48.0, rh - 80.0), font, "SEÑAL NO ADQUIRIDA // ARCHIVO SELLADO", Color("#FFC857"), Color("#0A1018"))
		if font != null:
			_canvas.draw_string(font, Vector2(hx + 44.0, sy + 46.0), "[ ? ] EXPEDIENTE TODAVÍA NO INTERCEPTADO", HORIZONTAL_ALIGNMENT_LEFT, int(hw - 88.0), 14, Color("#FFC857"))
			_canvas.draw_string(font, Vector2(hx + 44.0, sy + 82.0), "PISTA DE RASTREO:", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#00E5FF"))
			_draw_wrapped_cached(-100 - p._selected_enc_idx, str(cur_file.get("hint", "Explora los nodos [.ENC] durante las misiones o busca tokens en la Terminal.")), Vector2(hx + 44.0, sy + 106.0), hw - 92.0, 20.0, 12, Color("#EAECF5"), font)
			_canvas.draw_string(font, Vector2(hx + 44.0, sy + 180.0), "CÓMO DESBLOQUEARLO:", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#39FF88"))
			_canvas.draw_string(font, Vector2(hx + 44.0, sy + 206.0), "1. Captura el nodo cian [.ENC] en misión y completa la extracción.", HORIZONTAL_ALIGNMENT_LEFT, int(hw - 88.0), 11, Color("#9BB0C9"))
			_canvas.draw_string(font, Vector2(hx + 44.0, sy + 228.0), "2. O encuentra su token en la Terminal (pestaña 03) y ejecuta 'unlock <TOKEN>'.", HORIZONTAL_ALIGNMENT_LEFT, int(hw - 88.0), 11, Color("#9BB0C9"))
		return

	var mem_cols: Array = _get_cached_memory(p._selected_enc_idx)
	var active_traps: int = _count_active_traps(mem_cols)

	if font != null:
		_canvas.draw_string(font, Vector2(hx + 18.0, 32.0), "TERMLINK — %s" % str(cur_file.get("file", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#39FF88"))
		var att_col: Color = Color("#FF2E88") if p._enc_attempts <= 1 else Color("#FFC857")
		var att_txt: String = "INTENTOS: %d" % p._enc_attempts
		_canvas.draw_string(font, Vector2(hx + 18.0, 54.0), att_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, att_col)
		var att_w: float = font.get_string_size(att_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var blk_start_x: float = hx + 28.0 + att_w
		for i: int in range(4):
			var blk_col: Color = (Color("#FF2E88") if p._enc_attempts == 1 else Color("#39FF88")) if i < p._enc_attempts else Color("#13241D")
			_canvas.draw_rect(Rect2(blk_start_x + float(i) * 20.0, 43.0, 14.0, 12.0), blk_col)
		var trap_lbl: String = "SIGNOS: %d/6" % active_traps
		_canvas.draw_string(font, Vector2(blk_start_x + 92.0, 54.0), trap_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#00E5FF") if active_traps > 0 else Color("#4D5D73"))

	if cur_unlocked:
		var r_hex := Rect2(hx + hw - 266.0, 20.0, 118.0, 26.0)
		ProfileRendererClass._draw_shell_pill(_canvas, r_hex, font, "⌨ MEMORIA HEX", _view_mode == "HEX", Color("#39FF88"))
		_hitboxes.append({"id": "tl_view_hex", "rect": r_hex})
		var r_dos := Rect2(hx + hw - 140.0, 20.0, 124.0, 26.0)
		ProfileRendererClass._draw_shell_pill(_canvas, r_dos, font, "📄 EXPEDIENTE", _view_mode == "DOSSIER", Color("#00E5FF"))
		_hitboxes.append({"id": "tl_view_dos", "rect": r_dos})

	if cur_unlocked and _view_mode == "DOSSIER":
		var dy: float = 74.0
		ProfileRendererClass._draw_shell_panel(_canvas, Rect2(hx + 18.0, dy, hw - 36.0, rh - 92.0), font, "EXPEDIENTE DESCIFRADO // %s" % str(cur_file.get("classification", "")), Color("#00E5FF"), Color("#071117"))
		if font != null:
			_canvas.draw_string(font, Vector2(hx + 36.0, dy + 38.0), str(cur_file.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#39FF88"))
			_canvas.draw_string(font, Vector2(hx + 36.0, dy + 62.0), "OBJETIVO: %s  |  AFILIACIÓN: %s" % [str(cur_file.get("target", "")), str(cur_file.get("affiliation", ""))], HORIZONTAL_ALIGNMENT_LEFT, int(hw - 72.0), 11, Color("#FFC857"))
			_draw_wrapped_cached(p._selected_enc_idx, str(cur_file.get("content", "")), Vector2(hx + 36.0, dy + 104.0), hw - 76.0, 21.0, 12, Color("#EAECF5"), font)
		return

	# Tactical 2-line legend strip (explains words + bracket sequences)
	if font != null:
		_canvas.draw_rect(Rect2(hx + 18.0, 66.0, hw - 36.0, 28.0), Color("#081410"))
		_canvas.draw_string(font, Vector2(hx + 26.0, 80.0), "PALABRAS: clic prueba clave (coincidencias = misma letra y posición)  ·  SIGNOS [..] (..) {..} <..>: borran señuelo o recargan intentos", HORIZONTAL_ALIGNMENT_LEFT, int(hw - 52.0), 10, Color("#7A9E8E"))

	_hover_char = ""
	_hover_type = ""
	var char_w: float = 9.5
	var row_h: float = minf(28.0, (rh - 148.0) / 16.0)
	var start_y: float = 114.0
	var col_step: float = minf(226.0, (hw - 200.0) * 0.5)

	for c: int in range(2):
		var col_x: float = hx + 18.0 + float(c) * col_step
		var rows: Array = mem_cols[c]
		for r: int in range(rows.size()):
			var row_data: Dictionary = rows[r]
			var y: float = start_y + float(r) * row_h
			if font != null:
				_canvas.draw_string(font, Vector2(col_x, y), str(row_data.get("addr", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#2D7A56"))

			var data_x: float = col_x + 54.0
			var chars: Array = row_data.get("chars", [])
			var tokens: Array = row_data.get("tokens", [])
			var hov_tok: Dictionary = {}
			var hov_single: int = -1

			if _mouse_pos.y >= y - 13.0 and _mouse_pos.y <= y + 5.0:
				var ci: int = int(floor((_mouse_pos.x - data_x) / char_w))
				if ci >= 0 and ci < chars.size():
					hov_tok = find_token_at_char(row_data, ci)
					if not hov_tok.is_empty():
						_hover_char = str(hov_tok.get("text", ""))
						_hover_type = str(hov_tok.get("type", ""))
						var ts: int = int(hov_tok.get("start", 0))
						var te: int = int(hov_tok.get("end", 0))
						_hitboxes.append({
							"id": "tl_tok_%d_%d" % [c, r],
							"rect": Rect2(data_x + float(ts) * char_w, y - 13.0, float(te - ts + 1) * char_w, 18.0),
							"tok_type": _hover_type,
							"tok_text": _hover_char,
							"tok_key": str(hov_tok.get("key", "")),
						})
					else:
						hov_single = ci
						_hover_char = str(chars[ci])

			if font != null:
				if not _mono_checked:
					_mono_checked = true
					var wm: float = font.get_string_size("M", HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
					var wi: float = font.get_string_size(".", HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
					_is_mono_font = absf(wm - wi) <= 0.4 and absf(wm - char_w) <= 1.2

				var trap_start: int = -1
				var trap_end: int = -1
				for tk: Variant in tokens:
					if tk is Dictionary and str((tk as Dictionary).get("type", "")) == "trap":
						trap_start = int((tk as Dictionary).get("start", -1))
						trap_end = int((tk as Dictionary).get("end", -1))
						break

				var has_hover_here: bool = (not hov_tok.is_empty()) or (hov_single >= 0)
				if _is_mono_font and not has_hover_here:
					# Fast-path batched draw: 1-3 draw_string() calls per row instead of 16
					var row_str: String = "".join(chars)
					if trap_start >= 0 and trap_end >= trap_start:
						if trap_start > 0:
							_canvas.draw_string(font, Vector2(data_x, y), row_str.substr(0, trap_start), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#39A874"))
						_canvas.draw_string(font, Vector2(data_x + float(trap_start) * char_w, y), row_str.substr(trap_start, trap_end - trap_start + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#00E5FF"))
						if trap_end + 1 < chars.size():
							_canvas.draw_string(font, Vector2(data_x + float(trap_end + 1) * char_w, y), row_str.substr(trap_end + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#39A874"))
					else:
						_canvas.draw_string(font, Vector2(data_x, y), row_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#39A874"))
				else:
					for i: int in range(chars.size()):
						var cx: float = data_x + float(i) * char_w
						var in_tok: bool = (not hov_tok.is_empty()) and i >= int(hov_tok.get("start", -1)) and i <= int(hov_tok.get("end", -1))
						var in_single: bool = hov_tok.is_empty() and hov_single == i
						var is_trap_char: bool = (trap_start >= 0 and i >= trap_start and i <= trap_end)
						if in_tok or in_single:
							var hl_col: Color = Color("#00E5FF") if (in_tok and _hover_type == "trap") else Color("#39FF88")
							_canvas.draw_rect(Rect2(cx - 0.5, y - 13.0, char_w + 0.5, 17.0), hl_col)
							_canvas.draw_string(font, Vector2(cx, y), str(chars[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#05070C"))
						else:
							var ch_col: Color = Color("#00E5FF") if is_trap_char else Color("#39A874")
							_canvas.draw_string(font, Vector2(cx, y), str(chars[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ch_col)

	# Right-side Console & Positional Likeness Matrix
	var cons_x: float = hx + 18.0 + col_step * 2.0 + 10.0
	var cons_w: float = maxf(140.0, hw - (cons_x - hx) - 14.0)
	if cons_w >= 140.0:
		ProfileRendererClass._draw_shell_panel(_canvas, Rect2(cons_x, 102.0, cons_w, rh - 118.0), font, "CONSOLA", Color("#39FF88"), Color("#060B09"))
		if font != null:
			var total_lines: int = p._enc_console_lines.size()
			var start_idx: int = maxi(0, total_lines - 11)
			for idx: int in range(start_idx, total_lines):
				var ln: String = str(p._enc_console_lines[idx])
				var lcol: Color = Color("#39FF88")
				if ln.contains("CONCEDIDO") or ln.contains("GRANTED"):
					lcol = Color("#39FF88")
				elif ln.contains("BLOQUEO") or ln.contains("INCORRECTA"):
					lcol = Color("#FF2E88")
				elif ln.contains("COINCIDENCIAS") or ln.contains("LIKENESS"):
					lcol = Color("#FFC857")
				elif ln.contains("SEÑUELO") or ln.contains("RECARGADOS"):
					lcol = Color("#00E5FF")
				else:
					lcol = Color("#66CDAA")
				_canvas.draw_string(font, Vector2(cons_x + 10.0, 128.0 + float(idx - start_idx) * 20.0), ln, HORIZONTAL_ALIGNMENT_LEFT, int(cons_w - 20.0), 10, lcol)

			if not _last_likeness.is_empty():
				var lm_y: float = rh - 136.0
				var lm_word: String = str(_last_likeness.get("word", ""))
				var lm_score: int = int(_last_likeness.get("score", 0))
				var lm_mask: Array = _last_likeness.get("mask", [])
				_canvas.draw_string(font, Vector2(cons_x + 10.0, lm_y), "POSICIÓN: %s (%d/%d)" % [lm_word, lm_score, lm_word.length()], HORIZONTAL_ALIGNMENT_LEFT, int(cons_w - 20.0), 10, Color("#FFC857"))
				for i: int in range(mini(8, lm_mask.size())):
					var cell_x: float = cons_x + 10.0 + float(i) * 19.0
					var matched: bool = bool(lm_mask[i])
					_canvas.draw_rect(Rect2(cell_x, lm_y + 8.0, 16.0, 18.0), Color("#39FF88") if matched else Color("#10221A"))
					_canvas.draw_rect(Rect2(cell_x, lm_y + 8.0, 16.0, 18.0), Color("#39FF88"), false, 1.0)
					_canvas.draw_string(font, Vector2(cell_x + 4.0, lm_y + 21.0), lm_word[i] if matched else "·", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#05070C") if matched else Color("#3A6E54"))

			var blink: String = "█" if int(floor(p._pulse * 2.5)) % 2 == 0 else ""
			var prompt_txt: String = ">%s%s" % [_hover_char, blink]
			if _hover_type == "trap":
				prompt_txt = ">%s [SIGNO: QUITA SEÑUELO]" % _hover_char
			_canvas.draw_string(font, Vector2(cons_x + 10.0, rh - 32.0), prompt_txt, HORIZONTAL_ALIGNMENT_LEFT, int(cons_w - 20.0), 11, Color("#00E5FF") if _hover_type == "trap" else Color("#39FF88"))


func _draw_wrapped_cached(file_idx: int, text: String, pos: Vector2, max_w: float, line_h: float, fsize: int, col: Color, font: Font) -> void:
	var cache_key: String = "%d:%d" % [file_idx, int(max_w)]
	if cache_key != _cached_dossier_key:
		_cached_dossier_key = cache_key
		_cached_dossier_lines.clear()
		var words: PackedStringArray = text.split(" ")
		var line: String = ""
		for w: String in words:
			var test: String = w if line == "" else ("%s %s" % [line, w])
			if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > max_w:
				_cached_dossier_lines.append(line)
				line = w
			else:
				line = test
		if line != "":
			_cached_dossier_lines.append(line)

	for i: int in range(_cached_dossier_lines.size()):
		_canvas.draw_string(font, Vector2(pos.x, pos.y + float(i) * line_h), _cached_dossier_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)
