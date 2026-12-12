class_name CosmeticCatalog
extends RefCounted

## Catálogo central de sprites Hi-Bit Pixel Art (hardware, nodos corruptos de Sector 0,
## nodos del jugador, entidades tácticas, retratos Codec y estelas personalizables).

const LEGACY_ID_MAP: Dictionary = {
	"AEGIS": "AEON",
	"aegis": "aeon",
	"skin_aegis": "skin_aeon",
	"aegis_cyan": "aeon_cyan",
	"ZERO": "ROOT_GENESIS",
}

const OPERATOR_LOADOUTS: Dictionary = {
	"heist": {
		"operator_name": "VEX",
		"node_skin": "skin_vex",
		"trail_style": "stream_purple",
		"color_theme": "vex_purple",
	},
	"hacker": {
		"operator_name": "N0X",
		"node_skin": "skin_n0x",
		"trail_style": "glitch_green",
		"color_theme": "n0x_green",
	},
	"defender": {
		"operator_name": "AEON",
		"node_skin": "skin_aeon",
		"trail_style": "grid_cyan",
		"color_theme": "aeon_cyan",
	},
	"secret": {
		"operator_name": "KAIN",
		"node_skin": "skin_kain",
		"trail_style": "crimson_pulse",
		"color_theme": "kain_crimson",
	},
}

const NODE_SKINS: Array[Dictionary] = [
	{
		"id": "skin_vex",
		"name": "VEX // Prisma Exfil",
		"desc": "Nodo sigiloso canónico de VEX (Modo Heist).",
		"icon": "res://assets/sprites/player_nodes/skin_vex.png",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de VEX.",
	},
	{
		"id": "skin_n0x",
		"name": "N0X // Proyector Shell",
		"desc": "Nodo holográfico canónico de N0X (Modo Hacker).",
		"icon": "res://assets/sprites/player_nodes/skin_n0x.png",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de N0X.",
	},
	{
		"id": "skin_aeon",
		"name": "AEON // Bastión SOC",
		"desc": "Torreta blindada canónica de AEON (Modo Ciberseguridad).",
		"icon": "res://assets/sprites/player_nodes/skin_aeon.png",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de AEON.",
	},
	{
		"id": "skin_kain",
		"name": "KAIN // Monolito Anillo 0",
		"desc": "Monolito fracturado canónico de KAIN (Sector 0).",
		"icon": "res://assets/sprites/player_nodes/skin_kain.png",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de KAIN.",
	},
	{
		"id": "skin_phantom",
		"name": "Espectro de Paquetes",
		"desc": "Nodo espectral translúcido para intrusiones sin rastro.",
		"icon": "res://assets/sprites/player_nodes/skin_phantom.png",
		"unlock_type": "stars",
		"unlock_value": 10,
		"unlock_hint": "Alcanza 10 estrellas totales en campaña.",
	},
	{
		"id": "skin_rootkit",
		"name": "Implante Rootkit",
		"desc": "Núcleo arácnido de persistencia avanzada.",
		"icon": "res://assets/sprites/player_nodes/skin_rootkit.png",
		"unlock_type": "badge",
		"unlock_value": "heist_clear",
		"unlock_hint": "Completa el Acto I de Heist (insignia heist_clear).",
	},
	{
		"id": "skin_bastion",
		"name": "Obelisco Bastión",
		"desc": "Fortaleza tri-blindada de alta contención.",
		"icon": "res://assets/sprites/player_nodes/skin_bastion.png",
		"unlock_type": "stars",
		"unlock_value": 20,
		"unlock_hint": "Alcanza 20 estrellas totales en campaña.",
	},
	{
		"id": "skin_architect",
		"name": "Sello del Arquitecto",
		"desc": "Hipercubo áureo de topología unificada.",
		"icon": "res://assets/sprites/player_nodes/skin_architect.png",
		"unlock_type": "enc",
		"unlock_value": 1,
		"unlock_hint": "Descifra al menos 1 archivo .ENC en Termlink.",
	},
]

