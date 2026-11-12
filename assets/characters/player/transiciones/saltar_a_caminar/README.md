# Salto a caminar

Siete cuadros originales de `edicion sprite mov flu/saltar a caminar`: 0017, 0025, 0033, 0041, 0049, 0057 y 0065. La primera parte del salto ya se reproduce según la altura del personaje, así que esta secuencia empieza al aterrizar mientras Nahui avanza sin correr.

La animación `fall_to_walk` dura inicialmente 0,20 segundos. Ajusta su duración en `data/player/movimiento_nahui.tres` y su escala o desplazamiento en la regla `Salto a caminar` del nodo `Estados` de `scenes/characters/nahui.tscn`. Los cuadros posteriores son casi iguales al último seleccionado y no se copiaron.
