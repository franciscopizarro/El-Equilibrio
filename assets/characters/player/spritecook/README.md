# Nahui — SpriteCook

Este conjunto es un reemplazo visual temporal, separado del código y de la colisión del jugador.

- `idle.png`, `walk.png`, `jump.png`, `attack.png`: hojas activas de 8 fotogramas de 72×72, a 8 FPS.
- `source/`: salidas originales descargadas de SpriteCook, conservadas sin ajustes.
- Las hojas activas miran a la izquierda; solo el perfil de Nahui declara esta orientación y refleja el sprite cuando avanza a la derecha. Los demás NPC conservan la orientación de sus propios perfiles.
- `player_frames.tres`: recurso de Godot que agrupa idle, caminar, salto y ataque.
- El estado `cast` se combina al iniciar desde la animación spellcast LPC que ya incluye el proyecto, ajustada a una celda transparente de 72×72; permite mantener el lanzamiento aunque no haya créditos para generar otra hoja.
- `base.png` y `source/base.png`: imagen base generada, conservada para referencia.

Perfil: aprendiz guardián de cabello azul, túnica verde, camisa clara, cinturón y botas marrones, espada envainada. Se buscó una paleta de bosque y piedra acorde al Valle del Equilibrio, sus ruinas antiguas y el misterio del Templo del Agua.

Procedencia SpriteCook: base `ad53fe8e-6f1e-4c81-a7fa-0f43a6b4cbdc`; idle `877dd999-d7a1-40cb-a985-444160bee9af`; caminar `b2b1bdd7-b6fd-4e9b-898e-626c7c145335`; salto `1e35b906-0076-4b94-a591-a1ec70b6996e`; ataque `6b93c9d0-4c12-4e60-90ee-35e9d22b40f9`.




