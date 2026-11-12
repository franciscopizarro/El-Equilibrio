extends SceneTree
const SAVE = preload("res://scripts/game_save_database.gd")
var total := 0
var fallos := 0
func comprobar(valor: bool, texto: String) -> void:
 total += 1
 if not valor:
  fallos += 1
  push_error(texto)
func _initialize() -> void:
 call_deferred("ejecutar")
func ejecutar() -> void:
 if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
  quit(1)
  return
 var nivel = load("res://scenes/levels/nivel_1.tscn").instantiate()
 root.add_child(nivel)
 current_scene = nivel
 await physics_frame
 await physics_frame
 var primero = nivel.get_node("NPCs/Tarek")
 var segundo = nivel.get_node("NPCs/Sira")
 var a = primero.get_node("VidaSocial")
 var b = segundo.get_node("VidaSocial")
 comprobar(a.perfil != null and b.perfil != null, "Perfiles heredados del NPC")
 comprobar(nivel.get_node("NPCs/Nalo/VidaSocial").perfil.radio_paseo == 650.0, "Guardia conserva radio propio")
 comprobar(nivel.get_node("NPCs/AldeanoJefe/VidaSocial").perfil == null, "Jefe conserva su comportamiento")
 comprobar(get_nodes_in_group("puntos_interes_npc").size() == 6, "Seis puntos de interés editables")
 var progreso = primero._quest_manager
 var banderas_antes: Dictionary = progreso.flags.duplicate(true)
 a._descanso = 0.0
 b._descanso = 0.0
 comprobar(not a.iniciar_conversacion(b), "No conversa a distancia excesiva")
 segundo.global_position = primero.global_position + Vector2(85,0)
 var posicion_inicial: Vector2 = primero.global_position
 a._descanso = 0.0
 b._descanso = 0.0
 comprobar(a.iniciar_conversacion(b), "Encuentro inicia conversación")
 comprobar(a.bocadillo.visible and not b.bocadillo.visible, "Habla un personaje a la vez")
 comprobar(primero.facing == -segundo.facing, "Se miran al hablar")
 comprobar(a.obtener_velocidad(0.1) == 0.0, "Conversación detiene paseo")
 a.obtener_velocidad(a.perfil.segundos_por_linea)
 comprobar(b.bocadillo.visible and not a.bocadillo.visible, "Respuesta del acompañante")
 primero.set_hostile(true)
 comprobar(not a.bocadillo.visible and not b.bocadillo.visible and b.estado != b.Estado.CONVERSACION, "Ataque interrumpe ambos interlocutores")
 primero.set_hostile(false)
 a._descanso = 0.0
 b._descanso = 0.0
 comprobar(a.iniciar_conversacion(b), "Puede retomar tras cancelar")
 paused = true
 comprobar(not a.bocadillo.visible and not b.bocadillo.visible, "Diálogo o pausa oculta conversaciones")
 paused = false
 comprobar(progreso.flags == banderas_antes, "Conversar no cambia misiones")
 var punto = nivel.get_node("PuntosInteresNPC/CercaDeLaCripta")
 comprobar(punto.disponible(primero.consultar_bandera_social), "Interés disponible antes del jefe")
 progreso.flags["chief_defeated"] = true
 comprobar(not punto.disponible(primero.consultar_bandera_social), "Curiosidad respeta cambios del lore")
 progreso.flags.erase("chief_defeated")
 var tienda = load("res://scenes/levels/tienda_del_valle.tscn").instantiate()
 root.add_child(tienda)
 var mercader = tienda.get_node("Comerciante")
 var social_mercader = mercader.get_node("VidaSocial")
 comprobar(social_mercader.perfil.radio_paseo == 220.0, "Mercader hereda su perfil social independiente")
 social_mercader._descanso = 0.0
 comprobar(not a.iniciar_conversacion(social_mercader), "No conversa con otro nivel")
 mercader.set_patrol_paused(true)
 comprobar(not social_mercader.habilitada(), "Comerciar tiene prioridad sobre paseos")
 tienda.free()
 var tema = load("res://data/conversaciones_ambientales/fruta_recuperada.tres")
 comprobar(not tema.admite("smith", "elder", primero.consultar_bandera_social), "No revela fruta antes de encontrarla")
 progreso.flags["fruit_taken"] = true
 primero.diario.registrar("fruit_taken", "visto", "prueba")
 comprobar(tema.admite("smith", "elder", primero.consultar_bandera_social), "Activa tema tras encontrar fruta")
 comprobar(a.elegir_tema(b).titulo == "La fruta recuperada", "Prioriza estado actual de historia")
 progreso.flags["fruit_refused"] = true
 primero.diario.registrar("fruit_refused", "oido", "prueba")
 progreso.flags["fruit_choice_resolved"] = true
 comprobar(a.elegir_tema(b).titulo == "Otra esperanza", "Cambia conversación con decisión de la fruta")
 progreso.flags["world_corrupted"] = true
 comprobar(not a.habilitada(), "Corrupción detiene vida social neutral")
 progreso.flags = banderas_antes
 var especifico = load("res://data/conversaciones_ambientales/rio_y_cosechas.tres")
 comprobar(not especifico.admite("smith", "elder", primero.consultar_bandera_social), "Respeta oficio de quien inicia")
 # Sin esperar tiempo real: destinos siempre en el radio del origen.
 for indice in range(20):
  a._elegir_destino()
  comprobar(absf(a._destino_x - a._origen.x) <= a.perfil.radio_paseo + 0.01, "Destino dentro de límites")
 a.cancelar()
 a._descanso = 0.0
 b._descanso = 0.0
 comprobar(a.iniciar_conversacion(b), "Preparar eliminación de interlocutor")
 segundo.free()
 a.obtener_velocidad(0.1)
 comprobar(a.estado != a.Estado.CONVERSACION and not a.bocadillo.visible, "Interlocutor eliminado no deja referencias inválidas")
 comprobar(primero.global_position == posicion_inicial, "Conversaciones no teletransportan")
 nivel.free()
 # Simulación real con posiciones y terreno de la escena, sin acercar NPCs a mano.
 nivel = load("res://scenes/levels/nivel_1.tscn").instantiate()
 root.add_child(nivel)
 current_scene = nivel
 var paseantes: Array = [nivel.get_node("NPCs/Lina"), nivel.get_node("NPCs/Tarek"), nivel.get_node("NPCs/Sira"), nivel.get_node("NPCs/Nalo")]
 for indice in range(paseantes.size()):
  paseantes[indice].get_node("VidaSocial")._azar.seed = 100 + indice
 var origenes: Array[Vector2] = []
 var desplazados: Dictionary = {}
 var hubo_charla := false
 var hubo_curiosidad := false
 for npc in paseantes:
  origenes.append(npc.global_position)
 for cuadro in range(5400):
  await physics_frame
  for indice in range(paseantes.size()):
   var npc = paseantes[indice]
   var social = npc.get_node("VidaSocial")
   if absf(npc.global_position.x - origenes[indice].x) > 20.0:
    desplazados[indice] = true
   if social.estado == social.Estado.CONVERSACION:
    hubo_charla = true
   if social.estado == social.Estado.OBSERVACION:
    hubo_curiosidad = true
 comprobar(desplazados.size() == 4, "Todos los aldeanos pasean sobre el terreno real")
 comprobar(hubo_charla, "Se encuentran y conversan sin intervención")
 for npc in paseantes:
  var social = npc.get_node("VidaSocial")
  comprobar(absf(npc.global_position.x - social._origen.x) <= social.perfil.radio_paseo + 15.0, "Paseo real no abandona su zona")
 print("Simulación: curiosidad=%s, conversaciones=%s, paseantes=%d" % [hubo_curiosidad, hubo_charla, desplazados.size()])
 nivel.free()
 print("VIDA_SOCIAL: %d comprobaciones, %d fallos" % [total,fallos])
 quit(1 if fallos else 0)
