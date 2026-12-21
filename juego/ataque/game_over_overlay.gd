class_name GameOverOverlay
extends Control

## Capa 2b — Pantalla COMPLETA de fin de partida.
##
## Reemplaza al panel dibujado por GameRenderer (draw_game_over /
## draw_defender_game_over): ahora TODO el contenido vive acá, dibujado por
## código con _draw + _process (fondo animado procedural) + nodos de UI
## (título grande, mensaje_estado, estrellas ★★★ y fila de botones).
##
## Mantiene las 4 señales y la matriz de visibilidad de [N] de la capa 2:
##   [N] sólo con victoria Y nivel siguiente disponible (has_next false en
##   tutoriales/level_key desconocido). El teclado entra por InputHandler;
##   el mouse por acá — ambos caen en los mismos handlers de juego_ataque.gd.
##
## Fondos:
##   · Victoria → "terminal hacker": lluvia de glifos cayendo + scanlines.
##   · Derrota  → "capturado": viñeta roja que se cierra + franjas de peligro.

signal retry_pressed
signal next_pressed
signal select_pressed
signal menu_pressed

const BrandClass = preload("res://juego/ui/brand.gd")

const BTN_GAP := 12.0
const BTN_CONTENT_MARGIN := 14.0
## Botones debajo del título/mensaje/estrellas (centro vertical del viewport).
const ROW_OFFSET_Y := 140.0

const FADE_DURATION := 0.45
const TITLE_SHAKE_DURATION := 0.6

## Lluvia de glifos (victoria): caracteres del "terminal hacker".
const GLYPHS := "01<>/\\[]{}#@*=+-|%$&ß§∆ƒ¬↑↓→←°"
## Semilla fija → fondo determinístico entre runs (no parpadea distinto).
const RAIN_SEED := 0x5EED
const RAIN_COLUMNS := 36
const RAIN_CELL := 22.0
const SCANLINE_STEP := 6
const REDRAW_INTERVAL := 1.0 / 30.0

var retry_button: Button
var next_button: Button
var select_button: Button
var menu_button: Button

var _panel: PanelContainer
var _card_panel: PanelContainer
var _card_accent_bar: ColorRect
var _row: HBoxContainer
var _panel_style_win: StyleBoxFlat
var _panel_style_lose: StyleBoxFlat
var _card_style_win: StyleBoxFlat
var _card_style_lose: StyleBoxFlat

var _eyebrow_label: Label
var _title_label: Label
var _rank_badge_panel: PanelContainer
var _rank_badge_label: Label
var _message_label: Label
var _stars_label: Label
var _breakdown_panel: PanelContainer
var _breakdown_label: Label
var _debrief_label: Label

var _theme_color: Color = BrandClass.SUCCESS
var _mode_id: String = "heist"
var _target_stars: int = 0
var _last_revealed_stars: int = -1

## Estado del fondo (flag win/lose) — los tests lo leen sin mirar píxeles.
var _is_win: bool = false
var _is_lose: bool = false

## Lluvia de glifos (victoria): una cadena por columna + velocidad + y actual.
var _rain_cols: PackedStringArray = []
var _rain_speed: PackedFloat32Array = []
var _rain_y: PackedFloat32Array = []

## Tiempo de entrada para el fade y el temblor del título.
var _shown_time_ms: int = 0
var _tween: Tween
var _redraw_accum: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


