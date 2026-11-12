extends Area2D  # Representa un área de interacción que lleva a otra escena.

@export var destination_scene: PackedScene  # Define desde el Inspector qué escena se abre al activar este actuador.
@export var entry_prompt := "PULSA E PARA ENTRAR AL TEMPLO DEL AGUA"
@export var sealed_prompt := "EL TEMPLO ESTÁ SELLADO"
@export var required_progress_flags: PackedStringArray = PackedStringArray(["chief_defeated", "nalo_defeated"])

func is_unlocked(quest_manager: Node) -> bool:
	if not is_instance_valid(quest_manager) or not quest_manager.has_method("has_flag"):
		return false
	for flag_name in required_progress_flags:
		if not bool(quest_manager.call("has_flag", flag_name)):
			return false
	return true
