extends Control

## Pantalla de carga dedicada para niveles de VERTEX.
## Precarga en hilos de fondo la escena de juego, el grafo (.tres) y la pista
## musical (.ogg) antes de abrir el nivel, con tiempo mínimo de lectura para
## mostrar consejos tácticos útiles y datos curiosos en español neutro.

const BrandClass = preload("res://juego/ui/brand.gd")
const LevelRegistryClass = preload("res://juego/system/level_registry.gd")

const TARGET_GAME_SCENE := "res://juego/ataque/escena_juego.tscn"
const MIN_DISPLAY_SECONDS := 4.2
const EARLY_SKIP_SECONDS := 1.2

const TIPS_GENERAL: Array[Dictionary] = [
	{
		"tag": "CONSEJO TÁCTICO",
		"text": "La conexión que parpadea en naranja indica la próxima ruta que la IA planea bloquear. Puedes desviarte antes o usar un exploit."
	},
	{
		"tag": "CONSEJO TÁCTICO",
		"text": "La pista de ruta óptima [P] te muestra el camino más corto en tiempo real, pero limita la calificación máxima del nivel a 2 estrellas."
	},
	{
		"tag": "CONSEJO TÁCTICO",
		"text": "Asegurar un Nodo Dorado aporta una ventaja táctica importante y puede rescatar tu calificación al completar la misión."
	},
	{
		"tag": "DATO CURIOSO",
		"text": "Edsger Dijkstra ideó el algoritmo de camino más corto en unos 20 minutos mientras tomaba café en Ámsterdam en 1956, sin papel ni lápiz."
	},
	{
		"tag": "DATO CURIOSO",
		"text": "La teoría de grafos nació en 1736 cuando Leonhard Euler demostró que era imposible cruzar los siete puentes de Königsberg una sola vez."
	},
	{
		"tag": "DATO CURIOSO",
		"text": "El primer cortafuegos comercial de la historia apareció en 1988, el mismo año en que el gusano Morris afectó a cerca del 10% de Internet."
	},
]

const TIPS_HEIST: Array[Dictionary] = [
	{
		"tag": "CONSEJO · HEIST",
		"text": "Pasar por un nodo seguro reduce tu exposición en -10%. A veces conviene un desvío breve para evitar disparar una alerta."
	},
	{
		"tag": "CONSEJO · HEIST",
		"text": "El indicador superior muestra el objetivo de turnos y coste para lograr 3 estrellas. Revisa el coste de salto antes de moverte."
	},
]

const TIPS_HACKER: Array[Dictionary] = [
	{
		"tag": "CONSEJO · HACKER",
		"text": "Para lograr 3 estrellas en modo Hacker debes cumplir el objetivo de turnos y coste, y además terminar con el ruido por debajo del 60%."
	},
	{
		"tag": "CONSEJO · HACKER",
		"text": "El escaneo [X] te protege de las trampas señuelo y reduce a la mitad la exposición del nodo analizado."
	},
	{
		"tag": "CONSEJO · HACKER",
		"text": "Un nodo con Persist activo funciona como refugio seguro: no genera ruido al moverte hacia él y duplica el enfriamiento de ruido."
	},
]

const TIPS_DEFENDER: Array[Dictionary] = [
	{
		"tag": "CONSEJO · CYBERSECURITY",
		"text": "Dispones de un único Firewall permanente por misión. Resérvalo para sellar el cuello de botella principal de la red."
	},
	{
		"tag": "CONSEJO · CYBERSECURITY",
		"text": "El atacante sigue rutas predecibles incluso bajo niebla de guerra: observa los pesos del grafo para anticipar su próximo salto sin usar el radar."
	},
	{
		"tag": "DATO CURIOSO",
		"text": "El teorema de flujo máximo y corte mínimo (Edmonds-Karp) demuestra que aislar una red cuesta exactamente lo mismo que su capacidad máxima de tráfico."
	},
]