## Muestra el overlay a pantalla completa con fade de entrada.
##   game_won   — victoria (fondo hacker) o derrota (fondo captura).
##   has_next   — muestra [N] Siguiente.
##   defender   — sólo discrimina el modo en el log (matriz idéntica).
##   mensaje    — texto bajo el título (mensaje_estado del frame).
##   stars      — 0..3 estrellas (solo se dibujan en victoria).
##
## TODO(AudioManager): enganche futuro de música según resultado — pista de
## victoria (ambient hacker ascendente) vs derrota (tensión/captura). Hoy no
## hay audio; este comentario marca el punto exacto de integración.
func show_overlay(
	game_won: bool,
	has_next: bool,
	defender: bool,
	mensaje: String = "",
	stars: int = 0,
	breakdown_text: String = ""
) -> void:
	_is_win = game_won
	_is_lose = not game_won
	_shown_time_ms = Time.get_ticks_msec()
	_target_stars = clampi(stars, 0, 3)
	_last_revealed_stars = -1
	_mode_id = "defender" if defender else "heist"
	_theme_color = _resolve_mode_color(_mode_id, game_won)

	next_button.visible = game_won and has_next
	_panel.add_theme_stylebox_override(
		"panel", _panel_style_win if game_won else _panel_style_lose
	)
	_card_panel.add_theme_stylebox_override(
		"panel", _make_card_style(_theme_color)
	)
	_card_accent_bar.color = _theme_color
	_apply_button_emphasis(game_won, has_next)
	_wire_focus_neighbors()

	_apply_title(game_won, defender)
	var clean_msg: String = mensaje.replace("★★★", "").replace("★★☆", "").replace("★☆☆", "").replace("☆☆☆", "").strip_edges()
	_message_label.text = clean_msg
	_message_label.visible = clean_msg != ""
	if game_won:
		_update_stars_text(_target_stars)
		_stars_label.visible = true
		_update_rank_badge(_target_stars)
		_rank_badge_panel.visible = true
		_breakdown_label.text = breakdown_text
		_breakdown_panel.visible = breakdown_text != ""
		_debrief_label.text = _resolve_debrief_quote(_mode_id, _target_stars, true)
		_debrief_label.visible = true
	else:
		_stars_label.visible = false
		_rank_badge_panel.visible = false
		_breakdown_panel.visible = false
		_debrief_label.text = _resolve_debrief_quote(_mode_id, 0, false)
		_debrief_label.visible = true

	# Fade de entrada sobre modulate:a (0 → 1).
	modulate.a = 0.0
	visible = true
	_layout_content()
	call_deferred("_layout_content")
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_DURATION)

	queue_redraw()
	if game_won and has_next and next_button.visible:
		next_button.grab_focus()
	else:
		retry_button.grab_focus()
	GameLogger.info(
		"GameOverOverlay",
		"game over: %s%s" % ["victoria" if game_won else "derrota", " (defensor)" if defender else ""]
	)


func hide_overlay() -> void:
	visible = false
	_is_win = false
	_is_lose = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	if _is_win:
		for i in RAIN_COLUMNS:
			_rain_y[i] += _rain_speed[i] * 60.0 * delta
		var elapsed: float = (Time.get_ticks_msec() - _shown_time_ms) / 1000.0
		var revealed: int = _target_stars if elapsed >= 0.55 else mini(_target_stars, int(floor(elapsed / 0.16)) + 1)
		if revealed != _last_revealed_stars:
			_last_revealed_stars = revealed
			_update_stars_text(revealed)
	_redraw_accum += delta
	if _redraw_accum >= REDRAW_INTERVAL:
		_redraw_accum = 0.0
		queue_redraw()


func _draw() -> void:
	if _is_win:
		_draw_win_background()
	elif _is_lose:
		_draw_lose_background()
	if _card_panel != null and visible:
		_draw_card_brackets()


# ─── Fondos procedurales ────────────────────────────────────────────

