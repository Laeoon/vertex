extends Node2D

## Orquestador del juego (slice 3 / P5): estado mutable (lo leen los módulos,
## el renderer y los tests vía duck-typing) + wiring; el comportamiento vive
## en game_state.gd (params/grafo/reset/bloqueos/hit-testing/frame_data),
## game_logic.gd (turnos/mover/win-lose/vecinos/ruta [P]/defensor) y
## hacker_logic.gd (scans/exploits/consecuencias). Equivalencias:
## tests/ataque/_test_{game_state,game_logic,hacker_logic,defender_flow}_equivalence

const NetworkGraphResource = preload("res://core/network/network_graph_resource.gd")
const NetworkRuntime = preload("res://core/network/network_runtime.gd")
const GameRendererClass = preload("res://juego/ataque/game_renderer.gd")
const InputHandlerClass = preload("res://juego/ataque/input_handler.gd")
const DefenderBrainClass = preload("res://juego/ataque/defender_brain.gd")
const AIBlockerClass = preload("res://juego/ataque/ai_blocker.gd")
const PursuitSystemClass = preload("res://juego/ataque/pursuit_system.gd")
const ProgressServiceClass = preload("res://juego/ataque/progress_service.gd")
const GameStateClass = preload("res://juego/ataque/game_state.gd")
const HackerLogicClass = preload("res://juego/ataque/hacker_logic.gd")
const GameLogicClass = preload("res://juego/ataque/game_logic.gd")
const LevelManagerClass = preload("res://juego/system/level_manager.gd")
const LevelRegistryClass = preload("res://juego/system/level_registry.gd")
const BrandClass = preload("res://juego/ui/brand.gd")
const GameOverOverlayClass = preload("res://juego/ataque/game_over_overlay.gd")
const PauseOverlayClass = preload("res://juego/ataque/pause_overlay.gd")
const ProgressUtilClass = preload("res://juego/utils/progress_util.gd")

var graph_path: String = ""
var start_node: StringName = &""
var target_node: StringName = &""
var waypoints: Array = []
var ai_enabled: bool = true
var ai_block_per_turn: int = 1
var ai_bloquea_al_inicio: bool = true
var max_ai_blocks: int = 999
var max_turns: int = 0
var max_movement_points: int = 0
var titulo_nivel: String = ""
var mensaje_tutorial: String = ""

var graph: NetworkGraphResource
var runtime: NetworkRuntime
var player_pos: StringName
var current_waypoint_idx: int = 0
var visited_waypoints: Array[StringName] = []
var player_trail: Array[StringName] = []
var turn: int = 0
var game_over: bool = false
var game_won: bool = false
var blocked_edges: Dictionary = {}
var current_path: Array[StringName] = []
var _ai_blocks_used: int = 0
var mensaje_estado: String = ""

var font: Font
var font_size: int = 14

var node_radius: float = 22.0
var node_positions: Dictionary = {}
var showing_path: bool = false
var selected_neighbor: StringName = &""
var show_optimal_overlay: bool = false
var route_hint_used: bool = false
var optimal_overlay_path: Array[StringName] = []
var route_hint_charges: int = 2
var route_hint_max_charges: int = 2
var optimal_overlay_timer: float = 0.0
const OPTIMAL_OVERLAY_DURATION: float = 3.5
var player_total_cost: float = 0.0
var movement_points: int = 0
var _turn_locked_until: float = 0.0
var player_visual_pos: Vector2 = Vector2.ZERO
var is_moving: bool = false
var _move_tween: Tween = null
var _camera: Camera2D = null
var _trauma: float = 0.0
const TRAUMA_DECAY: float = 1.8
const MAX_SHAKE_OFFSET: float = 24.0
const MAX_SHAKE_ROLL: float = 0.035

var topology_pan: Vector2 = Vector2.ZERO
var topology_zoom: float = 1.0
const ZOOM_MIN: float = 0.5
const ZOOM_MAX: float = 2.5
const ZOOM_STEP: float = 1.15

# Tutorial
var tutorial_player: Node = null
var tutorial_path: String = ""

# Detection & Pursuers
var alerted_nodes: Array = []
var pursuers: Array = []
var exposure_level: int = 0
var _pursuer_next_id: int = 1
var pursuer_delay: int = 2
var pursuer_speed: int = 1
const STAR_THRESHOLDS: Array[float] = [1.0, 1.5]
var pursuer_max: int = 4

# Defender mode
var defender_mode: bool = false
var defender_blocks_per_turn: int = 2
var defender_block_duration: int = 4
var defender_blocks_placed: int = 0  # blocks placed THIS turn
var defender_blocks_total_used: int = 0  # total blocks placed entire game
var defender_max_blocks: int = 999
var enemy_pos: StringName = &""
var enemy_start_node: StringName = &""
var enemy_target_node: StringName = &""
var enemy_path: Array[StringName] = []
var selected_edge: String = ""
var defender_context_node: StringName = &""
var hovered_edge: String = ""
var min_cut_analysis: Dictionary = {}  # min-cut (StrategicAnalyzer)
var node_firewalls: Dictionary = {}
var firewall_mode: bool = false
var _node_cache: Dictionary = {}  # n.id → NodeResource (cache O(1))
var firewall_cost: int = 2

var block_duration: int = 3
var level_key: String = ""

