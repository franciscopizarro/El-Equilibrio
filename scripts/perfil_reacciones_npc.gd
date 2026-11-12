extends Resource
@export_group("Qué le afecta")
@export var hechos_desencadenantes: Array[String] = ["agresion_nahui"]
@export_group("Personalidad")
@export_enum("Ignorar", "Apartarse", "Defender", "Decidir") var al_presenciar := "Defender"
@export_enum("Ignorar", "Apartarse", "Vengarse", "Decidir") var al_enterarse := "Decidir"
@export_enum("Apartarse", "Defender") var al_recibir_golpe := "Defender"
## Decidir elige una vez por recuerdo y guarda la decisión.
@export_range(0.0, 1.0, 0.05) var probabilidad_venganza := 0.5
@export var exigir_testimonio_directo := false
@export_group("Venganza")
@export_range(0.0, 60.0, 0.5) var demora_venganza := 4.0
@export_range(40.0, 1500.0, 10.0) var distancia_activacion := 420.0
@export_range(0.0, 1.0, 0.05) var proporcion_vida_minima := 0.25
@export_range(50.0, 3000.0, 25.0) var limite_persecucion := 800.0
@export var evitar_precipicios := true
@export_group("Precaución")
@export_range(0.0, 500.0, 10.0) var distancia_precaucion := 170.0

@export_group("Aviso de intención")
@export var aviso_venganza := "¡No voy a dejar pasar lo que hiciste!"
@export_range(0.5, 10.0, 0.5) var tiempo_minimo_aviso := 2.0
@export_group("Reconciliación")
@export var aceptar_compensacion := true
@export_range(0, 100000, 1) var costo_compensacion := 25
@export_range(40.0, 300.0, 5.0) var distancia_acuerdo := 150.0