## FONDO VICTORIA — "terminal hacker": lluvia de glifos + scanlines.
func _draw_win_background() -> void:
	var vp: Vector2 = get_viewport_rect().size

	# Fondo base: BG con alpha bajo para que la lluvia respire.
	var vp_center: Vector2 = vp * 0.5
	var elapsed: float = (Time.get_ticks_msec() - _shown_time_ms) / 1000.0
	draw_rect(Rect2(Vector2.ZERO, vp), BrandClass.with_alpha(BrandClass.BG, 0.92))

	# Anillos de radar concéntricos pulsantes detrás de la tarjeta.
	for ring_i in range(3):
		var pulse_r: float = 190.0 + float(ring_i) * 95.0 + sin(elapsed * 1.4 + float(ring_i) * 0.9) * 10.0
		var ring_a: float = 0.11 - float(ring_i) * 0.028
		draw_arc(vp_center, pulse_r, 0.0, TAU, 72, BrandClass.with_alpha(_theme_color, ring_a), 1.2)

	# Lluvia de glifos: columnas fijas, cada una con su velocidad y offset.
	var col_w: float = vp.x / float(RAIN_COLUMNS)
	var rain_font: Font = BrandClass.font_regular()
	for i in RAIN_COLUMNS:
		var x: float = i * col_w
		var y: float = _rain_y[i]
		# Wrap vertical: cuando la columna sale del viewport, reinicia arriba.
		while y > vp.y + RAIN_CELL:
			y -= vp.y + RAIN_CELL * 2.0
			_rain_y[i] = y
		var col_str: String = _rain_cols[i]
		for ch_idx in col_str.length():
			var gy: float = y - float(ch_idx) * RAIN_CELL
			if gy < -RAIN_CELL or gy > vp.y:
				continue
			# El "head" del trailing es más brillante; atenuado para no competir con la tarjeta central.
			var head_alpha: float = 1.0 if ch_idx == 0 else maxf(0.0, 1.0 - float(ch_idx) * 0.18)
			var c: Color = BrandClass.with_alpha(_theme_color, head_alpha * 0.24)
			draw_string(
				rain_font,
				Vector2(x + 2.0, gy),
				col_str[ch_idx],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c
			)

	# Scanlines sutiles (bandas horizontales tenues).
	for sy in range(0, int(vp.y), SCANLINE_STEP):
		draw_rect(
			Rect2(0, sy, vp.x, 1),
			BrandClass.with_alpha(_theme_color, 0.035),
			true
		)


func _draw_card_brackets() -> void:
	var r: Rect2 = Rect2(_card_panel.position, _card_panel.size).grow(8.0)
	var arm: float = 20.0
	var b_col: Color = BrandClass.with_alpha(_theme_color, 0.90)
	# Superior izquierda ┌
	draw_line(r.position, r.position + Vector2(arm, 0.0), b_col, 2.0)
	draw_line(r.position, r.position + Vector2(0.0, arm), b_col, 2.0)
	# Superior derecha ┐
	var tr := Vector2(r.end.x, r.position.y)
	draw_line(tr, tr + Vector2(-arm, 0.0), b_col, 2.0)
	draw_line(tr, tr + Vector2(0.0, arm), b_col, 2.0)
	# Inferior izquierda └
	var bl := Vector2(r.position.x, r.end.y)
	draw_line(bl, bl + Vector2(arm, 0.0), b_col, 2.0)
	draw_line(bl, bl + Vector2(0.0, -arm), b_col, 2.0)
	# Inferior derecha ┘
	draw_line(r.end, r.end + Vector2(-arm, 0.0), b_col, 2.0)
	draw_line(r.end, r.end + Vector2(0.0, -arm), b_col, 2.0)


## FONDO DERROTA — "capturado": viñeta roja que se cierra + franjas de peligro.
func _draw_lose_background() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var elapsed: float = (Time.get_ticks_msec() - _shown_time_ms) / 1000.0

	# Fondo base oscuro-rojizo.
	draw_rect(Rect2(Vector2.ZERO, vp), BrandClass.with_alpha(BrandClass.BG, 0.94))

	# Viñeta roja que se cierra: alpha creciente desde los bordes hacia el centro.
	# Rects concéntricos con alpha decreciente hacia afuera.
	var close_t: float = clampf(elapsed / 1.2, 0.0, 1.0)
	var max_alpha: float = 0.55 * close_t
	var steps: int = 8
	for s in range(steps):
		var t: float = float(s) / float(steps)
		var inset: float = t * minf(vp.x, vp.y) * 0.5
		var a: float = max_alpha * (1.0 - t)
		draw_rect(
			Rect2(inset, inset, vp.x - inset * 2.0, vp.y - inset * 2.0),
			BrandClass.with_alpha(BrandClass.DANGER, a * 0.5),
			true
		)

	# Franjas de peligro diagonales (arriba y abajo) — WARNING/DANGER.
	var stripe_h: float = 28.0
	var pulse: float = 0.5 + sin(elapsed * 2.0) * 0.3
	_draw_danger_stripes(vp, stripe_h, true, pulse)
	_draw_danger_stripes(vp, stripe_h, false, pulse)

	# Pulso lento de brillo sobre todo el viewport.
	var glow: float = 0.05 + sin(elapsed * 1.5) * 0.03
	draw_rect(
		Rect2(Vector2.ZERO, vp),
		BrandClass.with_alpha(BrandClass.DANGER, glow),
		true
	)