# Escalada de alarma (E1): eventos por turno cargados del JSON del nivel.
# eventos_alarma es la fuente inmutable; _eventos_pendientes es la cola viva
# que se va consumiendo (reset_state la re-arma).
var eventos_alarma: Array = []
var _eventos_pendientes: Array = []

# E3: IA predictiva (opt-in) y nodos bonus con seguimiento de visita.
var ia_predictiva: bool = false
var bonus_nodes: Array = []
var bonus_visitados: Array = []
var data_nodes: Dictionary = {}
var data_nodes_visited: Array[StringName] = []
var data_collected: Array[String] = []
var golden_trail_active: bool = false
var _node_pulse_effects: Array[Dictionary] = []
var _tactical_banner_text: String = ""
var _tactical_banner_color: Color = Color("#FFD166")
var _tactical_banner_timer: float = 0.0

# E4: triggers reactivos por nodo y aristas bloqueadas de inicio
var node_triggers: Dictionary = {}
var triggered_nodes: Array = []
var locked_edges: Array = []
var hidden_nodes: Array = []



# Hacker mode
var hacker_mode: bool = false
var hacker_state: Dictionary = {}
var scan_results: Dictionary = {}

# Visual feedback timing
var _enemy_move_flash_time: float = -1.0
var _unblock_flash_time: float = -1.0
var _unblock_flash_edge: String = ""
var _game_over_time: float = -1.0
var _budget_display: float = 0.0
var enemy_visual_pos: Vector2 = Vector2.ZERO
var _enemy_tween: Tween = null
var active_loadout: Dictionary = {}
var is_level_replay: bool = false

# Componentes extraídos tipados mediante constantes preload para compatibilidad
# tanto en editor como en ejecución headless CLI.
const TerminalOverlayClass = preload("res://juego/ui/terminal_overlay.gd")
const MultiStageDirectorClass = preload("res://juego/ataque/multi_stage_director.gd")
const MultiDaemonControllerClass = preload("res://juego/ataque/multi_daemon_controller.gd")
const CinematicOverlayClass = preload("res://juego/ui/cinematic_overlay.gd")

var _input_handler: InputHandlerClass
var _defender_brain: DefenderBrainClass
var _ai_blocker: AIBlockerClass
var _pursuit_system: PursuitSystemClass
var _progress_service: ProgressServiceClass
var _renderer: GameRendererClass
var _game_state: GameStateClass
var _hacker_logic: HackerLogicClass
var _game_logic: GameLogicClass
var _game_over_overlay: GameOverOverlayClass
var _pause_overlay: PauseOverlayClass
var _terminal_overlay: TerminalOverlayClass = null
var _multi_stage: MultiStageDirectorClass = null
var _multi_daemon: MultiDaemonControllerClass = null
var _codec_overlay: Control = null

# Un solo show por transición a game_over (ganar/perder/defensor won/lost
# confluyen en el flag); el hide vive en reset_state().
var _overlay_shown_for_game_over: bool = false
var _waiting_for_final_tutorial_read: bool = false
var _ambient_redraw_accum: float = 0.0
const GAME_OVER_REDRAW_INTERVAL: float = 0.125  # 8 FPS cuando la partida terminó y no hay animación activa


func _process(delta: float) -> void:
	if SceneTransition.is_transitioning():
		return
	if not game_over:
		_budget_display = lerp(_budget_display, float(movement_points), 0.15)
	elif not _overlay_shown_for_game_over and not _waiting_for_final_tutorial_read:
		_show_game_over_overlay()

	_process_camera_shake(delta)
	if show_optimal_overlay and optimal_overlay_timer > 0.0:
		optimal_overlay_timer = maxf(0.0, optimal_overlay_timer - delta)
		if optimal_overlay_timer <= 0.0:
			show_optimal_overlay = false
			optimal_overlay_path.clear()
	if _tactical_banner_timer > 0.0:
		_tactical_banner_timer = maxf(0.0, _tactical_banner_timer - delta)
	for idx_fx: int in range(_node_pulse_effects.size() - 1, -1, -1):
		var fx: Dictionary = _node_pulse_effects[idx_fx]
		fx["radius"] = float(fx.get("radius", node_radius)) + delta * 170.0
		fx["alpha"] = float(fx.get("alpha", 1.0)) - delta * 1.4
		if float(fx["alpha"]) <= 0.0:
			_node_pulse_effects.remove_at(idx_fx)
	var flash_active: bool = _unblock_flash_time > 0.0 and ((Time.get_ticks_msec() / 1000.0) - _unblock_flash_time) < 0.35
	var needs_60fps: bool = (not game_over) or is_moving or _trauma > 0.0 or flash_active or (_enemy_tween != null and _enemy_tween.is_valid()) or not _node_pulse_effects.is_empty() or _tactical_banner_timer > 0.0
	if needs_60fps:
		_ambient_redraw_accum = 0.0
		queue_redraw()
	else:
		_ambient_redraw_accum += delta
		if _ambient_redraw_accum >= GAME_OVER_REDRAW_INTERVAL:
			_ambient_redraw_accum = 0.0
			queue_redraw()


