extends RigidBody3D

const SUSPENSION_REST := 1.12
const SUSPENSION_SPRING := 15500.0
const SUSPENSION_DAMP := 3200.0
const BASE_MAX_SPEED := 55.0

var vehicle_data: Dictionary = {}
var input_enabled := false
var is_ai := false
var drifting := false
var nitro := 100.0
var race_lap := 1
var race_checkpoint := 1
var race_progress := 0.0
var wheel_rays: Array[RayCast3D] = []
var wheel_pivots: Array[Node3D] = []
var front_wheel_pivots: Array[Node3D] = []
var skid_particles: Array[CPUParticles3D] = []
var boost_particles: Array[CPUParticles3D] = []
var audio_boosting := false
var audio_skidding := false
var gear_shift_envelope := 0.0
var gear_shift_phase := 0.0
var skid_marks: Array[Node3D] = []
var ai_path: Array[Vector3] = []
var ai_lane_offset := 0.0
var ai_refresh := 0.0
var ai_steer := 0.0
var skid_timer := 0.0
var engine_phase := 0.0
var engine_player: AudioStreamPlayer3D
var engine_playback: AudioStreamGeneratorPlayback

func configure(data: Dictionary) -> void:
	vehicle_data = data.duplicate(true)
	nitro = float(vehicle_data.get("nitro_capacity", 100.0))

func set_ai_route(points: Array[Vector3], lane_offset: float = 0.0) -> void:
	ai_path = points.duplicate()
	ai_lane_offset = lane_offset

func _ready() -> void:
	mass = 1120.0
	collision_layer = 1
	collision_mask = 3
	linear_damp = 0.05
	angular_damp = 3.0
	can_sleep = false
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 8
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.50, 0.0)
	var collision := CollisionShape3D.new()
	var body_shape := BoxShape3D.new()
	body_shape.size = Vector3(1.9, 0.72, 3.9)
	collision.shape = body_shape
	collision.position.y = 0.05
	add_child(collision)
	_build_visuals()
	_build_suspension()
	_build_particles()
	_build_engine_audio()

func _build_visuals() -> void:
	var visuals := Node3D.new()
	visuals.name = "Visuals"
	add_child(visuals)
	var model_path := String(vehicle_data.get("model_path", ""))
	var loaded_model := false
	if not model_path.is_empty() and ResourceLoader.exists(model_path):
		var resource: Resource = load(model_path)
		if resource is PackedScene:
			var instance: Node = (resource as PackedScene).instantiate()
			visuals.add_child(instance)
			if instance is Node3D:
				(instance as Node3D).scale = Vector3.ONE * float(vehicle_data.get("model_scale", 1.0))
			loaded_model = instance is Node3D
	if loaded_model:
		return

	# Procedural fallback keeps the game playable before external GLB models are imported.
	var paint: Color = vehicle_data.get("color", Color("#ff6b35"))
	var dark := Color("#101820")
	var glass := Color("#8bd9e6")
	_add_box(visuals, Vector3(2.0, 0.48, 3.9), Vector3(0, 0.02, 0), paint, 0.32, 0.15)
	_add_box(visuals, Vector3(1.58, 0.64, 1.86), Vector3(0, 0.53, 0.30), dark, 0.22, 0.25)
	_add_box(visuals, Vector3(1.42, 0.48, 1.35), Vector3(0, 0.78, 0.34), glass, 0.18, 0.08)
	_add_box(visuals, Vector3(1.94, 0.18, 0.62), Vector3(0, 0.10, -1.62), paint.darkened(0.12), 0.3)
	_add_box(visuals, Vector3(2.02, 0.16, 0.42), Vector3(0, -0.13, -1.93), dark, 0.55)
	_add_box(visuals, Vector3(2.05, 0.16, 0.40), Vector3(0, -0.13, 1.91), dark, 0.55)
	_add_box(visuals, Vector3(1.65, 0.10, 0.18), Vector3(0, 0.73, 1.52), dark, 0.3)
	_add_box(visuals, Vector3(0.12, 0.12, 0.16), Vector3(-0.66, 0.12, -1.98), Color("#fff2bf"), 0.18, 2.5)
	_add_box(visuals, Vector3(0.12, 0.12, 0.16), Vector3(0.66, 0.12, -1.98), Color("#fff2bf"), 0.18, 2.5)
	_add_box(visuals, Vector3(0.22, 0.14, 0.12), Vector3(-0.68, 0.14, 1.98), Color("#ff3d52"), 0.2, 1.5)
	_add_box(visuals, Vector3(0.22, 0.14, 0.12), Vector3(0.68, 0.14, 1.98), Color("#ff3d52"), 0.2, 1.5)
	for side in [-1.0, 1.0]:
		var mirror := _add_box(visuals, Vector3(0.34, 0.12, 0.28), Vector3(side * 1.03, 0.48, -0.55), paint, 0.28)
		mirror.rotation.z = side * -0.12

	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x * 0.98, -0.69, z * 1.22)
			visuals.add_child(pivot)
			var tire := CylinderMesh.new()
			tire.top_radius = 0.43
			tire.bottom_radius = 0.43
			tire.height = 0.30
			tire.radial_segments = 16
			var tire_mesh := MeshInstance3D.new()
			tire_mesh.mesh = tire
			tire_mesh.rotation.z = PI / 2.0
			tire_mesh.material_override = _material(Color("#11151b"), 0.88)
			pivot.add_child(tire_mesh)
			var hub := CylinderMesh.new()
			hub.top_radius = 0.17
			hub.bottom_radius = 0.17
			hub.height = 0.31
			hub.radial_segments = 12
			var hub_mesh := MeshInstance3D.new()
			hub_mesh.mesh = hub
			hub_mesh.rotation.z = PI / 2.0
			hub_mesh.material_override = _material(Color("#b7c5d0"), 0.28, 0.72)
			pivot.add_child(hub_mesh)
			wheel_pivots.append(pivot)
			if z < 0.0:
				front_wheel_pivots.append(pivot)

