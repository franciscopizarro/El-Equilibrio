# Estatuas de los guardianes

Siete guardianes de piedra para el templo y la selva: jaguar, serpiente emplumada, águila, guardián alado, agua, raíces y sol. Son diseños de fantasía mesoamericana.

Cada `estatua_*_v1.png` tiene fondo transparente y su escena correspondiente en `scenes/props/estatuas/`. Las escenas tienen el origen en la base del pedestal, filtro Nearest y representación decorativa sin colisión. Arrastrar una escena al nivel y mover su nodo raíz permite colocarla sin reajustar el anclaje. Para bloquear el paso, añadir un cuerpo estático y una colisión adaptada al pedestal.

`scenes/props/estatuas/galeria_estatuas.tscn` muestra las siete piezas juntas. Se puede ejecutar con F6. Las imágenes mantienen los píxeles de la fuente, con alturas cercanas a 380 px y anchuras variables de 220 a 260 px. No se amplió la imagen pequeña para obtenerlas.

## Fuentes y recortes

SpriteCook devolvió una versión pixel procesada de 128 × 192 px, demasiado pequeña para la colección. Se conserva como `estatuas_guardianes_original_v1.png`. Se recuperó la fuente original de la misma generación, de 1376 × 768 px, guardada como `estatuas_guardianes_fuente_v1.png`. Contiene siete figuras, aunque se habían pedido seis.

Se retiró el fondo blanco y el borde claro adyacente mediante una máscara de color, manteniendo el original. La colección con transparencia es `estatuas_guardianes_transparente_v1.png`. Los recortes exactos que produjeron las piezas están en `recortes_v1.json`. Los siete PNG conservan su escala original y se verificaron sobre fondo oscuro en Godot.

Generado con SpriteCook, Nano Banana 2.1, fuente 1K, una lámina, usando el templo ornamentado como guía de estilo. Coste: 12 créditos. Asset ID: `cb72b5c7-a7d4-4dcd-a332-4031ebd7e8ad`. El manifiesto `spritecook-assets.json` identifica la versión pixel original; las piezas grandes son derivados de su fuente original.
