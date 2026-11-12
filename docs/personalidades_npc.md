# Personalidad y reacciones reutilizables de los NPC

## Configuración desde el editor

1. Abrí la ficha en `data/npcs/` y desplegá **Personalidad y reacciones → Perfil reacciones**.
2. Elegí uno de estos recursos:
   - `data/personalidades/pacifico.tres`: se aparta al ver, oír o recibir una agresión.
   - `data/personalidades/equilibrado.tres`: defiende si presencia/recibe una agresión; si se entera por terceros, decide una vez entre apartarse o vengarse (50 %).
   - `data/personalidades/vengativo.tres`: defiende ante una agresión presenciada y prepara venganza si se entera por terceros.
3. Podés duplicar cualquiera para una personalidad propia. Editá qué hechos la afectan, respuesta al presenciar/enterarse/recibir golpe, probabilidad de venganza, exigencia de prueba directa, demora, distancia de activación, vida mínima, límite de persecución y distancia de precaución.

Lina y Sira usan Pacífico; Tarek y Nalo, Vengativo; Ivo, Equilibrado. La escena base `npc_1.tscn → Personalidad` usa Equilibrado cuando la ficha no define otro perfil. El jefe y la Guardiana corrompida conservan su combate específico.

Para un cambio solo en una instancia: habilitá Hijos editables, seleccioná **Personalidad**, activá **Usar perfil de esta instancia** y asigná tu recurso en **Perfil**. Así tiene prioridad sobre la ficha del personaje. El perfil es configuración compartida; cada instancia conserva sus decisiones propias.

## Agregar NPCs en cualquier nivel

- Instanciá `scenes/characters/npc_1.tscn` o una escena que herede de ella. Incluye Diario, VidaSocial y Personalidad.
- Ponelo sobre suelo caminable y asigná un **Id personaje único**. Si dejás vacío el ID, se genera con su ruta; un ID explícito estable permite renombrar/mover nodos sin perder su memoria.
- Opcionalmente asigná una ficha de `data/npcs/` con estadísticas, recuerdos, vida social, diálogo y personalidad.
- Usá la escena de Nahui existente. Su hijo **ContextoNPC** enlaza tanto los NPC que ya estaban como los que aparezcan más tarde, sin llamadas nuevas a `main.gd`.
- Un gestor de misiones presente se conecta a los diarios para sucesos narrativos. Sin gestor, el diario, los rumores, las reacciones y el combate siguen funcionando. Las recompensas y misiones específicas del nivel siguen perteneciendo a sus componentes habituales.

Los objetivos del combate de Nahui se obtienen del grupo de NPCs activos, sin listas escritas por nivel. Los personajes de escenas ocultas, desactivadas o vencidos quedan excluidos.

## Cómo decide y actúa

El Diario informa de un recuerdo. Personalidad elige una respuesta y la guarda. La opción Decidir se sortea una sola vez por hecho: recibir el mismo rumor o recargar no vuelve a sortear. Confirmar personalmente una noticia permite aplicar la reacción de testigo directo.

Vengarse prepara una represalia: el tiempo avanza cuando Nahui está cerca y puede percibirlo, respetando paredes y pausas. Al terminar, la hostilidad se confirma junto con el estado de la reacción y el combate existente se ocupa de perseguir y golpear. Si está demasiado herido antes de iniciar la venganza, prefiere apartarse. El golpe directo usa su respuesta específica, sin que otro controlador la fuerce.

El límite de persecución se mide desde su posición inicial. Evitar precipicios comprueba suelo y paredes antes de avanzar; no permite saltar huecos ni encontrar rutas alternativas entre plataformas.

Las decisiones, la preparación de venganza y la hostilidad se guardan por ID. Recargar el nivel/checkpoint restaura las que tenía al entrar. Cambiar una personalidad ajusta decisiones futuras; una partida que ya tiene una hostilidad o decisión guardada la conserva.

Para inspeccionar: **Remoto → NPC → Personalidad → Estado actual**. Ahí aparecen Decisiones, Venganza pendiente, Motivo y Tiempo restante.

## Responsabilidades

- `diario_npc.gd`: percepción y memoria, sin decidir la personalidad.
- `personalidad_npc.gd`: decisiones y preparación de venganza.
- `perfil_reacciones_npc.gd`: parámetros editables comunes.
- `enemy.gd`: cuerpo, movimiento, ataques y estado hostil.
- `vida_social_npc.gd`: paseo, conversaciones y apartarse.
- `contexto_npcs.gd`: conexión automática con Nahui y el gestor presente.
- `combat_rewards_component.gd`: botín y recompensas; ya no impone que todos los testigos reaccionen igual.

La corrupción y las hostilidades narrativas explícitas tienen prioridad sobre la personalidad neutral. `main.gd` no incorpora lógica nueva.


## Aviso de venganza y compensaciones

En **Aviso de intención** del perfil están el texto y el tiempo mínimo visible (2 segundos). Al prepararse para atacar muestra el aviso naranja sobre su cabeza y espera; salir de su percepción oculta la señal y exige un nuevo aviso al regresar. El nodo `Personalidad → Intencion` se diseña dentro de `scenes/components/personalidad_npc.tscn`.

En **Reconciliación**, activá **Aceptar compensación**, definí **Costo compensación** (25 por defecto) y **Distancia acuerdo** (150). Al acercarse, E o el botón táctil de interacción ofrece un cuadro para confirmar/cancelar. La pantalla pausa el combate y evita abrir otras ventanas al mismo tiempo. Se edita en `scenes/ui/pantalla_reconciliacion.tscn`, instanciada en el HUD.

El acuerdo cobra una sola vez y guarda conjuntamente saldo, memoria, decisión y afinidad. Si falta oro o falla el guardado no se cobra ni se borra el rencor. Conserva el recuerdo de la agresión y registra la compensación; no vuelve a reaccionar por rumores antiguos. Otra agresión presenciada —o recibida— rompe el acuerdo. No permite comprar la corrupción, al jefe, a la Guardiana corrompida ni una hostilidad narrativa inicial.

## Diagnóstico sin leer código

Todos los NPC de la escena base tienen **Diagnostico**. En depuración, **F4** muestra/oculta su estado, destino, motivo, preparación de venganza y cantidad de registros. **Mostrar alcances** añade radio de paseo y percepción; **Mostrar destino** dibuja una línea verde hasta el destino. En el editor, activá **Mostrar en editor** y **Mostrar alcances** en ese nodo para ver los radios mientras diseñás. Por defecto no invade la vista y no se dibuja en una exportación de producción.

En **Remoto → NPC → Diagnostico → Resumen** también podés leer esos datos. Las rutas de paseo, la personalidad y el diario siguen siendo componentes separados; el diagnóstico solo consulta su estado.

## Conexiones corregidas

Los NPC añadidos durante la partida se registran una sola vez en el componente de recompensas cercano y en el control de visibilidad de las transiciones. Los gestores ya asignados explícitamente se conservan. Los ataques de Nahui y de los NPC comprueban paredes con `contacto_combate.gd`. Recibir un golpe aplica la respuesta de la víctima sin activar primero su respuesta como testigo.