const TRAIL_STYLES: Array[Dictionary] = [
	{
		"id": "stream_purple",
		"name": "Flujo Exfil",
		"desc": "Cinta de plasma canónica de VEX con cometa luminoso.",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de VEX.",
	},
	{
		"id": "glitch_green",
		"name": "Traza Glitch",
		"desc": "Paquetes hexadecimales canónicos de N0X con desfase RGB.",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de N0X.",
	},
	{
		"id": "grid_cyan",
		"name": "Doble Riel SOC",
		"desc": "Doble riel paralelo canónico de AEON con barrido radar.",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de AEON.",
	},
	{
		"id": "crimson_pulse",
		"name": "Arco Hypervisor",
		"desc": "Arco eléctrico quebrado canónico de KAIN con chispas.",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de KAIN.",
	},
	{
		"id": "dashed_neon",
		"name": "Fibra Trenzada",
		"desc": "Hélice óptica de tres filamentos sincronizados.",
		"unlock_type": "stars",
		"unlock_value": 8,
		"unlock_hint": "Alcanza 8 estrellas totales en campaña.",
	},
	{
		"id": "double_rail",
		"name": "Pulso Sonar",
		"desc": "Anillos expansivos de telemetría perimetral.",
		"unlock_type": "stars",
		"unlock_value": 15,
		"unlock_hint": "Alcanza 15 estrellas totales en campaña.",
	},
	{
		"id": "quantum_flux",
		"name": "Flujo Cuántico",
		"desc": "Doble onda senoidal con nodos de interferencia.",
		"unlock_type": "stars",
		"unlock_value": 25,
		"unlock_hint": "Alcanza 25 estrellas totales en campaña.",
	},
	{
		"id": "gold_trace",
		"name": "Estela Shamir",
		"desc": "Hilo áureo con fragmentos de cristal rotatorios.",
		"unlock_type": "enc",
		"unlock_value": 2,
		"unlock_hint": "Descifra al menos 2 archivos .ENC en Termlink.",
	},
]

const COLOR_THEMES: Array[Dictionary] = [
	{
		"id": "vex_purple",
		"name": "Púrpura Exfil",
		"color": Color("#bf5af2"),
		"unlock_type": "default",
		"unlock_hint": "Paleta canónica de VEX.",
	},
	{
		"id": "n0x_green",
		"name": "Verde Terminal",
		"color": Color("#39ff88"),
		"unlock_type": "default",
		"unlock_hint": "Paleta canónica de N0X.",
	},
	{
		"id": "aeon_cyan",
		"name": "Cian Defensa",
		"color": Color("#00d2ff"),
		"unlock_type": "default",
		"unlock_hint": "Paleta canónica de AEON.",
	},
	{
		"id": "kain_crimson",
		"name": "Carmesí Sector 0",
		"color": Color("#ff2a6d"),
		"unlock_type": "default",
		"unlock_hint": "Paleta canónica de KAIN.",
	},
	{
		"id": "solar_gold",
		"name": "Oro Nodal",
		"color": Color("#ffd166"),
		"unlock_type": "stars",
		"unlock_value": 12,
		"unlock_hint": "Alcanza 12 estrellas totales en campaña.",
	},
	{
		"id": "ice_white",
		"name": "Blanco Criogénico",
		"color": Color("#e0f7ff"),
		"unlock_type": "stars",
		"unlock_value": 18,
		"unlock_hint": "Alcanza 18 estrellas totales en campaña.",
	},
	{
		"id": "amber_alert",
		"name": "Ámbar Táctico",
		"color": Color("#ff9f1c"),
		"unlock_type": "stars",
		"unlock_value": 24,
		"unlock_hint": "Alcanza 24 estrellas totales en campaña.",
	},
	{
		"id": "neon_magenta",
		"name": "Magenta Overclock",
		"color": Color("#ff4dff"),
		"unlock_type": "enc",
		"unlock_value": 1,
		"unlock_hint": "Descifra al menos 1 archivo .ENC en Termlink.",
	},
]

