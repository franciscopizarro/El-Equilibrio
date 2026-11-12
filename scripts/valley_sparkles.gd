@tool
extends Node2D
class_name ValleySparkles

@export_range(0, 200, 1) var sparkle_count := 42:
	set(value):
		sparkle_count = value
		_rebuild_if_ready()
@export_range(500.0, 10000.0, 100.0) var region_width := 1850.0:
	set(value):
		region_width = value
		_rebuild_if_ready()
@export var sparkle_color := Color(0.78, 0.82, 0.65, 0.62):
	set(value):
		sparkle_color = value
		_rebuild_if_ready()
@export_range(1.0, 8.0, 0.5) var minimum_radius := 1.0
@export_range(1.0, 8.0, 0.5) var maximum_radius := 3.0

func _ready() -> void:
	_rebuild()

func _rebuild_if_ready() -> void:
	if is_inside_tree():
		_rebuild()

func _rebuild() -> void:
	for child in get_children():
		child.free()
	for index in range(sparkle_count):
		var sparkle := Polygon2D.new()
		sparkle.name = "Destello_%02d" % (index + 1)
		var radius := lerpf(minimum_radius, maximum_radius, float(index % 3) * 0.5)
		sparkle.polygon = _circle_polygon(radius)
		sparkle.position = Vector2(float((index * 173) % int(region_width)) + 20.0, float(235 + (index * 71) % 300))
		sparkle.color = sparkle_color
		add_child(sparkle)

func _circle_polygon(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for side in range(8):
		var angle := TAU * float(side) / 8.0
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points
