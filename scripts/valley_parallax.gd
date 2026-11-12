@tool
extends Node2D
class_name ValleyParallax

@export_range(1000.0, 10000.0, 100.0) var world_width := 5400.0
@export_range(0.0, 1.0, 0.01) var far_travel_factor := 0.16
@export_range(0.0, 1.0, 0.01) var middle_travel_factor := 0.38
@export var far_vertical_offset := -55.0
@export var middle_vertical_offset := -30.0
@export var natural_sky_color := Color("#79b8bd")
@export var corrupted_tint := Color("#b7879b")

@onready var _sky: Polygon2D = $CieloBase
@onready var _far_layer: Node2D = $FondoLejano
@onready var _middle_layer: Node2D = $BosqueIntermedio
var _camera: Camera2D

func _ready() -> void:
	_apply_sky()
	_update_layers(Vector2(640.0, 360.0), Vector2(1280.0, 720.0))

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or not is_instance_valid(_camera):
		return
	_update_from_camera()

func bind_camera(camera: Camera2D, level_width: float) -> void:
	_camera = camera
	world_width = level_width
	_apply_sky()
	_update_from_camera()

func set_corrupted(is_corrupted: bool) -> void:
	modulate = corrupted_tint if is_corrupted else Color.WHITE

func _apply_sky() -> void:
	if not is_instance_valid(_sky):
		return
	_sky.color = natural_sky_color
	_sky.polygon = PackedVector2Array([
		Vector2(-world_width, -1600.0),
		Vector2(world_width * 2.0, -1600.0),
		Vector2(world_width * 2.0, 2400.0),
		Vector2(-world_width, 2400.0)
	])

func _update_from_camera() -> void:
	var view_size := get_viewport_rect().size / _camera.zoom
	_update_layers(_camera.get_screen_center_position(), view_size)

func _update_layers(camera_position: Vector2, view_size: Vector2) -> void:
	_fit_layer(_far_layer, far_travel_factor, camera_position, view_size, far_vertical_offset)
	_fit_layer(_middle_layer, middle_travel_factor, camera_position, view_size, middle_vertical_offset)

func _fit_layer(layer: Node2D, travel_factor: float, camera_position: Vector2, view_size: Vector2, vertical_offset: float) -> void:
	if not is_instance_valid(layer) or layer.get_child_count() == 0:
		return
	var sprite := layer.get_child(0) as Sprite2D
	if sprite == null or sprite.texture == null:
		return
	var required_width := view_size.x + maxf(0.0, world_width - view_size.x) * travel_factor + 4.0
	var required_height := maxf(900.0, view_size.y) + 4.0
	var uniform_scale := maxf(required_width / sprite.texture.get_width(), required_height / sprite.texture.get_height())
	sprite.scale = Vector2.ONE * uniform_scale
	sprite.position = Vector2(0.0, vertical_offset)
	var screen_left := camera_position.x - view_size.x * 0.5
	layer.position = Vector2(screen_left * (1.0 - travel_factor), minf(0.0, camera_position.y - view_size.y * 0.5))
