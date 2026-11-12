# Templo de los Cinco Ecos

Las seis propuestas visuales para ampliar las salas y añadir más plataformas están en [Conceptos de ampliación](concepts/templo_cinco_ecos/README.md). Son referencias de diseño; sus dimensiones y saltos todavía no están trasladados a las escenas.

El templo usa movimiento lateral. Sus seis zonas son escenas independientes: solamente una permanece instanciada. Las conexiones utilizan identificadores y rutas de texto; no precargan las demás escenas como dependencias. El controlador solicita la escena siguiente en segundo plano, hace un fundido, libera la zona anterior y conecta al mismo jugador con la nueva zona. El valle permanece en memoria, oculto, sin procesos ni colisiones; descargar también el valle requeriría separar su sesión de los servicios que actualmente mantiene para el jugador.

## Escenas

| Zona | Escena | Prueba |
| --- | --- | --- |
| Umbral | `scenes/levels/water_temple.tscn` | Runas brote → cauce → luna; abre las rutas a Péndulos y Jardín. |
| Péndulos | `scenes/levels/temple/pendulos.tscn` | La placa detiene los obstáculos durante cuatro segundos; alinear el disco hacia arriba permite continuar. |
| Santuario | `scenes/levels/temple/santuario.tscn` | La válvula alterna tres niveles de agua. Nivel 2 revela escalones flotantes y habilita el altar del agua. |
| Jardín | `scenes/levels/temple/jardin.tscn` | Bendición antes del abismo; hacer crecer el puente y purificar la raíz abre la ruta a Ecos. |
| Ecos | `scenes/levels/temple/ecos.tscn` | Espejo con plataforma temporal y memoria opcional. Un reflejo retrasado 2,5 segundos debe pisar la primera placa mientras Nahui pisa la segunda. |
| Corazón | `scenes/levels/temple/corazon.tscn` | Ondas con aviso previo, focos vulnerables durante el descanso, raíces y enemigos menores; activar cuatro altares libera al guardián y abre el atajo. |

```mermaid
flowchart LR
    Valle <--> Umbral
    Umbral <--> Pendulos[Péndulos]
    Pendulos <--> Santuario
    Santuario <--> Ecos
    Umbral <--> Jardin[Jardín]
    Jardin <--> Ecos
    Ecos <--> Corazon[Corazón]
    Corazon -. Atajo tras liberar al guardián .-> Umbral
```

El acceso al Corazón exige la magia del agua, la bendición de raíces y el acertijo de Ecos. Las salidas de regreso permanecen disponibles. Volver al Umbral con la bendición permite recuperar una memoria que antes estaba sellada.

## Controles y habilidad

Se conservan las acciones del proyecto: mover, saltar, correr, atacar, magia e interactuar. `E` activa mecanismos y puertas. La magia espiritual también purifica la raíz del jardín. La bendición permite hacer crecer el puente mediante interacción y trepar durante 1,8 segundos manteniendo arriba junto a una pared natural; saltar permite impulsarse desde ella. El tiempo se recupera al tocar suelo. La habilidad se carga también al iniciar una partida fuera del templo: cualquier superficie añadida al grupo `temple_natural_surface` puede utilizarla.

## Guardado y reinicio

`scripts/temple_progress.gd` conserva las rutas y guarda los cambios mediante la base de datos existente, en la sección `templo_cinco_ecos`. Incluye runas, orientación del disco, agua, bendición, puente, purificación, memorias, ecos, focos, altares y atajo. Un fallo de escritura impide confirmar el cambio y muestra un mensaje.

También se guardan la zona, la puerta de entrada y la posición de regreso al valle. Al cargar una partida se vuelve a la entrada segura de esa zona. Cada cambio de zona registra un punto de recuperación para el sistema de muerte existente; reiniciar tras morir restaura el estado al entrar en esa zona. Guardar en una ranura conserva el progreso del templo junto al resto de la partida.

## Edición y presentación

Las escenas contienen geometría, colisiones, rótulos y siluetas de mecanismos editables en Godot. La lógica compartida está en `scripts/water_temple.gd`; las posiciones lógicas de los mecanismos y sus conexiones se definen en `_build_zone()`. Al cambiar una posición lógica también hay que mover su silueta y rótulo guardados en la escena. Los suelos y plataformas se recuperan por nombre y respetan su transformación guardada.

F6 permite probar cada escena por separado con Nahui. Ese modo sirve para revisar una zona; la integración de guardado, transiciones y muerte se prueba entrando desde el valle.

La presentación es de prototipo: arquitectura geométrica, enemigos circulares, reflejo rectangular y guardián geométrico. Las mecánicas están conectadas, pero todavía necesitan arte final, animaciones específicas del jefe y ajuste de dificultad. El agua controla plataformas y rutas: no añade natación ni una simulación de fluidos. El disco es un mecanismo de orientación, no un sistema de trazado óptico.

## Comprobaciones

Ejecutar Godot con `APPDATA` apuntando a una carpeta de pruebas dentro de `build/temple_test_runtime` para evitar modificar partidas reales.

- `tools/check_temple_zones.gd`: recorrido, requisitos, una sola zona instanciada, liberación de la anterior, persistencia, combate contra focos, victoria y reanudación.
- `tools/check_temple_movement.gd`: movimiento físico por la escalera de agua, puente de raíces y agarre a pared natural.
- `tools/check_temple_reload.gd`: muerte, recarga real de la escena principal, restauración de la zona y conservación del progreso anterior al punto de recuperación.
- `tools/preview_temple_zones.gd`: capturas de las seis zonas con el renderizador real, en `build/temple_preview_*.png`.
- `tools/bake_temple_layouts.gd`: guarda en cada escena la geometría generada por el código. Se utiliza con un guardado de pruebas vacío. No regenera posiciones de nodos que ya existen.

Se guardaron copias de los dos archivos del templo cenital anterior en `build/water_temple_cenital_original.*.txt`.
