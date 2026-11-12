extends SceneTree
const SAVE = preload("res://scripts/game_save_database.gd")
var fallos := 0
var total := 0
func comprobar(valor: bool, mensaje: String) -> void:
 total += 1
 if not valor:
  fallos += 1
  push_error(mensaje)
func _initialize() -> void:
 call_deferred("ejecutar")
func ejecutar() -> void:
 if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
  quit(1)
  return
 var jugador = load("res://scenes/characters/nahui.tscn").instantiate()
 root.add_child(jugador)
 jugador.set_physics_process(false)
 jugador.curacion.set_physics_process(false)
 jugador.recuperacion_mana.set_physics_process(false)
 var mana = jugador.recuperacion_mana
 var inventario = jugador.inventory_component
 comprobar(is_equal_approx(jugador.regeneracion_mana, 1.0), "Base 1 maná/s")
 comprobar(InputMap.has_action("pocion_mana"), "Acción de teclado")
 var tecla := InputEventKey.new()
 tecla.physical_keycode = KEY_G
 tecla.pressed = true
 comprobar(tecla.is_action_pressed("pocion_mana"), "Tecla G")
 comprobar(not mana.usar(), "Sin frascos no consume")
 comprobar(inventario.add_item("pocion_mana", 2), "Añadir frascos")
 var hud = load("res://scenes/ui/hud.tscn").instantiate()
 root.add_child(hud)
 hud.bind_character(jugador)
 var indicador = hud.get_node("Interfaz/IndicadorPociones")
 comprobar(indicador.get_node("Mana/Cantidad").text == "Pociones x2", "Cuenta frascos")
 comprobar(not mana.usar(), "Maná completo no consume")
 jugador.mana = 0.0
 var vida: float = jugador.health
 comprobar(mana.usar(), "Usa una dosis")
 comprobar(mana.obtener_resumen().cargas == 3, "75 % restante")
 comprobar(not mana.usar(), "No acumula dosis activas")
 comprobar(indicador.get_node("Mana/Icono").texture == mana.ficha_curacion.texturas_cargas[1], "Icono al 75 %")
 mana.avanzar(1.0)
 comprobar(is_equal_approx(jugador.mana, jugador.mana_maximo * 0.05), "Añade 5 % máximo/s")
 # La regeneración base sigue en el jugador; ambas se suman.
 jugador.mana += jugador.regeneracion_mana
 comprobar(is_equal_approx(jugador.mana, jugador.mana_maximo * 0.05 + 1.0), "Regeneración aditiva")
 paused = true
 mana.avanzar(2.0)
 comprobar(is_equal_approx(mana.tiempo_restante, 6.0), "Pausa congela efecto")
 paused = false
 mana.avanzar(20.0)
 comprobar(is_equal_approx(jugador.mana, jugador.mana_maximo * 0.35 + 1.0), "Exactamente siete segundos")
 comprobar(is_equal_approx(jugador.health, vida), "No modifica vida")
 comprobar(mana.usar(), "Segunda dosis")
 comprobar(mana.obtener_resumen().cargas == 2, "50 % restante")
 comprobar(jugador._save_player_state(), "Guarda efecto")
 var estado := SAVE.load_progress("recuperacion_mana")
 comprobar(is_equal_approx(float(estado.tiempo_restante), 7.0), "Persistencia independiente")
 comprobar(SAVE.load_progress("curacion").get("tiempo_restante", -1) == 0.0, "No altera curación")
 jugador.dead = true
 jugador.murio.emit()
 comprobar(mana.tiempo_restante == 0.0, "Muerte cancela efecto")
 var comerciante = load("res://scripts/merchant_inventory_component.gd").new()
 comerciante.perfil_stock = load("res://data/merchant_stock/inventario_comerciante.tres")
 root.add_child(comerciante)
 comprobar(comerciante.get_quantity("pocion_mana") == 10, "Stock nuevo")
 comprobar(comerciante.get_item_price("pocion_mana") == 15, "Precio 15")
 jugador.dead = false
 jugador.gold = 100
 comprobar(comerciante.buy_item(jugador, "pocion_mana"), "Compra integrada")
 comprobar(jugador.gold == 85 and comerciante.get_quantity("pocion_mana") == 9, "Descuenta oro y stock")
 comprobar(inventario.get_quantity("pocion_mana") == 3, "Compra entrega frasco")
 jugador.mana = 0.0
 indicador.get_node("Mana").pressed.emit()
 comprobar(mana.tiempo_restante == 7.0, "Pulsar frasco del HUD activa efecto")
 mana.avanzar(7.0)
 comprobar(mana.usar(), "Última dosis del frasco")
 comprobar(mana.obtener_resumen().cargas == 4 and inventario.get_quantity("pocion_mana") == 2, "Agota frasco y selecciona el siguiente")
 mana.avanzar(7.0)
 comprobar(jugador._save_player_state(), "Guardar estado final")
 var copia = load("res://scenes/characters/nahui.tscn").instantiate()
 root.add_child(copia)
 copia.set_physics_process(false)
 copia.curacion.set_physics_process(false)
 copia.recuperacion_mana.set_physics_process(false)
 comprobar(copia.recuperacion_mana.obtener_resumen().cantidad == 2, "Recarga conserva frascos")
 copia.free()
 comerciante.free()
 hud.free()
 jugador.free()
 print("MANÁ: %d comprobaciones, %d fallos" % [total, fallos])
 quit(1 if fallos else 0)
