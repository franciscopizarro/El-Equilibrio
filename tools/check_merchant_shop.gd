extends SceneTree
func _initialize():
 call_deferred("run_check")
func run_check():
 var packed = load("res://scenes/levels/tienda_del_valle.tscn")
 assert(packed != null)
 var shop = packed.instantiate()
 var prop = shop.get_node("Ambientacion/Mostrador")
 var image = prop.get_node("Imagen")
 var saved = image.transform
 root.add_child(shop)
 assert(image.transform == saved, "El inicio debe respetar la posición y escala guardadas")
 var collision = prop.get_node("Cuerpo/Colision")
 assert(collision.position.is_equal_approx(image.transform * (image.get_rect().position + prop.cuerpo_en_imagen.get_center())))
 image.position += Vector2(12, -8)
 await process_frame
 await process_frame
 assert(collision.position.is_equal_approx(image.transform * (image.get_rect().position + prop.cuerpo_en_imagen.get_center())))
 var camera = shop.get_node("CamaraAlmacen")
 assert(root.get_camera_2d() == camera)
 var background = shop.get_node("Ambientacion/Fondo")
 var center = background.to_global(background.get_rect().get_center())
 assert(camera.global_position.is_equal_approx(center))
 var previous_zoom = camera.zoom.x
 background.scale *= 0.5
 await process_frame
 await process_frame
 assert(is_equal_approx(camera.zoom.x, previous_zoom * 2.0))
 print("SHOP_CAMERA_OK: encuadre automático, posición conservada y colisiones sincronizadas")
 quit()
