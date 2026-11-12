# Vida social de los NPC

Los aldeanos neutrales pasean dentro de su zona, descansan, visitan puntos de interés y se encuentran para conversar. El jefe y la Guardiana conservan sus comportamientos específicos. Ivo usa la misma vida social en la tienda y sigue deteniéndose al hablar o comerciar con Nahui.

## Desde el editor

1. Abrí la ficha del personaje: `data/npcs/farmer.tres` (Lina), `smith.tres` (Tarek), `elder.tres` (Sira), `guard.tres` (Nalo) o `comerciante.tres` (Ivo).
2. En **Vida social → Perfil vida social**, abrí el recurso asignado. Editá radio y velocidad de paseo, pausas, probabilidad de curiosear, radio de búsqueda, distancia para hablar, descanso entre conversaciones y segundos por línea.
3. Lina, Tarek, Sira y los aldeanos genéricos comparten `data/vida_social/aldeano_curioso.tres`. Cambiarlo afecta a todos. Para una personalidad distinta, duplicá el recurso y asignalo a su ficha. Nalo usa `guardia_atento.tres` e Ivo `mercader_curioso.tres`.
4. Para una excepción por instancia, abrí `npc_1.tscn` o habilitá Hijos editables en la instancia del nivel; en el hijo **VidaSocial**, asigná su **Perfil**. Esa asignación tiene prioridad sobre la ficha del personaje.
5. En `nivel_1.tscn → PuntosInteresNPC` podés mover los seis Marker2D. Para otro lugar, duplicá uno y editá Comentario, Radio atracción y Banderas excluidas. Ubicalo cerca de suelo caminable, dentro del radio de paseo de algún NPC. En la tienda existe `RevisarProvisiones`.
6. La escena `scenes/components/vida_social_npc.tscn` contiene **Bocadillo**: tamaño, posición, fuente y fondo son editables desde el editor.

## Conversaciones y lore

`data/conversaciones_ambientales/*.tres` contiene los temas: río/cosechas, sello de la cripta, enfermedad de la Guardiana, rumores, búsqueda de la fruta, fruta recuperada, caída del jefe y decisión de conservar la fruta. Son conversaciones escritas, sin un servicio externo.

Cada recurso tiene Roles iniciador/acompañante, Banderas necesarias/excluidas, Prioridad y Líneas. Las líneas alternan entre ambos interlocutores. Los roles son los IDs estables de las fichas (`farmer`, `smith`, `elder`, `guard`, `merchant`, `aldeano_generico`). Una lista vacía admite cualquier rol. El texto está en español; también podés usar claves de traducción existentes.

Para agregar un tema: duplicá una conversación, editá sus condiciones y agregala a **Conversaciones** en el perfil de vida social. Las condiciones de los temas consultan ahora el diario del iniciador, no el conocimiento global de las misiones. Ver `docs/diarios_npc.md`. El sistema selecciona entre los temas de mayor prioridad disponibles y evita repetir el anterior cuando hay alternativas. No añade banderas ni registra diálogos del jugador: escuchar una charla no completa misiones.

## Responsabilidades y límites

- `enemy.gd` conserva cuerpo, gravedad, animaciones, combate y hostilidad. Consulta el movimiento neutral a VidaSocial.
- `vida_social_npc.gd` decide destinos y turnos de conversación. No modifica `main.gd`, inventarios ni guardados.
- Los perfiles son recursos compartidos de configuración; los temporizadores y relaciones viven en cada instancia.
- Antes de caminar, consulta suelo y pared en la capa de terreno. El componente MovimientoAutonomo comprueba el arco y el apoyo antes de saltar obstáculos bajos. Si un paso no es salvable, elige un recorrido opuesto y demora el reintento. No salta precipicios ni calcula rutas globales entre plataformas. Los radios delimitan recorridos horizontales; no reemplazan un sistema de navegación entre plataformas.
- Solo conversa con NPCs neutrales activos de su mismo contenedor. Combate, muerte, corrupción, pausa o eliminación de un interlocutor interrumpen la charla. Hablar/comerciar con Nahui tiene prioridad.
- Los destinos son ambientales; el diario conserva temas tratados, visitas y sus tiempos entre guardados. Las misiones y afinidades mantienen su persistencia habitual.


