extends Node

## SceneParams — Configuración global de escenas del juego.
##
## Todas las propiedades numéricas tienen validación de rangos con setters.
## Los valores fuera de rango se clampan automáticamente y se loggea un warning.
## En reset() se usa acceso directo para evitar validación innecesaria.

# ──────────────────────────────────────────────────────────────────────────────
# Paths y configuración de escena
# ──────────────────────────────────────────────────────────────────────────────

var _graph_path: String = ""
var graph_path: String:
	get:
		return _graph_path
	set(value):
		if value.is_empty():
			GameLogger.warn("SceneParams", "graph_path no puede ser vacío — manteniendo valor anterior")
			return
		_graph_path = value

var start_node: StringName = &""

var target_node: StringName = &""

var waypoints: Array = []

var titulo_nivel: String = ""

var _level_key: String = ""
var level_key: String:
	get:
		return _level_key
	set(value):
		if value.is_empty():
			GameLogger.warn("SceneParams", "level_key no puede ser vacío — manteniendo valor anterior")
			return
		_level_key = value

var tutorial_path: String = ""  # Puede ser vacío (opcional)

var mensaje_tutorial: String = ""

var menu_target_state: String = ""  # Breadcrumb de navegación ("world_select", etc.)
var tutorial_track: String = ""     # Recordar track activo al volver a tutorials_menu ("general", "heist", "hacker", "defender")
var stages: Array = []
var multi_daemons: Array = []
var pending_intro_cinematic_id: String = ""
var show_first_run_onboarding: bool = false

# ──────────────────────────────────────────────────────────────────────────────
# IA y bloqueos
# ──────────────────────────────────────────────────────────────────────────────

## Rango válido: 0-10 (bloqueos por turno de IA)
var ai_block_per_turn: int = 1:
	set(value):
		var clamped := clampi(value, 0, 10)
		if clamped != value:
			GameLogger.warn("SceneParams", "ai_block_per_turn clampeado: %d → %d (rango 0-10)" % [value, clamped])
		ai_block_per_turn = clamped

var ai_enabled: bool = true

var ai_bloquea_al_inicio: bool = true

## Rango válido: 0-9999 (máximo de bloqueos de IA)
var max_ai_blocks: int = 999:
	set(value):
		var clamped := clampi(value, 0, 9999)
		if clamped != value:
			GameLogger.warn("SceneParams", "max_ai_blocks clampeado: %d → %d (rango 0-9999)" % [value, clamped])
		max_ai_blocks = clamped

## Rango válido: 0-1000 (turnos máximos, 0 = ilimitado)
var max_turns: int = 0:
	set(value):
		var clamped := clampi(value, 0, 1000)
		if clamped != value:
			GameLogger.warn("SceneParams", "max_turns clampeado: %d → %d (rango 0-1000)" % [value, clamped])
		max_turns = clamped

## Rango válido: 0-100 (puntos de movimiento, 0 = ilimitado)
var max_movement_points: int = 0:
	set(value):
		var clamped := clampi(value, 0, 100)
		if clamped != value:
			GameLogger.warn("SceneParams", "max_movement_points clampeado: %d → %d (rango 0-100)" % [value, clamped])
		max_movement_points = clamped

var hacker_mode: bool = false

var starting_exploits: Dictionary = {}

# ──────────────────────────────────────────────────────────────────────────────
# Modo defensor
# ──────────────────────────────────────────────────────────────────────────────

var defender_mode: bool = false

## Rango válido: 0-20 (bloqueos por turno del defensor)
var defender_blocks_per_turn: int = 2:
	set(value):
		var clamped := clampi(value, 0, 20)
		if clamped != value:
			GameLogger.warn("SceneParams", "defender_blocks_per_turn clampeado: %d → %d (rango 0-20)" % [value, clamped])
		defender_blocks_per_turn = clamped

## Rango válido: 1-100 (duración de bloqueos)
var defender_block_duration: int = 4:
	set(value):
		var clamped := clampi(value, 1, 100)
		if clamped != value:
			GameLogger.warn("SceneParams", "defender_block_duration clampeado: %d → %d (rango 1-100)" % [value, clamped])
		defender_block_duration = clamped

