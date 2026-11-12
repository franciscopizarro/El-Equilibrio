# Transiciones de Nahui

Estos siete PNG proceden de `edicion sprite mov flu/interpolacion caer y correr` y se usan en las dos animaciones de `player_frames.tres`:

- `fall_to_run`: 0017, 0021, 0025, 0029, 0033.
- `run_to_jump`: 0033, 0025, 0017, 0013, 0009.

Ambas duran unos 0,17 segundos a 30 FPS. En la escena `nahui.tscn`, nodo `Estados`, se pueden cambiar la escala y el desplazamiento de cada regla visual. En `Ajustes > Transiciones visuales` se ajustan sus duraciones. Los fotogramas posteriores al 0034 se descartaron porque tienen un fondo negro opaco; no se usan los demás cuadros repetidos de carrera.