func _draw_danger_stripes(vp: Vector2, h: float, top: bool, pulse: float) -> void:
	# Bandas diagonales alternando WARNING/DANGER (estilo "cinta de peligro").
	var y0: float = 0.0 if top else vp.y - h
	var stripe_w: float = 24.0
	var col_a: Color = BrandClass.with_alpha(BrandClass.WARNING, 0.25 * pulse + 0.1)
	var col_b: Color = BrandClass.with_alpha(BrandClass.DANGER, 0.25 * pulse + 0.1)
	var x: float = -h
	var i: int = 0
	while x < vp.x + h:
		var pts := PackedVector2Array()
		if top:
			pts.append(Vector2(x, y0))
			pts.append(Vector2(x + stripe_w, y0))
			pts.append(Vector2(x + stripe_w + h, y0 + h))
			pts.append(Vector2(x + h, y0 + h))
		else:
			pts.append(Vector2(x, y0 + h))
			pts.append(Vector2(x + stripe_w, y0 + h))
			pts.append(Vector2(x + stripe_w + h, y0))
			pts.append(Vector2(x + h, y0))
		draw_colored_polygon(pts, col_a if i % 2 == 0 else col_b)
		x += stripe_w * 2.0
		i += 1


# ─── Build de nodos de UI ────────────────────────────────────────────

