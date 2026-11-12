# Arboles temporales con brisa

Los cinco PNG procesados de `trees/temporary/` son tiras horizontales de ocho cuadros. Se conserva una copia exacta de cada descarga bajo `propuestas/arboles_brisa/fuentes/`; los recursos procesados eliminan el fondo gris y sus halos en toda la lámina, incluidos los huecos cerrados entre ramas, y mantienen el pixel art y su alfa para Godot. `tools/clean_tree_strips.py` permite repetir el tratamiento cuando se reemplacen las fuentes.

`main.gd` corta cada tira con `AtlasTexture`, reproduce el ciclo `brisa` a 8 fps y asigna las cinco variantes en orden cíclico a los árboles colocados en `tree_layout`. La escala normaliza la altura de los árboles a 210 unidades y ancla sus raíces al perfil del terreno. El mismo primer cuadro aparece en la previsualización del editor para que las posiciones sigan siendo editables.

Las posiciones iniciales se movieron para evitar la boca de la cueva y las rampas: los árboles que estaban en X=1260 y X=2780 ahora están en X=480 y X=2250, sobre tramos estables. Al activarse la corrupción, se mantiene el comportamiento previo: se oculta el árbol natural y aparece la variante corrupta del atlas existente. Las nuevas láminas solo reemplazan los árboles de la fase natural; aún no se han recibido versiones corruptas animadas equivalentes.

Cada recurso del juego se registra en `data/environment_visuals.csv`. Para cambiar una especie, reemplaza el PNG procesado conservando el nombre, las ocho celdas cuadradas y el alto por fotograma; actualiza también la fuente correspondiente si se quiere mantener el archivo original.
