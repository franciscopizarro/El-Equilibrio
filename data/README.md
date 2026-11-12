# Datos base y progreso de la partida

Los `.tres` y las escenas son la fuente de datos de juego editable en Godot. `localization/game.csv` contiene las traducciones y debe seguir importándose como recurso de traducción.

## Catálogo de objetos y equipo

`items/item_catalog.tres` agrupa los recursos de objeto que usa el juego. La escena `components/inventory_component.tscn` referencia ese catálogo y el autoload `WorldObjectDatabase` lo consulta para generar monedas y herramientas de depuración. Para crear un objeto, duplica un recurso existente en `items/`, cambia su identidad, nombre, descripción, categoría, valor, precio, icono y bonificaciones, y agrégalo al catálogo.

Cada objeto se guarda en su propio `.tres`, con ID, nombre, descripción, categoría, precio, icono y bonificaciones. Las piezas de equipo indican también la ranura y los recursos visuales opcionales. La escena `components/equipment_component.tscn` contiene las referencias a los recursos de ranura de `equipment/slots/`; el orden corresponde a los espacios que presenta la pantalla del inventario.

El icono que se muestra sobre Nahui al recibir un objeto se configura en el campo `icono` del recurso `.tres` correspondiente, por ejemplo `items/fruta_espiritual.tres`. La posición, el tamaño y la duración del aviso se ajustan en el Inspector de `Nahui` (`scenes/characters/nahui.tscn`), bajo el grupo **Aviso de objeto recogido**. `pickup_icon_offset` mueve el icono respecto al origen del personaje: un valor Y más negativo lo coloca más arriba. `pickup_icon_rise`, `pickup_icon_hold`, `pickup_icon_fade_in` y `pickup_icon_fade_out` controlan el movimiento y el tiempo visible. Las compras y ventas en la tienda omiten el aviso.

En el grupo **Apilamiento** de cada ficha `.tres`, `stackable` decide si las copias comparten casilla y `max_stack_size` limita cuántas muestra cada pila. Si `stackable` está desactivado, cada copia ocupa una casilla y el tamaño efectivo es 1. Si está activado, una cantidad mayor al límite se muestra como varias pilas; por ejemplo, 25 objetos con límite 10 aparecen como 10, 10 y 5. El guardado conserva la cantidad total por ID.

Las armas usan los campos de **Combate del arma** de su `.tres`: `weapon_base_damage` define el daño base, `weapon_scaling_attribute` selecciona fuerza, agilidad o espíritu, y `weapon_scaling_coefficient` indica cuánto aporta ese atributo. El golpe de Nahui se calcula como `daño base del arma + atributo × escalado − (armadura del objetivo + agilidad del objetivo − agilidad de Nahui)`. El resultado mínimo es cero. Por ejemplo, la Espada de Nahui tiene daño base 20 y escala fuerza × 0,5; con fuerza 10 inflige 25 antes de la defensa del enemigo. Los costos de ataque y magia también se configuran en ese recurso.

La fuerza y agilidad de Nahui se editan en **Valores base del personaje** en `scenes/characters/nahui.tscn`; las bonificaciones de equipo se suman a esos valores. La agilidad y armadura de cada NPC se editan en su perfil `.tres` de `data/npcs/`, dentro de **Valores base**. La armadura equipada se suma a la armadura base del personaje.

Las monedas (`moneda_oro_5`, `moneda_oro_10`, `moneda_oro_15`) son recursos de categoría `currency`. Su valor se lee de `value`; al recogerlas se suma al dinero de Nahui y no se agregan a la mochila. El archivo `game_save.cfg` guarda únicamente cantidades por ID, nunca duplica las definiciones.

## Personajes y diálogos

Nahui y la Guardiana guardan sus estadísticas base en sus escenas de `scenes/characters/`. Selecciona el nodo raíz y modifica el grupo **Valores base del personaje**. Los valores de combate y costos mágicos de Nahui aparecen en **Combate y magia**.

Los NPC que se generan en el valle usan perfiles de personaje en `data/npcs/`. Cada `.tres` agrupa identidad, estadísticas, afinidad inicial y perfiles visuales, y enlaza un perfil de diálogo en `data/dialogues/`. Los guiones contienen claves de traducción, no frases: edita esas frases en `localization/game.csv`.

Los NPC genéricos comparten `generic_villager.tres`; cada instancia guarda su propio estado de conversación. Para darle voz propia a un NPC, duplica ese recurso, cambia sus listas de claves y asígnalo en el perfil `.tres` del personaje.

`localization/game.csv` es especial: Godot lo importa como recurso de traducción con columnas `keys`, `en` y `es`. Conserva el importador **CSV Translation**.

## Progreso variable y guardado

Las definiciones base no se modifican durante la ejecución. `scripts/game_save_database.gd` guarda datos variables en `user://game_save.cfg`, una ubicación que Godot crea para la aplicación y que es escribible en las exportaciones. El archivo incluye recursos y dinero del jugador, cantidades de mochila, afinidades de NPC, misiones y contadores de conversación. La mochila se representa solo con pares `id=cantidad`; el guardado no duplica nombres, descripciones ni otros campos del catálogo.

Al iniciar, el juego migra `user://player_state.cfg` y `user://world_objects_inventory.csv` si encuentra partidas antiguas. **Nueva partida** borra el progreso unificado y reconstruye los valores iniciales. Las preferencias del usuario siguen separadas en `user://el_equilibrio_settings.cfg`.

## Libro de Excel

`base_datos_juego.xlsx` no se carga dentro del juego. Es un documento de consulta; las escenas y recursos `.tres` son la fuente de verdad.
