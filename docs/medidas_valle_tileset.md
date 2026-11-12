# Medidas del valle y preparación del tileset

Estado: correcciones técnicas aplicadas; cinco árboles naturales con brisa están integrados; las variantes de suelo quedaron reservadas para colocación manual. Las contrapartes húmedas y corruptas siguen como propuestas.
Fuente: geometría de scripts/main.gd, escena res://scenes/levels/nivel_1.tscn, configuración de cámara y cápsula física. Los tamaños de sprites existentes no determinan las medidas propuestas.

## Correcciones aplicadas
- Cámara exterior con zoom 1, también al regresar del templo. El encuadre base pasa a 1280×720 unidades. Reduce una escala fraccionaria, aunque el escalado de ventana todavía puede introducirla.
- Fondos con escala uniforme y cobertura calculada según cámara, recorrido y proporción de pantalla. Se conserva el desplazamiento relativo de 0,16 para el fondo y 0,38 para el bosque. Las imágenes provisionales pueden quedar más recortadas para cubrir la vista, pero no se deforman.
- La vista general del editor repite los fondos proporcionalmente como referencia; no representa una cámara de juego concreta.
- Bordes del suelo con densidad uniforme en ambos ejes. La última pieza se recorta mediante la región del Sprite2D, evitando estiramiento. Sprite2D redondea internamente su rectángulo: se tolera como máximo un píxel (0,9 unidades). Los empalmes artísticos dependen todavía del atlas provisional.
- Techo de la cueva elevado 30,08 unidades, sin desplazar su suelo. Boca, roca, superficie y colisiones consultan los mismos puntos.
- La altura de apoyo consulta los segmentos físicos y el suelo de la boca: ya no interpola una superficie imaginaria atravesando la entrada.

## Medidas actuales
| Elemento | Medida en unidades Godot |
|---|---:|
| Ancho del mundo | 5400 |
| Límites de cámara | X 0–5400; Y 0–900 |
| Encuadre base 16:9 | 1280×720 |
| Encuadre 20:9 con alto lógico 720 | 1600×720 |
| Superficie exterior | Y 456–637,42 |
| Cueva: caja envolvente | 2333,99×219,02 |
| Cueva: límites | X 2705,30–5039,29; Y 503–722,02 |
| Altura libre vertical mínima del túnel | 110,48 (antes: 80,40) |
| Cápsula física del jugador | 36×75; base local Y=4 |
| Extremos de boca | (2705,30;606,40) y (2832,61;503) |

La caja de la cueva no es un rectángulo transitable: incluye curvas y túnel. El relleno del terreno llega hasta Y=1200. El mundo ocupa 4,22 anchos de encuadre base; el recorrido de cámara es menor por sus límites.

El nivel usa segmentos libres, no una cuadrícula. Pendientes exteriores aproximadas: 0°, 10,3°, −7,5°, 0°, 10,5°, −30,3°, −19,5°, 0°. Un tileset limitado a pendientes de 45° no encaja directamente.

## Cobertura necesaria de fondos
Ancho mínimo de contenido en mundo, incluyendo margen de 4 unidades y recorrido completo, para imágenes sin repetición:

| Vista | Fondo lejano | Bosque intermedio |
|---|---:|---:|
| 1280×720 | 1943,2 | 2849,6 |
| 1600×720 | 2212 | 3048 |
| 1680×720 | 2279,2 | 3097,6 |

La cobertura vertical necesaria es al menos 904 unidades en estas vistas. Una ventana de 1024 de alto necesita 1028. Son requisitos de cobertura, no tamaños obligatorios de archivo: dependen de la densidad aprobada y de si usamos repetición horizontal.

## Variantes elegidas para pendientes
Se conservarán ambas láminas SpriteCook bajo `assets/environment/propuestas/valle_pendientes/`; su índice está en `data/environment_visuals.csv`. Las copias de trabajo quitan las líneas guía blancas opacas; los archivos `_fuente.png` preservan las descargas originales.

SpriteCook entregó láminas de 256×256 con celdas visibles de 64×64. Las diagonales producidas rondan 45°, mientras que las colisiones reales del valle tienen pendientes aproximadas de 7,5° a 30,3°. Por eso, no se estirarán ni se asignarán directamente a la colisión: se usarán como fuentes para recortar o adaptar bordes siguiendo cada segmento y manteniendo intacta la física. Las texturas todavía no están activas en la escena.
## Especificación artística pendiente de aprobación
Propuesta: relleno repetible de roca/tierra sobre el polígono físico, banda de borde siguiendo sus pendientes y piezas de transición. Mantener una línea de apoyo explícita y anclajes consistentes.

| Recurso | Tamaño candidato en mundo |
|---|---|
| Rellenos de tierra y roca | Módulos 64×64 |
| Bordes | 128–256 de largo; 24–48 de profundidad |
| Hierba frontal | Grupos de 32–96 de ancho; 8–16 de alto |
| Vegetación decorativa | 64–160 de ancho; 24–64 de alto |
| Árbol mediano completo | 192–384 de ancho; 320–512 de alto |
| Árbol grande completo | 384–512 de ancho; 512–640 de alto |
| Cripta | Suelo, techo, paredes y transiciones separados |

Estos tamaños son propuestas, no se han aplicado. Píxeles de archivo y unidades solo coinciden con densidad de un píxel por unidad. La hierba puede cubrir parte del calzado, pero no debe compensar un anclaje incorrecto. Los árboles pertenecen al mundo; no deben estar pegados a los bordes de la pantalla.

Natural: exuberante y luminoso. Corrupto: húmedo y misterioso. Ambas versiones deben compartir dimensiones y anclajes; la corrupción cambia presentación, no colisiones.

El Templo del Agua requiere un conjunto cenital separado: su implementación actual construye un piso de 1280×720, no toda la planta cuadrada de la ilustración anterior.

## Verificación reproducible
Ejecutar Godot con --headless --path <proyecto> --script res://tools/check_valley_geometry.gd.

La comprobación usa funciones reales del nivel: triangulación, coincidencia de boca y contornos, altura de apoyo, cobertura en cuatro formatos de pantalla, recortes del borde y recorrido de ida/vuelta hasta el altar con una cápsula física de 36×75. No inicia una partida ni modifica guardados.

Resultados y vértices: medidas_valle_actuales.json. Plano: plano_colisiones_valle.svg. La comprobación automatizada no sustituye la revisión visual del arte ni una prueba en un teléfono real.

Antes de generar: acordar densidad de píxel, tamaños artísticos finales, sistema de transiciones y lista mínima de recursos con presupuesto. No se ha exportado APK.



## Suelo normal: colocación manual pendiente
Se retiró la integración automática para permitir colocar las piezas a mano en el editor. El nivel volvió a mostrar la franja geométrica verde y las colisiones permanecen intactas. El atlas recto existente se reserva para zonas horizontales; las dos hojas elegidas se reservan para pendientes.