const TIPS_TUTORIALS: Array[Dictionary] = [
	{
		"tag": "ACADEMIA · CONTROLES",
		"text": "Puedes moverte con clic directo o usar [Tab] / flechas y confirmar con [Enter]. Presiona [R] en cualquier momento para reiniciar el módulo."
	},
	{
		"tag": "ACADEMIA · AYUDA",
		"text": "Presiona [G] para abrir el glosario de términos o [I] para revisar el índice de pasos del tutorial sin perder tu progreso."
	},
	{
		"tag": "ACADEMIA · RUTA ÓPTIMA",
		"text": "Durante el entrenamiento puedes probar [P] sin penalización para visualizar el camino más corto en la red."
	},
]

const TIPS_SECRET: Array[Dictionary] = [
	{
		"tag": "SECTOR 0 · NÚCLEO PRIMORDIAL",
		"text": "Las topologías de Sector 0 combinan reglas de intrusión, evasión y contención bajo el registro de convergencia original."
	},
	{
		"tag": "SECTOR 0 · SUBREDES ENCADENADAS",
		"text": "En misiones multifase, cada etapa enlaza directamente con la siguiente sin pantalla intermedia. Conserva tus recursos para la fase final."
	},
	{
		"tag": "SECTOR 0 · TRÍADA GÉNESIS",
		"text": "Cuando múltiples agentes actúan en paralelo, prioriza cuellos de botella compartidos y observa las pasarelas de salida antes de bloquear."
	},
]

var _pending_paths: Array[String] = []
var _loaded_resources: Dictionary = {}
var _music_path: String = ""
var _elapsed: float = 0.0
var _progress_visual: float = 0.0
var _all_loaded: bool = false
var _launching: bool = false
var _context_id: String = "heist"
var _min_display: float = MIN_DISPLAY_SECONDS
var _early_skip: float = EARLY_SKIP_SECONDS
var _accent_col: Color = BrandClass.ACCENT

var _title_lbl: Label
var _status_lbl: Label
var _pct_lbl: Label
var _tip_tag_lbl: Label
var _tip_body_lbl: Label
var _hint_lbl: Label
var _bar_fill: ColorRect
var _bar_bg: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_context_id = _resolve_loading_context()
	_min_display = 2.0 if _context_id == "tutorials" else MIN_DISPLAY_SECONDS
	_early_skip = 0.5 if _context_id == "tutorials" else EARLY_SKIP_SECONDS
	_accent_col = _resolve_mode_color()
	_build_ui()
	_queue_background_loads()


func _resolve_loading_context() -> String:
	var lk: String = SceneParams.level_key
	if SceneParams.tutorial_path != "" or lk.begins_with("tut") or lk.begins_with("tutorial"):
		return "tutorials"
	var loc: Dictionary = LevelRegistryClass.find_level(lk)
	var world_id: String = str(loc.get("world", "")).to_lower().strip_edges()
	if world_id == "secret" or lk.begins_with("sector_0") or lk == "secret_root":
		return "secret"
	if SceneParams.defender_mode:
		return "cybersecurity"
	if SceneParams.hacker_mode:
		return "hacker"
	if world_id != "":
		return world_id
	return "heist"


func _resolve_mode_color() -> Color:
	return BrandClass.get_world_color(_context_id)


