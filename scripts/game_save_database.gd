extends RefCounted  # Guarda el progreso mutable de la partida en user://.
const SAVE_FILE := "user://game_save.cfg"  # Guarda todo el progreso variable en un archivo escribible en PC y Android.
const LEGACY_PLAYER_STATE_FILE := "user://player_state.cfg"  # Conserva la ruta antigua para migrar partidas existentes.
const LEGACY_INVENTORY_FILE := "user://world_objects_inventory.csv"  # Conserva la ruta antigua para migrar cantidades existentes.
const SLOT_INDEX_FILE := "user://save_slots_index.cfg"
static var writes_suspended := false
static var _estado_entrada_nivel: ConfigFile
static var _escena_entrada_nivel := ""
static var _reutilizar_entrada_nivel := false
static var _estado_antes_recarga: ConfigFile
static var _suspension_antes_recarga := false
static var _entrada_pendiente := false

static func registrar_entrada_nivel(escena: String) -> void:
	## Se ejecuta antes de los _ready de los personajes y del escenario.
	if _reutilizar_entrada_nivel and _escena_entrada_nivel == escena:
		_reutilizar_entrada_nivel = false
		_entrada_pendiente = false
		_estado_antes_recarga = null
		return
	_estado_entrada_nivel = _load_state_config()
	_entrada_pendiente = true
	_escena_entrada_nivel = escena
	_reutilizar_entrada_nivel = false
	_estado_antes_recarga = null

static func completar_entrada_nivel(secciones_personaje: Dictionary) -> void:
	## Conserva también las identidades creadas al migrar una partida antigua.
	if not _entrada_pendiente or _estado_entrada_nivel == null:
		return
	for seccion in secciones_personaje:
		if _estado_entrada_nivel.has_section(str(seccion)):
			_estado_entrada_nivel.erase_section(str(seccion))
		var valores: Dictionary = secciones_personaje[seccion].duplicate(true)
		for clave in valores:
			_estado_entrada_nivel.set_value(str(seccion), str(clave), valores[clave])
	_entrada_pendiente = false

static func restaurar_entrada_nivel(escena: String) -> bool:
	if _estado_entrada_nivel == null or _escena_entrada_nivel != escena:
		push_error("No se encontró el estado de entrada de este nivel.")
		return false
	var estado_actual := _load_state_config()
	if not _escribir_atomico(_estado_entrada_nivel):
		return false
	_estado_antes_recarga = estado_actual
	_suspension_antes_recarga = writes_suspended
	# El jugador saliente no debe sobrescribir la restauración al liberarse.
	writes_suspended = true
	_reutilizar_entrada_nivel = true
	return true

static func cancelar_recarga_nivel() -> void:
	if _estado_antes_recarga != null:
		_escribir_atomico(_estado_antes_recarga)
	_estado_antes_recarga = null
	_reutilizar_entrada_nivel = false
	writes_suspended = _suspension_antes_recarga

static func slot_path(slot: int) -> String:
	return "user://partida_%d.cfg" % slot

static func migrate_legacy_slot() -> bool:
	var index := ConfigFile.new()
	index.load(SLOT_INDEX_FILE)
	if index.get_value("migration", "checked", false):
		return true
	var old_path := SAVE_FILE if FileAccess.file_exists(SAVE_FILE) else LEGACY_PLAYER_STATE_FILE
	if FileAccess.file_exists(old_path) and latest_slot() == 0:
		var previous := ConfigFile.new()
		if previous.load(old_path) == OK:
			previous.set_value("slot", "saved_at", int(Time.get_unix_time_from_system()))
			previous.set_value("slot", "description", "Partida anterior")
			if previous.save(slot_path(1)) != OK:
				push_error("No se pudo conservar la partida anterior en la ranura 1.")
				return false
		else:
			push_error("No se pudo leer la partida anterior para migrarla.")
			return false
	index.set_value("migration", "checked", true)
	return index.save(SLOT_INDEX_FILE) == OK

static func slot_info(slot: int) -> Dictionary:
	if slot < 1 or slot > 3:
		return {}
	var config := ConfigFile.new()
	if config.load(slot_path(slot)) != OK:
		return {}
	return {"saved_at": int(config.get_value("slot", "saved_at", 0)), "description": str(config.get_value("slot", "description", "Partida guardada")), "gold": int(config.get_value("player", "gold", 0))}

static func latest_slot() -> int:
	var index := ConfigFile.new()
	if index.load(SLOT_INDEX_FILE) == OK:
		var last := int(index.get_value("slots", "latest", 0))
		if not slot_info(last).is_empty():
			return last
	var latest := 0
	var timestamp := -1
	for slot in range(1, 4):
		var info := slot_info(slot)
		if not info.is_empty() and int(info.saved_at) > timestamp:
			latest = slot
			timestamp = int(info.saved_at)
	return latest

