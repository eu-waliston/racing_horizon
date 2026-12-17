
extends Node3D

const Car := preload("res://scripts/car.gd")
const TrackBuilder := preload("res://scripts/track_builder.gd")
const HUD := preload("res://scripts/hud.gd")
const VehicleCatalog := preload("res://scripts/vehicle_catalog.gd")

const TRACK_POINTS := 64
const LAPS := 3
const SAVE_PATH := "user://racing_horizon.cfg"

const MODE_QUICK_RACE := 0
const MODE_TIME_TRIAL := 1
const MODE_CHAMPIONSHIP := 2

var track_points: Array[Vector3] = []

var player: Car
var camera: Camera3D
var hud: HUD

var rivals: Array[Car] = []
var competitor_state: Array[Dictionary] = []
var player_state: Dictionary = {}

var game_state := "menu"
var race_mode := MODE_QUICK_RACE
var selected_vehicle := 0
var livery_index := 0

var livery_palette: Array[Color] = [
	Color("#ff6b35"),
	Color("#29c7d8"),
	Color("#b38cff"),
	Color("#f4c95d"),
	Color("#e9edf2")
]

var credits := 0
var upgrade_level := 0
var unlocked_vehicles: Array[bool] = [true, false, false, false]

var best_time := 0.0
var race_time := 0.0
var message_time := 0.0

var championship_event := 1
var championship_points := 0

var current_position := 1
var race_score := 0
var drift_combo := 1.0
var previous_gear := 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_load_progress()
	_generate_track()

	var track := TrackBuilder.new()
	track.name = "SunsetCoastTrack"
	add_child(track)
	track.build(track_points)

	_create_player()
	_spawn_rivals()
	_create_camera()

	hud = HUD.new()
	add_child(hud)
	hud.set_route(track_points)

	_show_menu()


# ============================================================
# PROGRESSO E SALVAMENTO
# ============================================================

func _load_progress() -> void:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	credits = int(config.get_value("garage", "credits", 0))
	upgrade_level = int(config.get_value("garage", "upgrade_level", 0))

	var saved_unlocked: Array = config.get_value(
		"garage",
		"unlocked",
		[true, false, false, false]
	)

	unlocked_vehicles.clear()

	for value in saved_unlocked:
		unlocked_vehicles.append(bool(value))

	while unlocked_vehicles.size() < VehicleCatalog.count():
		unlocked_vehicles.append(false)

	best_time = float(config.get_value("records", "best_time", 0.0))


func _save_progress() -> void:
	var config := ConfigFile.new()

	config.set_value("garage", "credits", credits)
	config.set_value("garage", "upgrade_level", upgrade_level)
	config.set_value("garage", "unlocked", unlocked_vehicles)
	config.set_value("records", "best_time", best_time)

	config.save(SAVE_PATH)


# ============================================================
# PISTA
# ============================================================

func _generate_track() -> void:
	track_points.clear()

	for i in TRACK_POINTS:
		var angle := TAU * float(i) / float(TRACK_POINTS)
		var radius := (
			1.0
			+ 0.13 * sin(3.0 * angle)
			+ 0.045 * cos(5.0 * angle)
		)

		track_points.append(
			Vector3(
				91.0 * cos(angle) * radius,
				0.0,
				62.0 * sin(angle) * radius
			)
		)


func _transform_at(index: int, lane_offset: float) -> Transform3D:
	var current_index := posmod(index, track_points.size())

	var forward := (
		track_points[(current_index + 1) % track_points.size()]
		- track_points[(current_index - 1 + track_points.size()) % track_points.size()]
	).normalized()

	var right := forward.cross(Vector3.UP).normalized()

	var position := (
		track_points[current_index]
		+ right * lane_offset
		+ Vector3.UP * 1.3
	)

	var yaw := atan2(-forward.x, -forward.z)

	return Transform3D(
		Basis(Vector3.UP, yaw),
		position
	)