func _build_suspension() -> void:
	for x in [-0.9, 0.9]:
		for z in [-1.35, 1.35]:
			var ray := RayCast3D.new()
			ray.position = Vector3(x, -0.18, z)
			ray.target_position = Vector3(0.0, -(SUSPENSION_REST + 0.35), 0.0)
			ray.add_exception(self)
			ray.collision_mask = 2
			ray.collide_with_areas = false
			ray.enabled = true
			add_child(ray)
			wheel_rays.append(ray)

func _build_particles() -> void:
	for x in [-0.82, 0.82]:
		var particles := CPUParticles3D.new()
		particles.position = Vector3(x, -0.32, 1.34)
		particles.amount = 18
		particles.lifetime = 0.55
		particles.direction = Vector3(0.0, 1.0, 0.0)
		particles.spread = 42.0
		particles.gravity = Vector3(0.0, 0.65, 0.0)
		particles.initial_velocity_min = 0.8
		particles.initial_velocity_max = 2.0
		particles.scale_amount_min = 0.18
		particles.scale_amount_max = 0.42
		particles.color = Color(0.16, 0.17, 0.18, 0.38)
		var puff := SphereMesh.new()
		puff.radius = 0.16
		puff.height = 0.32
		particles.mesh = puff
		particles.emitting = false
		add_child(particles)
		skid_particles.append(particles)

	var flame := CPUParticles3D.new()
	flame.position = Vector3(0.0, -0.24, 2.02)
	flame.amount = 20
	flame.lifetime = 0.28
	flame.direction = Vector3(0.0, 0.0, 1.0)
	flame.spread = 12.0
	flame.gravity = Vector3.ZERO
	flame.initial_velocity_min = 5.0
	flame.initial_velocity_max = 9.0
	flame.scale_amount_min = 0.16
	flame.scale_amount_max = 0.34
	flame.color = Color("#ff9a43")
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.12
	flame_mesh.height = 0.24
	flame.mesh = flame_mesh
	flame.emitting = false
	add_child(flame)
	boost_particles.append(flame)

