extends Node3D

const TRACK_COLOR := Color("#252b35")
const CURB_RED := Color("#f15b52")
const CURB_WHITE := Color("#f1eee4")
const HALF_WIDTH := 7.0

func build(points: Array[Vector3]) -> void:
	_build_environment()
	_build_road(points)
	_build_scenery(points)

func _material(color: Color, roughness: float = 0.82, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _build_environment() -> void:
	var ocean := MeshInstance3D.new()
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(720.0, 720.0)
	ocean.mesh = ocean_mesh
	ocean.position.y = -1.55
	ocean.material_override = _material(Color("#167a91"), 0.28, 0.18)
	add_child(ocean)

	var island := StaticBody3D.new()
	island.position.y = -0.78
	var island_mesh := MeshInstance3D.new()
	var island_plane := PlaneMesh.new()
	island_plane.size = Vector2(280.0, 195.0)
	island_mesh.position.y = 0.52
	island_mesh.mesh = island_plane
	island_mesh.material_override = _material(Color("#3c8157"))
	island.add_child(island_mesh)
	var island_collision := CollisionShape3D.new()
	var island_shape := BoxShape3D.new()
	island_shape.size = Vector3(310.0, 1.0, 225.0)
	island_collision.shape = island_shape
	island.add_child(island_collision)
	add_child(island)

	var sand := MeshInstance3D.new()
	var sand_mesh := PlaneMesh.new()
	sand_mesh.size = Vector2(310.0, 225.0)
	sand.mesh = sand_mesh
	sand.position.y = -0.27
	sand.material_override = _material(Color("#d6b77b"))
	add_child(sand)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-39.0, -28.0, 0.0)
	sun.light_color = Color("#ffd5a1")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 240.0
	add_child(sun)

	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#172944")
	sky_material.sky_horizon_color = Color("#ff9c70")
	sky_material.ground_bottom_color = Color("#26384a")
	sky_material.ground_horizon_color = Color("#e7a17b")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.32
	environment.fog_enabled = true
	environment.fog_light_color = Color("#dba18a")
	environment.fog_density = 0.0012
	world.environment = environment
	add_child(world)

func _build_road(points: Array[Vector3]) -> void:
	for i in points.size():
		var next_index := (i + 1) % points.size()
		var delta := points[next_index] - points[i]
		var length := delta.length() + 0.85
		var middle := (points[i] + points[next_index]) * 0.5
		var yaw := atan2(delta.x, delta.z)
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))

		_add_box_body(
			Vector3(HALF_WIDTH * 2.0, 0.34, length),
			middle + Vector3.UP * 0.01,
			yaw,
			TRACK_COLOR,
			true,
			true
		)

		for side in [-1.0, 1.0]:
			var curb_color := CURB_RED if i % 2 == 0 else CURB_WHITE
			_add_box_body(
				Vector3(0.72, 0.13, length),
				middle + right * (side * (HALF_WIDTH - 0.38)) + Vector3.UP * 0.21,
				yaw,
				curb_color,
				false
			)
			_add_box_body(
				Vector3(0.5, 1.8, length),
				middle + right * (side * (HALF_WIDTH + 1.55)) + Vector3.UP * 1.08,
				yaw,
				Color("#d8e0e4") if i % 4 < 2 else Color("#34495b"),
				true
			)

			if i % 4 == 0:
				_add_box_body(
					Vector3(0.44, 0.78, 0.44),
					middle + right * (side * (HALF_WIDTH + 1.55)) + Vector3.UP * 0.40 - Vector3(sin(yaw), 0.0, cos(yaw)) * length * 0.34,
					yaw,
					Color("#f7f0df"),
					false
				)

		if i % 4 == 0:
			var dash := MeshInstance3D.new()
			var dash_mesh := BoxMesh.new()
			dash_mesh.size = Vector3(0.18, 0.012, 1.8)
			dash.mesh = dash_mesh
			dash.position = middle + Vector3.UP * 0.19
			dash.rotation.y = yaw
			dash.material_override = _material(Color("#f5e9c8"), 0.9)
			add_child(dash)

		if i % 8 == 0 and i > 0:
			_build_direction_sign(middle, yaw, i)

	_build_start_finish_line(points)