# ============================================================
# VEÍCULOS
# ============================================================

func _vehicle_data(index: int) -> Dictionary:
	var data := VehicleCatalog.get_vehicle(index)

	data["color"] = livery_palette[livery_index]

	data["engine_force"] = (
		float(data["engine_force"])
		* (1.0 + float(upgrade_level) * 0.045)
	)

	data["top_speed"] = (
		float(data["top_speed"])
		* (1.0 + float(upgrade_level) * 0.018)
	)

	data["grip"] = (
		float(data["grip"])
		+ float(upgrade_level) * 0.16
	)

	return data


func _create_player() -> void:
	player = Car.new()
	player.name = "PlayerCar"
	player.process_mode = Node.PROCESS_MODE_PAUSABLE

	player.configure(_vehicle_data(selected_vehicle))

	add_child(player)

	player.reset_vehicle(_transform_at(0, 0.0))


func _spawn_rivals() -> void:
	for rival in rivals:
		rival.queue_free()

	rivals.clear()
	competitor_state.clear()

	for i in 3:
		var rival := Car.new()

		rival.name = "Rival_%02d" % (i + 1)
		rival.process_mode = Node.PROCESS_MODE_PAUSABLE

		var data := VehicleCatalog.get_vehicle(
			(i + 1) % VehicleCatalog.count()
		)

		data["color"] = [
			Color("#52b5a7"),
			Color("#e15b72"),
			Color("#e7c66a")
		][i]

		rival.configure(data)

		rival.is_ai = false
		rival.set_ai_route(
			track_points,
			float(i - 1) * 2.35
		)

		add_child(rival)

		rival.reset_vehicle(
			_transform_at(0, float(i - 1) * 3.15)
		)

		rivals.append(rival)


func _replace_player() -> void:
	var old_transform := player.global_transform

	player.name = "PlayerCar_OLD"
	player.queue_free()

	player = Car.new()
	player.name = "PlayerCar"
	player.process_mode = Node.PROCESS_MODE_PAUSABLE

	player.configure(_vehicle_data(selected_vehicle))

	add_child(player)

	player.reset_vehicle(old_transform)
	player.freeze = true


# ============================================================
# CÂMERA
# ============================================================

func _create_camera() -> void:
	camera = Camera3D.new()
	camera.name = "FollowCamera"

	camera.current = true
	camera.far = 1200.0
	camera.fov = 72.0

	add_child(camera)

	camera.global_position = (
		player.global_position
		+ Vector3(0, 6.0, 10.0)
	)

	camera.look_at(player.global_position)


# ============================================================
# MENU
# ============================================================

func _show_menu() -> void:
	game_state = "menu"

	get_tree().paused = false

	player.input_enabled = false
	player.freeze = true

	for rival in rivals:
		rival.is_ai = false
		rival.visible = false

		rival.linear_velocity = Vector3.ZERO
		rival.angular_velocity = Vector3.ZERO

		rival.freeze = true

	hud.set_message(_menu_text())


func _menu_text() -> String:
	var data := VehicleCatalog.get_vehicle(selected_vehicle)

	var mode_names: Array[String] = [
		"QUICK RACE",
		"TIME TRIAL",
		"CHAMPIONSHIP"
	]

	var mode_name: String = mode_names[race_mode]

	var unlocked := unlocked_vehicles[selected_vehicle]

	var access := (
		"OWNED"
		if unlocked
		else "LOCKED  •  %d CREDITS" % int(data["price"])
	)

	var record := (
		_format_time(best_time)
		if best_time > 0.0
		else "--:--.---"
	)

	return "RACING HORIZON\nSUNSET COAST TOUR\n\n%s\n%s  •  %s  •  %s\nTOP SPEED  %d KM/H     UPGRADE  %d/5\nCREDITS  %d     BEST  %s\n\nQ / E  CAR     P  LIVERY     U  UPGRADE\n1  QUICK RACE     2  TIME TRIAL     3  CHAMPIONSHIP\nENTER  START     ESC  PAUSE / BACK" % [
		mode_name,
		String(data["name"]),
		String(data["class"]),
		access,
		int(float(data["top_speed"]) * 3.6),
		upgrade_level,
		credits,
		record
	]


