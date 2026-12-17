extends RefCounted

# Fictional vehicles keep the project free from real-world manufacturer branding.
# Values are tuned for the current arcade RigidBody3D controller.
const VEHICLES: Array[Dictionary] = [
	{
		"id": "comet_gt",
		"name": "COMET GT",
		"class": "SPORT",
		"model_path": "res://assets/vehicles/comet_gt.glb",
		"color": Color("#ff6b35"),
		"top_speed": 55.0,
		"engine_force": 15800.0,
		"grip": 8.2,
		"drift_grip": 1.9,
		"steering": 1.75,
		"nitro_force": 13200.0,
		"nitro_capacity": 100.0,
		"nitro_recharge": 8.0,
		"price": 0
	},
	{
		"id": "vortex_r",
		"name": "VORTEX R",
		"class": "HYPER",
		"model_path": "res://assets/vehicles/vortex_r.glb",
		"color": Color("#29c7d8"),
		"top_speed": 61.0,
		"engine_force": 17100.0,
		"grip": 7.5,
		"drift_grip": 1.65,
		"steering": 1.62,
		"nitro_force": 14500.0,
		"nitro_capacity": 92.0,
		"nitro_recharge": 7.0,
		"price": 850
	},
	{
		"id": "apex_s",
		"name": "APEX S",
		"class": "TRACK",
		"model_path": "res://assets/vehicles/apex_s.glb",
		"color": Color("#b38cff"),
		"top_speed": 52.0,
		"engine_force": 15100.0,
		"grip": 9.7,
		"drift_grip": 2.25,
		"steering": 1.92,
		"nitro_force": 12400.0,
		"nitro_capacity": 108.0,
		"nitro_recharge": 9.0,
		"price": 700
	},
	{
		"id": "driftline",
		"name": "DRIFTLINE",
		"class": "DRIFT",
		"model_path": "res://assets/vehicles/driftline.glb",
		"color": Color("#f4c95d"),
		"top_speed": 50.0,
		"engine_force": 16400.0,
		"grip": 6.6,
		"drift_grip": 1.25,
		"steering": 2.15,
		"nitro_force": 13700.0,
		"nitro_capacity": 115.0,
		"nitro_recharge": 12.0,
		"price": 600
	}
]

static func count() -> int:
	return VEHICLES.size()

static func get_vehicle(index: int) -> Dictionary:
	return VEHICLES[posmod(index, VEHICLES.size())].duplicate(true)