## Rango válido: 0-10 (cargas de Bypass del atacante en modo defensor)
var defender_enemy_bypasses: int = 1:
	set(value):
		var clamped := clampi(value, 0, 10)
		if clamped != value:
			GameLogger.warn("SceneParams", "defender_enemy_bypasses clampeado: %d → %d (rango 0-10)" % [value, clamped])
		defender_enemy_bypasses = clamped

var defender_fog_of_war: bool = false

var enemy_start_node: StringName = &""

var enemy_target_node: StringName = &""

## Rango válido: 0-9999 (máximo de bloqueos del defensor)
var defender_max_blocks: int = 999:
	set(value):
		var clamped := clampi(value, 0, 9999)
		if clamped != value:
			GameLogger.warn("SceneParams", "defender_max_blocks clampeado: %d → %d (rango 0-9999)" % [value, clamped])
		defender_max_blocks = clamped

## Rango válido: 1-100 (costo de firewall)
var firewall_cost: int = 2:
	set(value):
		var clamped := clampi(value, 1, 100)
		if clamped != value:
			GameLogger.warn("SceneParams", "firewall_cost clampeado: %d → %d (rango 1-100)" % [value, clamped])
		firewall_cost = clamped

# ──────────────────────────────────────────────────────────────────────────────
# Balance avanzado (configurable por nivel)
# ──────────────────────────────────────────────────────────────────────────────

## Rango válido: 1-100 (duración de bloqueos temporales)
var block_duration: int = 3:
	set(value):
		var clamped := clampi(value, 1, 100)
		if clamped != value:
			GameLogger.warn("SceneParams", "block_duration clampeado: %d → %d (rango 1-100)" % [value, clamped])
		block_duration = clamped

## Rango válido: 0-50 (turnos antes de activar perseguidor)
var pursuer_delay: int = 2:
	set(value):
		var clamped := clampi(value, 0, 50)
		if clamped != value:
			GameLogger.warn("SceneParams", "pursuer_delay clampeado: %d → %d (rango 0-50)" % [value, clamped])
		pursuer_delay = clamped

## Rango válido: 1-20 (máximo de perseguidores simultáneos)
var max_pursuers: int = 4:
	set(value):
		var clamped := clampi(value, 1, 20)
		if clamped != value:
			GameLogger.warn("SceneParams", "max_pursuers clampeado: %d → %d (rango 1-20)" % [value, clamped])
		max_pursuers = clamped

## Rango válido: 1-10 (velocidad de perseguidores, nodos por turno)
var pursuer_speed: int = 1:
	set(value):
		var clamped := clampi(value, 1, 10)
		if clamped != value:
			GameLogger.warn("SceneParams", "pursuer_speed clampeado: %d → %d (rango 1-10)" % [value, clamped])
		pursuer_speed = clamped

## Escalada de alarma (E1): eventos por turno definidos en el JSON del nivel.
## Formato: [{"turno": 5, "efecto": "spawn_pursuer"}, ...]. Efectos válidos:
## spawn_pursuer | pursuer_speed_up | ai_extra_block. Vacío = sin escalada.
var eventos_alarma: Array = []

## E3: IA predictiva — bloquea 2-3 pasos adelante en la ruta del jugador
## en vez de la arista adyacente. Opt-in por nivel (JSON: ia_predictiva).
var ia_predictiva: bool = false

## E3: nodos bonus fuera de ruta óptima. Visitar todos garantiza 3 estrellas.
var bonus_nodes: Array = []
var data_nodes: Dictionary = {}

## E4: triggers reactivos por nodo al ser visitados. Formato: { "NodeId": { "efectos": [...], "mensaje": "..." } }
var node_triggers: Dictionary = {}

## E4: aristas bloqueadas inicialmente hasta ser desbloqueadas por eventos. Formato: ["From→To", ...]
var locked_edges: Array = []

## E4: nodos ocultos inicialmente hasta ser revelados por eventos. Formato: ["NodeId", ...]
var hidden_nodes: Array = []

## Posiciones personalizadas de nodos cargadas desde JSON de nivel (ej. secret_root).
var node_positions: Dictionary = {}

## Grafo compilado en memoria (niveles v2 *.level.json sin .tres externo).
var inline_graph: Resource = null