func _try_select_vehicle(direction: int) -> void:
	var next_index := posmod(
		selected_vehicle + direction,
		VehicleCatalog.count()
	)

	var data := VehicleCatalog.get_vehicle(next_index)

	if not unlocked_vehicles[next_index]:
		var price := int(data["price"])

		if credits < price:
			hud.show_toast(
				"NOT ENOUGH CREDITS  •  %d REQUIRED" % price
			)
			return

		credits -= price
		unlocked_vehicles[next_index] = true

		hud.show_toast(String(data["name"]) + " UNLOCKED")

	selected_vehicle = next_index

	_replace_player()
	_save_progress()

	hud.set_message(_menu_text())


func _buy_upgrade() -> void:
	if upgrade_level >= 5:
		hud.show_toast("PERFORMANCE MAXED")
		return

	var price := 250 + upgrade_level * 200

	if credits < price:
		hud.show_toast(
			"UPGRADE COST  %d CREDITS" % price
		)
		return

	credits -= price
	upgrade_level += 1

	_replace_player()
	_save_progress()

	hud.show_toast(
		"PERFORMANCE UPGRADED  •  LEVEL %d" % upgrade_level
	)

	hud.set_message(_menu_text())


# ============================================================
# CORRIDA
# ============================================================

func _start_race(next_championship_event: bool = false) -> void:
	get_tree().paused = false

	game_state = "race"

	race_time = 0.0
	race_score = 0
	drift_combo = 1.0
	previous_gear = 1
	current_position = 1

	if race_mode == MODE_CHAMPIONSHIP and not next_championship_event:
		championship_event = 1
		championship_points = 0

	player.freeze = false
	player.input_enabled = true

	player.race_lap = 1
	player.race_checkpoint = 1
	player.race_progress = 0.0

	player.reset_vehicle(_transform_at(0, 0.0))

	player_state = {
		"car": player,
		"lap": 1,
		"next_checkpoint": 1,
		"progress": 0.0,
		"finished": false
	}

	competitor_state.clear()

	for i in rivals.size():
		var rival := rivals[i]

		rival.visible = race_mode != MODE_TIME_TRIAL
		rival.freeze = race_mode == MODE_TIME_TRIAL
		rival.is_ai = race_mode != MODE_TIME_TRIAL

		rival.race_lap = 1
		rival.race_checkpoint = 1
		rival.race_progress = 0.0

		rival.reset_vehicle(
			_transform_at(0, float(i - 1) * 3.15)
		)

		competitor_state.append({
			"car": rival,
			"lap": 1,
			"next_checkpoint": 1,
			"progress": 0.0,
			"finished": false
		})

	if race_mode == MODE_CHAMPIONSHIP:
		hud.set_message("EVENT %d / 3\nGO!" % championship_event)
	else:
		hud.set_message("GO!")

	message_time = 1.1


# ============================================================
# ENTRADA DO JOGADOR
# ============================================================

