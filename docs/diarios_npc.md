# Diario y conocimiento de cada NPC

## Qué cambia

Cada instancia de NPC tiene un hijo **Diario**. El mismo componente está en la Guardiana. Los recuerdos guardan qué pasó, cómo lo supo (`visto`, `oido` o `inicial`), de quién lo supo, una descripción y la fecha. El conocimiento es individual; compartir una ficha de NPC no comparte su memoria.

Las banderas de misión conservan la verdad del juego. Los diálogos del NPC consultan lo que él conoce, no todas las banderas. No se reconstruyen recuerdos inventando que presenció acontecimientos de una partida anterior a este sistema: empieza con lo propio de su oficio y aprende las novedades que alcance a percibir.

## Dónde editarlo en Godot

- `scenes/characters/npc_1.tscn → Diario`: radio de percepción, diferencia de altura máxima, máximo de registros y perfil de descripciones/reacciones. El ID vacío hereda el ID del personaje. Si duplicás un NPC del nivel, dale un **Id personaje distinto** para que su diario y afinidad sean independientes.
- `data/npcs/*.tres → Memoria propia → Recuerdos iniciales`: lo que sabe ese personaje al empezar. Tarek conoce el sello; Lina conoce los cultivos; Sira conoce la enfermedad. El rumor general de la fruta viene de la escena base.
- `data/memoria/diario_valle.tres`: descripciones legibles de cada hecho, hechos privados que no se pueden divulgar.
- `data/conversaciones_ambientales/*.tres`: **Banderas necesarias/excluidas** ahora son hechos conocidos por quien inicia. **Hechos compartidos** define qué comunica; **Turno informativo** indica la línea donde lo cuenta (0 es la primera). La configuración no genera texto: esa línea debe contar exactamente esos hechos. Nada se aprende antes de pronunciarla.
- `data/personalidades/*.tres → Distancia precaución`: distancia que procura guardar de Nahui si supo de una agresión.

Para inspeccionar el diario: ejecutá el proyecto, elegí **Remoto** en el árbol y seleccioná `NPCs → personaje → Diario → Diario actual → Registros`. En la Guardiana está su hijo Diario. Son datos de ejecución, no un recurso `.tres` compartido.

## Percepción y transmisión

Los eventos de petición/entrega/decisión de la fruta, recogida, derrotas del jefe y de Nalo, agresiones y corrupción notifican a los diarios. Solo aprenden los testigos próximos y activos; el terreno entre ambos bloquea la percepción. Las peticiones y decisiones oídas se registran como noticias, no como testimonios visuales. Un diálogo pausado aún puede ser oído por los presentes, pero un NPC de un nivel oculto o desactivado no recibe la noticia.

En conversaciones ambientales, quien conoce un hecho puede transmitirlo a su interlocutor y a terceros que lo oigan cerca. Se anota como oído y con el ID del hablante. Los rumores repetidos no llenan el diario; presenciarlo después confirma lo oído. Un testimonio directo no se rebaja a rumor. El historial tiene un límite; el conocimiento no se pierde por recortar entradas antiguas.

## Consecuencias actuales

- Solo inicia conversaciones de hechos que conoce y deja de usar respuestas incompatibles cuando aprende la novedad.
- Los diálogos con Nahui también usan su conocimiento para elegir respuestas condicionadas.
- Oír una agresión habilita una advertencia a otros y le hace apartarse de Nahui si está cerca, dentro de su zona y sin atravesar paredes ni precipicios. El rumor no lo vuelve hostil.
- Presenciar una agresión conserva la defensa hostil existente y ahora deja un registro en el diario. La corrupción conserva su comportamiento de combate.

Son reacciones escritas y configurables, no inteligencia artificial generativa. Nuevos hechos necesitan que el evento real los notifique y que un diálogo o comportamiento los utilice.

## Guardado y arquitectura

`diario_npc.gd` guarda cada memoria en `diario_npc_<id>` mediante el guardado atómico existente; no crea archivos por NPC ni toca sus fichas. Recargar el nivel vuelve a los diarios del estado de entrada/checkpoint, igual que el resto de la partida. Guardar/cargar manualmente conserva las memorias de esa partida.

`quest_manager.gd` notifica sucesos con su origen físico. `enemy.gd` conecta el diario con su contexto. `vida_social_npc.gd` utiliza lo que sabe y transmite lo que dice. Misiones, combate y memoria mantienen responsabilidades distintas. No se añadió lógica a `main.gd`.


Las reacciones al diario ahora las decide **Personalidad**. Pueden apartarse, defender o preparar venganza; ver `docs/personalidades_npc.md`. Oír una agresión ya no implica siempre apartarse: depende de ese perfil.