static func save_slot(slot: int, position: Vector2) -> bool:
	if slot < 1 or slot > 3:
		return false
	var config := _load_state_config()
	config.set_value("slot", "saved_at", int(Time.get_unix_time_from_system()))
	config.set_value("slot", "description", "Valle")
	config.set_value("slot", "position", position)
	if not _escribir_atomico(config, slot_path(slot)):
		return false
	var index := ConfigFile.new()
	index.load(SLOT_INDEX_FILE)
	index.set_value("slots", "latest", slot)
	if index.save(SLOT_INDEX_FILE) != OK:
		push_warning("La partida se guardó, pero no se pudo actualizar la última ranura.")
	return true

static func load_slot(slot: int) -> bool:
	var config := ConfigFile.new()
	if slot < 1 or slot > 3 or config.load(slot_path(slot)) != OK:
		return false
	if not _escribir_atomico(config):
		return false
	writes_suspended = true
	return true
static func load_player_state() -> Dictionary:  # Recupera los valores actuales guardados para la partida.
	var config := _load_state_config()  # Abre el archivo de progreso o crea uno vacío.
	var state: Dictionary = {}  # Prepara el diccionario con los recursos que pueden persistir.
	for key in ["health", "stamina", "mana", "gold", "sword_xp", "spirit_xp", "nivel_personaje", "water_magic_unlocked", "known_spells", "magic_loadout", "selected_magic_slot"]:
		if config.has_section_key("player", key):  # Comprueba que el archivo incluya el campo solicitado.
			state[key] = config.get_value("player", key)  # Conserva el valor guardado para cargarlo después.
	return state  # Devuelve los valores actuales de vida, aliento y maná.

static func save_player_state(state: Dictionary) -> void:  # Persiste los valores actuales sin modificar los valores base de la escena.
	var config := _load_state_config()  # Abre el estado guardado para conservar también las relaciones de los NPC.
	for key in state.keys():  # Recorre los valores actuales que se quieren conservar.
		config.set_value("player", str(key), state[key])  # Guarda cada valor bajo la sección del jugador.
	_save_state_config(config)  # Escribe las secciones actualizadas sin borrar los otros datos.

static func load_inventory_state() -> Dictionary:  # Recupera cantidades variables por identificador de objeto.
	var config := _load_state_config()  # Abre la partida persistente.
	var inventory: Dictionary = {}  # Prepara el mapa de cantidades de la mochila.
	if not config.has_section("inventory"):  # Un guardado nuevo todavía no tiene por qué incluir una mochila.
		return inventory  # Trata la sección ausente como un inventario vacío.
	for item_id in config.get_section_keys("inventory"):  # Recorre solo objetos que tienen estado guardado.
		inventory[item_id] = maxi(0, int(config.get_value("inventory", item_id, 0)))  # Normaliza las cantidades y evita valores negativos.
	return inventory  # Devuelve cantidades sin duplicar nombre, descripción ni categoría.

static func save_inventory_state(inventory: Dictionary) -> bool:  # Guarda solo los identificadores y cantidades de la mochila.
	var config := _load_state_config()  # Conserva recursos, afinidades y progreso narrativo.
	if config.has_section("inventory"):  # Evita pedirle a ConfigFile que borre una sección todavía inexistente.
		config.erase_section("inventory")  # Quita objetos retirados del catálogo o que ya no están en la partida.
	for item_id in inventory.keys():  # Recorre cantidades actuales en memoria.
		config.set_value("inventory", str(item_id), maxi(0, int(inventory[item_id])))  # Persiste el estado mutable por ID estable.
	return _save_state_config(config)  # Indica al inventario si el guardado unificado se escribió.

static func load_equipment_state() -> Dictionary:
	return load_progress("equipment")

static func save_equipment_state(equipment: Dictionary) -> void:
	save_progress("equipment", equipment)

static func reset_equipment_state() -> void:
	guardar_secciones({"equipment": {}, "equipment_instances": {}})

static func load_progress(section_name: String) -> Dictionary:  # Recupera una sección de progreso, por ejemplo misiones o conversaciones.
	var config := _load_state_config()  # Abre el guardado unificado.
	var state: Dictionary = {}  # Prepara la sección solicitada.
	if not config.has_section(section_name):  # Las misiones y conversaciones aún no existen en una partida nueva.
		return state  # Devuelve una sección vacía sin registrar un error.
	for state_key in config.get_section_keys(section_name):  # Recorre sus claves guardadas.
		state[state_key] = config.get_value(section_name, state_key)  # Copia los valores al diccionario devuelto.
	return state  # Devuelve progreso independiente de las definiciones base.

