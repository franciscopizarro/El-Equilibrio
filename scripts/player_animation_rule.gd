extends Resource
class_name PlayerAnimationRule

@export_enum("Reposo", "Caminar", "Correr", "Subida", "Caída", "Aterrizaje", "Caminar a correr", "Carrera a salto", "Caída a carrera", "Salto a caminar", "Ataque", "Lanzar magia", "Recibir daño", "Muerte") var estado := "Reposo"
@export var animacion: StringName = &"idle"
@export var respaldo: StringName = &"idle"
@export_range(0.1, 4.0, 0.05) var velocidad := 1.0
## Ajusta solo la imagen y las capas de equipo, sin mover la cápsula física.
@export var desplazamiento := Vector2.ZERO
@export var escala := Vector2.ONE

func estado_interno() -> String:
	# También acepta fichas antiguas que todavía guarden el identificador inglés.
	return {"Reposo": "idle", "Caminar": "walk", "Correr": "run", "Subida": "rise", "Caída": "fall", "Aterrizaje": "land", "Caminar a correr": "walk_to_run", "Carrera a salto": "run_to_jump", "Caída a carrera": "fall_to_run", "Salto a caminar": "fall_to_walk", "Ataque": "attack", "Lanzar magia": "cast", "Recibir daño": "hurt", "Muerte": "death"}.get(estado, estado)