const ICON_VARIANTS: Dictionary = {
	"gateway_wan": "res://assets/sprites/hardware/gateway_uplink.png",
	"gateway_uplink": "res://assets/sprites/hardware/gateway_uplink.png",
	"firewall_perimeter": "res://assets/sprites/hardware/firewall_waf.png",
	"firewall_waf": "res://assets/sprites/hardware/firewall_waf.png",
	"router_core": "res://assets/sprites/hardware/router_core.png",
	"router_edge": "res://assets/sprites/hardware/router_edge.png",
	"switch_l3": "res://assets/sprites/hardware/switch_l3.png",
	"server_rack": "res://assets/sprites/hardware/server_rack.png",
	"server_blade": "res://assets/sprites/hardware/server_rack.png",
	"server_proxy": "res://assets/sprites/hardware/switch_l3.png",
	"workstation_desktop": "res://assets/sprites/hardware/workstation_desktop.png",
	"workstation_tower": "res://assets/sprites/hardware/workstation_tower.png",
	"workstation_laptop": "res://assets/sprites/hardware/workstation_laptop.png",
	"workstation_terminal": "res://assets/sprites/hardware/workstation_terminal.png",
	"database_vault": "res://assets/sprites/hardware/database_vault.png",
	"database_shard": "res://assets/sprites/hardware/hsm_ups.png",
	"hsm_ups": "res://assets/sprites/hardware/hsm_ups.png",
	"corrupted_gateway": "res://assets/sprites/corrupted/corrupted_firewall.png",
	"corrupted_firewall": "res://assets/sprites/corrupted/corrupted_firewall.png",
	"corrupted_router": "res://assets/sprites/corrupted/corrupted_server.png",
	"corrupted_server": "res://assets/sprites/corrupted/corrupted_server.png",
	"corrupted_workstation": "res://assets/sprites/corrupted/corrupted_terminal.png",
	"corrupted_database": "res://assets/sprites/corrupted/corrupted_core.png",
	"corrupted_core": "res://assets/sprites/portraits/root_genesis.png",
}

const NODE_TYPE_DEFAULT_ICONS: Dictionary = {
	0: "res://assets/sprites/hardware/gateway_uplink.png",
	1: "res://assets/sprites/hardware/firewall_waf.png",
	2: "res://assets/sprites/hardware/router_core.png",
	3: "res://assets/sprites/hardware/server_rack.png",
	4: "res://assets/sprites/hardware/workstation_desktop.png",
	5: "res://assets/sprites/hardware/database_vault.png",
}

const CORRUPTED_TYPE_ICONS: Dictionary = {
	0: "res://assets/sprites/corrupted/corrupted_firewall.png",
	1: "res://assets/sprites/corrupted/corrupted_firewall.png",
	2: "res://assets/sprites/corrupted/corrupted_server.png",
	3: "res://assets/sprites/corrupted/corrupted_server.png",
	4: "res://assets/sprites/corrupted/corrupted_terminal.png",
	5: "res://assets/sprites/corrupted/corrupted_core.png",
}

const STATE_ICONS: Dictionary = {
	"lock": "res://assets/sprites/tactical/defense_quarantine.png",
	"alert": "res://assets/sprites/tactical/pursuer_active.png",
	"golden": "res://assets/sprites/tactical/shard_shamir.png",
}

const TACTICAL_SPRITES: Dictionary = {
	"pursuer_charging": "res://assets/sprites/tactical/pursuer_charging.png",
	"pursuer_active": "res://assets/sprites/tactical/pursuer_active.png",
	"attacker_intruder": "res://assets/sprites/tactical/attacker_intruder.png",
	"shard_shamir": "res://assets/sprites/tactical/shard_shamir.png",
	"enc_cartridge": "res://assets/sprites/tactical/enc_cartridge.png",
	"exploit_persist": "res://assets/sprites/tactical/exploit_persist.png",
	"exploit_honeypot": "res://assets/sprites/tactical/exploit_honeypot.png",
	"defense_shield": "res://assets/sprites/tactical/defense_shield.png",
	"defense_quarantine": "res://assets/sprites/tactical/defense_quarantine.png",
	"daemon_exfil": "res://assets/sprites/portraits/daemon_exfil.png",
	"daemon_fuzz": "res://assets/sprites/portraits/daemon_fuzz.png",
	"daemon_cordon": "res://assets/sprites/portraits/daemon_cordon.png",
	"root_genesis": "res://assets/sprites/portraits/root_genesis.png",
}

