extends SceneTree
const NAMES := ["jaguar", "serpiente", "aguila", "guardian_alado", "agua", "raices", "sol"]
const LABELS := ["Jaguar", "Serpiente emplumada", "Águila", "Guardián alado", "Agua", "Raíces", "Sol"]
func _initialize() -> void:
	call_deferred("build_gallery")
func label(parent: Node, text: String, at: Vector2, size: int) -> void:
	var node := Label.new()
	node.text = text
	node.position = at
	node.add_theme_font_size_override("font_size", size)
	parent.add_child(node)
	node.owner = parent
func build_gallery() -> void:
	root.size = Vector2i(1920, 800)
	root.content_scale_size = Vector2i(1920, 800)
	var gallery := Node2D.new()
	gallery.name = "GaleriaEstatuasGuardianes"
	gallery.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(gallery)
	var background := Polygon2D.new()
	background.polygon = PackedVector2Array([Vector2.ZERO, Vector2(1920, 0), Vector2(1920, 800), Vector2(0, 800)])
	background.color = Color("101c24")
	gallery.add_child(background)
	background.owner = gallery
	label(gallery, "ESTATUAS · GUARDIANES DEL TEMPLO", Vector2(32, 24), 34)
	label(gallery, "7 piezas separadas · piedra tallada, jade y vegetación", Vector2(32, 75), 23)
	for i in range(NAMES.size()):
		var texture: Texture2D = load("res://assets/environment/estatuas/estatua_%s_v1.png" % NAMES[i])
		assert(texture != null and texture.get_height() > 300)
		assert(texture.get_image().get_used_rect().size != Vector2i.ZERO)
		var statue := Node2D.new()
		statue.name = "Estatua_%s" % NAMES[i]
		statue.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sprite := Sprite2D.new()
		sprite.name = "Imagen"
		sprite.centered = false
		sprite.texture = texture
		sprite.position = Vector2(-texture.get_width() * 0.5, -texture.get_height())
		statue.add_child(sprite)
		sprite.owner = statue
		var packed := PackedScene.new()
		assert(packed.pack(statue) == OK)
		assert(ResourceSaver.save(packed, "res://scenes/props/estatuas/estatua_%s.tscn" % NAMES[i]) == OK)
		gallery.add_child(statue)
		statue.position = Vector2(145 + i * 270, 640)
		statue.owner = gallery
		sprite.owner = gallery
		label(gallery, LABELS[i], Vector2(45 + i * 270, 680), 23)
	var packed_gallery := PackedScene.new()
	assert(packed_gallery.pack(gallery) == OK)
	assert(ResourceSaver.save(packed_gallery, "res://scenes/props/estatuas/galeria_estatuas.tscn") == OK)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/concepts/selva_guardianes/estatuas_muestra_v1.png")
	gallery.free()
	print("GUARDIAN_STATUES_OK: 7 transparent sprites, individual scenes and saved gallery")
	quit()
