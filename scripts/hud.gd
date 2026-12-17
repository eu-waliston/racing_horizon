extends CanvasLayer

class MiniMap extends Control:
	var route: Array[Vector3] = []
	var player_position := Vector3.ZERO
	var rival_positions: Array[Vector3] = []

	func set_route(points: Array[Vector3]) -> void:
		route = points.duplicate()
		queue_redraw()

	func set_markers(player: Vector3, rivals: Array[Vector3]) -> void:
		player_position = player
		rival_positions = rivals.duplicate()
		queue_redraw()

	func _map_position(world_position: Vector3) -> Vector2:
		if route.is_empty():
			return size * 0.5
		var min_x := route[0].x
		var max_x := route[0].x
		var min_z := route[0].z
		var max_z := route[0].z
		for point in route:
			min_x = minf(min_x, point.x)
			max_x = maxf(max_x, point.x)
			min_z = minf(min_z, point.z)
			max_z = maxf(max_z, point.z)
		var span_x := maxf(max_x - min_x, 1.0)
		var span_z := maxf(max_z - min_z, 1.0)
		var scale_factor := minf((size.x - 28.0) / span_x, (size.y - 28.0) / span_z)
		var map_size := Vector2(span_x, span_z) * scale_factor
		var offset := (size - map_size) * 0.5
		return Vector2(
			offset.x + (world_position.x - min_x) * scale_factor,
			offset.y + (world_position.z - min_z) * scale_factor
		)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.055, 0.085, 0.82), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.18, 0.79, 0.85, 0.38), false, 1.5)
		if route.size() < 2:
			return
		var line := PackedVector2Array()
		for point in route:
			line.append(_map_position(point))
		line.append(_map_position(route[0]))
		draw_polyline(line, Color("#f4d08a"), 4.0, true)
		for rival in rival_positions:
			draw_circle(_map_position(rival), 4.0, Color("#ff765e"))
		draw_circle(_map_position(player_position), 6.0, Color("#52e5ef"))
		draw_arc(_map_position(player_position), 9.0, 0.0, TAU, 24, Color("#52e5ef"), 1.5)

var speed_label: Label
var gear_label: Label
var rpm_label: Label
var lap_label: Label
var timer_label: Label
var position_label: Label
var score_label: Label
var nitro_bar: ProgressBar
var rpm_bar: ProgressBar
var minimap: MiniMap
var overlay: Label
var toast: Label
var credits_label: Label

func _ready() -> void:
	_build_interface()

func _panel(parent: Control, position: Vector2, panel_size: Vector2, accent: Color = Color("#39c9d5")) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = position
	panel.size = panel_size
	panel.add_theme_stylebox_override("panel", _panel_style(accent))
	parent.add_child(panel)
	return panel

func _panel_style(accent: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.072, 0.88)
	style.border_color = accent
	style.border_width_left = 3
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style

func _label(parent: Control, text: String, font_size: int, color: Color = Color("#eef6f7")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _build_interface() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var info_panel := _panel(root, Vector2(22, 22), Vector2(286, 142))
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 4)
	info_panel.add_child(info_box)
	lap_label = _label(info_box, "LAP 01 / 03", 22, Color("#f3c76a"))
	timer_label = _label(info_box, "00:00.000", 26)
	position_label = _label(info_box, "POSITION  1 / 1", 15, Color("#9eb7c6"))
	score_label = _label(info_box, "DRIFT SCORE  000000", 14, Color("#55d9e3"))

	var map_panel := _panel(root, Vector2(1000, 22), Vector2(258, 190), Color("#f0b85e"))
	var map_box := VBoxContainer.new()
	map_box.add_theme_constant_override("separation", 5)
	map_panel.add_child(map_box)
	_label(map_box, "COAST CIRCUIT", 13, Color("#f3c76a"))
	minimap = MiniMap.new()
	minimap.custom_minimum_size = Vector2(224, 145)
	minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_box.add_child(minimap)

	var telemetry_panel := _panel(root, Vector2(330, 575), Vector2(620, 122))
	var telemetry := HBoxContainer.new()
	telemetry.add_theme_constant_override("separation", 18)
	telemetry_panel.add_child(telemetry)

	var speed_box := VBoxContainer.new()
	speed_box.custom_minimum_size = Vector2(170, 80)
	telemetry.add_child(speed_box)
	_label(speed_box, "SPEED", 12, Color("#8da8ba"))
	speed_label = _label(speed_box, "000", 48, Color("#f7fbfc"))
	gear_label = _label(speed_box, "GEAR 01", 14, Color("#f3c76a"))

	var bars := VBoxContainer.new()
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.add_theme_constant_override("separation", 7)
	telemetry.add_child(bars)
	rpm_label = _label(bars, "RPM  1000", 13, Color("#9eb7c6"))
	rpm_bar = ProgressBar.new()
	rpm_bar.custom_minimum_size = Vector2(300, 18)
	rpm_bar.max_value = 9000.0
	rpm_bar.show_percentage = false
	bars.add_child(rpm_bar)
	var nitro_title := _label(bars, "NITRO", 12, Color("#55d9e3"))
	nitro_bar = ProgressBar.new()
	nitro_bar.custom_minimum_size = Vector2(300, 18)
	nitro_bar.max_value = 120.0
	nitro_bar.show_percentage = false
	bars.add_child(nitro_bar)

	overlay = _label(root, "", 30, Color("#ffffff"))
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay.add_theme_color_override("font_outline_color", Color("#111a28"))
	overlay.add_theme_constant_override("outline_size", 8)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	toast = _label(root, "", 19, Color("#f3c76a"))
	toast.position = Vector2(340, 490)
	toast.size = Vector2(600, 42)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE

	credits_label = _label(root, "", 14, Color("#a9c2cd"))
	credits_label.position = Vector2(24, 150)

func set_route(points: Array[Vector3]) -> void:
	minimap.set_route(points)

func set_menu(text: String) -> void:
	overlay.text = text
	overlay.visible = true

func set_message(text: String) -> void:
	overlay.text = text
	overlay.visible = not text.is_empty()

func show_toast(text: String) -> void:
	toast.text = text

func update_data(data: Dictionary, player: Vector3, rivals: Array[Vector3]) -> void:
	var speed := int(data.get("speed", 0))
	var gear := int(data.get("gear", 1))
	var rpm := int(data.get("rpm", 1000))
	speed_label.text = "%03d" % speed
	gear_label.text = "GEAR  %02d" % gear
	rpm_label.text = "RPM  %05d" % rpm
	rpm_bar.value = rpm
	nitro_bar.value = float(data.get("nitro", 0.0))
	lap_label.text = "LAP  %02d / %02d" % [int(data.get("lap", 1)), int(data.get("laps", 3))]
	timer_label.text = String(data.get("time", "00:00.000"))
	position_label.text = "POSITION  %d / %d" % [int(data.get("position", 1)), int(data.get("field_size", 1))]
	score_label.text = "DRIFT SCORE  %06d" % int(data.get("score", 0))
	credits_label.text = "CREDITS  %d" % int(data.get("credits", 0))
	minimap.set_markers(player, rivals)