## Cuadros de lectura para Nahui

`scenes/ui/dialogos_ambientales.tscn` está instanciada en `HUD → Interfaz → DialogosAmbientales`. Muestra los nombres y los últimos dos turnos ya pronunciados de la conversación cercana. No muestra líneas futuras, no pausa ni consume entradas del teclado, ratón o pantalla táctil. Si hay varias charlas, mantiene la que está leyendo mientras permanezca dentro del alcance; después elige la más cercana.

En su nodo raíz podés editar **Radio escucha** (450), **Líneas visibles** (2) e **Intervalo actualización** (0,2 segundos). El cuadro queda visible al abrir su escena para editar posición, tamaño, fuente y fondo. Al ejecutar se oculta hasta que haya una charla cercana. Los nodos **Contenido/Participantes** y **Contenido/Conversacion** contienen los textos de muestra del editor.

Los bocadillos sobre los NPC siguen mostrando quién está hablando. El cuadro del HUD ofrece una lectura más cómoda; ambos consultan la misma conversación, sin duplicar el diálogo ni modificar misiones.


## Recorridos y conversaciones menos repetitivas

El perfil `data/vida_social/aldeano_curioso.tres` ahora usa radio 1100, velocidad 52 y distancia mínima de paseo 260. Nalo usa radio 650 y velocidad 44. Ivo conserva radio 220 para el interior de su tienda y no salta. Todos estos campos están en el Inspector del perfil.

- **Paseos y curiosidad**: longitud mínima del recorrido, duración máxima, probabilidad de curiosear (0,8), descanso de visitas (180 segundos) y reintento de destinos bloqueados (90 segundos). El tiempo de paseo se calcula a partir de la distancia, en lugar de terminar siempre a los 15 segundos. Eligen primero lugares no visitados; no abandonan una visita para perseguir una conversación.
- **Obstáculos**: saltar obstáculos, impulso, velocidad horizontal y distancia de detección. El salto exige cuerpo y techo libres durante el arco y suelo al final. Un muro alto o un techo bajo provoca un cambio de recorrido. No se construye una ruta completa para pasar a otra planta: para eso habría que definir conexiones de navegación específicas del nivel.
- **Encuentros**: búsqueda cada 8 segundos, descanso entre charlas 65 segundos, descanso del mismo tema 240 segundos y del mismo tema con la misma persona 420 segundos. Son segundos de actividad del NPC, no tiempo real del sistema. Los recuerdos se conservan al guardar y siguen el reinicio del checkpoint.

Si no hay temas nuevos o los disponibles todavía están en descanso, el NPC pasea y observa; no rellena el silencio repitiendo inmediatamente lo mismo. Agregar más conversaciones `.tres` sigue siendo la forma de ampliar la variedad del lore.

El diario registra las visitas en **Registros**, con la descripción del lugar. Cada Marker2D tiene un **Id interés** opcional para conservar su identidad si lo movés o renombrás, y **Hecho observado** para enseñar un hecho real al llegar. Los lugares que no puede alcanzar quedan temporalmente descartados.


## Preferencias por oficio

En cada punto de interés, **Roles preferidos** permite indicar qué oficios lo visitan por rutina. El perfil de vida social tiene **Preferencia por oficio** (0,75): el resto del tiempo exploran otros lugares. Los cultivos atraen a Lina; la cripta a Tarek y Nalo; el templo a Sira; el camino del almacén a comerciantes y artesanos. Usan los IDs de rol de las fichas existentes; un nuevo oficio solo requiere configurar su ficha y los marcadores, no editar scripts.