func _build_engine_audio() -> void:
	engine_player = AudioStreamPlayer3D.new()
	engine_player.name = "EngineAudio"
	engine_player.unit_size = 18.0
	engine_player.max_distance = 85.0
	engine_player.volume_db = -12.0
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050.0
	generator.buffer_length = 0.25
	engine_player.stream = generator
	add_child(engine_player)
	engine_player.play()
	engine_playback = engine_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _material(color: Color, roughness: float = 0.55, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _add_box(parent: Node3D, box_size: Vector3, position: Vector3, color: Color, roughness: float = 0.55, emission: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = position
	var material := _material(color, roughness)
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _player_controls() -> Vector3:
	var gas := maxf(_key(KEY_W, KEY_UP), maxf(0.0, Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT)))
	var brake := maxf(_key(KEY_S, KEY_DOWN), maxf(0.0, Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)))
	var steer := _key(KEY_A, KEY_LEFT) - _key(KEY_D, KEY_RIGHT)
	var stick := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(stick) > 0.15:
		steer = -stick
	return Vector3(gas, brake, steer)

func _key(first: Key, second: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(first) or Input.is_physical_key_pressed(second) else 0.0

func _update_ai(delta: float, speed: float) -> Vector3:
	if ai_path.size() < 4:
		return Vector3.ZERO
	ai_refresh -= delta
	if ai_refresh <= 0.0:
		ai_refresh = 0.18
		var nearest := 0
		var nearest_distance := INF
		for i in ai_path.size():
			var distance := global_position.distance_squared_to(ai_path[i])
			if distance < nearest_distance:
				nearest_distance = distance
				nearest = i
		var target_index := (nearest + 4) % ai_path.size()
		var tangent := (ai_path[(target_index + 1) % ai_path.size()] - ai_path[(target_index - 1 + ai_path.size()) % ai_path.size()]).normalized()
		var target := ai_path[target_index] + tangent.cross(Vector3.UP) * ai_lane_offset
		var local_target := global_basis.inverse() * (target - global_position)
		var angle := atan2(local_target.x, -local_target.z)
		ai_steer = clampf(angle * 1.55, -1.0, 1.0)
		race_progress = float(nearest)
	var corner_factor := 0.88
	if absf(ai_steer) > 0.72:
		corner_factor = 0.48
	elif absf(ai_steer) > 0.42:
		corner_factor = 0.68

	var target_speed := float(vehicle_data.get("top_speed", BASE_MAX_SPEED)) * corner_factor
	var throttle := 1.0 if speed < target_speed else 0.0
	var brake := 0.75 if speed > target_speed + 2.0 else 0.0
	return Vector3(throttle, brake, ai_steer)

func _physics_process(delta: float) -> void:
	var up := global_basis.y
	var grounded := 0
	for ray in wheel_rays:
		ray.force_raycast_update()
		if not ray.is_colliding():
			continue
		grounded += 1
		var offset := ray.global_position - global_position
		var distance := ray.global_position.distance_to(ray.get_collision_point())
		var point_velocity := linear_velocity + angular_velocity.cross(offset - global_basis * center_of_mass)
		var spring_force := (SUSPENSION_REST - distance) * SUSPENSION_SPRING - point_velocity.dot(up) * SUSPENSION_DAMP
		apply_force(up * maxf(spring_force, 0.0), offset)

	var forward := -global_basis.z
	var right := global_basis.x
	var speed := linear_velocity.dot(forward)
	var controls := Vector3.ZERO
	var handbrake := false
	var boost := false
	if is_ai:
		controls = _update_ai(delta, absf(speed))
		handbrake = absf(controls.z) > 0.78 and absf(speed) > 12.0
		boost = nitro > 28.0 and absf(controls.z) < 0.25 and speed > 12.0
	elif input_enabled:
		controls = _player_controls()
		handbrake = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
		boost = nitro > 0.0 and (Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_B))

	var gas := controls.x
	var brake := controls.y
	var steer := controls.z
	var max_speed := float(vehicle_data.get("top_speed", BASE_MAX_SPEED))
	var engine_force := float(vehicle_data.get("engine_force", 15800.0))
	var grip := float(vehicle_data.get("grip", 8.2))
	var drift_grip := float(vehicle_data.get("drift_grip", 1.9))
	var steering_power := float(vehicle_data.get("steering", 1.75))

	if grounded >= 2:
		if speed < max_speed:
			apply_central_force(forward * gas * engine_force)
		if brake > 0.0:
			if speed > 1.5:
				apply_central_force(-forward * brake * 22000.0)
			elif speed > -13.0:
				apply_central_force(-forward * brake * 7600.0)
		if boost and speed < max_speed + 16.0:
			apply_central_force(forward * float(vehicle_data.get("nitro_force", 13200.0)))
		drifting = handbrake and absf(speed) > 8.0
		apply_central_force(-right * linear_velocity.dot(right) * mass * (drift_grip if drifting else grip))
	else:
		drifting = false

	apply_central_force(-linear_velocity * mass * (0.028 if input_enabled or is_ai else 0.12))
	var turn_sign := signf(speed) if absf(speed) > 1.0 else 0.0
	var target_yaw := steer * steering_power * clampf(absf(speed) / 15.0, 0.0, 1.0) * turn_sign
	angular_velocity.y = lerpf(angular_velocity.y, target_yaw, minf(7.5 * delta, 1.0))
	for pivot in front_wheel_pivots:
		pivot.rotation.y = -steer * 0.42
	for pivot in wheel_pivots:
		pivot.rotate_object_local(Vector3.RIGHT, speed * delta / 0.43)
	for particles in skid_particles:
		particles.emitting = drifting and grounded >= 2 and absf(linear_velocity.dot(right)) > 4.0
	for flame in boost_particles:
		flame.emitting = boost and grounded >= 2
	audio_boosting = boost and grounded >= 2
	audio_skidding = drifting and grounded >= 2

	if boost and grounded >= 2:
		nitro -= 34.0 * delta
	else:
		nitro += float(vehicle_data.get("nitro_recharge", 8.0)) * (2.6 if drifting else 1.0) * delta
	nitro = clampf(nitro, 0.0, float(vehicle_data.get("nitro_capacity", 100.0)))
	if drifting and grounded >= 2:
		_update_skid_marks(delta)

