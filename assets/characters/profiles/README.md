# Perfiles visuales reemplazables

Los perfiles de esta carpeta contienen únicamente recursos de presentación: animaciones, anclaje, escala y procedencia. Las fichas de personaje en `data/npcs/` referencian estos perfiles junto con estadísticas y diálogo. Las colisiones y el comportamiento siguen en los actores.

## Agregar un NPC

Duplica una ficha de `data/npcs/` y asígnale un ID, valores base y perfiles visuales. Para un guion propio, duplica un recurso de `data/dialogues/` y enlázalo en la ficha. Las claves nuevas deben tener sus traducciones en `localization/game.csv`. Los NPC genéricos pueden reutilizar `generic_villager.tres` y conservar progreso de conversación independiente por instancia.

## Perfiles

- `player.tres`: protagonista, tanto en el valle como en niveles cenitales.
- `villager.tres`: aldeanos neutrales y sus animaciones base.
- `village_chief.tres`: MiniJefe; su escala física especial sigue definida por la lógica del jefe.
- `guardian.tres`: Guardiana neutral.
- `corrupted_placeholder.tres`: aspecto provisional compartido por los habitantes corruptos y la Guardiana corrupta. Para darles apariencias distintas, duplica el perfil y asigna la copia en las fichas correspondientes.

## Reemplazar una hoja

1. Crear o importar un recurso `SpriteFrames` con nombres compatibles: `idle`, `walk`, `jump`, `attack`, `cast`, `hurt`, `death` y `talk`. El juego admite algunos alias comunes.
2. Abrir el perfil del rol en esta carpeta y asignar el recurso en `Sprite Frames`.
3. Ajustar `World Offset`, `World Scale` y, si corresponde, los valores `Top Down` hasta apoyar los pies sobre el terreno. Estas propiedades no mueven ni escalan las colisiones.
4. Registrar autor/licencia en `Source Credit` y cambiar `Source Status` a `definitivo` cuando el permiso esté confirmado.
5. Tras aprobar el reemplazo en el juego, retirar las hojas temporales y su código generador si ningún otro perfil las usa. Así no quedan versiones antiguas importadas ni incluidas en una exportación futura.

Los perfiles actuales todavía dejan `Sprite Frames` vacío y usan las hojas temporales LPC como respaldo. Los perfiles corruptos sin hoja propia muestran las formas geométricas corruptas, nunca el sprite natural por accidente.

Para futuros fondos de título, retratos y otros gráficos, guardar cada recurso en su carpeta temática (`assets/ui/`, `assets/environment/`) y asignarlo mediante un recurso o propiedad exportada; evitar rutas visuales nuevas dispersas por la lógica del nivel.