func _build_start_finish_line(points: Array[Vector3]) -> void:
	var direction := (points[1] - points[0]).normalized()
	var yaw := atan2(direction.x, direction.z)
	for i in 16:
		var color := Color("#f4f5f7") if i % 2 == 0 else Color("#151b24")
		var stripe := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(HALF_WIDTH * 2.0 / 16.0, 0.025, 1.15)
		stripe.mesh = box
		stripe.position = points[0] + Vector3(direction.z, 0, -direction.x) * ((float(i) + 0.5) * (HALF_WIDTH * 2.0 / 16.0) - HALF_WIDTH)
		stripe.position.y = 0.22
		stripe.rotation.y = yaw
		stripe.material_override = _material(color, 0.8)
		add_child(stripe)

func _build_direction_sign(position: Vector3, yaw: float, index: int) -> void:
	var forward := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := forward.cross(Vector3.UP).normalized()
	var base := position + right * (HALF_WIDTH + 3.0)
	_add_box_body(Vector3(0.18, 2.0, 0.18), base + Vector3.UP, yaw, Color("#35414d"), false)
	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(2.6, 1.05, 0.16)
	board.mesh = board_mesh
	board.position = base + Vector3.UP * 2.15
	board.rotation.y = yaw
	board.material_override = _material(Color("#f5c45e"), 0.45)
	add_child(board)
	var label := Label3D.new()
	label.text = "›  ›  ›"
	label.font_size = 74
	label.pixel_size = 0.006
	label.modulate = Color("#1d3041")
	label.position = board.position + Vector3.UP * -0.18 + forward * 0.1
	label.rotation.y = yaw
	add_child(label)

func _build_scenery(points: Array[Vector3]) -> void:
	# Coastal palms and low-poly buildings establish a readable island identity.
	for position in [
		Vector3(-132, -0.26, -78),
		Vector3(-118, -0.26, 86),
		Vector3(126, -0.26, -86),
		Vector3(136, -0.26, 78),
		Vector3(-72, -0.26, -100),
		Vector3(72, -0.26, 101)
	]:
		_build_palm(position)

	for i in 8:
		var x := -112.0 + float(i) * 31.0
		var height := 7.0 + float((i * 7) % 5)
		var building := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(7.0 + float(i % 3) * 2.0, height, 7.0)
		building.mesh = box
		building.position = Vector3(x, -0.26 + height * 0.5, -102.0)
		building.material_override = _material(Color("#41546b") if i % 2 == 0 else Color("#a66d67"), 0.72)
		add_child(building)

	# Small safety pylons near selected run-off areas.
	for point_index in [9, 22, 39, 53]:
		var point := points[point_index]
		var tangent := (points[(point_index + 1) % points.size()] - points[(point_index - 1 + points.size()) % points.size()]).normalized()
		var outside := tangent.cross(Vector3.UP).normalized()
		for side in [-1.0, 1.0]:
			_build_pylon(point + outside * side * (HALF_WIDTH + 3.2))

func _build_palm(position: Vector3) -> void:
	var palm := Node3D.new()
	palm.position = position
	add_child(palm)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 6.8
	trunk_mesh.radial_segments = 7
	trunk.mesh = trunk_mesh
	trunk.position.y = 3.4
	trunk.material_override = _material(Color("#8b6245"), 0.94)
	palm.add_child(trunk)
	var crown := Node3D.new()
	crown.position.y = 6.55
	palm.add_child(crown)
	for i in 8:
		var leaf := MeshInstance3D.new()
		var leaf_mesh := BoxMesh.new()
		leaf_mesh.size = Vector3(0.34, 0.15, 3.6)
		leaf.mesh = leaf_mesh
		leaf.position.z = -1.45
		leaf.rotation.x = -0.18
		leaf.rotation.y = TAU * float(i) / 8.0
		leaf.material_override = _material(Color("#2a8c67") if i % 2 == 0 else Color("#42a56c"), 0.9)
		crown.add_child(leaf)

func _build_pylon(position: Vector3) -> void:
	var pylon := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.04
	cone.bottom_radius = 0.36
	cone.height = 0.82
	cone.radial_segments = 8
	pylon.mesh = cone
	pylon.position = position + Vector3.UP * 0.41
	pylon.material_override = _material(Color("#f6a13a"), 0.58)
	add_child(pylon)

func _add_box_body(box_size: Vector3, position: Vector3, yaw: float, color: Color, collidable: bool, suspension_surface: bool = false) -> void:
	var body := StaticBody3D.new()
	body.position = position
	body.rotation.y = yaw
	body.collision_layer = 2 if suspension_surface else 1
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = box_size
	mesh.mesh = box
	mesh.material_override = _material(color)
	body.add_child(mesh)
	if collidable:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box_size
		collision.shape = shape
		body.add_child(collision)
	add_child(body)