func _ready() -> void:
	# Fuente de identidad (JetBrains Mono, OFL) y filtrado Nearest para pixel art Hi-Bit.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	font = BrandClass.font_regular()
	font_size = ThemeDB.fallback_font_size

	_setup_camera()

	# game_state/hacker_logic/game_logic ANTES de cargar el grafo: reset_state()
	# (vía load_graph) y los turnos dependen de sus métodos.
	_game_state = GameStateClass.new()
	_game_state.setup(self)
	_game_state.cargar_params()
	_hacker_logic = HackerLogicClass.new()
	_hacker_logic.setup(self)
	_game_logic = GameLogicClass.new()
	_game_logic.setup(self)

	# Renderer cacheado (no crear new cada frame) + input por señales.
	_renderer = GameRendererClass.new(self, font, font_size, font_size + 6, font_size - 3, font_size - 4)
	_input_handler = InputHandlerClass.new()
	add_child(_input_handler)
	_input_handler.game = self
	_connect_input_signals()

	# Capa 2: botones del game over (mouse). Mismos handlers que el teclado
	# del InputHandler — una sola vía de decisión, dos vías de input.
	_game_over_overlay = GameOverOverlayClass.new()
	add_child(_game_over_overlay)
	_game_over_overlay.retry_pressed.connect(_on_reset_requested)
	_game_over_overlay.next_pressed.connect(_on_next_level)
	_game_over_overlay.select_pressed.connect(_on_level_select)
	_game_over_overlay.menu_pressed.connect(_on_return_to_menu)

	# Overlay modal de pausa dentro de la partida (in-game-pause-and-ui-immersion)
	_pause_overlay = PauseOverlayClass.new()
	add_child(_pause_overlay)
	_pause_overlay.resumed.connect(func(): _toggle_pause(false))
	_pause_overlay.restart_confirmed.connect(_on_restart_confirmed)
	_pause_overlay.level_select_requested.connect(_on_pause_level_select)
	_pause_overlay.main_menu_requested.connect(_on_pause_main_menu)
	_pause_overlay.input_scheme_changed.connect(_on_input_scheme_changed)

	# Terminal táctica in-game CLI
	_terminal_overlay = TerminalOverlayClass.new()
	_terminal_overlay.setup(self)
	_terminal_overlay.terminal_visibility_changed.connect(func(_open): queue_redraw())
	add_child(_terminal_overlay)

	# IA bloqueadora, persecución y progreso ANTES de load_graph: reset_state()
	# dispara el bloqueo inicial, limpia alertas y persiste resultados.
	_ai_blocker = AIBlockerClass.new()
	_ai_blocker.setup(self)
	_pursuit_system = PursuitSystemClass.new()
	_pursuit_system.setup(self)
	_progress_service = ProgressServiceClass.new()
	_progress_service.setup(self)

	_game_state.load_graph()
	if tutorial_path != "":
		_setup_tutorial()
	if _pause_overlay != null and _is_tutorial_session():
		_pause_overlay.set_tutorial_mode(true)
	if defender_mode and not game_over:
		_init_defender_mode()
		GameLogger.info("JuegoAtaque", "MODO DEFENSOR activado")
		GameLogger.info("JuegoAtaque", "Enemigo: %s → %s" % [enemy_start_node, enemy_target_node])
		GameLogger.info("JuegoAtaque", "Bloques/turno: %d, Duración: %d" % [defender_blocks_per_turn, defender_block_duration])

	reset_pan_zoom()
	_start_level_music()
	if SceneParams.pending_intro_cinematic_id != "":
		var pending_cid: String = SceneParams.pending_intro_cinematic_id
		SceneParams.pending_intro_cinematic_id = ""
		call_deferred("play_codec_cinematic", pending_cid, true)


func _start_level_music() -> void:
	if not Engine.has_singleton("AudioManager") and get_node_or_null("/root/AudioManager") == null:
		return
	var am = get_node_or_null("/root/AudioManager")
	if am == null:
		return
	var loc_info: Dictionary = LevelRegistryClass.find_level(level_key)
	var world_id: String = str(loc_info.get("world", ""))
	if world_id.is_empty():
		world_id = "hacker" if hacker_mode else ("cybersecurity" if defender_mode else "heist")

	var is_boss_level: bool = level_key.ends_with("n5") or level_key.ends_with("_5")
	if not is_boss_level:
		var loc_info_boss: Dictionary = LevelRegistryClass.find_level(level_key)
		var boss_cfg: Dictionary = loc_info_boss.get("config", {})
		if loc_info_boss.get("idx", -1) == 4 or bool(boss_cfg.get("is_boss", false)) or bool(boss_cfg.get("is_golden_boss", false)):
			is_boss_level = true

	var track_idx: int = 1 if is_boss_level else 0
	am.play_world_music(world_id, track_idx)


# ─── Delegates a módulos (duck-typing de servicios + tests) ────────

# game_state.gd — InputHandler y tests los consumen vía has_method/refs.
func reset_state() -> void:
	topology_pan = Vector2.ZERO
	topology_zoom = 1.0
	if _multi_stage != null and _multi_stage.stage_index > 0:
		_multi_stage.reset_to_first_stage(self)
		_game_state.load_graph()
	else:
		_game_state.reset_state()
	reset_pan_zoom()
	_overlay_shown_for_game_over = false
	_waiting_for_final_tutorial_read = false
	if _game_over_overlay != null:
		_game_over_overlay.hide_overlay()
	if _pause_overlay != null:
		_pause_overlay.hide_overlay()