func _build() -> void:
	_panel_style_win = StyleBoxFlat.new()
	_panel_style_win.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_panel_style_lose = StyleBoxFlat.new()
	_panel_style_lose.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_card_style_win = _make_card_style(BrandClass.SUCCESS)
	_card_style_lose = _make_card_style(BrandClass.DANGER)

	_card_panel = PanelContainer.new()
	_card_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_card_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_card_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card_panel.clip_contents = true
	_card_panel.add_theme_stylebox_override("panel", _card_style_lose)
	_card_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_card_panel)

	var card_vbox := VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 8)
	card_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_panel.add_child(card_vbox)

	_card_accent_bar = ColorRect.new()
	_card_accent_bar.custom_minimum_size = Vector2(0.0, 3.0)
	_card_accent_bar.color = BrandClass.SUCCESS
	_card_accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_vbox.add_child(_card_accent_bar)

	var content_margin := MarginContainer.new()
	content_margin.add_theme_constant_override("margin_left", 30)
	content_margin.add_theme_constant_override("margin_right", 30)
	content_margin.add_theme_constant_override("margin_top", 18)
	content_margin.add_theme_constant_override("margin_bottom", 20)
	card_vbox.add_child(content_margin)

	var content_vbox := VBoxContainer.new()
	content_vbox.add_theme_constant_override("separation", 10)
	content_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	content_margin.add_child(content_vbox)

	_eyebrow_label = Label.new()
	_eyebrow_label.add_theme_font_override("font", BrandClass.font_bold())
	_eyebrow_label.add_theme_font_size_override("font_size", 12)
	_eyebrow_label.add_theme_color_override("font_color", BrandClass.TEXT_DIM)
	_eyebrow_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_eyebrow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_vbox.add_child(_eyebrow_label)

	# Título grande.
	_title_label = Label.new()
	_title_label.add_theme_font_override("font", BrandClass.font_bold())
	_title_label.add_theme_font_size_override("font_size", 40)
	_title_label.add_theme_color_override("font_color", BrandClass.SUCCESS)
	_title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	_title_label.add_theme_constant_override("shadow_offset_x", 2)
	_title_label.add_theme_constant_override("shadow_offset_y", 2)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_vbox.add_child(_title_label)

	# Badge de rango táctico (S / A / B).
	var badge_center := CenterContainer.new()
	badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_vbox.add_child(badge_center)

	_rank_badge_panel = PanelContainer.new()
	_rank_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_badge_panel.visible = false
	badge_center.add_child(_rank_badge_panel)

	_rank_badge_label = Label.new()
	_rank_badge_label.add_theme_font_override("font", BrandClass.font_bold())
	_rank_badge_label.add_theme_font_size_override("font_size", 12)
	_rank_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_badge_panel.add_child(_rank_badge_label)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0.0, 1.0)
	divider.color = BrandClass.with_alpha(BrandClass.PANEL_BORDER, 0.9)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_vbox.add_child(divider)

	# Mensaje de estado.
	_message_label = Label.new()
	_message_label.add_theme_font_override("font", BrandClass.font_regular())
	_message_label.add_theme_font_size_override("font_size", 14)
	_message_label.add_theme_color_override("font_color", BrandClass.TEXT)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.custom_minimum_size = Vector2(540.0, 0.0)
	_message_label.size = Vector2(540.0, 0.0)
	_message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_vbox.add_child(_message_label)

	# Estrellas ★★★.
	_stars_label = Label.new()
	_stars_label.add_theme_font_override("font", BrandClass.font_bold())
	_stars_label.add_theme_font_size_override("font_size", 38)
	_stars_label.add_theme_color_override("font_color", BrandClass.WARNING)
	_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stars_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_vbox.add_child(_stars_label)

	# Desglose de criterios de estrellas dentro de banda tenue.
	_breakdown_panel = PanelContainer.new()
	var bd_style := StyleBoxFlat.new()
	bd_style.bg_color = Color(0.04, 0.06, 0.11, 0.85)
	bd_style.border_color = BrandClass.with_alpha(BrandClass.PANEL_BORDER, 0.75)
	bd_style.set_border_width_all(1)
	bd_style.set_corner_radius_all(3)
	bd_style.content_margin_left = 14.0
	bd_style.content_margin_right = 14.0
	bd_style.content_margin_top = 7.0
	bd_style.content_margin_bottom = 7.0
	_breakdown_panel.add_theme_stylebox_override("panel", bd_style)
	_breakdown_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_breakdown_panel.visible = false
	content_vbox.add_child(_breakdown_panel)

	_breakdown_label = Label.new()
	_breakdown_label.add_theme_font_override("font", BrandClass.font_regular())
	_breakdown_label.add_theme_font_size_override("font_size", 12)
	_breakdown_label.add_theme_color_override("font_color", BrandClass.TEXT_DIM)
	_breakdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_breakdown_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_breakdown_label.custom_minimum_size = Vector2(540.0, 0.0)
	_breakdown_label.size = Vector2(540.0, 0.0)
	_breakdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_breakdown_panel.add_child(_breakdown_label)

	# Línea breve de debrief del operador.
	_debrief_label = Label.new()
	_debrief_label.add_theme_font_override("font", BrandClass.font_regular())
	_debrief_label.add_theme_font_size_override("font_size", 12)
	_debrief_label.add_theme_color_override("font_color", BrandClass.TEXT_DIM)
	_debrief_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_debrief_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_debrief_label.custom_minimum_size = Vector2(540.0, 0.0)
	_debrief_label.size = Vector2(540.0, 0.0)
	_debrief_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debrief_label.visible = false
	content_vbox.add_child(_debrief_label)

	var btn_spacer := Control.new()
	btn_spacer.custom_minimum_size = Vector2(0.0, 6.0)
	btn_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_vbox.add_child(btn_spacer)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _panel_style_lose)
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	content_vbox.add_child(_panel)

	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", BTN_GAP)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(_row)

	retry_button = _make_button("[R] Reintentar", retry_pressed)
	next_button = _make_button("[N] Siguiente", next_pressed)
	select_button = _make_button("[L] Niveles", select_pressed)
	menu_button = _make_button("[Q] Menú", menu_pressed)
	_row.add_child(retry_button)
	_row.add_child(next_button)
	_row.add_child(select_button)
	_row.add_child(menu_button)
	_wire_focus_neighbors()

	_init_rain()
	resized.connect(_layout_content)


