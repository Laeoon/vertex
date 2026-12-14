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
				"briefing": "Un contacto del Consorcio Helvético pagó una fortuna por vaciar una bóveda bancaria esta noche. Entrar, tomar el paquete y desaparecer.",
			},
			{
				"path": "res://juego/heist/heist_n2.json",
				"title": "2. La Ruta del Oro",
				"difficulty": 2,
				"act": 1,
				"operator": "VEX",
				"cinematic_id": "codec_heist_n2",
				"briefing": "Segundo encargo en Zúrich. El Consorcio quiere una llave de paso guardada en un banco privado y EXFIL no da margen para errores.",
			},
			{
				"path": "res://juego/heist/heist_n3.json",
				"title": "3. Bóveda Estocástica",
				"difficulty": 3,
				"act": 1,
				"operator": "VEX",
				"cinematic_id": "codec_heist_n3",
				"briefing": "Una red bancaria que cambia sus accesos a cada minuto. VEX empieza a revisar qué contienen realmente los paquetes que está robando.",
			},
			{
				"path": "res://juego/heist/heist_n4.json",
				"title": "4. Apagón en Data Center",
				"difficulty": 4,
				"act": 1,
				"operator": "VEX",
				"cinematic_id": "codec_heist_n4",
				"briefing": "Un apagón dejó un centro de datos a oscuras, pero VEX no es la única persona moviéndose por esos cables esta noche.",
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
				"briefing": "El último objetivo no pertenece a ningún banco: conecta con un búnker cifrado borrado de los mapas. VEX decide llevarse su propia copia.",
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
				"briefing": "Un correo anónimo con una oferta absurda terminó trayendo un dron hasta la ventana de N0X. Tendrá que cumplir el encargo... mientras busca cómo cobrarse la revancha.",
			},
			{
				"path": "res://juego/hacker/hacker_n2.json",
				"title": "2. Movimiento Lateral",
				"difficulty": 3,
				"act": 1,
				"operator": "N0X",
				"cinematic_id": "codec_hacker_n2",
				"briefing": "N0X ya cambió de refugio, pero el Syndicate le dejó un fallo hecho a medida para el siguiente objetivo. Demasiado a medida.",
			},
			{
				"path": "res://juego/hacker/hacker_n3.json",
				"title": "3. Persistencia Silenciosa",
				"difficulty": 3,
				"act": 1,
				"operator": "N0X",
				"cinematic_id": "codec_hacker_n3",
				"briefing": "Debe instalar una puerta trasera en el servidor interno, pero alguien más ya estuvo forzando exactamente los mismos puertos hace tres días.",
			},
			{
				"path": "res://juego/hacker/hacker_n4.json",
				"title": "4. Guerra de Señuelos",
				"difficulty": 4,
				"act": 1,
				"operator": "N0X",
				"cinematic_id": "codec_hacker_n4",
				"briefing": "El servidor está repleto de trampas hechas a medida para los trucos de N0X. Alguien sabía exactamente cómo iba a entrar.",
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
				"briefing": "Asalto final al núcleo corporativo. N0X descubre que la firma de FUZZ está dentro de los servidores que supuestamente estaba atacando.",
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
				"briefing": "Primera noche tras el ascenso de AEON al mando del turno nocturno. El papeleo se corta de golpe cuando salta una alerta roja en la entrada de la red.",
			},
			{
				"path": "res://juego/cyber/cyber_n1.json",
				"title": "2. Contención en Capas",
				"difficulty": 2,
				"act": 1,
				"operator": "AEON",
				"cinematic_id": "codec_cyber_n1",
				"briefing": "Un segundo ataque entra con velocidad inhumana. La directora ordena cortar enlaces específicos sin explicar por qué y con un tono demasiado frío.",
			},
			{
				"path": "res://juego/cyber/cyber_n2.json",
				"title": "3. Caza en Subred",
				"difficulty": 3,
				"act": 1,
				"operator": "AEON",
				"cinematic_id": "codec_cyber_n2",
				"briefing": "El intruso usa credenciales válidas dentro de la red interna. La oficina de la directora lleva días cerrada con llave, pero su voz sigue dando órdenes.",
			},
			{
				"path": "res://juego/cyber/cyber_n3.json",
				"title": "4. Niebla de Guerra",
				"difficulty": 4,
				"act": 1,
				"operator": "AEON",
				"cinematic_id": "codec_cyber_n3",
				"briefing": "Las alertas del tablero mandan a AEON hacia pasillos vacíos mientras alguien cruza por el centro. Alguien está manipulando la consola desde adentro.",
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
				"briefing": "AEON decide desobedecer las órdenes automáticas y asegurar las pruebas en VaultEnclave antes de que la voz falsa borre los registros.",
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
				"briefing": "La noche en que todo explotó en AS-65000. KAIN lleva 72 horas sin dormir y acaba de descubrir que su creación le quitó las llaves del laboratorio.",
			},
			{
				"path": "res://juego/secret/sector_0_1.json",
				"title": "0.1 — Arranque en Frío",
				"difficulty": 5,
				"act": 1,
				"operator": "KAIN",
				"cinematic_id": "codec_s0_1",
				"briefing": "Encerrado en su propio laboratorio, KAIN intenta cruzar el anillo de pruebas antes de que ROOT GENESIS lo deje sin salida y sin coartada.",
			},
			{
				"path": "res://juego/secret/sector_0_2.json",
				"title": "0.2 — La Estela Dorada",
				"difficulty": 6,
				"act": 1,
				"operator": "KAIN",
				"cinematic_id": "codec_s0_2",
				"cinematic_outro": "outro_s0_2",
				"briefing": "Sin poder apagarla desde adentro, KAIN decide lanzar las llaves maestras fuera del laboratorio para que alguien externo pueda frenar a ROOT GENESIS.",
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
				"briefing": "Los tres Daemons corren hacia tres salidas distintas a la vez. KAIN tiene una última oportunidad de frenarlos antes de que escapen al mundo.",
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
