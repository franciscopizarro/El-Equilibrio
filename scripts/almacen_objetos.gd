extends RefCounted
## Estado mutable compartido por mochila y comerciante, sin acceso a guardados.

var catalogo: Resource
var capacidad := -1
var cantidades: Dictionary = {}
var piezas: Array[Dictionary] = []

func cargar(cantidades_guardadas: Dictionary, piezas_guardadas: Array = []) -> void:
	cantidades = cantidades_guardadas.duplicate(true)
	piezas.clear()
	for registro in piezas_guardadas:
		if registro is Dictionary:
			piezas.append(registro.duplicate(true))
	_migrar_piezas()

func copiar() -> RefCounted:
	var resultado = get_script().new()
	resultado.catalogo = catalogo
	resultado.capacidad = capacidad
	resultado.cargar(cantidades, piezas)
	return resultado

func definicion(referencia: String) -> Dictionary:
	var registro := obtener_pieza(referencia)
	var id := str(registro.get("id", referencia))
	var ficha: Resource = catalogo.call("get_item", id) if catalogo != null else null
	if ficha == null:
		return {}
	var datos: Dictionary = ficha.call("to_dictionary")
	if not registro.is_empty():
		datos.merge(registro, true)
		if datos.has("cargas_maximas"):
			var maximas := maxi(1, int(datos.cargas_maximas))
			var texturas: Array = datos.get("texturas_cargas", [])
			if not texturas.is_empty():
				var fraccion := clampf(float(datos.get("cargas_restantes", maximas)) / float(maximas), 0.0, 1.0)
				var indice := roundi((1.0 - fraccion) * (texturas.size() - 1))
				datos["icon"] = texturas[indice]
	return datos

func obtener_pieza(uid: String) -> Dictionary:
	for pieza in piezas:
		if str(pieza.get("instance_id", "")) == uid:
			return pieza.duplicate(true)
	return {}

func nueva_pieza(id: String) -> Dictionary:
	var datos := definicion(id)
	var pieza := {"id": id, "instance_id": Crypto.new().generate_random_bytes(16).hex_encode(), "durabilidad": float(datos.get("durabilidad_maxima", 100.0)), "nivel_mejora": int(datos.get("nivel_mejora_inicial", 0))}
	if datos.has("cargas_maximas"):
		pieza["cargas_restantes"] = maxi(1, int(datos.cargas_maximas))
	return pieza

func cantidad(id: String) -> int:
	_migrar_piezas()
	var resultado := maxi(0, int(cantidades.get(id, 0)))
	for pieza in piezas:
		if str(pieza.get("id", "")) == id:
			resultado += 1
	return resultado

func entradas() -> Array[Dictionary]:
	_migrar_piezas()
	var resultado: Array[Dictionary] = []
	if catalogo == null:
		return resultado
	for ficha in catalogo.get("items"):
		if ficha == null:
			continue
		var datos: Dictionary = ficha.call("to_dictionary")
		var id := str(datos.get("id", ""))
		if str(datos.get("category", "")) == "moneda":
			continue
		if bool(datos.get("stackable", false)) and not datos.has("cargas_maximas"):
			var restante := maxi(0, int(cantidades.get(id, 0)))
			var maximo := maxi(1, int(datos.get("max_stack_size", 1)))
			var indice := 0
			while restante > 0:
				var entrada := datos.duplicate(true)
				entrada.merge({"name": tr(str(datos.get("display_name", id))), "quantity": mini(restante, maximo), "stack_index": indice, "instance_id": ""}, true)
				resultado.append(entrada)
				restante -= maximo
				indice += 1
		else:
			for pieza in piezas:
				if str(pieza.get("id", "")) != id:
					continue
				var entrada := definicion(str(pieza.get("instance_id", "")))
				entrada.merge({"name": tr(str(datos.get("display_name", id))), "quantity": 1, "stack_index": 0}, true)
				if bool(datos.get("stackable", false)) and datos.has("cargas_maximas"):
					var agrupada := false
					for existente in resultado:
						if str(existente.get("id", "")) == id and int(existente.get("cargas_restantes", -1)) == int(entrada.get("cargas_restantes", 0)) and int(existente.get("quantity", 0)) < maxi(1, int(datos.get("max_stack_size", 1))):
							existente["quantity"] = int(existente.quantity) + 1
							agrupada = true
							break
					if not agrupada:
						resultado.append(entrada)
				else:
					resultado.append(entrada)
	return resultado