func _unhandled_input(event: InputEvent) -> void:
	if not (
		event is InputEventKey
		and event.pressed
		and not event.echo
	):
		return

	var key_event := event as InputEventKey
	var key := key_event.keycode

	if key == KEY_NONE:
		key = key_event.physical_keycode

	if game_state == "menu":
		match key:
			KEY_Q:
				_try_select_vehicle(-1)

			KEY_E:
				_try_select_vehicle(1)

			KEY_P:
				livery_index = (
					livery_index + 1
				) % livery_palette.size()

				_replace_player()
				hud.set_message(_menu_text())

			KEY_U:
				_buy_upgrade()

			KEY_1:
				race_mode = MODE_QUICK_RACE
				hud.set_message(_menu_text())

			KEY_2:
				race_mode = MODE_TIME_TRIAL
				hud.set_message(_menu_text())

			KEY_3:
				race_mode = MODE_CHAMPIONSHIP
				hud.set_message(_menu_text())

			KEY_ENTER, KEY_KP_ENTER:
				if unlocked_vehicles[selected_vehicle]:
					_start_race()
				else:
					hud.show_toast("UNLOCK THIS CAR FIRST")

	elif game_state == "race":
		match key:
			KEY_ESCAPE:
				get_tree().paused = not get_tree().paused

				if get_tree().paused:
					hud.set_message(
						"PAUSED\nESC  RESUME     R  RESTART"
					)
				else:
					hud.set_message("")

			KEY_R:
				get_tree().paused = false
				_start_race()

			KEY_C:
				_recover_player()

	elif game_state == "results":
		if key == KEY_ENTER or key == KEY_KP_ENTER:
			if (
				race_mode == MODE_CHAMPIONSHIP
				and championship_event < 3
			):
				championship_event += 1
				_start_race(true)
			else:
				_show_menu()

		elif key == KEY_ESCAPE:
			_show_menu()


# ============================================================
# RECUPERAÇÃO DO VEÍCULO
# ============================================================

func _recover_player() -> void:
	var last_checkpoint := posmod(
		int(player_state.get("next_checkpoint", 1)) - 1,
		4
	)

	player.reset_vehicle(
		_transform_at(last_checkpoint * 16, 0.0)
	)

	hud.show_toast("CHECKPOINT RECOVERED")


# ============================================================
# PROGRESSO NA PISTA
# ============================================================

func _closest_track_index(position: Vector3) -> int:
	var nearest := 0
	var nearest_distance := INF

	for i in track_points.size():
		var distance := position.distance_squared_to(
			track_points[i]
		)

		if distance < nearest_distance:
			nearest_distance = distance
			nearest = i

	return nearest


func _update_competitor(data: Dictionary) -> Dictionary:
	var vehicle: Car = data["car"]

	var next_checkpoint := int(data["next_checkpoint"])
	var target := track_points[next_checkpoint * 16]

	if vehicle.global_position.distance_to(target) < 11.5:
		if next_checkpoint == 0:
			data["lap"] = int(data["lap"]) + 1

		data["next_checkpoint"] = (
			next_checkpoint + 1
		) % 4

	var nearest := _closest_track_index(
		vehicle.global_position
	)

	data["progress"] = (
		(int(data["lap"]) - 1) * TRACK_POINTS
		+ nearest
	)

	vehicle.race_lap = int(data["lap"])
	vehicle.race_checkpoint = int(data["next_checkpoint"])
	vehicle.race_progress = float(data["progress"])

	return data


# ============================================================
# ATUALIZAÇÃO DA CORRIDA
# ============================================================

func _update_race(delta: float) -> void:
	race_time += delta

	player_state = _update_competitor(player_state)

	for i in competitor_state.size():
		competitor_state[i] = _update_competitor(
			competitor_state[i]
		)

	if player.drifting:
		var lateral_speed := absf(
			player.linear_velocity.dot(player.global_basis.x)
		)

		drift_combo = minf(
			drift_combo + delta * 0.32,
			3.0
		)

		race_score += int(
			lateral_speed
			* delta
			* 18.0
			* drift_combo
		)
	else:
		drift_combo = 1.0

	if int(player_state["lap"]) > LAPS:
		_finish_race()
		return

	current_position = 1

	for rival_state in competitor_state:
		if (
			float(rival_state["progress"])
			> float(player_state["progress"])
		):
			current_position += 1


# ============================================================
# FINAL DA CORRIDA E RECOMPENSAS
# ============================================================

