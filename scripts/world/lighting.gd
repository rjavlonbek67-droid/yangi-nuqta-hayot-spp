extends Node3D


func _ready() -> void:
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.28, 0.48, 0.82)
	sky_material.sky_horizon_color = Color(0.78, 0.86, 0.9)
	sky_material.ground_horizon_color = Color(0.55, 0.58, 0.48)
	sky_material.ground_bottom_color = Color(0.16, 0.18, 0.14)
	sky_material.sun_angle_max = 28.0
	sky_material.sun_curve = 0.15
	sky.sky_material = sky_material
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 1.05
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_density = 0.0011
	environment.fog_light_color = Color(0.72, 0.8, 0.86)
	environment.fog_aerial_perspective = 0.3
	environment.ssao_enabled = false
	environment.glow_enabled = false

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-46.0, 32.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.4
	sun.light_angular_distance = 0.45
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.78
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_blend_splits = true
	add_child(sun)
