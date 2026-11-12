# Interior del almacén

Abrí `scenes/levels/tienda_del_valle.tscn` en 2D.

- `Ambientacion/Fondo`: imagen completa; ajustá Transform > Scale uniformemente y Position si lo necesitás.
- `Ambientacion/Mostrador`: cambiá **Tamano relativo** (inicial 0,20) para redimensionar imagen y colisión juntas. Podés mover el nodo padre o su Sprite2D Imagen: la posición guardada se respeta al ejecutar y la colisión sigue al Sprite.
- `Ambientacion/Provisiones`: mismo control, inicialmente 0,16 y posición (1140, 540).
- No cambies Transform > Scale de los muebles: usá Tamano relativo para que las formas físicas sigan con escala 1.
- `Cuerpo/Colision` se genera en el editor y al ejecutar. `Cuerpo en imagen` permite ajustar el rectángulo físico sobre la región original; excluye la balanza y los frascos del mostrador.
- El suelo físico empieza en Y=540; `PisoFisico/ColisionSuelo` tiene centro Y=600 y alto 120. Si movés el suelo, ajustá también los apoyos de los muebles, la entrada y el comerciante (sus orígenes están unos 4 píxeles por encima del apoyo físico).

Los personajes conservan su escala del juego (cápsulas de unos 76 píxeles); el cuerpo del mostrador tiene 56 píxeles de alto. Ivo patrulla 20 unidades alrededor del mostrador. CamaraAlmacen ajusta su posición y zoom al rectángulo de Ambientacion/Fondo, incluso si movés o escalás el fondo. Al salir se vuelve a activar la cámara del jugador sin modificar su configuración. Los muebles bloquean al jugador en la capa física 4; Ivo puede caminar detrás de ellos.

Los PNG originales se conservan completos. Los dos grupos del primer plano se seleccionan mediante regiones de Sprite2D, sin modificar la imagen fuente.

## Mover y escalar las imágenes
Los Sprite2D Imagen del mostrador y las provisiones conservan Position, Scale y Rotation del editor. Sus colisiones se sincronizan al transformar el Sprite. Tamano relativo multiplica su escala actual. Los valores de suelo y muebles indicados arriba son los valores iniciales; respetamos las posiciones que después guardes en tu escena.