func _update_skid_marks(delta: float) -> void:
	skid_timer -= delta
	if skid_timer > 0.0:
		return
	skid_timer = 0.085
	var scene := get_tree().current_scene
	if scene == null:
		return
	for side in [-1.0, 1.0]:
		var mark := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.13, 0.012, 0.62)
		mark.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.06, 0.07, 0.08, 0.42)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mark.material_override = material
		var world_position := global_transform * Vector3(side * 0.86, -0.48, 1.18)
		mark.global_transform = Transform3D(global_basis, world_position)
		scene.add_child(mark)
		skid_marks.append(mark)
	while skid_marks.size() > 180:
		var old_mark: Node3D = skid_marks.pop_front()
		old_mark.queue_free()

func _process(delta: float) -> void:
	if engine_playback == null:
		return
	var frames := engine_playback.get_frames_available()
	if frames <= 0:
		return
	var speed_ratio := clampf(linear_velocity.length() / float(vehicle_data.get("top_speed", BASE_MAX_SPEED)), 0.0, 1.25)
	var frequency := 48.0 + speed_ratio * 190.0 + (35.0 if drifting else 0.0)
	var amplitude := 0.014 + speed_ratio * 0.042
	if not input_enabled and not is_ai:
		amplitude *= 0.45
	var samples := PackedVector2Array()
	samples.resize(frames)
	for i in frames:
		var wave := sin(engine_phase) * 0.72 + sin(engine_phase * 2.03) * 0.20 + sin(engine_phase * 3.97) * 0.08
		var turbo := sin(engine_phase * 5.2) * 0.018 if audio_boosting else 0.0
		var tire_hiss := (randf() - 0.5) * 0.026 if audio_skidding else 0.0
		var shift_click := sin(gear_shift_phase) * gear_shift_envelope * 0.04
		var sample := wave * amplitude + turbo + tire_hiss + shift_click
		samples[i] = Vector2(sample, sample)
		engine_phase = fmod(engine_phase + TAU * frequency / 22050.0, TAU)
		gear_shift_phase = fmod(gear_shift_phase + TAU * 680.0 / 22050.0, TAU)
	gear_shift_envelope = maxf(0.0, gear_shift_envelope - float(frames) / 22050.0 * 5.5)
	engine_playback.push_buffer(samples)

func play_gear_shift() -> void:
	gear_shift_envelope = 1.0

func reset_vehicle(transform: Transform3D) -> void:
	global_transform = transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false
