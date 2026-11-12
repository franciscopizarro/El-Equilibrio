extends SceneTree
const Progress = preload("res://scripts/temple_progress.gd")
func _initialize() -> void:
	call_deferred("bake")
func own_children(node: Node, scene: Node) -> void:
	for child in node.get_children():
		child.owner = scene
		own_children(child, scene)
func bake() -> void:
	for id in Progress.PATHS:
		var path: String = Progress.PATHS[id]
		var zone = load(path).instantiate()
		root.add_child(zone)
		zone.set_physics_process(false)
		zone.temple_hud.free()
		zone.temple_hud = null
		own_children(zone, zone)
		var packed := PackedScene.new()
		assert(packed.pack(zone) == OK)
		assert(ResourceSaver.save(packed, path) == OK)
		zone.free()
	print("TEMPLE_SCENES_BAKED")
	quit()
