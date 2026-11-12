# Caminatas de Nahui con equipo

Las tres hojas contienen 10 cuadros de 122 × 167 píxeles. En Godot, `walk` reproduce los diez cuadros a 8 FPS y `idle` reutiliza el primer cuadro como pose fija. Ambas animaciones se seleccionan cuando coinciden las ranuras `casco` y `arma`.

| Recurso | Casco | Arma |
| --- | --- | --- |
| `apariencia_casco_cuero.tres` | `casco_cuero` | vacía |
| `apariencia_espada_nahui.tres` | vacía | `espada_nahui` |
| `apariencia_casco_espada.tres` | `casco_cuero` | `espada_nahui` |

La hoja aportada como «espada piedra» se asocia a `espada_nahui`, la espada equipable que existe actualmente en el catálogo. Sin casco ni espada se conserva `player_frames.tres`. Las demás animaciones continúan usando sus cuadros habituales hasta tener variantes propias. Las hojas se desplazan 14 píxeles hacia arriba para compensar el margen superior de 23 píxeles del PNG y mantener los pies alineados.

Para agregar otra combinación o animación, crea un `SpriteFrames` con las animaciones que cambien, crea un recurso `PlayerEquipmentAppearance` con las condiciones de las ranuras y añádelo al arreglo `Apariencias equipo` de `scenes/characters/nahui.tscn`. La selección se hace al cambiar el equipo; cada fotograma consulta directamente la variante elegida para esa animación.
