# Vida y pociones de curación

## Valores en el editor

| Qué editar | Dónde |
| --- | --- |
| Vida máxima actual de Nahui | Abrir `scenes/characters/nahui.tscn`, seleccionar raíz Nahui, «Atributos del personaje → Vida máxima» |
| Regla de curación: 5 % de vida máxima por segundo, 6 segundos y 4 cargas | Abrir `data/items/pocion_curacion.tres`, grupos «Curación gradual» y «Apariencia del líquido» |
| Ficha de curación y acción de teclado | Escena Nahui, nodo hijo `Curacion` → `Ficha curacion` y `Accion curar` |
| Tecla F | Proyecto → Ajustes del proyecto → Mapa de entradas → acción `curar` |
| Precio: 15 monedas | Ficha `data/items/pocion_curacion.tres` → «Precios del mercado → Precio compra jugador» |
| Stock inicial: 10 frascos | `data/merchant_stock/pocion_curacion_inicial.tres` → Cantidad |
| Catálogo del mercader | `data/merchant_stock/inventario_comerciante.tres` → Mercadería inicial |
| Posición, iconos y textos del contador superior | `scenes/ui/indicador_pociones.tscn`, instanciada dentro de `scenes/ui/hud.tscn` |

## Comportamiento

F o el botón de la poción en el HUD consume una carga del frasco. Cada uso recupera un 5 % de la vida máxima por segundo durante 6 segundos: un 30 % en total. No supera la vida máxima. Con la vida completa no consume cargas, y otra pulsación mientras la curación está activa no acumula efectos.

Cada frasco tiene cuatro usos. Los iconos muestran 100 %, 75 %, 50 %, 25 % y 0 %. Al terminar el último uso se retira el frasco consumido de la mochila; el HUD pasa al siguiente disponible o muestra el frasco vacío si no quedan. Las cargas restantes también aparecen en la casilla de inventario. El contador indica frascos utilizables, incluidos los parcialmente usados.

La pausa congela el tiempo de curación. La muerte cancela el efecto. Se conservan cargas, vida y segundos restantes al guardar/cargar, y la recarga del nivel restaura la situación de entrada como el resto del personaje.

La ficha de maná y su uso se añadirán en la siguiente etapa. Su contador ya está preparado, usa por defecto el ID `pocion_mana` y un frasco genérico vacío como indicador.

## Archivos y flujo

- `scripts/componente_curacion.gd`: consumo y efecto gradual; vive como `Curacion` dentro de Nahui.
- `scripts/ficha_pocion_curacion.gd`: recurso de configuración que amplía la ficha común de objetos.
- `data/items/pocion_curacion.tres`: balance, precio, icono y cinco estados visuales.
- `assets/items/pociones/curacion_estados.png`: copia original transparente de «roja vida (9).png», 320 × 80.
- `assets/items/pociones/curacion_con_fondo.png`: copia original de «roja vida (10).png», conservada como referencia.
- `assets/items/pociones/curacion_100.tres` a `curacion_000.tres`: recortes AtlasTexture sin alterar las imágenes originales.
- `scripts/indicador_pociones.gd`: escucha cambios del componente y muestra los datos en el HUD.

Las partidas anteriores del comerciante incorporan las pociones una sola vez mediante la revisión 2 de su catálogo; conservan oro y stock previo. Para futuras incorporaciones, cada entrada indica su «Revisión incorporación», y la ficha del comerciante la «Revisión catálogo». Cambiar la cantidad inicial no repone automáticamente las unidades ya compradas.

Las comprobaciones de `tools/comprobar_curacion.gd` requieren partidas temporales aisladas para evitar modificar partidas reales.

## Indicador superior

El icono muestra el líquido que queda en el frasco que se está consumiendo: 100 %, 75 %, 50 %, 25 % y vacío. La etiqueta «Pociones xN» cuenta frascos disponibles, incluyendo el parcialmente usado; no muestra el número de usos. Debajo se conserva únicamente «F». Al vaciar un frasco, el contador disminuye y se selecciona el siguiente.

Los iconos temporales de recogidas o del panel Debug no reemplazan el estado de líquido de los consumibles con cargas. En el editor, estas etiquetas están en `IndicadorPociones/Curacion/Cantidad` y `IndicadorPociones/Curacion/Tecla`.

## Botones táctiles

En `scenes/ui/touch_controls.tscn`, dentro de `Interfaz`, se pueden mover y cambiar de apariencia `BotonCuracion` y `BotonMana`. Comparten los aros y estilos de los demás botones. En el Inspector, `Behavior` indica `CURACION` o `POCION_MANA`.

El de curación ejecuta la misma operación que F. El de maná emite `mana_solicitado`, preparado para conectar cuando se implemente esa poción. Ambos se ocultan con los controles o al abrir el inventario.

Si la ficha está marcada como apilable, los frascos con el mismo llenado comparten casilla, pero cada uno conserva su identidad y cargas. Al abrir uno se separa del resto si cambia su llenado; necesita una casilla libre si esa separación supera la capacidad de la mochila.


## Pociones de maná

- Ficha editable: `res://data/items/pocion_mana.tres`. En «Recuperación de maná»: porcentaje de maná por segundo 5, duración 7 segundos, cuatro cargas por frasco. «Apariencia del líquido» ordena los estados 100/75/50/25/0.
- Nahui conserva regeneración base 1/s en el nodo raíz, propiedad Regeneración maná. El componente `RecuperacionMana` suma el efecto gradual y guarda su tiempo por separado de Curacion. Ambos usan `componente_curacion.gd` para no duplicar consumo y persistencia.
- Entrada: G en Proyecto → Ajustes del proyecto → Mapa de entradas → pocion_mana; botón táctil BotonMana y frasco Mana del indicador del HUD.
- Con 100 de maná máximo: 1 base + 5 de poción = 6/s durante siete segundos. La poción aporta 35 % en total; el resultado se limita al máximo. No se acumulan dos dosis de maná simultáneas; vida y maná pueden recuperarse a la vez.
- Cada uso actualiza icono y cargas; el contador muestra frascos. El siguiente frasco se selecciona automáticamente. Pausa detiene el tiempo; muerte cancela el efecto.
- Sprites importados sin modificar: `res://assets/items/pociones/mana_*.png`, con sus recursos `.tres`.
- Comerciante: `res://data/merchant_stock/pocion_mana_inicial.tres`, diez frascos iniciales y precio 15 en la ficha del objeto. Revisión de catálogo 3 añade la mercancía a partidas existentes una sola vez.
