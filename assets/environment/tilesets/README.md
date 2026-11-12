# Pintura manual del suelo del Valle

## Autotile lateral del nivel 1

`valle_autotile_16/valle_unificado_16.tres` reúne las fuentes de tiles del valle, ruinas, templo, selva y estatuas en una cuadrícula de 16 px. La fuente **Piedra musgosa del valle** tiene conexiones automáticas y está lista en `Escenario/TerrenoValle/PinturaAutotileValle`. Consulta [su guía](valle_autotile_16/README.md). La capa comienza vacía; el suelo y sus colisiones actuales se conservan.

`PinturaSuelo`, `PinturaRuinas`, `pinturaDetalles` y `PinturaAutotileValle` usan ahora el mismo `valle_unificado_16.tres`. Las 21.051 celdas anteriores se remapearon sin cambiar de imagen ni posición. Los recursos `valle_manual_tileset.tres` y `valle_ruinas_tileset.tres` permanecen como fuentes originales y para otras escenas.

Fuentes del TileSet:
- `Recto - Suelo seleccionado`: `valle_suelo_recto.png`, copia del tileset elegido por el usuario (256×256 px, subdividido en celdas de 16×16 px).
- `Pendiente - Variante 01` y `Pendiente - Variante 02`: hojas de 256×256 px en cuadrícula de 16×16 px.

En Godot, abre `res://scenes/levels/nivel_1.tscn`, expande `Escenario/TerrenoValle`, selecciona la capa que quieras pintar y usa el panel `TileMap` inferior. El mapa usa celdas de 16×16; las pendientes del nivel tienen vértices fuera de cuadrícula y requieren remates manuales.
## Ruinas y vegetacion del valle

Las dos hojas están en `ruinas_valle_muros_vegetacion.png` y `ruinas_valle_escaleras_estructuras.png`. Se organizan en celdas de 16×16 px y están disponibles dentro del TileSet unificado.

Para pintarlas, selecciona `PinturaRuinas` y usa **Tiles** en el panel inferior. Las colisiones jugables continúan definidas por los perfiles del valle.