func agregar(id: String, unidades: int = 1) -> bool:
	var datos := definicion(id)
	if unidades <= 0 or datos.is_empty() or str(datos.get("category", "")) == "moneda":
		return false
	var registros: Array[Dictionary] = []
	if bool(datos.get("stackable", false)) and not datos.has("cargas_maximas"):
		registros.append({"id": id, "quantity": unidades})
	else:
		for indice in range(unidades):
			registros.append(nueva_pieza(id))
	return insertar(registros)

func insertar(registros: Array[Dictionary]) -> bool:
	_migrar_piezas()
	var cantidades_antes := cantidades.duplicate(true)
	var piezas_antes: Array[Dictionary] = piezas.duplicate(true)
	for registro in registros:
		var id := str(registro.get("id", ""))
		var datos := definicion(id)
		if datos.is_empty() or str(datos.get("category", "")) == "moneda":
			cantidades = cantidades_antes
			piezas = piezas_antes
			return false
		if bool(datos.get("stackable", false)) and not datos.has("cargas_maximas"):
			cantidades[id] = maxi(0, int(cantidades.get(id, 0))) + maxi(1, int(registro.get("quantity", 1)))
		else:
			var pieza := registro.duplicate(true)
			if str(pieza.get("instance_id", "")).is_empty():
				pieza = nueva_pieza(id)
			if not obtener_pieza(str(pieza.instance_id)).is_empty():
				cantidades = cantidades_antes
				piezas = piezas_antes
				return false
			piezas.append(pieza)
	if capacidad >= 0 and entradas().size() > capacidad:
		cantidades = cantidades_antes
		piezas = piezas_antes
		return false
	return true

func retirar(referencia: String, unidades: int = 1) -> Array[Dictionary]:
	_migrar_piezas()
	var resultado: Array[Dictionary] = []
	var datos := definicion(referencia)
	var id := str(datos.get("id", ""))
	if unidades <= 0 or datos.is_empty() or cantidad(id) < unidades:
		return resultado
	var pieza_elegida := obtener_pieza(referencia)
	if not pieza_elegida.is_empty() and unidades != 1:
		return resultado
	if bool(datos.get("stackable", false)) and not datos.has("cargas_maximas"):
		cantidades[id] = int(cantidades.get(id, 0)) - unidades
		if int(cantidades[id]) <= 0:
			cantidades.erase(id)
		resultado.append({"id": id, "quantity": unidades})
	else:
		for indice in range(piezas.size() - 1, -1, -1):
			var pieza := piezas[indice]
			if str(pieza.get("id", "")) == id and (pieza_elegida.is_empty() or str(pieza.get("instance_id", "")) == referencia):
				resultado.append(pieza.duplicate(true))
				piezas.remove_at(indice)
				if resultado.size() == unidades:
					break
	return resultado

func _migrar_piezas() -> void:
	## Conserva las cantidades de partidas antiguas como piezas únicas.
	for id_guardado in cantidades.keys():
		var datos := definicion(str(id_guardado))
		if datos.is_empty() or (bool(datos.get("stackable", false)) and not datos.has("cargas_maximas")) or str(datos.get("category", "")) == "moneda":
			continue
		for indice in range(maxi(0, int(cantidades[id_guardado]))):
			piezas.append(nueva_pieza(str(id_guardado)))
		cantidades.erase(id_guardado)
