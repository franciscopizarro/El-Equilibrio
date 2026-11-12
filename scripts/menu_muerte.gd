extends CanvasLayer
## Comparte el tema del menú de pausa y queda editable desde su escena.
signal recargar_solicitado
signal menu_principal_solicitado

func _ready() -> void:
	$Panel/Opciones/Recargar.pressed.connect(recargar_solicitado.emit)
	$Panel/Opciones/MenuPrincipal.pressed.connect(menu_principal_solicitado.emit)
	hide()

func mostrar() -> void:
	$Panel/Opciones/Aviso.text = ""
	show()
	$Panel/Opciones/Recargar.grab_focus()

func mostrar_error(mensaje: String) -> void:
	$Panel/Opciones/Aviso.text = mensaje
