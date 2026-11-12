# Poción verde · cinco estados

Cinco PNG transparentes del mismo frasco, con idénticos tamaño y posición: llena, 75 %, 50 %, 25 % y vacía.

- `pocion_verde_100_v1.png`: llena.
- `pocion_verde_075_v1.png`: 75 %.
- `pocion_verde_050_v1.png`: 50 %.
- `pocion_verde_025_v1.png`: 25 %.
- `pocion_verde_000_v1.png`: vacía.
- `pocion_verde_estados_v1.png`: los cinco estados en una fila, en ese orden.

Cada imagen mide **64 × 80 px**. La lámina completa mide **320 × 80 px**. Se conservan los píxeles originales del frasco, centrado en cada cuadro; no se amplió para crear los PNG editables.

## Cambiar el color

El líquido utiliza únicamente **#35C957**, RGB **53, 201, 87**, con opacidad completa y sin degradados. Se verificó ese color en todos los píxeles de las capas de líquido. Los niveles representan alturas de llenado del área interior.

Se incluyen las capas `liquido_verde_100_v1.png`, `liquido_verde_075_v1.png`, `liquido_verde_050_v1.png`, `liquido_verde_025_v1.png` y `liquido_verde_000_v1.png`. Cada una contiene solamente la forma del líquido sobre fondo transparente. La capa vacía es completamente transparente.

Para editar por capas en Krita u otro programa, colocar `frasco_base_v1.png` debajo y la capa de líquido deseada encima. Se puede recolorear el líquido sin tocar el vidrio ni el corcho. Las imágenes compuestas también permiten sustituir directamente el color exacto #35C957.

## Procedencia

Frasco generado con SpriteCook, Nano Banana 2.1, una lámina, fuente 1K. Coste: **12 créditos**. Asset ID: `f6cf1ba7-58c1-45db-8d90-6e8cb9ca4691`. El original es `pociones_fuente_v1.png`, registrado en `spritecook-assets.json`.

Para garantizar que la forma del frasco sea idéntica en los cinco estados, se utilizó el primer frasco de la fuente como base común. Se normalizó el área del líquido a un solo color y se ajustó su altura, conservando el resto del dibujo. Los valores y dimensiones están en `estados_v1.json`.

La vista ampliada está en `docs/concepts/pociones/pociones_estados_muestra_v1.png`. No se crearon escenas de muestra.