## Contexto tipado de lanzamiento vigente.
var launch_context: Resource = null




# ──────────────────────────────────────────────────────────────────────────────
# Reset — usa acceso directo para evitar validación innecesaria
# ──────────────────────────────────────────────────────────────────────────────

func reset() -> void:
	# Paths y configuración de escena
	_graph_path = ""
	start_node = &""
	target_node = &""
	waypoints = []
	titulo_nivel = ""
	_level_key = ""
	tutorial_path = ""
	mensaje_tutorial = ""
	menu_target_state = ""
	tutorial_track = ""

	# IA y bloqueos
	ai_block_per_turn = 1
	ai_enabled = true
	ai_bloquea_al_inicio = true
	max_ai_blocks = 999
	max_turns = 0
	max_movement_points = 0
	hacker_mode = false
	starting_exploits = {}

	# Modo defensor
	defender_mode = false
	defender_blocks_per_turn = 2
	defender_block_duration = 4
	defender_enemy_bypasses = 1
	defender_fog_of_war = false
	enemy_start_node = &""
	enemy_target_node = &""
	defender_max_blocks = 999
	firewall_cost = 2

	# Balance avanzado
	block_duration = 3
	pursuer_delay = 2
	max_pursuers = 4
	pursuer_speed = 1
	eventos_alarma = []
	ia_predictiva = false
	bonus_nodes = []
	data_nodes = {}
	node_triggers = {}
	locked_edges = []
	hidden_nodes = []
	node_positions = {}
	inline_graph = null
	launch_context = null
	stages = []
	multi_daemons = []
	pending_intro_cinematic_id = ""
	show_first_run_onboarding = false


func apply_launch_context(ctx: Resource) -> void:
	if ctx == null:
		return
	launch_context = ctx
	inline_graph = ctx.get("inline_graph")
	var gp: String = str(ctx.get("graph_path"))
	if not gp.is_empty():
		graph_path = gp
	else:
		_graph_path = ""
	var lk: String = str(ctx.get("level_key"))
	if not lk.is_empty():
		level_key = lk
	start_node = ctx.get("start_node")
	target_node = ctx.get("target_node")
	waypoints = ctx.get("waypoints")
	titulo_nivel = str(ctx.get("titulo_nivel"))
	mensaje_tutorial = str(ctx.get("mensaje_tutorial"))
	ai_enabled = bool(ctx.get("ai_enabled"))
	ai_block_per_turn = int(ctx.get("ai_block_per_turn"))
	ai_bloquea_al_inicio = bool(ctx.get("ai_bloquea_al_inicio"))
	max_ai_blocks = int(ctx.get("max_ai_blocks"))
	max_turns = int(ctx.get("max_turns"))
	max_movement_points = int(ctx.get("max_movement_points"))
	hacker_mode = bool(ctx.get("hacker_mode"))
	starting_exploits = ctx.get("starting_exploits")
	defender_mode = bool(ctx.get("defender_mode"))
	defender_blocks_per_turn = int(ctx.get("defender_blocks_per_turn"))
	defender_block_duration = int(ctx.get("defender_block_duration"))
	defender_max_blocks = int(ctx.get("defender_max_blocks"))
	enemy_start_node = ctx.get("enemy_start_node")
	enemy_target_node = ctx.get("enemy_target_node")
	firewall_cost = int(ctx.get("firewall_cost"))
	block_duration = int(ctx.get("block_duration"))
	pursuer_delay = int(ctx.get("pursuer_delay"))
	max_pursuers = int(ctx.get("max_pursuers"))
	pursuer_speed = int(ctx.get("pursuer_speed"))
	eventos_alarma = ctx.get("eventos_alarma")
	ia_predictiva = bool(ctx.get("ia_predictiva"))
	bonus_nodes = ctx.get("bonus_nodes")
	data_nodes = ctx.get("data_nodes") if ctx.get("data_nodes") is Dictionary else {}
	node_triggers = ctx.get("node_triggers")
	locked_edges = ctx.get("locked_edges")
	hidden_nodes = ctx.get("hidden_nodes")
	node_positions = ctx.get("node_positions")
	stages = ctx.get("stages")
	multi_daemons = ctx.get("multi_daemons")

