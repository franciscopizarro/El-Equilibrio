# Poción con forma de estrella

El mismo frasco estrellado en cinco estados: llena, 75 %, 50 %, 25 % y vacía. Todos miden **64 × 80 px**, tienen fondo transparente y mantienen idéntica forma y posición.

## Imágenes

- `pocion_estrella_verde_100_v1.png`: llena.
- `pocion_estrella_verde_075_v1.png`: 75 %.
- `pocion_estrella_verde_050_v1.png`: 50 %.
- `pocion_estrella_verde_025_v1.png`: 25 %.
- `pocion_estrella_verde_000_v1.png`: vacía.
- `pocion_estrella_verde_estados_v1.png`: lámina de 320 × 80 px con los cinco estados en ese orden.

## Recolorear

El líquido utiliza un único color **#35C957**, RGB **53, 201, 87**, completamente opaco y sin degradados. Los cinco archivos `liquido_estrella_verde_*_v1.png` contienen solamente el líquido sobre transparencia. Colocarlos sobre `frasco_estrella_base_v1.png` para editar el líquido sin afectar al vidrio ni al corcho.

Los porcentajes indican alturas de llenado de la cámara interior. Se verificó que el líquido usa un solo color y que todos los píxeles restantes del frasco son idénticos entre los cinco estados. La capa de líquido del estado vacío es completamente transparente.

## Procedencia

Frasco generado con SpriteCook, Pixel Engine Image, a su tamaño nativo exacto de 64 × 80 px. Asset ID: `7b76a998-382e-45f9-964d-5f7b05b94c16`. Original: `pocion_estrella_fuente_v1.png`, registrado en `spritecook-assets.json`. Coste: **6 créditos**.

Los estados se prepararon a partir de esa única base, normalizando el líquido a verde plano y variando su altura. No se ampliaron los píxeles de los PNG editables. La captura ampliada es `docs/concepts/pociones_estrella/pociones_estrella_estados_muestra_v1.png`. No se crearon escenas.