func _finish_race() -> void:
	game_state = "results"

	player.input_enabled = false
	player.freeze = true

	for rival in rivals:
		rival.is_ai = false
		rival.freeze = true

	var points_table: Array[int] = [
		15,
		12,
		10,
		8
	]

	var points: int = points_table[
		mini(
			current_position - 1,
			points_table.size() - 1
		)
	]

	var drift_bonus: int = mini(
		int(race_score / 100),
		900
	)

	var reward: int = (
		120
		+ (points * 12)
		+ drift_bonus
	)

	credits += reward

	if race_mode == MODE_CHAMPIONSHIP:
		championship_points += points

	if best_time <= 0.0 or race_time < best_time:
		best_time = race_time

	_save_progress()

	var title := (
		"TIME TRIAL COMPLETE"
		if race_mode == MODE_TIME_TRIAL
		else "RACE COMPLETE"
	)

	var details := (
		"TIME  %s\nBEST  %s\nDRIFT SCORE  %d  (+%d BONUS)\nCREDITS  +%d"
		% [
			_format_time(race_time),
			_format_time(best_time),
			race_score,
			drift_bonus,
			reward
		]
	)

	if race_mode != MODE_TIME_TRIAL:
		details += (
			"\nPOSITION  %d / 4   •   %d PTS"
			% [current_position, points]
		)

	if race_mode == MODE_CHAMPIONSHIP:
		details += (
			"\nCHAMPIONSHIP  %d PTS"
			% championship_points
		)

		if championship_event < 3:
			details += "\n\nENTER  NEXT EVENT"
		else:
			details += (
				"\n\nCHAMPION TOUR COMPLETE  •  ENTER MENU"
			)
	else:
		details += "\n\nENTER  MENU"

	hud.set_message(title + "\n\n" + details)


# ============================================================
# FORMATAÇÃO DE TEMPO
# ============================================================

func _format_time(value: float) -> String:
	var total_milliseconds := int(value * 1000.0)

	var minutes := int(
		total_milliseconds / 60000
	)

	var seconds := int(
		total_milliseconds / 1000
	) % 60

	var milliseconds := total_milliseconds % 1000

	return "%02d:%02d.%03d" % [
		minutes,
		seconds,
		milliseconds
	]


# ============================================================
# PROCESSAMENTO PRINCIPAL
# ============================================================

func _process(delta: float) -> void:
	if get_tree().paused:
		return

	var speed := player.linear_velocity.length()

	var camera_goal := (
		player.global_position
		+ player.global_basis.z * 9.4
		+ Vector3.UP * 4.6
	)

	camera.global_position = camera.global_position.lerp(
		camera_goal,
		minf(5.5 * delta, 1.0)
	)

	camera.look_at(
		player.global_position + Vector3.UP * 0.55
	)

	camera.fov = (
		70.0
		+ clampf(speed * 0.28, 0.0, 16.0)
	)

	if message_time > 0.0:
		message_time -= delta

		if message_time <= 0.0 and game_state == "race":
			hud.set_message("")

	if game_state == "race":
		_update_race(delta)

	var speed_kmh := int(speed * 3.6)

	var gear := clampi(
		int(speed / 11.0) + 1,
		1,
		6
	)

	var gear_ratio := fposmod(speed, 11.0) / 11.0

	var rpm := 950 + int(
		gear_ratio * 6500.0
	)

	if gear != previous_gear and game_state == "race":
		player.play_gear_shift()

	previous_gear = gear

	var rival_positions: Array[Vector3] = []

	for rival in rivals:
		if rival.visible:
			rival_positions.append(
				rival.global_position
			)

	hud.update_data(
		{
			"speed": speed_kmh,
			"gear": gear,
			"rpm": rpm,
			"nitro": player.nitro,
			"lap": (
				int(player_state.get("lap", 1))
				if not player_state.is_empty()
				else 1
			),
			"laps": LAPS,
			"time": _format_time(race_time),
			"position": current_position,
			"field_size": (
				1
				if race_mode == MODE_TIME_TRIAL
				else 4
			),
			"credits": credits,
			"score": race_score
		},
		player.global_position,
		rival_positions
	)
