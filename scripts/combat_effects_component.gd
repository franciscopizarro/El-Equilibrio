extends Node2D
class_name CombatEffectsComponent

const VFX_2D_SCRIPT = preload("res://addons/vfx_2d/vfx_2d.gd")
const WEATHER_FX_SCRIPT = preload("res://addons/weather_fx/weather_fx.gd")
const WALLop_SHAKE_SCRIPT = preload("res://addons/wallop_lite/wallop_shake_2d.gd")
const WALLop_HIT_STOP_SCRIPT = preload("res://addons/wallop_lite/wallop_hit_stop.gd")
const MAGIC_TEXTURE = preload("res://addons/kenney_particle_pack/magic_03.png")
const SPARK_TEXTURE = preload("res://addons/kenney_particle_pack/spark_02.png")

@export_group("Efectos de combate")
@export var spell_water_tint := Color("#78e6f2")
@export var spell_spirit_tint := Color("#79f0c0")
@export var enemy_tint := Color("#8fe8bd")
@export var miniboss_tint := Color("#f0a85a")
@export var spell_water_size := Vector2(70.0, 70.0)
@export var spell_spirit_size := Vector2(108.0, 108.0)
@export_range(0.05, 1.0, 0.01) var duracion_particulas_magia := 0.24
@export_range(0.05, 1.0, 0.01) var duracion_destello_magia := 0.32
@export var enemy_hit_size := Vector2(76.0, 76.0)
@export var miniboss_hit_size := Vector2(132.0, 132.0)
@export_range(0.0, 1.0, 0.01) var regular_hit_trauma := 0.16
@export_range(0.0, 1.0, 0.01) var miniboss_hit_trauma := 0.28
@export_range(0.0, 0.3, 0.005) var regular_hit_freeze := 0.035
@export_range(0.0, 0.3, 0.005) var miniboss_hit_freeze := 0.055

@export_group("Clima del valle")
@export var healthy_fog_color := Color(0.55, 0.78, 0.72, 0.22)
@export var corrupted_fog_color := Color(0.55, 0.32, 0.65, 0.34)
@export_range(0.0, 1.0, 0.01) var healthy_fog_density := 0.28
@export_range(0.0, 1.0, 0.01) var corrupted_fog_density := 0.48
@export_range(0.0, 1.0, 0.01) var healthy_fog_intensity := 0.32
@export_range(0.0, 1.0, 0.01) var corrupted_fog_intensity := 0.52

var camera_shake: Node
var hit_stop: Node
var atmosphere_fog: CanvasItem
var corruption_rain: CanvasItem
var particle_fade_ramp: Gradient

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var particle_fade := Gradient.new()
	particle_fade.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	particle_fade_ramp = particle_fade
	hit_stop = WALLop_HIT_STOP_SCRIPT.new()
	hit_stop.name = "PausaDeImpacto"
	add_child(hit_stop)
	atmosphere_fog = WEATHER_FX_SCRIPT.add(self, "fog", {
		"color": healthy_fog_color,
		"density": healthy_fog_density,
		"wind": 0.12,
		"fog_scale": 1.5,
		"ground_fog": 0.35,
		"intensity": healthy_fog_intensity
	})
	atmosphere_fog.name = "NieblaDelValle"
	atmosphere_fog.z_index = -2
	atmosphere_fog.process_mode = Node.PROCESS_MODE_PAUSABLE

func bind_camera(camera: Camera2D) -> void:
	if is_instance_valid(camera_shake):
		camera_shake.queue_free()
	camera_shake = WALLop_SHAKE_SCRIPT.new()
	camera_shake.name = "VibracionDeImpactos"
	camera.add_child(camera_shake)

func spawn_spell_cast_effect(at: Vector2, spell_id: String, direction: int) -> void:
	var is_water := spell_id == "agua"
	var tint := spell_water_tint if is_water else spell_spirit_tint
	var texture := MAGIC_TEXTURE if is_water else SPARK_TEXTURE
	spawn_particle_burst(at, tint, texture, 10, Vector2(float(direction), -0.15), duracion_particulas_magia)
	var effect_name := "spark" if is_water else "explosion"
	var effect_size := spell_water_size if is_water else spell_spirit_size
	var flash := VFX_2D_SCRIPT.spawn(self, effect_name, at, {
		"size": effect_size,
		"duration": duracion_destello_magia,
		"color_core": Color("#e9ffff"),
		"color_mid": tint,
		"color_edge": Color(tint, 0.0),
		"intensity": 0.9
	})
	flash.process_mode = Node.PROCESS_MODE_PAUSABLE
	var flash_cleanup := get_tree().create_timer(duracion_destello_magia + 0.12, false)
	flash_cleanup.timeout.connect(flash.queue_free)