const CODEC_PORTRAITS: Dictionary = {
	"VEX": "res://assets/sprites/portraits/op_vex.png",
	"N0X": "res://assets/sprites/portraits/op_n0x.png",
	"AEON": "res://assets/sprites/portraits/op_aeon.png",
	"KAIN": "res://assets/sprites/portraits/op_kain.png",
	"EXFIL": "res://assets/sprites/portraits/facade_exfil.png",
	"FUZZ": "res://assets/sprites/portraits/facade_fuzz.png",
	"CORDON": "res://assets/sprites/portraits/facade_cordon.png",
	"DAEMON_EXFIL": "res://assets/sprites/portraits/daemon_exfil.png",
	"DAEMON_FUZZ": "res://assets/sprites/portraits/daemon_fuzz.png",
	"DAEMON_CORDON": "res://assets/sprites/portraits/daemon_cordon.png",
	"ROOT_GENESIS": "res://assets/sprites/portraits/root_genesis.png",
}

const OPERATOR_EMBLEMS: Dictionary = {
	"VEX": "res://assets/sprites/emblems/emblem_vex.png",
	"N0X": "res://assets/sprites/emblems/emblem_n0x.png",
	"AEON": "res://assets/sprites/emblems/emblem_aeon.png",
	"KAIN": "res://assets/sprites/emblems/emblem_kain.png",
}

static var _tex_cache: Dictionary = {}


static func normalize_id(raw_id: String) -> String:
	if LEGACY_ID_MAP.has(raw_id):
		return str(LEGACY_ID_MAP[raw_id])
	return raw_id


static func get_sprite_texture(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if _tex_cache.has(res_path):
		return _tex_cache[res_path] as Texture2D

	var tex: Texture2D = null
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path) or FileAccess.file_exists(res_path):
		var target_path: String = abs_path if FileAccess.file_exists(abs_path) else res_path
		var img: Image = Image.load_from_file(target_path)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex == null and ResourceLoader.exists(res_path):
		var loaded: Resource = ResourceLoader.load(res_path)
		if loaded is Texture2D:
			tex = loaded as Texture2D
	if tex != null:
		_tex_cache[res_path] = tex
	return tex


static func get_svg_texture(res_path: String, _scale: float = 2.0) -> Texture2D:
	return get_sprite_texture(res_path)


static func get_node_icon_texture(node_res: NetworkNodeResource, is_secret_sector: bool = false) -> Texture2D:
	var tipo: int = int(node_res.node_type) if node_res != null else 3
	if node_res != null:
		if is_secret_sector and (node_res.id == &"GenesisCore" or String(node_res.id) == "GenesisCore"):
			return get_sprite_texture(str(ICON_VARIANTS["corrupted_core"]))
		var variant: String = str(node_res.metadata.get("icon_variant", ""))
		if variant != "" and ICON_VARIANTS.has(variant):
			return get_sprite_texture(str(ICON_VARIANTS[variant]))
	if is_secret_sector:
		var c_path: String = str(CORRUPTED_TYPE_ICONS.get(tipo, CORRUPTED_TYPE_ICONS[3]))
		return get_sprite_texture(c_path)
	var d_path: String = str(NODE_TYPE_DEFAULT_ICONS.get(tipo, NODE_TYPE_DEFAULT_ICONS[3]))
	return get_sprite_texture(d_path)


static func get_state_icon_texture(state_key: String) -> Texture2D:
	if not STATE_ICONS.has(state_key):
		return null
	return get_sprite_texture(str(STATE_ICONS[state_key]))


static func get_tactical_texture(key: String) -> Texture2D:
	if not TACTICAL_SPRITES.has(key):
		return null
	return get_sprite_texture(str(TACTICAL_SPRITES[key]))


static func get_portrait_texture(op_id: String) -> Texture2D:
	var norm_id: String = normalize_id(op_id.to_upper())
	if not CODEC_PORTRAITS.has(norm_id):
		return null
	return get_sprite_texture(str(CODEC_PORTRAITS[norm_id]))


static func get_emblem_texture(op_id: String) -> Texture2D:
	var norm_id: String = normalize_id(op_id.to_upper())
	if not OPERATOR_EMBLEMS.has(norm_id):
		return null
	return get_sprite_texture(str(OPERATOR_EMBLEMS[norm_id]))


