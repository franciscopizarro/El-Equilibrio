extends Node  # Ajusta el daño del NPC según el nivel leído desde su ficha de balance.

@export_group("Multiplicador por nivel")
@export_range(1.0, 5.0, 0.05) var multiplicador_nivel_2 := 1.5  # Daño relativo para un NPC de nivel 2.
@export_range(0.0, 2.0, 0.05) var incremento_por_nivel := 0.1  # Aumento adicional por cada nivel sobre el 2.

func aplicar_a_nivel(nivel: int, danio_base: float) -> float:  # Devuelve el daño final sin modificar la ficha original del CSV.
	if nivel < 2:  # Deja al nivel 1 con su daño base.
		return danio_base  # No aplica aumento a los niveles iniciales.
	var multiplicador := multiplicador_nivel_2 + float(nivel - 2) * incremento_por_nivel  # Sube 0,1 por cada nivel a partir del 2.
	return danio_base * multiplicador  # Calcula el daño final desde el valor base del CSV.
