# Plataformas bajables

Instancia `res://scenes/components/plataforma_bajable.tscn` en el nivel y colócala donde quieras. El rectángulo verde es una referencia visual que puedes sustituir por arte propio. Ajusta la anchura de la colisión y del dibujo para que coincidan. Si modificas la forma de una instancia, haz único su recurso Shape para no cambiar las demás.

Nahui puede saltar desde abajo y aterrizar encima. Para bajar, pulsa S o mueve el joystick hacia abajo mientras está apoyado. Suelta y vuelve a pulsar para bajar otra plataforma. La animación aérea existente se activa al caer. La plataforma tiene que mantener su grupo `plataformas_bajables`, el nodo rectangular `Colision`, la colisión en una dirección y la capa 1.
