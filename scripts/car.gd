extends RigidBody3D

const REST := 0.8
const SPRING := 12000.0
const DAMP := 1500.0
const ENGINE := 14000.0
const NITRO_FORCE := 12000.0
const MAX_SPEED := 45.0

var enabled := false
var nitro := 100.0
var drifting := false
var rays: Array[RayCast3D] = []

func _ready() -> void:
	mass = 1000.0
	can_sleep = false
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.3, 0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 0.6, 3.6)
	col.shape = shape
	col.position.y = 0.1
	add_child(col)
	_box(Vector3(1.8, 0.5, 3.6), Vector3(0, 0.05, 0), Color.RED)
	_box(Vector3(1.4, 0.45, 1.6), Vector3(0, 0.5, 0.3), Color(0.1, 0.1, 0.15))
	for x in [-0.9, 0.9]:
		for z in [-1.4, 1.4]:
			_box(Vector3(0.35, 0.6, 0.7), Vector3(x, -0.25, z), Color.BLACK)
			var ray := RayCast3D.new()
			ray.position = Vector3(x, 0, z)
			ray.target_position = Vector3(0, -REST, 0)
			add_child(ray)
			rays.append(ray)

func _box(size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	mesh.mesh = box
	mesh.position = pos
	add_child(mesh)

func _key(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0

func _physics_process(delta: float) -> void:
	var up := global_basis.y
	var grounded := 0
	for ray in rays:
		if not ray.is_colliding():
			continue
		grounded += 1
		var offset := ray.global_position - global_position
		var dist := ray.global_position.distance_to(ray.get_collision_point())
		var point_vel := linear_velocity + angular_velocity.cross(offset - global_basis * center_of_mass)
		var force := (REST - dist) * SPRING - point_vel.dot(up) * DAMP
		apply_force(up * maxf(force, 0.0), offset)
	if grounded < 2:
		drifting = false
		return

	var fwd := -global_basis.z
	var right := global_basis.x
	var speed := linear_velocity.dot(fwd)
	var gas := 0.0
	var brake := 0.0
	var steer := 0.0
	var hand := false
	var boost := false
	if enabled:
		gas = maxf(_key(KEY_W, KEY_UP), Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT))
		brake = maxf(_key(KEY_S, KEY_DOWN), Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT))
		steer = _key(KEY_A, KEY_LEFT) - _key(KEY_D, KEY_RIGHT)
		var stick := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if absf(stick) > 0.15:
			steer = -stick
		hand = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
		boost = nitro > 0.0 and (Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_B))

	if speed < MAX_SPEED:
		apply_central_force(fwd * gas * ENGINE)
	if brake > 0.0:
		if speed > 1.0:
			apply_central_force(-fwd * brake * 20000.0)
		elif speed > -12.0:
			apply_central_force(-fwd * brake * 7000.0)
	if boost and speed < 60.0:
		apply_central_force(fwd * NITRO_FORCE)

	drifting = hand and absf(speed) > 8.0
	var lateral := linear_velocity.dot(right)
	apply_central_force(-right * lateral * mass * (1.8 if drifting else 8.0))
	apply_central_force(-linear_velocity * mass * (0.05 if enabled else 2.0))

	var turn := 2.6 if drifting else 1.8
	var target := steer * turn * clampf(speed / 10.0, -1.0, 1.0)
	angular_velocity.y = lerpf(angular_velocity.y, target, minf(8.0 * delta, 1.0))

	if boost:
		nitro -= 35.0 * delta
	else:
		nitro += (25.0 if drifting else 8.0) * delta
	nitro = clampf(nitro, 0.0, 100.0)