func _init_rain() -> void:
	_rain_cols = PackedStringArray()
	_rain_cols.resize(RAIN_COLUMNS)
	_rain_speed = PackedFloat32Array()
	_rain_speed.resize(RAIN_COLUMNS)
	_rain_y = PackedFloat32Array()
	_rain_y.resize(RAIN_COLUMNS)
	var rng := RandomNumberGenerator.new()
	rng.seed = RAIN_SEED
	var vp_h: float = vp_fallback_y()
	for i in RAIN_COLUMNS:
		var length: int = rng.randi_range(8, 22)
		var s: String = ""
		for _j in length:
			s += GLYPHS[rng.randi_range(0, GLYPHS.length() - 1)]
		_rain_cols[i] = s
		_rain_speed[i] = rng.randf_range(0.6, 2.2)
		_rain_y[i] = rng.randf_range(-vp_h, 0.0)


func vp_fallback_y() -> float:
	if is_inside_tree():
		return get_viewport_rect().size.y
	return 720.0


func _apply_title(game_won: bool, defender: bool) -> void:
	if not game_won:
		_eyebrow_label.text = "// INTRUSIÓN DETECTADA"
		_eyebrow_label.add_theme_color_override("font_color", BrandClass.DANGER)
		_title_label.text = "CAPTURADO"
		_title_label.add_theme_color_override("font_color", BrandClass.DANGER)
		return
	if defender:
		_eyebrow_label.text = "// PERÍMETRO ASEGURADO"
		_eyebrow_label.add_theme_color_override("font_color", BrandClass.WORLD_CYBER)
		_title_label.text = "VICTORIA DEFENSIVA"
		_title_label.add_theme_color_override("font_color", BrandClass.SUCCESS)
	else:
		_eyebrow_label.text = "// OPERACIÓN COMPLETADA"
		_eyebrow_label.add_theme_color_override("font_color", BrandClass.SUCCESS)
		_title_label.text = "VICTORIA"
		_title_label.add_theme_color_override("font_color", BrandClass.SUCCESS)


## Marca el título como "TUTORIAL COMPLETADO" (lo llama juego_ataque cuando
## es_tutorial es verdadero, ya que el overlay no conoce level_key).
func set_tutorial_title() -> void:
	_eyebrow_label.text = "// MÓDULO SUPERADO"
	_eyebrow_label.add_theme_color_override("font_color", BrandClass.WORLD_TUTORIALS)
	_title_label.text = "TUTORIAL COMPLETADO"
	_title_label.add_theme_color_override("font_color", BrandClass.ACCENT)
	_theme_color = BrandClass.WORLD_TUTORIALS
	_card_accent_bar.color = BrandClass.WORLD_TUTORIALS
	_card_panel.add_theme_stylebox_override("panel", _make_card_style(BrandClass.WORLD_TUTORIALS))
	_debrief_label.text = _resolve_debrief_quote("tutorial", _target_stars, true)
	queue_redraw()


## Configura la identidad visual por modo (heist/hacker/defender/tutorial).
func set_mode_theme(mode_id: String, stars: int, game_won: bool) -> void:
	_mode_id = mode_id
	_target_stars = clampi(stars, 0, 3)
	_theme_color = _resolve_mode_color(mode_id, game_won)
	_card_accent_bar.color = _theme_color
	_card_panel.add_theme_stylebox_override("panel", _make_card_style(_theme_color))
	if game_won:
		_eyebrow_label.add_theme_color_override("font_color", _theme_color)
		_update_rank_badge(_target_stars)
		_rank_badge_panel.visible = true
	else:
		_rank_badge_panel.visible = false
	_debrief_label.text = _resolve_debrief_quote(mode_id, _target_stars, game_won)
	_debrief_label.visible = true
	_apply_button_emphasis(game_won, next_button.visible)
	queue_redraw()


