@tool
extends Node2D
## Terreno reutilizable del Valle. Los Path2D son la fuente editable de forma.

@export var world_width: float = 5400.0
@export var sketch_width: float = 1018.0
@export var ground_reference_y: float = 456.0

@onready var left_profile: Path2D = $PerfilColisionIzquierdo
@onready var right_profile: Path2D = $PerfilColisionDerecho
@onready var cave_profile: Path2D = $PerfilCueva
@onready var visuals: Node2D = $VisualesTerreno
@onready var collisions: StaticBody2D = $ColisionesTerreno

func _ready() -> void:
	z_as_relative = false
	for profile in [left_profile, right_profile, cave_profile]:
		if profile.curve and not profile.curve.changed.is_connected(_rebuild):
			profile.curve.changed.connect(_rebuild)
	_rebuild()

func map_terrain_point(point: Vector2) -> Vector2:
	return Vector2(point.x / sketch_width * world_width, ground_reference_y + (point.y - 202.0) * 0.94)

func _profile_points(profile: Path2D) -> PackedVector2Array:
	var result := PackedVector2Array()
	if profile.curve:
		for i in range(profile.curve.point_count):
			result.append(profile.position + profile.curve.get_point_position(i))
	return result

func surface_segments() -> Array[PackedVector2Array]:
	# Los Path2D ya contienen coordenadas del mundo (hasta X=5400); no volver a escalarlos como bocetos.
	return [_profile_points(left_profile), _profile_points(right_profile)]

func _convert(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in points:
		result.append(map_terrain_point(p))
	return result

func cave_boundary_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	if cave_profile.curve:
		for i in range(cave_profile.curve.point_count):
			points.append(cave_profile.transform * cave_profile.curve.get_point_position(i))
	return points

func solid_points() -> PackedVector2Array:
	var surfaces := surface_segments()
	var result := surfaces[0].duplicate()
	result.append_array(cave_boundary_points())
	for i in range(1, surfaces[1].size()):
		result.append(surfaces[1][i])
	result.append(Vector2(world_width,1200))
	result.append(Vector2(0,1200))
	return result

func grounded_spawn_position(marker: Marker2D, fallback_position: Vector2) -> Vector2:
	if not is_instance_valid(marker):
		return fallback_position
	var spawn_x := marker.position.x
	var vertical_offset := marker.position.y - ground_reference_y
	return Vector2(spawn_x, terrain_y(spawn_x) + vertical_offset)

func terrain_y(world_x: float) -> float:
	var x := clampf(world_x,0.0,world_width)
	var candidates := surface_segments()
	var cave_floor := PackedVector2Array()
	var cave := cave_boundary_points()
	for i in range(11): cave_floor.append(cave[i])
	candidates.append(cave_floor)
	for segment in candidates:
		for i in range(segment.size()-1):
			var a := segment[i]; var b := segment[i+1]
			if x >= a.x and x <= b.x:
				return lerpf(a.y,b.y,inverse_lerp(a.x,b.x,x))
	return ground_reference_y

func _rebuild() -> void:
	if not is_inside_tree(): return
	if not is_instance_valid(visuals) or not is_instance_valid(collisions): return
	for child in visuals.get_children(): child.free()
	for child in collisions.get_children(): child.free()
	var cave := cave_boundary_points()
	var interior := Polygon2D.new(); interior.name = "InteriorCueva"; interior.polygon = cave; interior.color = Color("#0b1918"); interior.z_index = -2; visuals.add_child(interior)
	var soil := Polygon2D.new(); soil.name = "MasaDeTierra"; soil.polygon = solid_points(); soil.color = Color("#202b27"); visuals.add_child(soil)
	var puntos_suelo_cueva := PackedVector2Array()
	var cave_points := cave_boundary_points()
	for i in range(11): puntos_suelo_cueva.append(cave_points[i])
	var moss := Line2D.new(); moss.name = "MusgoCueva"; moss.points = puntos_suelo_cueva; moss.width = 12; moss.default_color = Color("#285b3e"); moss.z_index = 1; visuals.add_child(moss)
	var crystal := Polygon2D.new(); crystal.name = "CristalCueva"; crystal.position = map_terrain_point(Vector2(875,430)); crystal.polygon = PackedVector2Array([Vector2(-12,18),Vector2(0,-30),Vector2(12,18),Vector2(0,12)]); crystal.color = Color("#48bd83"); crystal.z_index = 1; visuals.add_child(crystal)
	for segment in surface_segments():
		var grass_points := segment.duplicate()
		for i in range(segment.size()-1,-1,-1): grass_points.append(segment[i]+Vector2(0,28))
		var grass := Polygon2D.new(); grass.name = "FranjaCesped"; grass.polygon = grass_points; grass.color = Color("#527c4e"); visuals.add_child(grass)
		var edge := Line2D.new(); edge.name = "BordeCesped"; edge.points = segment; edge.width = 6; edge.default_color = Color("#8eaf62"); edge.z_index = 1; visuals.add_child(edge)
	var physical_paths := surface_segments(); physical_paths.append(puntos_suelo_cueva)
	for i in range(10, cave_points.size()-1):
		physical_paths.append(PackedVector2Array([cave_points[i],cave_points[i+1]]))
	for path in physical_paths:
		for i in range(path.size()-1):
			var shape := SegmentShape2D.new(); shape.a = Vector2.ZERO; shape.b = path[i+1]-path[i]
			var collider := CollisionShape2D.new(); collider.shape = shape; collider.position = path[i]; collisions.add_child(collider)