static func _find_by_id(list: Array[Dictionary], item_id: String) -> Dictionary:
	var norm: String = normalize_id(item_id)
	for item: Dictionary in list:
		if str(item.get("id", "")) == norm:
			return item
	return {}


static func get_skin_icon_path(skin_id: String) -> String:
	var item: Dictionary = _find_by_id(NODE_SKINS, skin_id)
	if not item.is_empty():
		return str(item.get("icon", ""))
	return str(NODE_SKINS[0].get("icon", ""))


static func get_theme_color(theme_id: String, fallback: Color = Color("#bf5af2")) -> Color:
	var item: Dictionary = _find_by_id(COLOR_THEMES, theme_id)
	if not item.is_empty() and item.get("color") is Color:
		return item.get("color") as Color
	return fallback


static func is_item_unlocked(item: Dictionary, badges: Array, total_stars: int, decrypted_enc_count: int) -> bool:
	var utype: String = str(item.get("unlock_type", "default"))
	match utype:
		"default":
			return true
		"stars":
			return total_stars >= int(item.get("unlock_value", 999))
		"badge":
			var req_badge: String = str(item.get("unlock_value", ""))
			return badges.has(req_badge)
		"enc":
			return decrypted_enc_count >= int(item.get("unlock_value", 1))
	return false


static func resolve_active_loadout(mode: String, is_replay: bool, vault_cosmetics: Dictionary) -> Dictionary:
	var mode_key: String = mode if OPERATOR_LOADOUTS.has(mode) else "heist"
	var canon: Dictionary = OPERATOR_LOADOUTS[mode_key] as Dictionary
	var op_name: String = str(canon.get("operator_name", "VEX"))
	var skin_id: String = str(canon.get("node_skin", "skin_vex"))
	var trail_id: String = str(canon.get("trail_style", "stream_purple"))
	var theme_id: String = str(canon.get("color_theme", "vex_purple"))
	var forced: bool = not is_replay

	if is_replay and not vault_cosmetics.is_empty():
		var cand_skin: String = normalize_id(str(vault_cosmetics.get("node_skin", "")))
		if not _find_by_id(NODE_SKINS, cand_skin).is_empty():
			skin_id = cand_skin
		var cand_trail: String = normalize_id(str(vault_cosmetics.get("trail_style", "")))
		if not _find_by_id(TRAIL_STYLES, cand_trail).is_empty():
			trail_id = cand_trail
		var cand_theme: String = normalize_id(str(vault_cosmetics.get("color_theme", "")))
		if not _find_by_id(COLOR_THEMES, cand_theme).is_empty():
			theme_id = cand_theme

	return {
		"operator_name": op_name,
		"node_skin": skin_id,
		"trail_style": trail_id,
		"color_theme": theme_id,
		"color": get_theme_color(theme_id),
		"skin_icon_path": get_skin_icon_path(skin_id),
		"is_canonical_forced": forced,
	}


static func _sample_polyline(puntos: PackedVector2Array, u_raw: float) -> Dictionary:
	var n: int = puntos.size()
	if n < 2:
		return {"pos": Vector2.ZERO, "dir": Vector2.RIGHT, "nrm": Vector2.UP}
	var u: float = clampf(u_raw, 0.0, 1.0)
	var f_idx: float = u * float(n - 1)
	var i0: int = mini(n - 2, int(floor(f_idx)))
	var local_t: float = f_idx - float(i0)
	var p0: Vector2 = puntos[i0]
	var p1: Vector2 = puntos[i0 + 1]
	var pos: Vector2 = p0.lerp(p1, local_t)
	var seg: Vector2 = p1 - p0
	var dir: Vector2 = seg.normalized() if seg.length_squared() > 0.0001 else Vector2.RIGHT
	var nrm: Vector2 = Vector2(-dir.y, dir.x)
	return {"pos": pos, "dir": dir, "nrm": nrm}


static func _subdivide_polyline(puntos: PackedVector2Array, steps: int) -> PackedVector2Array:
	var res := PackedVector2Array()
	if puntos.size() < 2 or steps < 2:
		return puntos
	for s: int in range(steps + 1):
		var u: float = float(s) / float(steps)
		var samp: Dictionary = _sample_polyline(puntos, u)
		res.append(samp["pos"] as Vector2)
	return res