## Muestra el overlay con la matriz de visibilidad del frame actual (frame_data
## ya pliega game_won dentro de has_next_level; tutoriales → false).
## Pasa también mensaje_estado y stars del mismo frame_data() — el renderer ya
## no dibuja el game over; TODO el contenido vive en el overlay.
func _show_game_over_overlay() -> void:
	_overlay_shown_for_game_over = true
	if _game_over_overlay == null:
		return
	var d: Dictionary = _game_state.frame_data(get_viewport_rect().size)
	var breakdown_summary: String = str(d.get("star_breakdown", {}).get("summary", ""))
	_game_over_overlay.show_overlay(
		d.game_won, d.has_next_level, d.defender_mode, d.mensaje_estado, d.stars, breakdown_summary
	)
	var ov_mode: String = "defender" if d.defender_mode else ("hacker" if hacker_mode else ("tutorial" if d.es_tutorial else "heist"))
	_game_over_overlay.set_mode_theme(ov_mode, int(d.stars), bool(d.game_won))
	# Título "TUTORIAL COMPLETADO" sólo en victoria no-defensora de tutorial
	# (el modo defensor siempre usa "VICTORIA DEFENSIVA").
	if d.game_won and not d.defender_mode and d.es_tutorial:
		_game_over_overlay.set_tutorial_title()
	if d.es_tutorial or _is_tutorial_session():
		_game_over_overlay.select_button.text = "[L] Tutoriales"
func _target_actual() -> StringName: return _game_state.target_actual()
func mostrar_ruta() -> void: _game_state.mostrar_ruta()
func _find_node_resource(nid: StringName) -> NetworkNodeResource: return _game_state.find_node_resource(nid)
func _is_blocked(edge_key: String) -> bool: return _game_state.is_blocked(edge_key)
func _block_edge(edge_key: String, from_n: StringName, to_n: StringName) -> void: _game_state.block_edge(edge_key, from_n, to_n)
func _unblock_edge(edge_key: String) -> void: _game_state.unblock_edge(edge_key)
func _limpiar_bloqueos_expirados() -> void: _game_state.limpiar_bloqueos_expirados()

func _edge_en_posicion(pos: Vector2) -> String: return _game_state.edge_en_posicion(pos)

func _nodo_en_posicion(pos: Vector2) -> StringName:
	if node_positions.is_empty():
		return &""
	var best_node: StringName = &""
	var best_dist: float = maxf(36.0, node_radius + 22.0)  # Hitbox generoso de al menos 36.0px
	for nid in node_positions.keys():
		if hidden_nodes.has(nid) or hidden_nodes.has(String(nid)):
			continue
		var npos: Vector2 = node_positions[nid] as Vector2
		var d: float = npos.distance_to(pos)
		if d <= best_dist:
			best_dist = d
			best_node = nid as StringName
	return best_node

func _nodo_en_posicion_firewall(pos: Vector2) -> StringName:
	if node_positions.is_empty():
		return &""
	var best_node: StringName = &""
	var best_dist: float = maxf(42.0, node_radius + 30.0)  # Hitbox generoso de al menos 42.0px
	for nid in node_positions.keys():
		if hidden_nodes.has(nid) or hidden_nodes.has(String(nid)):
			continue
		var npos: Vector2 = node_positions[nid] as Vector2
		var d: float = npos.distance_to(pos)
		if d <= best_dist:
			best_dist = d
			best_node = nid as StringName
	return best_node

# game_logic.gd
func _vecinos_jugador() -> Array: return _game_logic.vecinos_jugador()
func _mover_jugador(destino: StringName) -> void:
	var origin_pos: Vector2 = node_positions.get(player_pos, Vector2.ZERO)
	var stage_before: int = _multi_stage.stage_index if _multi_stage != null else -1
	_game_logic.mover_jugador(destino)
	var stage_after: int = _multi_stage.stage_index if _multi_stage != null else -1
	var target_pos: Vector2 = node_positions.get(player_pos, Vector2.ZERO)

	# El grafo cambió de etapa durante el movimiento: las posiciones viejas ya no
	# son válidas, así que se hace snap directo al nuevo nodo de inicio.
	if stage_after != stage_before:
		if _move_tween != null and _move_tween.is_valid():
			_move_tween.kill()
		player_visual_pos = target_pos
		is_moving = false
		queue_redraw()
		return

	if DisplayServer.get_name() == "headless":
		player_visual_pos = target_pos
		is_moving = false
		queue_redraw()
		return

	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()

	is_moving = true
	player_visual_pos = origin_pos
	_move_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_move_tween.tween_method(func(pos: Vector2) -> void:
		player_visual_pos = pos
		queue_redraw()
	, origin_pos, target_pos, 0.20)
	_move_tween.finished.connect(func() -> void:
		is_moving = false
		player_visual_pos = target_pos
		add_trauma(0.12)
		queue_redraw()
	)
func _perder(razon: String) -> void: _game_logic.perder(razon)
func _auto_select_vecino() -> void: _game_logic.auto_select_vecino()
func _cycle_neighbor(dir: int) -> void: _game_logic.cycle_neighbor(dir)
func _select_neighbor_directional(dir: Vector2) -> void: _game_logic.select_neighbor_directional(dir)

# hacker_logic.gd
func _scan_selected_node() -> void: _hacker_logic.scan_selected_node()
func _use_hacker_exploit(exploit_type: String) -> void: _hacker_logic.use_hacker_exploit(exploit_type)
func _check_hacker_consequences() -> void: _hacker_logic.check_hacker_consequences()


# ─── MODO DEFENSOR ─────────────────────────────────────────────────

