class_name CosmeticCatalog
extends RefCounted

## Catálogo central de íconos SVG de hardware, variantes corruptas de Sector 0
## y conjuntos personalizables de operador (token de nodo, estela y paleta).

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
		"operator_name": "AEGIS",
		"node_skin": "skin_aegis",
		"trail_style": "grid_cyan",
		"color_theme": "aegis_cyan",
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
		"name": "VEX // Vector Exfil",
		"desc": "Token canónico de Vex (Modo Heist).",
		"icon": "res://assets/icons/skins/skin_vex.svg",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de VEX.",
	},
	{
		"id": "skin_n0x",
		"name": "N0X // Shell Prompt",
		"desc": "Token canónico de N0X (Modo Hacker).",
		"icon": "res://assets/icons/skins/skin_n0x.svg",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de N0X.",
	},
	{
		"id": "skin_aegis",
		"name": "AEGIS // Escudo SOC",
		"desc": "Token canónico de Aegis (Modo Ciberseguridad).",
		"icon": "res://assets/icons/skins/skin_aegis.svg",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de AEGIS.",
	},
	{
		"id": "skin_kain",
		"name": "KAIN // Hypervisor-0",
		"desc": "Token canónico de Kain (Sector 0).",
		"icon": "res://assets/icons/skins/skin_kain.svg",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de KAIN.",
	},
	{
		"id": "skin_phantom",
		"name": "Espectro de Paquetes",
		"desc": "Firma sigilosa para intrusiones sin rastro.",
		"icon": "res://assets/icons/skins/skin_phantom.svg",
		"unlock_type": "stars",
		"unlock_value": 10,
		"unlock_hint": "Alcanza 10 estrellas totales en campaña.",
	},
	{
		"id": "skin_rootkit",
		"name": "Núcleo Rootkit",
		"desc": "Implante radial de persistencia avanzada.",
		"icon": "res://assets/icons/skins/skin_rootkit.svg",
		"unlock_type": "badge",
		"unlock_value": "heist_clear",
		"unlock_hint": "Completa el Acto I de Heist (insignia heist_clear).",
	},
	{
		"id": "skin_bastion",
		"name": "Bastión Perimetral",
		"desc": "Blindaje hexagonal de alta contención.",
		"icon": "res://assets/icons/skins/skin_bastion.svg",
		"unlock_type": "stars",
		"unlock_value": 20,
		"unlock_hint": "Alcanza 20 estrellas totales en campaña.",
	},
	{
		"id": "skin_architect",
		"name": "Sello del Arquitecto",
		"desc": "Emblema maestro de topología unificada.",
		"icon": "res://assets/icons/skins/skin_architect.svg",
		"unlock_type": "enc",
		"unlock_value": 1,
		"unlock_hint": "Descifra al menos 1 archivo .ENC en Termlink.",
	},
]

