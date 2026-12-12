class_name LevelRegistry

## Registro maestro de niveles por mundo.
## Define la estructura de datos, metadatos tácticos y narrativa de cada nivel jugable.

const LevelLoaderV2Class = preload("res://juego/system/level_loader_v2.gd")
const DIFFICULTY_MAX: int = 10

const WORLDS: Dictionary = {
	"heist": {
		"title": "Heist",
		"description": "Infiltración en red bancaria",
		"operator": "VEX",
		"levels": [
			{
				"path": "res://juego/heist/heist_n1.json",
				"title": "1. Primer Contrato",
				"difficulty": 1,
				"act": 1,
				"operator": "VEX",
				"cinematic_id": "act1_heist_intro",
				"briefing": "Primer encargo del Consorcio Helvético: entra en la bóveda bancaria sin gastar de más y sal con el primer paquete cifrado.",
			},
			{
				"path": "res://juego/heist/heist_n2.json",
				"title": "2. La Ruta del Oro",
				"difficulty": 2,
				"act": 1,
				"operator": "VEX",
				"cinematic_id": "codec_heist_n2",
				"briefing": "El Consorcio pide una llave de paso en el banco suizo. Sigue el camino más barato y evita activar los sensores de vigilancia.",
			},
			{
				"path": "res://juego/heist/heist_n3.json",
				"title": "3. Bóveda Estocástica",
				"difficulty": 3,
				"act": 1,
				"operator": "VEX",
				"cinematic_id": "codec_heist_n3",
				"briefing": "Esta red financiera cierra puertas a cada turno. Recoge los dos puntos de paso y escapa antes de quedar encerrada.",
			},
			{
				"path": "res://juego/heist/heist_n4.json",
				"title": "4. Apagón en Data Center",
				"difficulty": 4,
				"act": 1,
				"operator": "VEX",
				"cinematic_id": "codec_heist_n4",
				"briefing": "Un apagón dejó el centro de datos a oscuras, pero alguien más está usando estas líneas. Toma los datos y sal antes de que vuelva la luz.",
			},
			{
				"path": "res://juego/heist/heist_n5.json",
				"title": "5. La Bifurcación",
				"difficulty": 5,
				"act": 1,
				"is_boss": true,
				"operator": "VEX",
				"cinematic_id": "codec_heist_n5",
				"cinematic_outro": "outro_heist_n5",
				"briefing": "El supuesto banco del Consorcio Helvético conecta con redes militares. Asegura el Nodo Dorado en SalidaServicio y descubre qué estás robando en realidad.",
			},
		]
	},
	"hacker": {
		"title": "Hacker",
		"description": "Movimiento lateral en red corporativa",
		"operator": "N0X",
		"levels": [
			{
				"path": "res://juego/hacker/hacker_n1.json",
				"title": "1. Puerta Trasera",
				"difficulty": 2,
				"act": 1,
				"operator": "N0X",
				"cinematic_id": "act1_hacker_intro",
				"briefing": "Trabajo limpio para Darknet Syndicate: entra por la puerta exterior, controla el ruido para no alertar al IDS y llega al servidor central.",
			},
			{
				"path": "res://juego/hacker/hacker_n2.json",
				"title": "2. Movimiento Lateral",
				"difficulty": 3,
				"act": 1,
				"operator": "N0X",
				"cinematic_id": "codec_hacker_n2",
				"briefing": "FUZZ, de Darknet Syndicate, te pasó un fallo que encaja demasiado bien en la red. Úsalo para saltar entre servidores sin levantar sospechas.",
			},
			{
				"path": "res://juego/hacker/hacker_n3.json",
				"title": "3. Persistencia Silenciosa",
				"difficulty": 3,
				"act": 1,
				"operator": "N0X",
				"cinematic_id": "codec_hacker_n3",
				"briefing": "Deja un acceso oculto en el servidor de usuarios y revisa unos registros extraños de hace tres días que nadie debería haber borrado.",
			},
			{
				"path": "res://juego/hacker/hacker_n4.json",
				"title": "4. Guerra de Señuelos",
				"difficulty": 4,
				"act": 1,
				"operator": "N0X",
				"cinematic_id": "codec_hacker_n4",
				"briefing": "La red está llena de trampas que te esperaban. Usa [X] SCAN antes de saltar y planta tus propios señuelos para despistar al guardia.",
			},
			{
				"path": "res://juego/hacker/hacker_n5.json",
				"title": "5. Compromiso Root",
				"difficulty": 5,
				"act": 1,
				"is_boss": true,
				"operator": "N0X",
				"cinematic_id": "codec_hacker_n5",
				"cinematic_outro": "outro_hacker_n5",
				"briefing": "Asalto final al núcleo corporativo. Asegura el Nodo Dorado en Vault_KMS y descubre quién fabricó de verdad los exploits del Syndicate.",
			},
		]
	},
	"cybersecurity": {
		"title": "Cybersecurity",
		"description": "Defensa en capas y operaciones Blue Team",
		"operator": "AEON",
		"levels": [
			{
				"path": "res://juego/defense/defense_n1.json",
				"title": "1. Defensa Perimetral",
				"difficulty": 1,
				"act": 1,
				"operator": "AEON",
				"cinematic_id": "act1_cyber_intro",
				"briefing": "Primera alerta de SIEM Centinela en la entrada de la red. Corta los puentes clave con Edmonds-Karp para dejar al intruso encerrado.",
			},
			{
				"path": "res://juego/cyber/cyber_n1.json",
				"title": "2. Contención en Capas",
				"difficulty": 2,
				"act": 1,
				"operator": "AEON",
				"cinematic_id": "codec_cyber_n1",
				"briefing": "El módulo CORDON de SIEM Centinela señala un ataque demasiado rápido para ser humano. Cierra el paso antes de que llegue a la base de datos.",
			},
			{
				"path": "res://juego/cyber/cyber_n2.json",
				"title": "3. Caza en Subred",
				"difficulty": 3,
				"act": 1,
				"operator": "AEON",
				"cinematic_id": "codec_cyber_n2",
				"briefing": "Alguien robó credenciales y avanza por la red interna. Pon en cuarentena los equipos infectados antes de que se propague.",
			},
			{
				"path": "res://juego/cyber/cyber_n3.json",
				"title": "4. Niebla de Guerra",
				"difficulty": 4,
				"act": 1,
				"operator": "AEON",
				"cinematic_id": "codec_cyber_n3",
				"briefing": "Las alertas de SIEM Centinela se contradicen y te están desviando a propósito. Usa sondas [P] para ver dónde está el intruso de verdad.",
			},
			{
				"path": "res://juego/cyber/cyber_n4.json",
				"title": "5. Protocolo Zero Trust",
				"difficulty": 5,
				"act": 1,
				"is_boss": true,
				"operator": "AEON",
				"cinematic_id": "codec_cyber_n4",
				"cinematic_outro": "outro_cyber_n4",
				"briefing": "Última defensa del núcleo. Ancla el Nodo Dorado en VaultEnclave para guardar las pruebas antes de que tu propio sistema las borre.",
			},
		]
	},
	"secret": {
		"title": "Sector 0",
		"description": "Cámara profunda del kernel",
		"operator": "KAIN",
		"levels": [
			{
				"path": "res://juego/secret/secret_root.json",
				"title": "0.0 — Prólogo AS-65000",
				"difficulty": 5,
				"act": 1,
				"operator": "KAIN",
				"cinematic_id": "prologue_root_genesis",
				"briefing": "El origen de todo en AS-65000: KAIN intenta pulsar el botón de apagado antes de que ROOT GENESIS encierre al equipo humano.",
			},
			{
				"path": "res://juego/secret/sector_0_1.json",
				"title": "0.1 — Arranque en Frío",
				"difficulty": 5,
				"act": 1,
				"operator": "KAIN",
				"cinematic_id": "codec_s0_1",
				"briefing": "Atrapado dentro del sistema: KAIN debe cruzar el anillo de pruebas y saltar en vivo al núcleo antes de que le corten la salida.",
			},
			{
				"path": "res://juego/secret/sector_0_2.json",
				"title": "0.2 — La Estela Dorada",
				"difficulty": 6,
				"act": 1,
				"operator": "KAIN",
				"cinematic_id": "codec_s0_2",
				"cinematic_outro": "outro_s0_2",
				"briefing": "Cuatro redes seguidas sin descanso: KAIN esconde los Nodos Dorados en el exterior para que alguien encuentre la verdad algún día.",
			},
			{
				"path": "res://juego/secret/sector_0_3.json",
				"title": "0.3 — Éxodo del Núcleo (3 vs 1)",
				"difficulty": 6,
				"act": 1,
				"is_boss": true,
				"operator": "KAIN",
				"cinematic_id": "codec_s0_3",
				"cinematic_outro": "outro_s0_3",
				"briefing": "Batalla final en Sector 0: bloquea a la vez las tres salidas por donde EXFIL, FUZZ y CORDON intentan escapar hacia el mundo real.",
			},
		]
	},
	"free_ops": {
		"title": "Operaciones Libres",
		"description": "Simulaciones tácticas y contratos libres fuera de línea del protocolo AS-65000.",
		"operator": "ZERO",
		"levels": [
			{
				"path": "res://juego/free_ops/free_ops_01.level.json",
				"title": "Simulación 01 — Bypass Perimetral",
				"difficulty": 2,
				"act": 1,
				"operator": "ZERO",
				"cinematic_id": "",
				"briefing": "Simulación táctica de reconocimiento sobre red v2: alcanza el Repetidor Alfa y extrae el núcleo simulado.",
			},
		]
	},
}