static func save_progress(section_name: String, state: Dictionary) -> void:  # Persiste las banderas o contadores de una sección.
	var config := _load_state_config()  # Conserva los otros componentes de la partida.
	if config.has_section(section_name):  # Solo reemplaza una sección si ya existe.
		config.erase_section(section_name)  # Elimina claves obsoletas al reemplazar el estado.
	for state_key in state.keys():  # Recorre los hechos actuales.
		config.set_value(section_name, str(state_key), state[state_key])  # Guarda cada valor por identificador estable.
	_save_state_config(config)  # Persiste el estado actualizado.

static func load_npc_affinity(id_personaje: String) -> String:  # Recupera la afinidad persistente de un personaje concreto.
	var config := _load_state_config()  # Abre el archivo compartido de progreso.
	if not config.has_section_key("npc_affinity", id_personaje):  # La afinidad solo se guarda después de cambiar por primera vez.
		return ""  # Devuelve el valor predeterminado cuando todavía no hay sección o registro.
	return str(config.get_value("npc_affinity", id_personaje, ""))  # Devuelve la afinidad guardada o un texto vacío.

static func save_npc_affinity(id_personaje: String, affinity: String) -> void:  # Guarda el cambio de afinidad sin tocar los valores base.
	if id_personaje.is_empty():  # Comprueba que el personaje tenga un identificador estable.
		return  # Evita escribir una relación sin clave.
	var config := _load_state_config()  # Abre el archivo compartido de progreso.
	config.set_value("npc_affinity", id_personaje, affinity)  # Registra la relación actual para este personaje.
	_save_state_config(config)  # Conserva el cambio junto al estado del jugador.

static func _load_state_config() -> ConfigFile:  # Carga el archivo de progreso completo o crea uno vacío.
	var config := ConfigFile.new()  # Crea un lector para los datos persistentes.
	if FileAccess.file_exists(SAVE_FILE):  # Prefiere el guardado unificado en partidas nuevas.
		var load_error := config.load(SAVE_FILE)  # Carga jugador, inventario y progreso desde un solo archivo.
		if load_error != OK:  # Detecta si el archivo existente no se pudo leer.
			push_error("No se pudo leer el estado guardado: " + error_string(load_error))  # Informa del problema de lectura.
	elif FileAccess.file_exists(LEGACY_PLAYER_STATE_FILE):  # Migra recursos y afinidades de versiones previas.
		var legacy_error := config.load(LEGACY_PLAYER_STATE_FILE)  # Lee el archivo anterior sin alterar los datos.
		if legacy_error != OK:  # Detecta si el guardado antiguo está dañado.
			push_warning("No se pudo migrar el guardado anterior: " + error_string(legacy_error))  # Informa y permite iniciar con valores base.
	return config  # Devuelve el lector listo para consultar o actualizar.

static func guardar_secciones(secciones: Dictionary) -> bool:
	## Confirma juntas las partes de una operación antes de avisar a la interfaz.
	if writes_suspended:
		return false
	var config := _load_state_config()
	for nombre in secciones:
		if config.has_section(str(nombre)):
			config.erase_section(str(nombre))
		var valores: Dictionary = secciones[nombre]
		for clave in valores:
			config.set_value(str(nombre), str(clave), valores[clave])
	return _save_state_config(config)

static func _escribir_atomico(config: ConfigFile, destino: String = SAVE_FILE) -> bool:
	var temporal := destino + ".pendiente"
	var error := config.save(temporal)
	if error == OK:
		error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporal), ProjectSettings.globalize_path(destino))
	if error != OK:
		push_error("No se pudo confirmar el guardado: " + error_string(error))
		if FileAccess.file_exists(temporal):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temporal))
		return false
	return true

static func _save_state_config(config: ConfigFile) -> bool:
	if writes_suspended or not _escribir_atomico(config):
		return false
	if FileAccess.file_exists(LEGACY_PLAYER_STATE_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_PLAYER_STATE_FILE))
	return true

static func reset_player_state() -> void:  # Elimina el progreso guardado para iniciar con los valores base.
	if FileAccess.file_exists(SAVE_FILE):  # Comprueba si existe una partida guardada.
		var remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_FILE))  # Borra el guardado unificado al empezar una partida nueva.
		if remove_error != OK:  # Comprueba si Godot pudo reiniciar el progreso.
			push_error("No se pudo reiniciar la partida: " + error_string(remove_error))  # Informa sin tocar los datos base del juego.
	if FileAccess.file_exists(LEGACY_PLAYER_STATE_FILE):  # Comprueba si persiste un guardado anterior a la migración.
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_PLAYER_STATE_FILE))  # Limpia el duplicado tras iniciar una partida nueva.
	if FileAccess.file_exists(LEGACY_INVENTORY_FILE):  # Comprueba si queda el CSV mutable del inventario antiguo.
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_INVENTORY_FILE))  # Evita que reaparezca un estado de inventario obsoleto.