const TRAIL_STYLES: Array[Dictionary] = [
	{
		"id": "stream_purple",
		"name": "Flujo Exfil",
		"desc": "Estela continua canónica de VEX con pulsos duales.",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de VEX.",
	},
	{
		"id": "glitch_green",
		"name": "Traza Glitch",
		"desc": "Estela segmentada canónica de N0X con salto de paquetes.",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de N0X.",
	},
	{
		"id": "grid_cyan",
		"name": "Doble Riel SOC",
		"desc": "Estela paralela canónica de AEGIS de alta precisión.",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de AEGIS.",
	},
	{
		"id": "crimson_pulse",
		"name": "Pulso Hypervisor",
		"desc": "Estela discontinua canónica de KAIN.",
		"unlock_type": "default",
		"unlock_hint": "Incluido en el conjunto canónico de KAIN.",
	},
	{
		"id": "dashed_neon",
		"name": "Fibra Punteada",
		"desc": "Segmentos sincronizados de baja latencia.",
		"unlock_type": "stars",
		"unlock_value": 8,
		"unlock_hint": "Alcanza 8 estrellas totales en campaña.",
	},
	{
		"id": "double_rail",
		"name": "Bus Redundante",
		"desc": "Doble canal de transmisión reforzado.",
		"unlock_type": "stars",
		"unlock_value": 15,
		"unlock_hint": "Alcanza 15 estrellas totales en campaña.",
	},
	{
		"id": "quantum_flux",
		"name": "Flujo Cuántico",
		"desc": "Doble onda de fotones sobre la arista activa.",
		"unlock_type": "stars",
		"unlock_value": 25,
		"unlock_hint": "Alcanza 25 estrellas totales en campaña.",
	},
	{
		"id": "gold_trace",
		"name": "Estela Dorada",
		"desc": "Rastro áureo de alta prioridad.",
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
		"id": "aegis_cyan",
		"name": "Cian Defensa",
		"color": Color("#00d2ff"),
		"unlock_type": "default",
		"unlock_hint": "Paleta canónica de AEGIS.",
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
	"gateway_wan": "res://assets/icons/nodes/gateway_wan.svg",
	"gateway_uplink": "res://assets/icons/nodes/gateway_uplink.svg",
	"firewall_perimeter": "res://assets/icons/nodes/firewall_perimeter.svg",
	"firewall_waf": "res://assets/icons/nodes/firewall_waf.svg",
	"router_core": "res://assets/icons/nodes/router_core.svg",
	"router_edge": "res://assets/icons/nodes/router_edge.svg",
	"switch_l3": "res://assets/icons/nodes/switch_l3.svg",
	"server_rack": "res://assets/icons/nodes/server_rack.svg",
	"server_blade": "res://assets/icons/nodes/server_blade.svg",
	"server_proxy": "res://assets/icons/nodes/server_proxy.svg",
	"workstation_desktop": "res://assets/icons/nodes/workstation_desktop.svg",
	"workstation_laptop": "res://assets/icons/nodes/workstation_laptop.svg",
	"workstation_terminal": "res://assets/icons/nodes/workstation_terminal.svg",
	"database_vault": "res://assets/icons/nodes/database_vault.svg",
	"database_shard": "res://assets/icons/nodes/database_shard.svg",
	"corrupted_gateway": "res://assets/icons/nodes/corrupted/corrupted_gateway.svg",
	"corrupted_firewall": "res://assets/icons/nodes/corrupted/corrupted_firewall.svg",
	"corrupted_router": "res://assets/icons/nodes/corrupted/corrupted_router.svg",
	"corrupted_server": "res://assets/icons/nodes/corrupted/corrupted_server.svg",
	"corrupted_workstation": "res://assets/icons/nodes/corrupted/corrupted_workstation.svg",
	"corrupted_database": "res://assets/icons/nodes/corrupted/corrupted_database.svg",
	"corrupted_core": "res://assets/icons/nodes/corrupted/corrupted_core.svg",
}

const NODE_TYPE_DEFAULT_ICONS: Dictionary = {
	0: "res://assets/icons/nodes/gateway_wan.svg",
	1: "res://assets/icons/nodes/firewall_perimeter.svg",
	2: "res://assets/icons/nodes/router_core.svg",
	3: "res://assets/icons/nodes/server_rack.svg",
	4: "res://assets/icons/nodes/workstation_desktop.svg",
	5: "res://assets/icons/nodes/database_vault.svg",
}

const CORRUPTED_TYPE_ICONS: Dictionary = {
	0: "res://assets/icons/nodes/corrupted/corrupted_gateway.svg",
	1: "res://assets/icons/nodes/corrupted/corrupted_firewall.svg",
	2: "res://assets/icons/nodes/corrupted/corrupted_router.svg",
	3: "res://assets/icons/nodes/corrupted/corrupted_server.svg",
	4: "res://assets/icons/nodes/corrupted/corrupted_workstation.svg",
	5: "res://assets/icons/nodes/corrupted/corrupted_database.svg",
}

const STATE_ICONS: Dictionary = {
	"lock": "res://assets/icons/nodes/state_lock.svg",
	"alert": "res://assets/icons/nodes/state_alert.svg",
	"golden": "res://assets/icons/nodes/state_golden.svg",
}

static var _tex_cache: Dictionary = {}


static func get_svg_texture(res_path: String, scale: float = 2.0) -> Texture2D:
	if res_path.is_empty():
		return null
	var cache_key: String = "%s|%.1f" % [res_path, scale]
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as Texture2D
	if not FileAccess.file_exists(res_path):
		return null
	var svg_str: String = FileAccess.get_file_as_string(res_path)
	if svg_str.is_empty():
		return null
	var img := Image.new()
	var err: Error = img.load_svg_from_string(svg_str, scale)
	if err != OK or img.is_empty():
		return null
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


static func get_node_icon_texture(node_res: NetworkNodeResource, is_secret_sector: bool = false) -> Texture2D:
	var tipo: int = int(node_res.node_type) if node_res != null else 3
	if node_res != null:
		var variant: String = str(node_res.metadata.get("icon_variant", ""))
		if variant != "" and ICON_VARIANTS.has(variant):
			return get_svg_texture(str(ICON_VARIANTS[variant]))
	if is_secret_sector:
		var c_path: String = str(CORRUPTED_TYPE_ICONS.get(tipo, CORRUPTED_TYPE_ICONS[3]))
		return get_svg_texture(c_path)
	var d_path: String = str(NODE_TYPE_DEFAULT_ICONS.get(tipo, NODE_TYPE_DEFAULT_ICONS[3]))
	return get_svg_texture(d_path)


static func get_state_icon_texture(state_key: String) -> Texture2D:
	if not STATE_ICONS.has(state_key):
		return null
	return get_svg_texture(str(STATE_ICONS[state_key]))


static func _find_by_id(list: Array[Dictionary], item_id: String) -> Dictionary:
	for item: Dictionary in list:
		if str(item.get("id", "")) == item_id:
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
		var cand_skin: String = str(vault_cosmetics.get("node_skin", ""))
		if not _find_by_id(NODE_SKINS, cand_skin).is_empty():
			skin_id = cand_skin
		var cand_trail: String = str(vault_cosmetics.get("trail_style", ""))
		if not _find_by_id(TRAIL_STYLES, cand_trail).is_empty():
			trail_id = cand_trail
		var cand_theme: String = str(vault_cosmetics.get("color_theme", ""))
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
