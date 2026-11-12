extends Resource
const CONVERSACION = preload("res://scripts/conversacion_ambiental.gd")
@export_group("Paseos y curiosidad")
@export var activo := true
@export_range(0.0, 3000.0, 10.0) var radio_paseo := 1000.0
@export_range(1.0, 100.0, 1.0) var velocidad_paseo := 52.0
@export_range(0.1, 20.0, 0.1) var pausa_minima := 1.0
@export_range(0.1, 30.0, 0.1) var pausa_maxima := 3.0
@export_range(0.0, 1.0, 0.05) var probabilidad_curiosear := 0.8
@export_range(0.0, 1000.0, 10.0) var longitud_minima_recorrido := 240.0
@export_range(10.0, 180.0, 1.0) var duracion_maxima_recorrido := 90.0
@export_range(5.0, 1800.0, 5.0) var descanso_visitas := 180.0
@export_range(5.0, 600.0, 5.0) var reintento_destino_bloqueado := 90.0
@export_group("Obstáculos")
@export var saltar_obstaculos := true
@export_range(100.0, 500.0, 10.0) var impulso_salto := 380.0
@export_range(50.0, 250.0, 5.0) var velocidad_horizontal_salto := 150.0
@export_range(25.0, 90.0, 5.0) var distancia_deteccion := 45.0
@export_group("Encuentros")
@export_range(0.0, 1000.0, 10.0) var radio_busqueda := 600.0
@export_range(40.0, 200.0, 5.0) var distancia_conversacion := 115.0
@export_range(1.0, 120.0, 1.0) var descanso_conversaciones := 65.0
@export_range(1.0, 10.0, 0.1) var segundos_por_linea := 4.0
@export_range(0.0, 200.0, 5.0) var diferencia_altura_maxima := 110.0
@export_range(1.0, 60.0, 0.5) var intervalo_busqueda_conversacion := 8.0
@export_range(0.0, 1800.0, 5.0) var descanso_mismo_tema := 240.0
@export_range(0.0, 1800.0, 5.0) var descanso_misma_persona_tema := 420.0
@export_range(0.0, 1.0, 0.05) var preferencia_por_oficio := 0.75
@export var conversaciones: Array[CONVERSACION] = []