func spawn_enemy_hit_effect(at: Vector2, miniboss_hit: bool, defeated: bool) -> void:
	var tint := miniboss_tint if miniboss_hit else enemy_tint
	var size := miniboss_hit_size if miniboss_hit else enemy_hit_size
	var effect_name := "explosion" if defeated else "spark"
	var flash := VFX_2D_SCRIPT.spawn(self, effect_name, at + Vector2(0.0, -28.0), {
		"size": size,
		"color_core": Color("#f8fff0"),
		"color_mid": tint,
		"color_edge": Color("#27c9a3", 0.0),
		"intensity": 1.1
	})
	flash.process_mode = Node.PROCESS_MODE_PAUSABLE
	spawn_particle_burst(at + Vector2(0.0, -26.0), tint, SPARK_TEXTURE, 14 if miniboss_hit else 8, Vector2(0.0, -0.6))
	trigger_combat_impact(miniboss_hit_trauma if miniboss_hit else regular_hit_trauma, miniboss_hit_freeze if miniboss_hit else regular_hit_freeze)
	if defeated and miniboss_hit:
		trigger_combat_impact(0.48, 0.075)

func spawn_particle_burst(at: Vector2, tint: Color, texture: Texture2D, amount: int, direction: Vector2, lifetime: float = 0.42) -> void:
	var burst := CPUParticles2D.new()
	burst.name = "ParticulasDeImpacto"
	burst.position = at
	burst.texture = texture
	burst.amount = amount
	burst.lifetime = lifetime
	burst.color_ramp = particle_fade_ramp
	burst.explosiveness = 0.92
	burst.one_shot = true
	burst.modulate = tint
	burst.z_index = 20
	burst.process_mode = Node.PROCESS_MODE_PAUSABLE
	burst.direction = direction
	burst.spread = 92.0
	burst.initial_velocity_min = 34.0
	burst.initial_velocity_max = 118.0
	burst.gravity = Vector2(0.0, 95.0)
	burst.scale_amount_min = 0.16
	burst.scale_amount_max = 0.48
	add_child(burst)
	burst.finished.connect(burst.queue_free)
	burst.emitting = true
	var burst_cleanup := get_tree().create_timer(lifetime + 0.12, false)
	burst_cleanup.timeout.connect(burst.queue_free)

func trigger_combat_impact(severity: float, freeze_seconds: float) -> void:
	if is_instance_valid(camera_shake):
		camera_shake.call("add_trauma", severity)
	if is_instance_valid(hit_stop):
		hit_stop.call("freeze", freeze_seconds, 0.12)

func begin_corruption_weather() -> void:
	var tween := create_tween()
	tween.tween_method(_set_corruption_weather, 0.0, 1.0, 2.8)

func set_valley_environment_visible(show_environment: bool) -> void:
	if is_instance_valid(atmosphere_fog):
		atmosphere_fog.visible = show_environment
	if is_instance_valid(corruption_rain):
		corruption_rain.visible = show_environment

func _set_corruption_weather(amount: float) -> void:
	if is_instance_valid(atmosphere_fog):
		atmosphere_fog.call("set_param", &"color", healthy_fog_color.lerp(corrupted_fog_color, amount))
		atmosphere_fog.call("set_param", &"density", lerpf(healthy_fog_density, corrupted_fog_density, amount))
		atmosphere_fog.call("set_param", &"intensity", lerpf(healthy_fog_intensity, corrupted_fog_intensity, amount))
	if amount > 0.0 and not is_instance_valid(corruption_rain):
		corruption_rain = WEATHER_FX_SCRIPT.add(self, "rain", {
			"color": Color(0.72, 0.61, 0.88, 0.48),
			"density": 0.30,
			"wind": 0.20,
			"drop_length": 21.0,
			"fall_speed": 0.82,
			"splashes": 0.42,
			"intensity": 0.58
		})
		corruption_rain.name = "LluviaDeCorrupcion"
		corruption_rain.z_index = -6
		corruption_rain.process_mode = Node.PROCESS_MODE_PAUSABLE
		corruption_rain.call("fade_in", 2.8)
