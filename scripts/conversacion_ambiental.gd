extends Resource
## Turnos alternados entre iniciador y acompañante; no modifica misiones.
@export var titulo := "Conversación del valle"
@export var roles_iniciador: Array[String] = []
@export var roles_acompanante: Array[String] = []
@export var banderas_necesarias: Array[String] = []
@export var banderas_excluidas: Array[String] = []
@export_group("Información que transmite")
@export var hechos_compartidos: Array[String] = []
## Se transmite al pronunciar esta línea (0 es la primera); nunca antes.
@export_range(0, 20, 1) var turno_informativo := 0

@export_range(0, 10, 1) var prioridad := 0
## Texto español o claves de traducción. Turnos 1/3: iniciador; 2/4: acompañante.
@export var lineas: Array[String] = []

func admite(iniciador: String, acompanante: String, consultar: Callable) -> bool:
	if lineas.size() < 2:
		return false
	if not roles_iniciador.is_empty() and iniciador not in roles_iniciador:
		return false
	if not roles_acompanante.is_empty() and acompanante not in roles_acompanante:
		return false
	for bandera in banderas_necesarias:
		if not consultar.call(bandera):
			return false
	for bandera in banderas_excluidas:
		if consultar.call(bandera):
			return false
	return true
