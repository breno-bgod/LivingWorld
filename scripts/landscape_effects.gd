extends Node3D

const Birds = preload("res://scripts/ecosystem/wild_birds.gd")
const Fireflies = preload("res://shaders/fireflies.gdshader")
const Mist = preload("res://shaders/ground_mist.gdshader")
const Precipitation = preload("res://shaders/precipitation.gdshader")

var enabled := true
var birds := Birds.new()
var insects: MultiMeshInstance3D
var mist: MeshInstance3D
var precipitation: ColorRect
var insect_material := ShaderMaterial.new()
var mist_material := ShaderMaterial.new()
var weather_material := ShaderMaterial.new()
var terrain_material: ShaderMaterial
var snow_cover := 0.0
var snowfall := 0.0

func setup(terrain, village: Vector3, world_seed: int, forest = null) -> void:
	terrain_material = terrain.terrain_material
	add_child(birds)
	birds.setup(terrain, world_seed, forest)
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 701
	var spots: Array[Vector3] = []
	for center in [Vector2(village.x, village.z), terrain.lake]:
		for i in range(64):
			var heading := rng.randf_range(0.0, TAU)
			var radius := rng.randf_range(8.0, 30.0) if center != terrain.lake else rng.randf_range(42.0, 66.0)
			var pos: Vector2 = center + Vector2.from_angle(heading) * radius
			if terrain.depth(pos.x, pos.y) < 0.1:
				spots.append(Vector3(pos.x, terrain.height(pos.x, pos.y) + rng.randf_range(0.6, 2.3), pos.y))
	insects = MultiMeshInstance3D.new()
	insects.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	insects.extra_cull_margin = 3.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.1, 0.1)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = quad
	batch.instance_count = spots.size()
	for i in spots.size():
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
	insects.multimesh = batch
	insect_material.shader = Fireflies
	insect_material.set_shader_parameter("size", 0.19)
	insect_material.set_shader_parameter("drift_radius", 1.1)
	insects.material_override = insect_material
	add_child(insects)
	insects.hide()

	mist_material.shader = Mist
	mist_material.set_shader_parameter("height_falloff", 1.1)
	mist_material.set_shader_parameter("color_low", Color(0.53, 0.62, 0.66))
	mist_material.set_shader_parameter("color_high", Color(0.62, 0.68, 0.70))
	mist = MeshInstance3D.new()
	mist.mesh = BoxMesh.new()
	mist.scale = Vector3(14.0, 2.2, 10.0)
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.material_override = mist_material
	mist.sorting_offset = -1.0
	add_child(mist)
	var shore: Vector2 = terrain.lake + (Vector2(village.x, village.z) - terrain.lake).normalized() * 53.0
	mist.position = Vector3(shore.x, maxf(terrain.height(shore.x, shore.y), terrain.water_level(shore.x, shore.y)) + 0.65, shore.y)
	mist.hide()

	# Draw below the game's controls and above the 3D world.
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	precipitation = ColorRect.new()
	precipitation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(precipitation)
	precipitation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	weather_material.shader = Precipitation
	precipitation.material = weather_material
	precipitation.hide()

func sync(dt: float, time: float, observer: Vector3, daylight: float, rain: float, storm: float, temperature: float, hour: float, overview: bool) -> void:
	snowfall = 1.0 - smoothstep(3.0, 6.0, temperature)
	var target_cover := snowfall * smoothstep(0.08, 0.75, rain)
	var response := 0.13 if target_cover > snow_cover else 0.036
	snow_cover = lerpf(snow_cover, target_cover, 1.0 - exp(-dt * response))
	terrain_material.set_shader_parameter("cloud_time", time)
	terrain_material.set_shader_parameter("cloud_shadow_strength", daylight * lerpf(0.18, 0.30, rain) if enabled else 0.0)
	terrain_material.set_shader_parameter("snow_cover", snow_cover if enabled else 0.0)

	var nearby := enabled and not overview
	birds.sync(dt, observer, hour, rain, storm, nearby)
	precipitation.visible = nearby and rain > 0.025
	if precipitation.visible:
		weather_material.set_shader_parameter("effect_time", time)
		weather_material.set_shader_parameter("amount", rain)
		weather_material.set_shader_parameter("wind", lerpf(0.024, 0.15, storm) * lerpf(1.0, 0.45, snowfall))
		weather_material.set_shader_parameter("daylight", daylight)
		weather_material.set_shader_parameter("snow", snowfall)

	var night := 1.0 - smoothstep(0.07, 0.28, daylight)
	insects.visible = nearby and night > 0.04 and rain < 0.55 and temperature > 9.0
	if insects.visible:
		insect_material.set_shader_parameter("effect_time", time)
		insect_material.set_shader_parameter("intensity", 2.7 * night * (1.0 - rain))

	var dawn := 1.0 - smoothstep(1.0, 2.8, absf(hour - 6.0))
	var mist_amount := maxf(dawn * 0.7, rain * 0.35)
	mist.visible = nearby and mist_amount > 0.1 and observer.distance_squared_to(mist.position) < 55.0 ** 2
	if mist.visible:
		mist_material.set_shader_parameter("density", mist_amount * 0.9)
		mist_material.set_shader_parameter("brightness", lerpf(0.50, 1.05, daylight))
		mist_material.set_shader_parameter("effect_time", time)
