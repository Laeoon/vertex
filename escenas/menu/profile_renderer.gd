class_name ProfileRenderer extends RefCounted

## ProfileRenderer (fachada compatible)
## Delega el shell Drum-2.5D y primitivas compartidas en `ProfileBovedaShell`,
## y los helpers/tabs legacy de canvas en `ProfileLegacyTabs`.

const ProfileBovedaShellClass = preload("res://escenas/menu/profile_boveda_shell.gd")
const ProfileLegacyTabsClass = preload("res://escenas/menu/profile_legacy_tabs.gd")

static var _style_cache: Dictionary = {}

const TABS: Array[Dictionary] = ProfileBovedaShellClass.TABS

var _legacy: ProfileLegacyTabsClass = ProfileLegacyTabsClass.new()


static func get_rank_info(total_stars: int) -> Dictionary:
	return ProfileBovedaShellClass.get_rank_info(total_stars)


static func make_surface_style(bg_col: Color, border_col: Color = Color.TRANSPARENT, left_accent: Color = Color.TRANSPARENT, bottom_accent: Color = Color.TRANSPARENT, radius: int = 2) -> StyleBoxFlat:
	var cache_key: String = "%s|%s|%s|%s|%d" % [bg_col.to_html(), border_col.to_html(), left_accent.to_html(), bottom_accent.to_html(), radius]
	if _style_cache.has(cache_key):
		return _style_cache[cache_key] as StyleBoxFlat
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.border_width_bottom = 0
	sb.border_color = Color.TRANSPARENT

	if left_accent != Color.TRANSPARENT:
		sb.border_width_left = 3
		sb.border_color = left_accent
	elif bottom_accent != Color.TRANSPARENT:
		sb.border_width_bottom = 2
		sb.border_color = bottom_accent
	elif border_col != Color.TRANSPARENT:
		sb.border_width_left = 1
		sb.border_width_right = 1
		sb.border_width_top = 1
		sb.border_width_bottom = 1
		sb.border_color = border_col
	_style_cache[cache_key] = sb
	return sb



static func create_crt_overlay() -> ColorRect:
	return ProfileBovedaShellClass.create_crt_overlay()


static func draw_equalizer(canvas: CanvasItem, rect: Rect2, mags: PackedFloat32Array, is_playing: bool, pulse: float) -> void:
	ProfileBovedaShellClass.draw_equalizer(canvas, rect, mags, is_playing, pulse)


static func draw_cosmetics_maintenance(canvas: CanvasItem, rect: Rect2, font: Font, font_size: int, big_font_size: int, pulse: float) -> void:
	ProfileBovedaShellClass.draw_cosmetics_maintenance(canvas, rect, font, font_size, big_font_size, pulse)


static func compute_shell_hitboxes(rect: Rect2, drum_angle: float = 0.0) -> Array[Dictionary]:
	return ProfileBovedaShellClass.compute_shell_hitboxes(rect, drum_angle)


static func draw_boveda_shell(canvas: CanvasItem, rect: Rect2, font: Font, state: Dictionary) -> Array[Dictionary]:
	return ProfileBovedaShellClass.draw_boveda_shell(canvas, rect, font, state)


static func _draw_shell_panel(canvas: CanvasItem, r: Rect2, font: Font, title: String, accent: Color, bg: Color = Color("#0B1018")) -> void:
	ProfileBovedaShellClass.draw_shell_panel(canvas, r, font, title, accent, bg)


static func _draw_shell_pill(canvas: CanvasItem, r: Rect2, font: Font, label: String, active: bool, accent: Color) -> void:
	ProfileBovedaShellClass.draw_shell_pill(canvas, r, font, label, active, accent)


# ─── Delegación de rectángulos y draw() legacy ───────────────────────

func get_back_button_rect(vp: Vector2) -> Rect2:
	return _legacy.get_back_button_rect(vp)


func get_name_box_rect(vp: Vector2) -> Rect2:
	return _legacy.get_name_box_rect(vp)


func get_tab_rect(tab_idx: int, vp: Vector2) -> Rect2:
	return _legacy.get_tab_rect(tab_idx, vp)


func get_badge_cell_rect(idx: int, vp: Vector2) -> Rect2:
	return _legacy.get_badge_cell_rect(idx, vp)


func get_feature_badge_btn_rect(vp: Vector2) -> Rect2:
	return _legacy.get_feature_badge_btn_rect(vp)


func get_enc_file_rect(idx: int, vp: Vector2) -> Rect2:
	return _legacy.get_enc_file_rect(idx, vp)


func get_enc_reset_btn_rect(vp: Vector2) -> Rect2:
	return _legacy.get_enc_reset_btn_rect(vp)


func get_hex_row_rect(hr_idx: int, vp: Vector2) -> Rect2:
	return _legacy.get_hex_row_rect(hr_idx, vp)


func get_cli_course_rect(idx: int, vp: Vector2) -> Rect2:
	return _legacy.get_cli_course_rect(idx, vp)


func get_cli_cmd_ref_rect(idx: int, vp: Vector2) -> Rect2:
	return _legacy.get_cli_cmd_ref_rect(idx, vp)


func get_cli_input_rect(vp: Vector2) -> Rect2:
	return _legacy.get_cli_input_rect(vp)


func get_cli_exec_btn_rect(vp: Vector2) -> Rect2:
	return _legacy.get_cli_exec_btn_rect(vp)


func get_music_filter_rect(idx: int, vp: Vector2) -> Rect2:
	return _legacy.get_music_filter_rect(idx, vp)


func get_music_row_rect(vis_idx: int, vp: Vector2) -> Rect2:
	return _legacy.get_music_row_rect(vis_idx, vp)


func get_music_pin_menu_rect(vp: Vector2) -> Rect2:
	return _legacy.get_music_pin_menu_rect(vp)


func get_music_pin_game_rect(vp: Vector2) -> Rect2:
	return _legacy.get_music_pin_game_rect(vp)


func draw(
	canvas: CanvasItem,
	vp: Vector2,
	font: Font,
	font_size: int,
	big_font_size: int,
	pulse: float,
	player_name: String,
	editing_name: bool,
	cursor_pos: int,
	cursor_visible: bool,
	stats: Dictionary,
	world_progress: Dictionary,
	active_tab_idx: int,
	hovered_tab_idx: int,
	hovered_back: bool,
	hovered_name_box: bool,
	progress: Dictionary,
	selected_badge_idx: int,
	featured_badge_title: String,
	selected_enc_idx: int,
	enc_unlocked: Dictionary,
	enc_attempts: int,
	enc_console_lines: Array,
	enc_input_text: String,
	removed_duds: Array,
	active_cli_course: int,
	cli_course_step: int,
	cli_output_lines: Array,
	cli_input_text: String,
	editing_cli: bool,
	music_filter_idx: int,
	music_scroll_offset: int,
	selected_music_idx: int,
	pinned_menu_track: String,
	pinned_game_track: String
) -> void:
	_legacy.draw(
		canvas, vp, font, font_size, big_font_size, pulse,
		player_name, editing_name, cursor_pos, cursor_visible,
		stats, world_progress, active_tab_idx, hovered_tab_idx,
		hovered_back, hovered_name_box, progress, selected_badge_idx,
		featured_badge_title, selected_enc_idx, enc_unlocked, enc_attempts,
		enc_console_lines, enc_input_text, removed_duds, active_cli_course,
		cli_course_step, cli_output_lines, cli_input_text, editing_cli,
		music_filter_idx, music_scroll_offset, selected_music_idx,
		pinned_menu_track, pinned_game_track
	)