func _pick_tip() -> Dictionary:
	var pool: Array[Dictionary] = []
	match _context_id:
		"tutorials":
			pool.append_array(TIPS_TUTORIALS)
		"secret":
			pool.append_array(TIPS_SECRET)
		"cybersecurity":
			pool.append_array(TIPS_GENERAL)
			pool.append_array(TIPS_DEFENDER)
		"hacker":
			pool.append_array(TIPS_GENERAL)
			pool.append_array(TIPS_HACKER)
		_:
			pool.append_array(TIPS_GENERAL)
			pool.append_array(TIPS_HEIST)
	var idx: int = int(Time.get_ticks_msec() / 17) % pool.size()
	return pool[idx]


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = BrandClass.get_world_bg_color(_context_id)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(680.0, 0.0)
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)

	var header := Label.new()
	match _context_id:
		"tutorials":
			header.text = "ACADEMIA VERTEX // MÓDULO DE ENTRENAMIENTO"
		"secret":
			header.text = "SECTOR 0 // CONVERGENCIA ROOT GENESIS"
		"cybersecurity":
			header.text = "OPERACIÓN BLUE TEAM // CIBERDEFENSA"
		"hacker":
			header.text = "OPERACIÓN RED TEAM // INFILTRACIÓN"
		_:
			header.text = "OPERACIÓN HEIST // RUTA CRÍTICA"
	header.add_theme_font_override("font", BrandClass.font_bold())
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", _accent_col)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.text = SceneParams.titulo_nivel if SceneParams.titulo_nivel != "" else "VERTEX // RED TÁCTICA"
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.add_theme_font_override("font", BrandClass.font_bold())
	_title_lbl.add_theme_font_size_override("font_size", 28)
	_title_lbl.add_theme_color_override("font_color", BrandClass.TEXT)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_title_lbl)

	# Barra de progreso minimalista (sin shaders ni draw_line por frame)
	var bar_holder := Control.new()
	bar_holder.custom_minimum_size = Vector2(680.0, 12.0)
	vbox.add_child(bar_holder)

	_bar_bg = ColorRect.new()
	_bar_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar_bg.color = BrandClass.PANEL_BORDER
	bar_holder.add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.position = Vector2.ZERO
	_bar_fill.size = Vector2(0.0, 12.0)
	_bar_fill.color = _accent_col
	bar_holder.add_child(_bar_fill)

	var status_row := HBoxContainer.new()
	vbox.add_child(status_row)

	_status_lbl = Label.new()
	if _context_id == "tutorials":
		_status_lbl.text = "Preparando entorno de simulación controlada..."
	elif _context_id == "secret":
		_status_lbl.text = "Estableciendo enlace con el núcleo primordial..."
	else:
		_status_lbl.text = "Cargando topología y recursos del nivel..."
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_override("font", BrandClass.font_regular())
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", BrandClass.TEXT_DIM)
	status_row.add_child(_status_lbl)

	_pct_lbl = Label.new()
	_pct_lbl.text = "0%"
	_pct_lbl.add_theme_font_override("font", BrandClass.font_bold())
	_pct_lbl.add_theme_font_size_override("font_size", 13)
	_pct_lbl.add_theme_color_override("font_color", _accent_col)
	status_row.add_child(_pct_lbl)

	# Tarjeta de consejo / dato curioso
	var tip_panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BrandClass.PANEL_SOLID
	style.border_color = BrandClass.with_alpha(_accent_col, 0.45)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	tip_panel.add_theme_stylebox_override("panel", style)
	vbox.add_child(tip_panel)

	var tip_box := VBoxContainer.new()
	tip_box.add_theme_constant_override("separation", 8)
	tip_panel.add_child(tip_box)

	var tip: Dictionary = _pick_tip()
	_tip_tag_lbl = Label.new()
	_tip_tag_lbl.text = str(tip["tag"])
	_tip_tag_lbl.add_theme_font_override("font", BrandClass.font_bold())
	_tip_tag_lbl.add_theme_font_size_override("font_size", 12)
	_tip_tag_lbl.add_theme_color_override("font_color", BrandClass.WARNING)
	tip_box.add_child(_tip_tag_lbl)

	_tip_body_lbl = Label.new()
	_tip_body_lbl.text = str(tip["text"])
	_tip_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_body_lbl.add_theme_font_override("font", BrandClass.font_regular())
	_tip_body_lbl.add_theme_font_size_override("font_size", 15)
	_tip_body_lbl.add_theme_color_override("font_color", BrandClass.TEXT)
	tip_box.add_child(_tip_body_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.text = ""
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_override("font", BrandClass.font_regular())
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", BrandClass.TEXT_DIM)
	vbox.add_child(_hint_lbl)


func _queue_background_loads() -> void:
	_pending_paths.clear()
	_loaded_resources.clear()

	# 1. Grafo (.tres) en hilo de fondo si el nivel usa archivo externo
	if SceneParams.graph_path != "" and ResourceLoader.exists(SceneParams.graph_path):
		_request_threaded(SceneParams.graph_path, "")

	# 2. Pista musical (.ogg) del mundo/nivel en hilo de fondo
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("get_level_music_path"):
		var loc: Dictionary = LevelRegistryClass.find_level(SceneParams.level_key)
		var world_id: String = "cybersecurity" if SceneParams.defender_mode else ("hacker" if SceneParams.hacker_mode else str(loc.get("world", "heist")))
		if world_id == "secret" or world_id == "tutorials":
			world_id = "cybersecurity" if SceneParams.defender_mode else ("hacker" if SceneParams.hacker_mode else "heist")
		var cfg: Dictionary = loc.get("config", {})
		var is_boss: bool = SceneParams.level_key.ends_with("n5") or SceneParams.level_key.ends_with("_5") \
			or int(loc.get("idx", -1)) == 4 or bool(cfg.get("is_boss", false)) or bool(cfg.get("is_golden_boss", false))
		_music_path = str(am.call("get_level_music_path", world_id, is_boss))
		if _music_path != "" and ResourceLoader.exists(_music_path):
			_request_threaded(_music_path, "AudioStream")

	# 3. Escena del nivel: cargar en el hilo principal tras pintar el primer frame
	# (evita bug de Godot 4 al compilar scripts con preloads anidados en worker thread)
	call_deferred("_preload_game_scene")


func _preload_game_scene() -> void:
	await get_tree().process_frame
	if not is_inside_tree() or _launching:
		return
	var packed: Resource = load(TARGET_GAME_SCENE)
	_loaded_resources[TARGET_GAME_SCENE] = packed


func _request_threaded(path: String, type_hint: String) -> void:
	if _pending_paths.has(path):
		return
	var err: Error = ResourceLoader.load_threaded_request(path, type_hint)
	if err == OK:
		_pending_paths.append(path)


func _input(event: InputEvent) -> void:
	if _launching or not _all_loaded or _elapsed < _early_skip:
		return
	if (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo) \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
		_finish_and_enter_level()


func _process(delta: float) -> void:
	if _launching:
		return
	_elapsed += delta

	var total: int = maxi(1, _pending_paths.size())
	var sum_prog: float = 0.0
	var done_count: int = 0

	for path in _pending_paths:
		if _loaded_resources.has(path):
			sum_prog += 1.0
			done_count += 1
			continue
		var prog_arr: Array = []
		var status: int = ResourceLoader.load_threaded_get_status(path, prog_arr)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var res: Resource = ResourceLoader.load_threaded_get(path)
			_loaded_resources[path] = res
			if path == _music_path and res is AudioStream:
				var am: Node = get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("cache_music_stream"):
					am.call("cache_music_stream", path, res)
			sum_prog += 1.0
			done_count += 1
		elif status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var p_val: float = float(prog_arr[0]) if not prog_arr.is_empty() else 0.5
			sum_prog += clampf(p_val, 0.0, 0.99)
		else:
			# Fallo o inválido: marcar como completado para no bloquear la carga
			_loaded_resources[path] = null
			sum_prog += 1.0
			done_count += 1

	var real_ratio: float = sum_prog / float(total)
	_all_loaded = (done_count >= _pending_paths.size()) and _loaded_resources.has(TARGET_GAME_SCENE)

	var time_ratio: float = clampf(_elapsed / _min_display, 0.0, 1.0)
	var target_visual: float = minf(real_ratio, time_ratio) if not _all_loaded else time_ratio
	_progress_visual = move_toward(_progress_visual, target_visual, delta * 2.5)
	_bar_fill.size.x = _bar_bg.size.x * _progress_visual
	_pct_lbl.text = "%d%%" % int(round(_progress_visual * 100.0))

	if _all_loaded:
		_status_lbl.text = "Recursos preparados. Iniciando enlace..."
		if _elapsed >= _early_skip:
			_hint_lbl.text = "Presiona cualquier tecla o haz clic para continuar"
		if _elapsed >= _min_display:
			_finish_and_enter_level()


func _finish_and_enter_level() -> void:
	if _launching:
		return
	_launching = true
	var packed := _loaded_resources.get(TARGET_GAME_SCENE, null) as PackedScene
	if packed != null:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(TARGET_GAME_SCENE)
