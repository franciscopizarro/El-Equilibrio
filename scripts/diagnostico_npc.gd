@tool
extends Node2D
## F4 alterna la vista en ejecuciones de depuración. El editor permite activar cada NPC.
@export var mostrar_en_editor := false
@export var mostrar_en_ejecucion := false
@export var mostrar_alcances := false
@export var mostrar_destino := true
@export_multiline var resumen := ""
var _espera := 0.0
func _process(delta: float) -> void:
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.25
		if not Engine.is_editor_hint():
			actualizar_resumen()
		queue_redraw()
func _unhandled_key_input(evento: InputEvent) -> void:
	if not Engine.is_editor_hint() and OS.is_debug_build() and evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_F4:
		mostrar_en_ejecucion = not mostrar_en_ejecucion
		queue_redraw()
func actualizar_resumen() -> void:
	var npc := get_parent()
	var social: Node = npc.get_node_or_null("VidaSocial")
	var personalidad: Node = npc.get_node_or_null("Personalidad")
	var diario: Node = npc.get_node_or_null("Diario")
	var estado := "Hostil" if npc.es_hostil else "Neutral"
	if social != null and not npc.es_hostil:
		estado = str(social.Estado.keys()[social.estado])
	if social != null and social._en_precaucion and not npc.es_hostil:
		estado = "Se aparta"
	if personalidad != null and personalidad.venganza_pendiente and not npc.es_hostil:
		estado = "Prepara venganza"
	resumen = "%s · %s" % [npc.id_personaje, estado]
	if personalidad != null:
		resumen += "\nMotivo: %s · Venganza: %s (%.1f s)" % [personalidad.motivo, personalidad.venganza_pendiente, personalidad.tiempo_restante]
	if social != null:
		resumen += "\nDestino X: %.0f" % social._destino_x
	if diario != null:
		resumen += "\nRecuerdos registrados: %d" % diario.registros.size()
	var movimiento: Node = npc.get_node_or_null("MovimientoAutonomo")
	if movimiento != null and movimiento.bloqueado:
		resumen += "\nPaso bloqueado: eligiendo desvío"
func _draw() -> void:
	if (Engine.is_editor_hint() and not mostrar_en_editor) or (not Engine.is_editor_hint() and (not mostrar_en_ejecucion or not OS.is_debug_build())):
		return
	var npc := get_parent() as Node2D
	var ficha: Resource = npc.get("perfil_personaje")
	var social: Node = npc.get_node_or_null("VidaSocial")
	var perfil: Resource = social.get("perfil") if social != null else null
	if perfil == null and ficha != null:
		perfil = ficha.get("perfil_vida_social")
	if perfil == null:
		perfil = load("res://data/vida_social/aldeano_curioso.tres")
	if mostrar_alcances:
		var centro := Vector2.ZERO if Engine.is_editor_hint() or social == null else to_local(social._origen)
		draw_circle(centro, perfil.radio_paseo, Color(0.2,0.75,1,0.5), false, 2.0)
		var diario := npc.get_node_or_null("Diario")
		if diario != null:
			draw_circle(Vector2.ZERO, diario.get("radio_percepcion"), Color(1,0.8,0.2,0.4), false, 1.0)
	if not Engine.is_editor_hint():
		if mostrar_destino and social != null and social.estado == social.Estado.PASEO:
			var destino := to_local(Vector2(social._destino_x, npc.global_position.y))
			draw_line(Vector2.ZERO, destino, Color(0.3,1,0.5), 2.0)
			draw_circle(destino, 6.0, Color(0.3,1,0.5))
		draw_multiline_string(ThemeDB.fallback_font, Vector2(-150,-235), resumen, HORIZONTAL_ALIGNMENT_LEFT, 360, 14, -1, Color(1,1,0.8))
