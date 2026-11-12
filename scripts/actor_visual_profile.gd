@tool  # Permite editar los perfiles visuales directamente desde el Inspector de Godot.
extends Resource  # Guarda la apariencia y el anclaje sin incluir físicas ni comportamiento.

@export var sprite_frames: SpriteFrames  # Recurso animado que reemplazará el aspecto temporal cuando esté listo.
@export_enum("temporal", "definitivo") var source_status := "temporal"  # Señala si el recurso asignado todavía es provisional.
@export var source_credit := ""  # Registra autor, licencia o URL cuando se confirme el origen del sprite.
@export var sprite_faces_right := false  # Declara hacia qué lado mira la hoja sin reflejar los demás personajes.
@export var world_offset := Vector2(0.0, -40.0)  # Ajusta el apoyo de los pies en el mundo lateral.
@export var world_scale := Vector2.ONE  # Escala el dibujo sin cambiar la colisión del personaje.
@export var top_down_offset := Vector2(-32.0, -32.0)  # Centra el dibujo en personajes con vista cenital.
@export var top_down_scale := Vector2.ONE  # Permite un tamaño independiente dentro de escenas cenitales.

func has_replacement() -> bool:  # Indica si el perfil ya tiene una hoja de animación asignada.
	return sprite_frames != null and not sprite_frames.get_animation_names().is_empty()  # Rechaza recursos vacíos para conservar el aspecto de respaldo.
