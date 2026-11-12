extends Node2D

func _ready() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw

	var imagen = $Captura.get_texture().get_image()
	var resultado = imagen.save_png("res://capa_exportada.png")

	if resultado == OK:
		print("Imagen guardada en la carpeta del proyecto.")
	else:
		push_error("No se pudo guardar la imagen.")
