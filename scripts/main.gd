extends Node3D

const Car := preload("res://scripts/car.gd")
const N := 64
const HALF := 7.0
const LAPS := 3
const SAVE := "user://record.cfg"

var pts: Array[Vector3] = []
var car: RigidBody3D
var cam: Camera3D
var info: Label
var msg: Label
var bar: ProgressBar
var state := "menu"
var time := 0.0
var lap := 1
var next_cp := 1
var best := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		best = cfg.get_value("race", "best", 0.0)
	for i in N:
		var t := TAU * i / N
		var r := 1.0 + 0.15 * sin(3.0 * t)
		pts.append(Vector3(90.0 * cos(t) * r, 0, 60.0 * sin(t) * r))
	_build_world()
	car = Car.new()
	car.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(car)
	_place_car(0)
	cam = Camera3D.new()
	cam.far = 1000.0
	add_child(cam)
	cam.global_position = car.global_position + car.global_basis.z * 8.0 + Vector3.UP * 3.5
	_build_hud()
	msg.text = "RACING HORIZON\n\nEnter para começar\nWASD/setas: dirigir | Espaço: drift | Shift: nitro\nC: voltar ao checkpoint | R: reiniciar | Esc: pausa"

func _solid(size: Vector3, pos: Vector3, yaw: float, color: Color, collide := true) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	mesh.mesh = box
	body.add_child(mesh)
	if collide:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
	add_child(body)

func _side(i: int, s: float) -> Vector3:
	var tangent := (pts[(i + 1) % N] - pts[(i - 1 + N) % N]).normalized()
	return pts[i % N] + tangent.cross(Vector3.UP) * HALF * s

func _build_world() -> void:
	_solid(Vector3(400, 1, 400), Vector3(0, -0.5, 0), 0.0, Color(0.2, 0.45, 0.2))
	for i in N:
		var d := pts[(i + 1) % N] - pts[i]
		var mid := pts[i] + d / 2.0
		# Asfalto apenas visual; alturas alternadas evitam cintilação
		_solid(Vector3(HALF * 2.0, 0.02, d.length() + 1.0), mid + Vector3.UP * (0.01 + 0.005 * (i % 2)), atan2(d.x, d.z), Color(0.18, 0.18, 0.2), false)
		for s in [-1.0, 1.0]:
			var a := _side(i, s)
			var w := _side((i + 1) % N, s) - a
			_solid(Vector3(0.6, 1.0, w.length() + 0.3), a + w / 2.0 + Vector3.UP * 0.5, atan2(w.x, w.z), Color.WHITE if i % 2 == 0 else Color.RED)
	for i in [0, 16, 32, 48]:
		var d := pts[(i + 1) % N] - pts[i]
		_solid(Vector3(HALF * 2.0, 0.02, 1.0), pts[i] + Vector3.UP * 0.03, atan2(d.x, d.z), Color.WHITE if i == 0 else Color.YELLOW, false)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.7, 0.95)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(env)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	info = Label.new()
	info.position = Vector2(24, 20)
	info.add_theme_font_size_override("font_size", 28)
	layer.add_child(info)
	bar = ProgressBar.new()
	bar.position = Vector2(24, 180)
	bar.size = Vector2(260, 24)
	layer.add_child(bar)
	msg = Label.new()
	msg.set_anchors_preset(Control.PRESET_FULL_RECT)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 32)
	msg.add_theme_constant_override("outline_size", 8)
	msg.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(msg)

func _place_car(i: int) -> void:
	var d := pts[(i + 1) % N] - pts[i]
	car.global_transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), pts[i] + Vector3.UP)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_ENTER:
			if state == "menu":
				state = "race"
				car.enabled = true
				msg.text = ""
		KEY_ESCAPE:
			if state == "race":
				get_tree().paused = not get_tree().paused
				msg.text = "PAUSA" if get_tree().paused else ""
		KEY_R:
			get_tree().paused = false
			get_tree().reload_current_scene()
		KEY_C:
			if state == "race" and not get_tree().paused:
				_place_car(((next_cp + 3) % 4) * 16)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	var goal := car.global_position + car.global_basis.z * 8.0 + Vector3.UP * 3.5
	cam.global_position = cam.global_position.lerp(goal, minf(6.0 * delta, 1.0))
	cam.look_at(car.global_position + Vector3.UP)
	var speed := car.linear_velocity.length()
	cam.fov = 70.0 + speed * 0.3
	if state == "race":
		time += delta
		if car.global_position.distance_to(pts[next_cp * 16]) < HALF + 3.0:
			if next_cp == 0:
				lap += 1
				if lap > LAPS:
					_finish()
			next_cp = (next_cp + 1) % 4
	var gear := mini(int(speed / 10.0) + 1, 5)
	var rpm := 1000 + int(fmod(speed, 10.0) * 600.0)
	info.text = "%d km/h   Marcha %d   %d RPM\nVolta %d/%d\nTempo %.2f s\nRecorde %s" % [int(speed * 3.6), gear, rpm, mini(lap, LAPS), LAPS, time, "%.2f s" % best if best > 0.0 else "--"]
	bar.value = car.nitro

func _finish() -> void:
	state = "end"
	car.enabled = false
	var record := best == 0.0 or time < best
	if record:
		best = time
		var cfg := ConfigFile.new()
		cfg.set_value("race", "best", best)
		cfg.save(SAVE)
	msg.text = "CHEGADA!\nTempo: %.2f s%s\n\nR para correr de novo" % [time, "\nNovo recorde!" if record else ""]