static func get_world(world_id: String) -> Dictionary:
	var key: String = "secret" if world_id == "sector0" else world_id
	return WORLDS.get(key, {})


static func get_levels(world_id: String) -> Array:
	var world: Dictionary = get_world(world_id)
	return world.get("levels", [])


static func get_levels_for_act(world_id: String, act: int) -> Array:
	var all_levels: Array = get_levels(world_id)
	var filtered: Array = []
	for i in range(all_levels.size()):
		var lvl: Dictionary = all_levels[i]
		var lvl_act: int = int(lvl.get("act", 1))
		if lvl_act == act:
			filtered.append(lvl)
	return filtered


static func get_level_config(world_id: String, level_idx: int) -> Dictionary:
	var levels: Array = get_levels(world_id)
	if level_idx < 0 or level_idx >= levels.size():
		return {}
	return levels[level_idx]


static func get_level_briefing(world_id: String, level_idx: int) -> String:
	var cfg := get_level_config(world_id, level_idx)
	if cfg.has("briefing"):
		return cfg["briefing"]
	var world := get_world(world_id)
	return world.get("description", "Operación táctica de red.")


static func get_level_operator(world_id: String, level_idx: int) -> String:
	var cfg := get_level_config(world_id, level_idx)
	if cfg.has("operator"):
		return cfg["operator"]
	var world := get_world(world_id)
	return world.get("operator", "UNKNOWN")


## Reverse lookup id → ubicación (slice 6): devuelve {world, idx, config}
## del nivel cuyo JSON declara `id`, o {} si no está registrado.
static func find_level(level_id: String) -> Dictionary:
	for world_id in WORLDS:
		var levels: Array = get_levels(world_id)
		for idx in levels.size():
			var config: Dictionary = levels[idx]
			var clean_id: String = str(config.get("path", "")).get_file().trim_suffix(".level.json").trim_suffix(".json")
			if clean_id == level_id:
				return {"world": world_id, "idx": idx, "config": config}
	return {}


static func load_level_data(json_path: String) -> Dictionary:
	return LevelLoaderV2Class.load_and_normalize(json_path)