func _init_defender_mode() -> void:
	"""Inicializa el estado del modo defensor usando DefenderBrain."""
	if graph == null:
		return
	var is_fog: bool = SceneParams.defender_fog_of_war
	var loc_entry: Dictionary = LevelRegistryClass.find_level(level_key)
	if not loc_entry.is_empty() and loc_entry.get("world", "") == "cybersecurity":
		# Nivel 2 en adelante activa Niebla de Guerra (idx >= 1)
		if loc_entry.get("idx", 0) >= 1:
			is_fog = true

	_defender_brain = DefenderBrainClass.new()
	_defender_brain.setup(self, {
		"enemy_start": enemy_start_node,
		"enemy_target": enemy_target_node,
		"blocks_per_turn": defender_blocks_per_turn,
		"block_duration": defender_block_duration,
		"firewall_cost": firewall_cost,
		"fog_of_war": is_fog,
		"enemy_bypasses": SceneParams.defender_enemy_bypasses,
	})
	_defender_brain.defender_won.connect(_on_brain_defender_won)
	_defender_brain.defender_lost.connect(_on_brain_defender_lost)
	_defender_brain.message.connect(_on_brain_message)
	_defender_brain.state_changed.connect(_on_brain_state_changed)
	_defender_brain.init()
	enemy_pos = _defender_brain.enemy_pos
	enemy_target_node = _defender_brain.enemy_target_node
	queue_redraw()


# ─── Wiring de señales del InputHandler ────────────────────────────

func _connect_input_signals() -> void:
	_input_handler.move_requested.connect(_on_move_requested)
	_input_handler.node_targeted.connect(_on_node_targeted)
	_input_handler.scan_requested.connect(_on_scan_requested)
	_input_handler.exploit_used.connect(_on_exploit_used)
	_input_handler.reset_requested.connect(_on_reset_requested)
	_input_handler.return_to_menu_requested.connect(_on_return_to_menu)
	_input_handler.next_level_requested.connect(_on_next_level)
	_input_handler.level_select_requested.connect(_on_level_select)
	_input_handler.quit_requested.connect(_on_quit)
	_input_handler.pause_toggle_requested.connect(_on_pause_toggle_requested)
	_input_handler.restart_prompt_requested.connect(_on_restart_prompt_requested)
	_input_handler.toggle_optimal_route.connect(_on_toggle_optimal_route)
	_input_handler.cycle_neighbor.connect(_on_cycle_neighbor)
	_input_handler.directional_neighbor_requested.connect(_on_directional_neighbor_requested)
	_input_handler.neighbor_hovered.connect(_on_neighbor_hovered)
	_input_handler.defender_resolve_turn.connect(_on_defender_resolve_turn)
	_input_handler.defender_toggle_firewall.connect(_on_defender_toggle_firewall)
	_input_handler.defender_toggle_quarantine.connect(_on_defender_toggle_quarantine)
	_input_handler.defender_block_edge.connect(_on_defender_block_edge)
	_input_handler.defender_place_firewall.connect(_on_defender_place_firewall)
	_input_handler.defender_quarantine_node.connect(_on_defender_quarantine_node)
	_input_handler.defender_anchor_golden_node.connect(_on_defender_anchor_golden_node)
	_input_handler.defender_extract_data_node.connect(_on_defender_extract_data_node)
	_input_handler.defender_hover_edge.connect(_on_defender_hover_edge)
	_input_handler.tutorial_skipped.connect(_on_tutorial_skipped_input)


# ─── Handlers del InputHandler (delgados; lógica en módulos) ───────

func _on_move_requested(destino: StringName) -> void:
	# Fix defensor (Enmienda A): en modo defensor no hay jugador que se mueva
	# por aristas — el movimiento del "jugador" es un no-op.
	if not defender_mode:
		selected_neighbor = destino
		_mover_jugador(destino)


func _on_node_targeted(clicked: StringName, first_step: StringName) -> void:
	selected_neighbor = first_step
	mensaje_estado = "Ruta hacia %s → seleccionado: %s" % [clicked, first_step]
	queue_redraw()


func _on_scan_requested() -> void: _scan_selected_node()
func _on_exploit_used(exploit_type: String) -> void: _use_hacker_exploit(exploit_type)
func _on_toggle_optimal_route() -> void: _game_logic.reveal_optimal_route()
func _on_cycle_neighbor(dir: int) -> void: _cycle_neighbor(dir)
func _on_directional_neighbor_requested(dir: Vector2) -> void:
	if not defender_mode and not game_over:
		_game_logic.select_neighbor_directional(dir)

func _on_neighbor_hovered(node_id: StringName) -> void:
	if not defender_mode and not game_over:
		selected_neighbor = node_id
		queue_redraw()
func _on_defender_block_edge(edge_key: String) -> void: _game_logic.defender_block_edge(edge_key)
func _on_defender_place_firewall(node_id: StringName) -> void: _game_logic.defender_place_firewall(node_id)
func _on_defender_quarantine_node(node_id: StringName) -> void: _game_logic.defender_quarantine_node(node_id)
func _on_defender_anchor_golden_node(node_id: StringName) -> void: _game_logic.defender_anchor_golden_node(node_id)
func _on_defender_extract_data_node(node_id: StringName) -> void: _game_logic.defender_extract_data_node(node_id)


