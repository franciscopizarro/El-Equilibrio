# Recursos externos

Los recursos originales de esta carpeta se conservan como biblioteca del proyecto. Los complementos usados se copiaron a `res://addons/` para enlazarlos al juego; los originales y sus avisos de licencia permanecen aquí como referencia. Ningún recurso cambia las colisiones del nivel.

## Paquetes entregados para el proyecto

| Carpeta | Contenido útil | Autor y licencia | Fuente |
| --- | --- | --- | --- |
| `tio-aimar-forest-pack/` | Fondos, capas de paralaje y sprites de bosque/plataformas. | Tio Aimar, CC0 1.0; crédito opcional. | [OpenGameArt: 2D Platformer Forest Pack](https://opengameart.org/content/2d-platformer-forest-pack) |
| `ansimuz-tall-forest/` | Capas de fondo/medio/frente, tileset, rocas y vegetación. | Luis Zuno (Ansimuz); permite proyectos comerciales, modificaciones y redistribución; crédito opcional. | [OpenGameArt: SunnyLand Tall Forest Environment](https://opengameart.org/content/sunnyland-tall-forest-environment) |

Se preservaron los avisos de licencia originales dentro de cada paquete.

## Recursos descargados de la biblioteca oficial de Godot

| Carpeta | Para qué puede servir en *El Equilibrio* | Licencia | Fuente oficial |
| --- | --- | --- | --- |
| `godot-kenney-particle-pack/` | 80 texturas de partículas y cookies de luz; se usan magia y chispas para hechizos e impactos. | CC0; uso comercial permitido, crédito opcional. | [Kenney Particle Pack](https://godotengine.org/asset-library/asset/784) |
| `godot-vfx-2d-free/` | Shaders 2D de corte, destello, explosión, humo, teleport, escudo, orbe y círculo mágico; se usan chispas y explosiones en combate. | CC BY 4.0; uso comercial permitido con atribución. | [VFX 2D Free](https://godotengine.org/asset-library/asset/5496) |
| `godot-weather-fx-free/` | Shaders de lluvia, niebla, hojas, rayos de luz, agua, cascada y caústicas; se usan niebla natural y lluvia al corromper el valle. | CC BY 4.0; uso comercial permitido con atribución. | [Weather FX Free](https://godotengine.org/asset-library/asset/5495) |
| `godot-weather-system-2d/` | Sistema modular de clima, ciclo día/noche, lluvia, nieve, niebla y agua 2D. Conviene reutilizar sus efectos ambientales y mantener el terreno/colliders del nivel por separado. | MIT; uso comercial permitido conservando el aviso de licencia. | [WeatherSystem2D](https://godotengine.org/asset-library/asset/5328) |
| `godot-wallop-lite/` | Sacudida de cámara y hit-stop para dar peso a golpes, impactos del miniJefe y daño recibido. | MIT; uso comercial permitido conservando el aviso de licencia. | [Wallop Lite: Camera Shake and Hit-Stop](https://godotengine.org/asset-library/asset/5526) |

Los cinco paquetes se descargaron desde las revisiones publicadas por la biblioteca de Godot. Kenney, VFX 2D Free, Weather FX Free y Wallop Lite están integrados como recursos o scripts en `res://addons/`; las clases activas de los complementos se renombran con el sufijo `Runtime` para convivir con los originales archivados aquí. No se habilitaron sus plugins de editor. WeatherSystem2D permanece guardado para una posible iteración posterior.

Las carpetas `addons/` archivadas dentro de VFX 2D Free, Wallop Lite y Weather FX Free contienen copias fuente de los complementos activos. Un archivo `.gdignore` en cada una evita que Godot importe esos duplicados y emita avisos de UID repetido; las licencias, documentación y demás recursos archivados se conservan.

## Atribuciones para créditos del juego

No son obligatorias para los paquetes CC0 o Ansimuz, pero se agradecen. Si se incorporan recursos CC BY 4.0, mantener estas líneas en los créditos:

```text
VFX 2D Free by heyheythere - https://heyheythere.itch.io/vfx-2d-free - CC BY 4.0
Weather FX Free by heyheythere - https://heyheythere.itch.io/weather-fx-free - CC BY 4.0
```

Para los paquetes MIT, conservar sus archivos de licencia junto a las partes que se usen. Los textos originales están dentro de las carpetas de cada recurso.
