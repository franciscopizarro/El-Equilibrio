extends CanvasLayer
## Presentación en menu_pausa.tscn; aquí solo se conectan acciones.
signal resume_requested
signal main_menu_requested
signal restart_requested
signal quit_requested
signal save_requested
signal load_requested
signal continue_saved_requested

@onready var overlay: ColorRect = $Sombra
@onready var pause_panel: PanelContainer = $Panel
@onready var save_notice: AcceptDialog = $AvisoGuardado

func _ready() -> void:
	$Panel/Opciones/Continuar.pressed.connect(resume_requested.emit)
	$Panel/Opciones/Guardar.pressed.connect(save_requested.emit)
	$Panel/Opciones/Cargar.pressed.connect(load_requested.emit)
	$Panel/Opciones/UltimoGuardado.pressed.connect(continue_saved_requested.emit)
	$Panel/Opciones/Inicio.pressed.connect(main_menu_requested.emit)
	$Panel/Opciones/Reiniciar.pressed.connect(restart_requested.emit)
	$Panel/Opciones/Salir.pressed.connect(quit_requested.emit)
	hide_menu()

func show_save_notice(message: String) -> void:
	save_notice.dialog_text = message
	save_notice.popup_centered()

func show_menu() -> void:
	show()

func hide_menu() -> void:
	hide()