func trigger_node_feedback(node_id: StringName, banner_text: String, accent: Color, sfx_name: String = "win", sfx_pitch: float = 1.25, trauma: float = 0.25) -> void:
	if node_positions.has(node_id):
		_node_pulse_effects.append({
			"pos": node_positions[node_id] as Vector2,
			"color": accent,
			"radius": node_radius,
			"alpha": 1.0,
		})
	_tactical_banner_text = banner_text
	_tactical_banner_color = accent
	_tactical_banner_timer = 2.8
	if sfx_name != "":
		AudioManager.play_sfx(sfx_name, sfx_pitch)
	if trauma > 0.0 and has_method("add_trauma"):
		add_trauma(trauma)
	queue_redraw()


func play_codec_cinematic(cid: String, mark_seen: bool = false) -> bool:
	if cid == "":
		return false
	var CinRegistryClass = load("res://juego/system/cinematic_registry.gd")
	if CinRegistryClass == null:
		return false
	var cin_data: Dictionary = CinRegistryClass.get_cinematic(cid)
	if cin_data.is_empty():
		return false
	if _codec_overlay == null:
		var layer := CanvasLayer.new()
		layer.layer = 20
		add_child(layer)
		_codec_overlay = CinematicOverlayClass.new()
		_codec_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_codec_overlay)
	_codec_overlay.position = Vector2.ZERO
	_codec_overlay.size = get_viewport_rect().size
	_codec_overlay.focus_mode = Control.FOCUS_ALL
	if _input_handler != null:
		_input_handler.set_process_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _codec_overlay.has_signal("cinematic_finished"):
		var resume_cb: Callable = func(finished_id: String) -> void:
			if mark_seen and finished_id != "":
				ProgressUtil.mark_cinematic_seen(finished_id)
			if _input_handler != null:
				_input_handler.set_process_input(true)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_codec_overlay.connect("cinematic_finished", resume_cb, CONNECT_ONE_SHOT)
	if _codec_overlay.has_method("play_cinematic_data"):
		_codec_overlay.call("play_cinematic_data", cin_data)
	_codec_overlay.grab_focus()
	return true


func trigger_victory_outro(level_key: String) -> bool:
	if level_key == "":
		return false
	var CinRegistryClass = load("res://juego/system/cinematic_registry.gd")
	if CinRegistryClass == null:
		return false
	var outro_cin: Dictionary = CinRegistryClass.get_outro_cinematic_for_level(level_key)
	var outro_id: String = str(outro_cin.get("id", ""))
	if outro_id == "" or ProgressUtil.has_seen_cinematic(outro_id):
		return false
	return play_codec_cinematic(outro_id, true)


func _advance_multi_stage() -> void:
	if _multi_stage == null:
		return
	var stage: Dictionary = _multi_stage.advance_stage(self)
	reset_pan_zoom()
	var cid: String = str(stage.get("cinematic_id", ""))
	if cid != "":
		play_codec_cinematic(cid, false)
	queue_redraw()
func _on_return_to_menu() -> void: SceneTransition.dive_out_to_scene("res://escenas/main_menu.tscn")
func _on_quit() -> void: _toggle_pause()
func _on_pause_toggle_requested() -> void: _toggle_pause()


func _on_restart_prompt_requested() -> void:
	if game_over:
		return
	get_tree().paused = true
	if _pause_overlay != null:
		_pause_overlay.show_overlay("confirm")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _toggle_pause(force_state = null) -> void:
	if game_over:
		return
	var should_pause: bool
	if force_state != null:
		should_pause = bool(force_state)
	else:
		should_pause = not get_tree().paused

	get_tree().paused = should_pause
	if _pause_overlay != null:
		if should_pause:
			_pause_overlay.show_overlay("main")
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			_pause_overlay.hide_overlay()
			if _input_handler != null:
				_input_handler.apply_mouse_mode()


func _on_restart_confirmed() -> void:
	get_tree().paused = false
	if _pause_overlay != null:
		_pause_overlay.hide_overlay()
	if _input_handler != null:
		_input_handler.apply_mouse_mode()
	AudioManager.play_sfx("reset")
	if _is_tutorial_session():
		if tutorial_path != "":
			SceneParams.tutorial_path = tutorial_path
		if level_key != "":
			SceneParams.level_key = level_key
	if scene_file_path != "" and FileAccess.file_exists(scene_file_path):
		SceneTransition.fade_to_scene(scene_file_path)
	else:
		reset_state()


func _on_pause_level_select() -> void:
	get_tree().paused = false
	if _pause_overlay != null:
		_pause_overlay.hide_overlay()
	_on_level_select()


func _on_pause_main_menu() -> void:
	get_tree().paused = false
	if _pause_overlay != null:
		_pause_overlay.hide_overlay()
	_on_return_to_menu()


func _on_input_scheme_changed(scheme: int) -> void:
	if _input_handler != null:
		_input_handler.set_input_scheme(scheme)


# ─── Navegación post-partida (slice 6; lógica en LevelManager) ────

func _deduce_tutorial_track() -> String:
	if level_key.begins_with("tut_defensa"):
		return "defender"
	elif level_key.begins_with("tut_hacker"):
		return "hacker"
	elif level_key in ["tutorial2", "tutorial6"] or level_key.begins_with("tut_heist"):
		return "heist"
	return "general"


func _is_tutorial_session() -> bool:
	return (
		tutorial_path != ""
		or (tutorial_player != null and is_instance_valid(tutorial_player))
		or level_key.begins_with("tut")
		or level_key.begins_with("tutorial")
	)