func _resolve_mode_color(mode_id: String, game_won: bool) -> Color:
	if not game_won:
		return BrandClass.DANGER
	match mode_id:
		"hacker":
			return BrandClass.WORLD_HACKER
		"defender":
			return BrandClass.WORLD_CYBER
		"tutorial":
			return BrandClass.WORLD_TUTORIALS
		_:
			return BrandClass.SUCCESS


func _update_stars_text(count: int) -> void:
	var star_text: String = ""
	for i in range(3):
		star_text += "★ " if i < count else "☆ "
	_stars_label.text = star_text.strip_edges()


func _update_rank_badge(stars: int) -> void:
	var rank_text := "RANGO B · OPERATIVO"
	var badge_col := BrandClass.TEXT_DIM
	if stars >= 3:
		rank_text = "RANGO S · FANTASMA"
		badge_col = BrandClass.WARNING
	elif stars == 2:
		rank_text = "RANGO A · PRECISO"
		badge_col = _theme_color
	_rank_badge_label.text = rank_text
	_rank_badge_label.add_theme_color_override("font_color", badge_col)
	var style := StyleBoxFlat.new()
	style.bg_color = BrandClass.with_alpha(badge_col, 0.14)
	style.border_color = BrandClass.with_alpha(badge_col, 0.80)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	_rank_badge_panel.add_theme_stylebox_override("panel", style)


func _resolve_debrief_quote(mode_id: String, stars: int, game_won: bool) -> String:
	if not game_won:
		return "EXFIL // \"Enlace cortado. Ajusta la ruta y vuelve a intentarlo.\""
	match mode_id:
		"hacker":
			return "NOX // \"Intrusión limpia. Sin huellas en el registro.\"" if stars >= 3 else "NOX // \"Objetivo extraído. Reduce el ruido en el siguiente salto.\""
		"defender":
			return "AEON // \"Perímetro asegurado con telemetría intacta.\"" if stars >= 3 else "AEON // \"Amenaza contenida. Optimiza tus bloqueos y radar.\""
		"tutorial":
			return "SISTEMA // \"Protocolo asimilado. Listo para operaciones reales.\""
		_:
			return "VEX // \"Extracción ejecutada en par. Ni un segundo de sobra.\"" if stars >= 3 else "VEX // \"Objetivo asegurado. Hay margen para recortar turnos.\""


func _layout_content() -> void:
	if not is_inside_tree() or _card_panel == null:
		return
	var vp: Vector2 = get_viewport_rect().size
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = vp
	var card_w: float = clampf(vp.x * 0.52, 540.0, 640.0)
	var inner_w: float = maxf(240.0, card_w - 60.0)
	var bd_w: float = maxf(200.0, inner_w - 28.0)
	_message_label.custom_minimum_size = Vector2(inner_w, 0.0)
	_message_label.size = Vector2(inner_w, 0.0)
	_breakdown_label.custom_minimum_size = Vector2(bd_w, 0.0)
	_breakdown_label.size = Vector2(bd_w, 0.0)
	_debrief_label.custom_minimum_size = Vector2(inner_w, 0.0)
	_debrief_label.size = Vector2(inner_w, 0.0)
	_card_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_card_panel.custom_minimum_size = Vector2(card_w, 0.0)
	var natural_h: float = _card_panel.get_combined_minimum_size().y
	var max_h: float = minf(440.0, maxf(280.0, vp.y - 96.0))
	var card_h: float = clampf(natural_h, 280.0, max_h)
	_card_panel.size = Vector2(card_w, card_h)
	_card_panel.position = Vector2((vp.x - card_w) * 0.5, (vp.y - card_h) * 0.5)

	if _is_lose:
		var elapsed: float = (Time.get_ticks_msec() - _shown_time_ms) / 1000.0
		if elapsed < TITLE_SHAKE_DURATION:
			var shake: float = sin(elapsed * 30.0) * 4.0 * (1.0 - elapsed / TITLE_SHAKE_DURATION)
			_card_panel.position.x += shake


