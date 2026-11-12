extends RefCounted # Centraliza las capas físicas que comparten los actores del juego.

const TERRAIN_LAYER := 1 # Reserva la capa 1 para suelo, paredes y plataformas.
const PLAYER_LAYER := 2 # Reserva la capa 2 para distinguir al protagonista del terreno.
const HOSTILE_NPC_LAYER := 4 # Reserva la capa 3 para que el jugador detecte NPC hostiles.
const PLAYER_WORLD_MASK := TERRAIN_LAYER | HOSTILE_NPC_LAYER # Hace que el jugador choque con terreno y hostiles.
const PLAYER_TEMPLE_MASK := TERRAIN_LAYER # Limita las colisiones del jugador a la geometría del templo.
const NEUTRAL_NPC_MASK := TERRAIN_LAYER # Permite que un NPC neutral camine sobre el suelo sin detectar al jugador.
const HOSTILE_NPC_MASK := TERRAIN_LAYER | PLAYER_LAYER # Permite que un NPC hostil choque con terreno y jugador.