static func _hash_01(seed_val: float) -> float:
	var v: float = sin(seed_val * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


static func draw_trail_fx(
	canvas: CanvasItem,
	puntos: PackedVector2Array,
	trail_style: String,
	trail_col: Color,
	time_sec: float,
	font: Font = null,
	glow_tex: Texture2D = null,
	scale_amp: float = 1.0
) -> void:
	if canvas == null or puntos.size() < 2:
		return

	match trail_style:
		"glitch_green":
			canvas.draw_polyline(puntos, Color(trail_col.r, trail_col.g, trail_col.b, 0.26), 1.6)
			var glyphs: Array[String] = ["0x4F", "1011", "0xA9", "FF", "0110", "3C", "0xE1"]
			var pkt_count: int = 5
			var step_seed: int = int(floor(time_sec * 8.0))
			for i: int in range(pkt_count):
				var u: float = fmod(time_sec * 0.34 + float(i) / float(pkt_count), 1.0)
				var samp: Dictionary = _sample_polyline(puntos, u)
				var p_pos: Vector2 = samp["pos"] as Vector2
				var nrm: Vector2 = samp["nrm"] as Vector2
				var jump: float = (_hash_01(float(i + step_seed)) - 0.5) * 9.0 * scale_amp if _hash_01(float(step_seed * 7 + i)) > 0.72 else 0.0
				var draw_pt: Vector2 = p_pos + nrm * jump
				var gl: String = glyphs[(i + int(floor(time_sec * 3.0))) % glyphs.size()]
				if font != null:
					canvas.draw_string(font, draw_pt + Vector2(-12.5, 3.0), gl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.16, 0.43, 0.55))
					canvas.draw_string(font, draw_pt + Vector2(-9.5, 5.0), gl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.0, 0.90, 1.0, 0.55))
					var alpha_g: float = 0.65 + 0.35 * sin(time_sec * 6.0 + float(i))
					canvas.draw_string(font, draw_pt + Vector2(-11.0, 4.0), gl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(trail_col.r, trail_col.g, trail_col.b, alpha_g))
				else:
					canvas.draw_rect(Rect2(draw_pt - Vector2(3, 3), Vector2(6, 6)), trail_col)

		"grid_cyan":
			var rail_a := PackedVector2Array()
			var rail_b := PackedVector2Array()
			var nrm_off: float = 3.6 * scale_amp
			for s: int in range(puntos.size()):
				var u: float = float(s) / float(maxi(1, puntos.size() - 1))
				var samp: Dictionary = _sample_polyline(puntos, u)
				var p_pos: Vector2 = samp["pos"] as Vector2
				var nrm: Vector2 = samp["nrm"] as Vector2
				rail_a.append(p_pos + nrm * nrm_off)
				rail_b.append(p_pos - nrm * nrm_off)
			canvas.draw_polyline(rail_a, Color(trail_col.r, trail_col.g, trail_col.b, 0.88), 1.6)
			canvas.draw_polyline(rail_b, Color(trail_col.r, trail_col.g, trail_col.b, 0.88), 1.6)
			var bar_cnt: int = 5
			for i: int in range(bar_cnt):
				var u: float = fmod(time_sec * 0.36 + float(i) / float(bar_cnt), 1.0)
				var samp: Dictionary = _sample_polyline(puntos, u)
				var p_pos: Vector2 = samp["pos"] as Vector2
				var nrm: Vector2 = samp["nrm"] as Vector2
				var bar_a: float = clampf(0.35 + 0.65 * (1.0 - absf(u - 0.5) * 1.5), 0.2, 1.0)
				canvas.draw_line(p_pos - nrm * (8.5 * scale_amp), p_pos + nrm * (8.5 * scale_amp), Color(trail_col.r, trail_col.g, trail_col.b, bar_a), 2.0)
				if glow_tex != null:
					var gs: float = 14.0 * scale_amp
					canvas.draw_texture_rect(glow_tex, Rect2(p_pos - Vector2(gs * 0.5, gs * 0.5), Vector2(gs, gs)), false, Color(trail_col.r, trail_col.g, trail_col.b, 0.45))

		"crimson_pulse":
			var seed_i: int = int(floor(time_sec * 14.0))
			var steps_l: int = 14
			var bolt := PackedVector2Array()
			for k: int in range(steps_l + 1):
				var u: float = float(k) / float(steps_l)
				var samp: Dictionary = _sample_polyline(puntos, u)
				var p_pos: Vector2 = samp["pos"] as Vector2
				var nrm: Vector2 = samp["nrm"] as Vector2
				var env: float = sin(u * PI)
				var disp: float = (_hash_01(float(seed_i * 31 + k)) - 0.5) * 18.0 * scale_amp * env
				bolt.append(p_pos + nrm * disp)
			canvas.draw_polyline(bolt, Color(trail_col.r, trail_col.g, trail_col.b, 0.25), 5.5)
			canvas.draw_polyline(bolt, Color(trail_col.lightened(0.15).r, trail_col.lightened(0.15).g, trail_col.lightened(0.15).b, 0.96), 2.0)
			for i: int in range(5):
				var su: float = _hash_01(float(seed_i + i * 9))
				var samp: Dictionary = _sample_polyline(puntos, su)
				var p_pos: Vector2 = samp["pos"] as Vector2
				var nrm: Vector2 = samp["nrm"] as Vector2
				var sp_pos: Vector2 = p_pos + nrm * ((_hash_01(float(seed_i + i * 5)) - 0.5) * 20.0 * scale_amp)
				canvas.draw_rect(Rect2(sp_pos - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color("#ffd166"))

		"dashed_neon":
			var steps_f: int = 24
			var fiber_cols: Array[Color] = [trail_col, Color("#00e5ff"), Color("#bf5af2")]
			for k: int in range(3):
				var strand := PackedVector2Array()
				var ph: float = float(k) * 2.094395
				for i: int in range(steps_f + 1):
					var u: float = float(i) / float(steps_f)
					var samp: Dictionary = _sample_polyline(puntos, u)
					var p_pos: Vector2 = samp["pos"] as Vector2
					var nrm: Vector2 = samp["nrm"] as Vector2
					var off: float = sin(u * PI * 5.0 - time_sec * 4.2 + ph) * 6.5 * scale_amp
					strand.append(p_pos + nrm * off)
				var sc: Color = fiber_cols[k]
				canvas.draw_polyline(strand, Color(sc.r, sc.g, sc.b, 0.90), 1.8)

		"double_rail":
			canvas.draw_polyline(puntos, Color(trail_col.r, trail_col.g, trail_col.b, 0.24), 1.6)
			for i: int in range(4):
				var u: float = fmod(time_sec * 0.30 + float(i) * 0.25, 1.0)
				var samp: Dictionary = _sample_polyline(puntos, u)
				var p_pos: Vector2 = samp["pos"] as Vector2
				var dir: Vector2 = samp["dir"] as Vector2
				var nrm: Vector2 = samp["nrm"] as Vector2
				var rx: float = (2.5 + u * 6.5) * scale_amp
				var ry: float = (4.5 + u * 12.0) * scale_amp
				var ring := PackedVector2Array()
				for a_i: int in range(13):
					var ang: float = float(a_i) / 12.0 * TAU
					ring.append(p_pos + dir * (cos(ang) * rx) + nrm * (sin(ang) * ry))
				canvas.draw_polyline(ring, Color(trail_col.r, trail_col.g, trail_col.b, (1.0 - u) * 0.92), 1.8)

		"quantum_flux":
			var steps_q: int = 28
			var wave_a := PackedVector2Array()
			var wave_b := PackedVector2Array()
			for i: int in range(steps_q + 1):
				var u: float = float(i) / float(steps_q)
				var samp: Dictionary = _sample_polyline(puntos, u)
				var p_pos: Vector2 = samp["pos"] as Vector2
				var nrm: Vector2 = samp["nrm"] as Vector2
				var env: float = sin(u * PI)
				var amp_a: float = sin(u * PI * 5.0 - time_sec * 3.2) * 8.5 * scale_amp * env
				wave_a.append(p_pos + nrm * amp_a)
				wave_b.append(p_pos - nrm * amp_a)
			var col_b: Color = trail_col.lightened(0.32)
			canvas.draw_polyline(wave_a, Color(trail_col.r, trail_col.g, trail_col.b, 0.92), 1.8)
			canvas.draw_polyline(wave_b, Color(col_b.r, col_b.g, col_b.b, 0.92), 1.8)
			for i: int in range(1, steps_q):
				if wave_a[i].distance_to(wave_b[i]) < 2.2 * scale_amp:
					canvas.draw_circle(wave_a[i], 2.5 * scale_amp, Color(1.0, 1.0, 1.0, 0.85))

		"gold_trace":
			canvas.draw_polyline(puntos, Color(trail_col.r, trail_col.g, trail_col.b, 0.58), 2.0)
			for i: int in range(5):
				var u: float = fmod(time_sec * 0.22 + float(i) * 0.20, 1.0)
				var samp: Dictionary = _sample_polyline(puntos, u)
				var p_pos: Vector2 = samp["pos"] as Vector2
				var dir: Vector2 = samp["dir"] as Vector2
				var nrm: Vector2 = samp["nrm"] as Vector2
				var ang: float = time_sec * 3.2 + float(i) * 1.7
				var c_pos: Vector2 = p_pos + nrm * (sin(ang) * 7.5 * scale_amp)
				var s_w: float = (2.6 + absf(cos(ang)) * 2.2) * scale_amp
				var s_h: float = s_w * 1.45
				var diamond := PackedVector2Array([
					c_pos + nrm * (-s_h),
					c_pos + dir * s_w,
					c_pos + nrm * s_h,
					c_pos + dir * (-s_w),
				])
				canvas.draw_polygon(diamond, PackedColorArray([trail_col]))
			var sp_seed: int = int(floor(time_sec * 2.5))
			for j: int in range(6):
				var su: float = _hash_01(float(j + sp_seed))
				var samp: Dictionary = _sample_polyline(puntos, su)
				var p_pos: Vector2 = samp["pos"] as Vector2
				var nrm: Vector2 = samp["nrm"] as Vector2
				var dust_pos: Vector2 = p_pos + nrm * ((_hash_01(float(j * 3 + sp_seed)) - 0.5) * 16.0 * scale_amp)
				canvas.draw_rect(Rect2(dust_pos, Vector2(1.8, 1.8)), Color(1.0, 0.965, 0.80, 0.72))

		_:
			# stream_purple (default): cinta de plasma en capas + cometa luminoso
			canvas.draw_polyline(puntos, Color(trail_col.r, trail_col.g, trail_col.b, 0.20), 6.5 * scale_amp)
			canvas.draw_polyline(puntos, Color(trail_col.r, trail_col.g, trail_col.b, 0.45), 3.2 * scale_amp)
			var comet_u: float = fmod(time_sec * 0.55, 1.0)
			var tail_len: float = 0.28
			var steps_c: int = 8
			for k: int in range(steps_c):
				var f0: float = clampf(comet_u - tail_len * (1.0 - float(k) / float(steps_c)), 0.0, 1.0)
				var f1: float = clampf(comet_u - tail_len * (1.0 - float(k + 1) / float(steps_c)), 0.0, 1.0)
				if f1 > f0:
					var pa: Vector2 = _sample_polyline(puntos, f0)["pos"] as Vector2
					var pb: Vector2 = _sample_polyline(puntos, f1)["pos"] as Vector2
					var a_c: float = float(k + 1) / float(steps_c)
					canvas.draw_line(pa, pb, Color.WHITE.lerp(trail_col, 1.0 - a_c) * Color(1, 1, 1, a_c), 3.0 * scale_amp)
			var head_pos: Vector2 = _sample_polyline(puntos, comet_u)["pos"] as Vector2
			if glow_tex != null:
				var gs: float = 18.0 * scale_amp
				canvas.draw_texture_rect(glow_tex, Rect2(head_pos - Vector2(gs * 0.5, gs * 0.5), Vector2(gs, gs)), false, Color(trail_col.r, trail_col.g, trail_col.b, 0.85))
			canvas.draw_circle(head_pos, 2.8 * scale_amp, Color.WHITE)

