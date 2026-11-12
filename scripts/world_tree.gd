@tool
extends Node2D

const CORRUPTED_ATLAS := preload("res://assets/environment/atlas_terreno_natural_corrupto.png")

@export var natural_sheet: Texture2D = preload("res://assets/environment/trees/temporary/arbol1.png"):
	set(value):
		natural_sheet = value
		_refresh_visuals()
@export_range(80.0, 500.0, 1.0) var tree_height: float = 210.0:
	set(value):
		tree_height = value
		_refresh_visuals()
@export var corrupted_region := Rect2(1185.0, 515.0, 295.0, 285.0):
	set(value):
		corrupted_region = value
		_refresh_visuals()

func _ready() -> void:
	add_to_group("valley_trees")
	_refresh_visuals()
	if not Engine.is_editor_hint():
		var natural := get_node_or_null("Natural") as AnimatedSprite2D
		if natural != null:
			natural.call("play_when_visible", "brisa")

func _refresh_visuals() -> void:
	if not is_node_ready() or natural_sheet == null:
		return
	var natural := get_node_or_null("Natural") as AnimatedSprite2D
	var corrupted := get_node_or_null("Corrupto") as Sprite2D
	if natural == null or corrupted == null:
		return
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("brisa")
	frames.set_animation_speed("brisa", 8.0)
	frames.set_animation_loop("brisa", true)
	var frame_size := Vector2(natural_sheet.get_width() / 8.0, natural_sheet.get_height())
	for frame_index in range(8):
		var frame := AtlasTexture.new()
		frame.atlas = natural_sheet
		frame.region = Rect2(frame_index * frame_size.x, 0.0, frame_size.x, frame_size.y)
		frames.add_frame("brisa", frame)
	natural.sprite_frames = frames
	natural.animation = &"brisa"
	natural.frame = 0
	if not Engine.is_editor_hint() and natural.has_method("refresh_screen_bounds"):
		natural.call("refresh_screen_bounds")
	var scale_factor := tree_height / frame_size.y
	natural.position = Vector2(0.0, -tree_height * 0.5)
	natural.scale = Vector2.ONE * scale_factor
	var corrupted_texture := AtlasTexture.new()
	corrupted_texture.atlas = CORRUPTED_ATLAS
	corrupted_texture.region = corrupted_region
	corrupted.texture = corrupted_texture
	corrupted.position = Vector2(0.0, -tree_height * 0.49)
	corrupted.scale = Vector2.ONE * (tree_height / corrupted_region.size.y)
