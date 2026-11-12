# Movimiento y animación de Nahui

Abrí `scenes/characters/nahui.tscn` y seleccioná **Estados**.

## Ajustes

**Ajustes** apunta a `data/player/movimiento_nahui.tres`. Permite cambiar el impulso de salto, la velocidad cenital, el extra de velocidad aérea, el tiempo de aterrizaje y las duraciones y recargas de ataque y magia. La velocidad lateral base sigue en Nahui y el multiplicador de correr conserva su control anterior. Los valores iniciales mantienen las velocidades existentes.

**Acciones simultáneas** está desactivado: ataque y magia no empiezan durante otra acción ni mientras se muestra una reacción de daño. Activarlo permite solapar ataque y magia; las prioridades visuales siguen siendo muerte, daño, ataque y magia. El movimiento físico permanece independiente.

## Animaciones

Expandí **Animaciones** y la ficha del estado correspondiente. Hay diez: idle, walk, run, rise, fall, land, attack, cast, hurt y death. Cada ficha tiene animación, respaldo, velocidad de reproducción, desplazamiento y escala visual. Los nombres deben existir en los SpriteFrames de Presentacion/AnimatedSprite2D. La repetición y FPS de cada secuencia siguen configurándose en SpriteFrames; la velocidad de la ficha los multiplica. Desplazamiento y escala se aplican también a las capas del equipo sin cambiar las colisiones.

Las secuencias que todavía no existen usan su respaldo. Por defecto rise y fall comparten jump; land usa idle si falta una animación propia. Estas fichas son subrecursos editables de la escena: guardá Nahui después de modificarlas.

## Salto por altura

Seleccioná **Presentacion → Salto por altura**. Está activado para Nahui. El rayo mide desde los pies hasta el primer suelo físico bajo el personaje, en capas 1 y 4. Altura referencia salto px establece la altura que corresponde al último cuadro de subida. Fotogramas subida y Fotogramas bajada permiten ordenar cuadros distintos para cada fase. Si el rayo no encuentra suelo dentro del alcance, se conserva una pose aérea de respaldo; no se avanza por tiempo. El control por altura se usa al saltar y caer, mientras la acción libre permite mostrar la locomoción. Durante un golpe aéreo se muestra el ataque y al terminar vuelve al cuadro correspondiente a la altura actual.

La máquina de movimiento resuelve reposo, caminar, correr, subida, caída y aterrizaje. La máquina de acciones resuelve libre, ataque, magia, daño y muerte. Los cambios emiten movimiento_cambiado y accion_cambiada para futuros sonidos y efectos. Los temporizadores existentes siguen determinando las acciones; este cambio no añade dash ni salto en paredes, y mantiene el impacto del ataque en su momento actual.
