extends Resource
class_name PlayerMotionSettings

@export_group("Movimiento")
@export var impulso_salto := -450.0
@export var velocidad_cenital := 210.0
@export var extra_velocidad_aire := 30.0
@export_range(0.0, 1.0, 0.01) var duracion_aterrizaje := 0.16
@export_group("Transiciones visuales")
@export_range(0.0, 0.5, 0.01) var duracion_caminar_a_correr := 0.20
@export_range(0.0, 0.5, 0.01) var duracion_carrera_a_salto := 0.17
@export_range(0.0, 0.5, 0.01) var duracion_caida_a_carrera := 0.17
@export_range(0.0, 0.5, 0.01) var duracion_salto_a_caminar := 0.20
@export_group("Acciones")
@export_range(0.01, 3.0, 0.01) var duracion_ataque := 0.54
@export_range(0.01, 3.0, 0.01) var recarga_ataque := 0.62
@export_range(0.01, 3.0, 0.01) var duracion_magia := 0.55
@export_range(0.01, 3.0, 0.01) var recarga_magia := 0.95
@export var acciones_simultaneas := false