func _on_next_level() -> void:
	# En tutoriales, volver al menú de tutoriales en el track jugado
	if _is_tutorial_session():
		SceneParams.tutorial_track = _deduce_tutorial_track()
		SceneTransition.dive_out_to_scene("res://escenas/main_menu/tutorials_menu.tscn")
		return
	# Siguiente nivel del mismo mundo; si es el último, cae al selector de ese mundo.
	if not LevelManagerClass.launch_next(level_key):
		_on_level_select()


func _on_level_select() -> void:
	# En tutoriales, volver al menú de tutoriales en el track jugado
	if _is_tutorial_session():
		SceneParams.tutorial_track = _deduce_tutorial_track()
		SceneTransition.dive_out_to_scene("res://escenas/main_menu/tutorials_menu.tscn")
		return
	# Mundo del nivel actual; si no está registrado o está vacío, volver al menú principal.
	var world: String = LevelRegistryClass.find_level(level_key).get("world", "")
	if world == "":
		SceneTransition.dive_out_to_scene("res://escenas/main_menu.tscn")
		return
	SceneParams.titulo_nivel = world
	SceneTransition.dive_out_to_scene("res://juego/system/level_select_screen.tscn")


func _on_reset_requested() -> void:
	AudioManager.play_sfx("reset")
	reset_state()


func _on_tutorial_skipped_input() -> void:
	if is_instance_valid(tutorial_player):
		tutorial_player.skip()


func _on_defender_resolve_turn() -> void:
	if _defender_brain != null:
		_defender_brain.resolve_turn()


func _on_defender_toggle_firewall() -> void:
	if _defender_brain != null:
		_defender_brain.toggle_firewall_mode()
		firewall_mode = _defender_brain.firewall_mode


func _on_defender_toggle_quarantine() -> void:
	if _defender_brain != null:
		mensaje_estado = "☣ MODO CUARENTENA: Haz clic en un NODO para aislarlo de la red [C para cancelar]"
		queue_redraw()


func _on_defender_hover_edge(edge_key: String) -> void:
	if _defender_brain != null:
		_defender_brain.set_hovered_edge(edge_key)
		hovered_edge = edge_key
		queue_redraw()


func _notify_tutorial_input() -> void:
	if is_instance_valid(tutorial_player):
		tutorial_player.notify_input()


func _notify_tutorial_action(action_type: String) -> void:
	if is_instance_valid(tutorial_player):
		tutorial_player.notify_action(action_type)


# ─── Señales de DefenderBrain (cierre de partida en game_logic.gd) ─

func _on_brain_defender_won(_reason: String, stars: int) -> void: _game_logic.defender_won(stars)
func _on_brain_defender_lost(_reason: String) -> void: _game_logic.defender_lost()


func _on_brain_message(text: String) -> void:
	mensaje_estado = text


func _on_brain_state_changed() -> void:
	# Sincronizar estado del brain para renderizado y otras referencias
	if _defender_brain != null:
		enemy_pos = _defender_brain.enemy_pos
		enemy_target_node = _defender_brain.enemy_target_node
		enemy_path = _defender_brain.enemy_path
		hovered_edge = _defender_brain.hovered_edge
		firewall_mode = _defender_brain.firewall_mode
		node_firewalls = _defender_brain.node_firewalls
	queue_redraw()


