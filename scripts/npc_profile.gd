extends Resource
class_name PerfilPersonajeNPC
const PERFIL_REACCIONES = preload("res://scripts/perfil_reacciones_npc.gd")
const PERFIL_SOCIAL = preload("res://scripts/perfil_vida_social.gd")

@export_group("Identidad")
@export var id_personaje := "aldeano_generico"
@export var clave_nombre := "NPC_GENERIC_NAME"
@export var perfil_dialogo: Resource

@export_group("Apariencia")
@export var perfil_visual: Resource
@export var perfil_visual_corrupto: Resource

@export_group("Valores base")
@export_range(1, 99, 1) var nivel_personaje := 1
@export var vida_maxima := 50.0
@export var aliento_maximo := 100.0
@export var mana_maximo := 0.0
@export var regeneracion_mana := 0.0
@export var velocidad_movimiento := 88.0
@export var danio_ataque := 12.0
@export var afinidad_inicial_jugador := "neutral"
@export var agilidad := 10.0
@export var armadura := 0.0

@export_group("Patrulla")
@export var velocidad_patrulla := 42.0
@export_range(0.0, 1000.0, 1.0) var rango_patrulla := 0.0
@export_range(0.0, 10.0, 0.1) var duracion_pausa_patrulla := 1.0

@export_group("Memoria propia")
@export var recuerdos_iniciales: Array[String] = []

@export_group("Vida social")
@export var perfil_vida_social: PERFIL_SOCIAL

@export_group("Personalidad y reacciones")
@export var perfil_reacciones: PERFIL_REACCIONES

@export_group("Comportamiento")
@export var es_minijefe := false
@export var es_guardiana := false
@export var escala_personaje := Vector2.ONE
