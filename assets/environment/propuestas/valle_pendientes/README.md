# Variantes de pendiente del Valle

El usuario seleccionó las dos variantes para usarlas juntas como alternativas visuales del terreno inclinado.

- `valle_pendiente_variante_01.png`: copia de trabajo con limpieza localizada de las líneas blancas opacas generadas sobre la lámina.
- `valle_pendiente_variante_02.png`: segunda variante, con la misma limpieza.
- Los archivos con sufijo `_fuente` conservan los PNG descargados sin modificar.
- Cada lámina mide 256×256 px y se organiza visualmente en celdas de 64×64 px. En cada una se ven piezas horizontales y diagonales. Se usan como piezas visuales manuales; no se configuró un autotile.
- Las diagonales que produjo el generador parecen más inclinadas que las pendientes reales del nivel. Por eso, las variantes normales se repiten como una franja continua siguiendo el perfil; no se rotan como piezas individuales. Las colisiones del valle no se modificaron. Las versiones húmedas y corruptas siguen pendientes de integrar.
- `data/environment_visuals.csv` registra ambas fuentes e identificadores de SpriteCook para sustituirlas juntas o individualmente al renovar el arte.

## Derechos y uso

Generadas en la cuenta SpriteCook del usuario. Los términos vigentes permiten usar, reproducir y distribuir los resultados, sujetos a los términos y la ley aplicable. SpriteCook advierte que las salidas pueden no ser únicas y que quien las usa debe evaluar su originalidad y posibles conflictos antes de publicarlas comercialmente: https://www.spritecook.ai/terms.

## Contrapartes húmedas y corruptas
Se generó una variante húmeda y levemente corrupta para cada una de las dos láminas naturales, conservando los asset IDs de sus fuentes en `data/environment_visuals.csv`. Son candidatas pendientes de revisión visual; todavía no se importaron en el nivel. Cada generación devolvió 256×256 px.

El usuario eligió ambas contrapartes corruptas. Sus PNG originales tienen sufijo _fuente; las copias de trabajo eliminan solo píxeles blancos de las líneas guía. El registro CSV enlaza cada una a su variante natural correspondiente.

Cinco tiras PNG naturales elegidas por el usuario están integradas en el valle con ciclos de ocho cuadros a 8 fps. Su transparencia, anclaje y registro constan en `assets/environment/trees/README.md` y `data/environment_visuals.csv`. Se pospone generar árboles húmedos, misteriosos o corruptos; al corromperse el mundo continúa usándose la variante corrupta provisional que ya tenía el juego.

## Integración actual
La integración automática se retiró a petición del usuario para colocar las piezas manualmente. El atlas recto `assets/environment/atlas_terreno_natural_corrupto.png` se reserva para zonas horizontales; estas dos láminas se reservan para pendientes. El nivel vuelve a mostrar la franja geométrica verde y las colisiones no se modificaron.

