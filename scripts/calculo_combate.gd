extends RefCounted
## La misma regla para cualquier atacante y defensor.

static func calcular(danio_base: float, atributo: float, escalado: float, armadura_defensor: float, agilidad_defensor: float, agilidad_atacante: float) -> float:
	var defensa := armadura_defensor + agilidad_defensor - agilidad_atacante
	return maxf(0.0, danio_base + atributo * escalado - defensa)