func _on_enemy_moved() -> void:
	_enemy_move_flash_time = Time.get_ticks_msec() / 1000.0
	if enemy_pos != &"" and node_positions.has(enemy_pos):
		var target_pos: Vector2 = node_positions[enemy_pos]
		if enemy_visual_pos == Vector2.ZERO:
			enemy_visual_pos = target_pos
		else:
			if _enemy_tween != null and _enemy_tween.is_valid():
				_enemy_tween.kill()
			_enemy_tween = create_tween()
			_enemy_tween.tween_property(self, "enemy_visual_pos", target_pos, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_enemy_tween.step_finished.connect(func(_idx): queue_redraw())
	queue_redraw()


# ─── Tutorial ──────────────────────────────────────────────────────

func _setup_tutorial() -> void:
	var tutorial_scene: PackedScene = load("res://juego/tutorials/tutorial_player.tscn") as PackedScene
	if tutorial_scene == null:
		return
	var tutorial_root = tutorial_scene.instantiate()
	add_child(tutorial_root)
	tutorial_player = tutorial_root.get_node("Control")
	tutorial_player.set("game", self)
	tutorial_player.step_changed.connect(_on_tutorial_step_changed)
	tutorial_player.tutorial_completed.connect(_on_tutorial_completed)
	tutorial_player.tutorial_skipped.connect(_on_tutorial_skipped)
	if tutorial_player.load_tutorial(tutorial_path):
		tutorial_player.start()
	else:
		push_warning("No se pudo cargar tutorial: %s" % tutorial_path)
		tutorial_player = null


func _on_tutorial_step_changed(_step_index: int, _step_data: Dictionary) -> void: queue_redraw()
func _on_tutorial_completed(_tutorial_id: String) -> void:
	_waiting_for_final_tutorial_read = false
	mensaje_estado = "Tutorial completado!"
	queue_redraw()


func _on_tutorial_skipped(_tutorial_id: String) -> void:
	_waiting_for_final_tutorial_read = false
	mensaje_estado = "Tutorial saltado"
	queue_redraw()


# ─── Render ────────────────────────────────────────────────────────

func _draw() -> void:
	# Guard (tarea 1.4): en modo defensor el brain debe ser una instancia
	# válida (null o freed); si no, omitir el dibujado en lugar de crashear.
	if defender_mode and not is_instance_valid(_defender_brain):
		push_warning("_draw(): _defender_brain no es válido en modo defensor — se omite el dibujado del tablero.")
		return
	var vp_size: Vector2 = get_viewport_rect().size
	if runtime == null or graph == null:
		if mensaje_estado != "" and font != null:
			_renderer.draw_error(vp_size, mensaje_estado)
		return
	# P5/tarea 3: el frame se dibuja con datos puros (GameState.frame_data),
	# sin callables — orquestación en GameRenderer.draw_frame().
	var frame_data: Dictionary = _game_state.frame_data(vp_size)
	frame_data["defender_context_node"] = defender_context_node
	frame_data["multi_daemons"] = _multi_daemon.daemons if _multi_daemon != null else []
	_renderer.draw_frame(frame_data)

	# Dibujar terminal CLI encima si está activa (garantizando transform neutral de pantalla)
	if _terminal_overlay != null and _terminal_overlay.is_terminal_open:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var f: Font = font if font != null else BrandClass.font_regular()
		_terminal_overlay.draw_terminal(self, vp_size, f, font_size)


# ─── Cámara & Screen Shake ────────────────────────────────────────

func _setup_camera() -> void:
	_camera = Camera2D.new()
	_camera.name = "GameCamera"
	_camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	add_child(_camera)
	_update_camera_position()
	var vp = get_viewport()
	if vp != null:
		vp.size_changed.connect(_update_camera_position)


func _update_camera_position() -> void:
	if _camera != null and is_instance_valid(_camera):
		var vp_size: Vector2 = get_viewport_rect().size
		_camera.position = vp_size / 2.0


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _process_camera_shake(delta: float) -> void:
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - TRAUMA_DECAY * delta)
		if DisplayServer.get_name() != "headless" and _camera != null and is_instance_valid(_camera):
			var intensity: float = _trauma * _trauma
			var shake_x: float = randf_range(-1.0, 1.0) * MAX_SHAKE_OFFSET * intensity
			var shake_y: float = randf_range(-1.0, 1.0) * MAX_SHAKE_OFFSET * intensity
			var shake_rot: float = randf_range(-1.0, 1.0) * MAX_SHAKE_ROLL * intensity
			_camera.offset = Vector2(shake_x, shake_y)
			_camera.rotation = shake_rot
		if _trauma == 0.0 and _camera != null and is_instance_valid(_camera):
			_camera.offset = Vector2.ZERO
			_camera.rotation = 0.0


# ─── Control de Zoom & Pan de Topología ───────────────────────────

func zoom_in(at_screen_pos: Vector2) -> void:
	var old_zoom := topology_zoom
	var new_zoom := clampf(topology_zoom * ZOOM_STEP, ZOOM_MIN, ZOOM_MAX)
	if not is_equal_approx(new_zoom, old_zoom):
		var world_pos := (at_screen_pos - topology_pan) / old_zoom
		topology_pan = at_screen_pos - world_pos * new_zoom
		topology_zoom = new_zoom
		queue_redraw()


func zoom_out(at_screen_pos: Vector2) -> void:
	var old_zoom := topology_zoom
	var new_zoom := clampf(topology_zoom / ZOOM_STEP, ZOOM_MIN, ZOOM_MAX)
	if not is_equal_approx(new_zoom, old_zoom):
		var world_pos := (at_screen_pos - topology_pan) / old_zoom
		topology_pan = at_screen_pos - world_pos * new_zoom
		topology_zoom = new_zoom
		queue_redraw()


func pan_by(delta: Vector2) -> void:
	topology_pan += delta
	queue_redraw()


func reset_pan_zoom() -> void:
	var vp_size := get_viewport_rect().size
	var is_tutorial_graph: bool = tutorial_path != "" or graph_path.find("tut") != -1 or (tutorial_player != null and is_instance_valid(tutorial_player))
	if not is_tutorial_graph and node_positions != null and node_positions.size() > 0:
		var min_pos := Vector2(INF, INF)
		var max_pos := Vector2(-INF, -INF)
		for p in node_positions.values():
			if p is Vector2:
				min_pos.x = minf(min_pos.x, p.x)
				min_pos.y = minf(min_pos.y, p.y)
				max_pos.x = maxf(max_pos.x, p.x)
				max_pos.y = maxf(max_pos.y, p.y)
		var span := max_pos - min_pos
		var safe_left: float = 110.0
		var safe_right: float = maxf(safe_left + 100.0, vp_size.x - 255.0)
		var safe_top: float = 95.0
		var safe_bottom: float = maxf(safe_top + 100.0, vp_size.y - 75.0)
		var safe_w := safe_right - safe_left
		var safe_h := safe_bottom - safe_top

		if span.x > 10.0 and span.y > 10.0:
			topology_zoom = clampf(minf(safe_w / span.x, safe_h / span.y), 0.55, 1.15)
			var center_world := (min_pos + max_pos) * 0.5
			var center_screen := Vector2(safe_left + safe_w * 0.5, safe_top + safe_h * 0.5)
			topology_pan = center_screen - center_world * topology_zoom
		else:
			topology_pan = Vector2.ZERO
			topology_zoom = 1.0
	else:
		topology_pan = Vector2.ZERO
		topology_zoom = 1.0
	queue_redraw()
