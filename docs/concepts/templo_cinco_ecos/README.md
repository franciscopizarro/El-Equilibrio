# Conceptos de ampliación del Templo de los Cinco Ecos

Seis imágenes generadas con la herramienta integrada de imágenes el 1 de noviembre de 2026. Proponen más espacio horizontal, más altura útil y recorridos de plataformas para las zonas existentes. Son referencias visuales de diseño, no capturas del juego ni distribuciones de saltos ya verificadas.

## Criterios compartidos

- Sustituir los corredores con suelo continuo por cámaras conectadas, pozos, terrazas y secuencias de saltos.
- Distribuir los mecanismos por distintas alturas y espacios para que alcanzarlos forme parte del desafío.
- Mantener descansos seguros entre desafíos y un recorrido de regreso mediante atajos.
- Hacer reconocibles las superficies transitables por su contraste y borde superior. La arquitectura del fondo no debe confundirse con plataformas.
- Usar el tamaño pequeño de Nahui para transmitir escala. La vista panorámica muestra varias pantallas de recorrido, no el encuadre habitual de la cámara.
- Al construir cada nivel, medir primero el salto, el desplazamiento horizontal y el agarre de Nahui. Algunas separaciones representadas son expresivas y necesitan escalones o plataformas adicionales para ser alcanzables.

Como punto inicial de composición, plantear entre cuatro y seis pantallas de recorrido horizontal y entre dos y tres pantallas de altura, repartidas en sectores con descansos. Estas medidas son una propuesta para probar en geometría simple; no cambian todavía las dimensiones del juego.

## 1. El Umbral Olvidado

Entrada amplia, runas repartidas entre terrazas, dos salidas a distinta altura y una ruta superior de regreso.

![El Umbral Olvidado](01_umbral_olvidado_v1.png)

## 2. La Sala de los Péndulos

Pozos profundos, plataformas escalonadas, péndulos sobre los saltos, descansos intermedios y un paso inferior de retorno.

![La Sala de los Péndulos](02_sala_pendulos_v1.png)

## 3. El Santuario Sumergido

Depósito central con recorrido bajo y alto, plataformas flotantes, válvulas separadas y una salida elevada.

![El Santuario Sumergido](03_santuario_sumergido_v1.png)

## 4. El Jardín de las Raíces

Abismo central, raíces transitables, paredes naturales, puente que crece y rutas alternativas entre vegetación sana y corrupta.

![El Jardín de las Raíces](04_jardin_raices_v1.png)

## 5. La Cámara de los Ecos

Varios pisos conectados, plataformas del pasado, placas separadas y un reflejo que acompaña el recorrido.

![La Cámara de los Ecos](05_camara_ecos_v1.png)

## 6. El Corazón del Templo

Arena espaciosa con varios pisos, dos focos laterales, cuatro altares y rutas de evasión alrededor del guardián.

![El Corazón del Templo](06_corazon_templo_v1.png)

## Archivos y generación

Cada PNG se conserva como versión 1 junto a este documento. El conjunto completo de instrucciones utilizado para generar las seis imágenes está en [prompts_v1.json](prompts_v1.json). Se utilizó la herramienta integrada `image_gen`.

La carpeta `docs/concepts` está excluida de la importación de Godot mediante `.gdignore`: estas ilustraciones de referencia no agregan texturas al juego exportado. Las escenas y la jugabilidad conservan su implementación actual.