func _make_button(label: String, relay: Signal) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_override("font", BrandClass.font_regular())
	btn.add_theme_font_size_override("font_size", ThemeDB.fallback_font_size)
	btn.add_theme_color_override("font_color", BrandClass.TEXT)
	btn.add_theme_color_override("font_hover_color", BrandClass.ACCENT)
	btn.add_theme_color_override("font_focus_color", BrandClass.ACCENT)
	btn.add_theme_color_override("font_pressed_color", BrandClass.TEXT)
	btn.add_theme_stylebox_override("normal", _make_btn_style(BrandClass.accent_dim(0.45), Color(0.05, 0.06, 0.10, 0.92)))
	btn.add_theme_stylebox_override("hover", _make_btn_style(BrandClass.ACCENT, Color(0.08, 0.10, 0.16, 0.95)))
	btn.add_theme_stylebox_override("pressed", _make_btn_style(BrandClass.ACCENT, Color(0.10, 0.13, 0.20, 0.97)))
	btn.add_theme_stylebox_override("focus", _make_focus_style())
	btn.pressed.connect(func(): relay.emit())
	return btn


func _apply_button_emphasis(game_won: bool, has_next: bool) -> void:
	var primary_btn: Button = next_button if (game_won and has_next) else retry_button
	var primary_col: Color = BrandClass.SUCCESS if game_won else BrandClass.DANGER
	for b: Button in [retry_button, next_button, select_button, menu_button]:
		if b == primary_btn:
			b.add_theme_stylebox_override("normal", _make_btn_style(primary_col, BrandClass.with_alpha(primary_col, 0.16)))
			b.add_theme_color_override("font_color", BrandClass.TEXT)
		else:
			b.add_theme_stylebox_override("normal", _make_btn_style(BrandClass.accent_dim(0.45), Color(0.05, 0.06, 0.10, 0.92)))
			b.add_theme_color_override("font_color", BrandClass.TEXT_DIM)


## Flechas (y Tab) navegan únicamente los botones visibles.
func _wire_focus_neighbors() -> void:
	var btns: Array[Button] = []
	for b: Button in [retry_button, next_button, select_button, menu_button]:
		if b != null and b.visible:
			btns.append(b)
	if btns.is_empty():
		return
	for i in btns.size():
		var prev: Button = btns[wrapi(i - 1, 0, btns.size())]
		var next: Button = btns[wrapi(i + 1, 0, btns.size())]
		btns[i].focus_neighbor_left = btns[i].get_path_to(prev)
		btns[i].focus_neighbor_top = btns[i].get_path_to(prev)
		btns[i].focus_neighbor_right = btns[i].get_path_to(next)
		btns[i].focus_neighbor_bottom = btns[i].get_path_to(next)
		btns[i].focus_next = btns[i].get_path_to(next)
		btns[i].focus_previous = btns[i].get_path_to(prev)


func _make_card_style(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BrandClass.with_alpha(BrandClass.PANEL_SOLID, 0.96)
	style.border_color = BrandClass.with_alpha(border, 0.65)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 0.0
	style.content_margin_right = 0.0
	style.content_margin_top = 0.0
	style.content_margin_bottom = 0.0
	return style


func _make_panel_style(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BrandClass.PANEL_SOLID
	style.border_color = BrandClass.with_alpha(border, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = BTN_GAP
	style.content_margin_right = BTN_GAP
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style


func _make_btn_style(border: Color, bg: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = BTN_CONTENT_MARGIN
	style.content_margin_right = BTN_CONTENT_MARGIN
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style


func _make_focus_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = BrandClass.ACCENT
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	return style
