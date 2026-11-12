extends Area2D  # Representa una moneda física que se anima y se recoge al tocarla.
class_name GoldCoin

signal picked_up(value: int, collector: Node)

const PHYSICS_LAYERS = preload("res://scripts/physics_layers.gd")  # Reutiliza las capas físicas compartidas por los personajes.

@export var ficha_objeto: FichaObjeto  # La escena o la instancia asigna la definición .tres correspondiente.
var collected := false  # Evita cobrar dos veces si llegan varias señales en el mismo fotograma.
@onready var coin_visual: AnimatedSprite2D = $AnimacionMoneda  # Toma el sprite animado definido en la escena reutilizable.
var landing_tween: Tween  # Conserva la caída y los rebotes para pausarlos fuera de la cámara.
var landing_tween_finished := false  # Evita reanudar la animación después de sus rebotes.

func _ready() -> void:  # Prepara la animación y el sensor de recogida.
	collision_layer = 0  # Evita que la moneda bloquee físicamente a personajes o proyectiles.
	collision_mask = PHYSICS_LAYERS.PLAYER_LAYER  # Detecta solamente al jugador.
	monitoring = true  # Activa la detección de cuerpos que entren en el área.
	coin_visual.animation = &"giro"  # Selecciona el giro configurado en el recurso de la escena.
	coin_visual.call("play_when_visible", "giro")  # Inicia el giro si la moneda está en cámara o la deja pausada.
	body_entered.connect(_on_body_entered)  # Conecta el contacto con la lógica de recogida.
	coin_visual.connect("screen_visibility_changed", _set_landing_tween_visibility)  # Vincula el rebote al estado de visibilidad del sprite.
	landing_tween = create_tween()  # Crea una secuencia única para la caída y los dos rebotes.
	landing_tween.finished.connect(_on_landing_tween_finished)  # Registra el final con la señal soportada por Godot 4.
	landing_tween.tween_property(coin_visual, "position:y", -2.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)  # Deja caer la moneda hasta el suelo acelerando por gravedad.
	landing_tween.tween_property(coin_visual, "position:y", -24.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)  # Primer rebote, más alto que el segundo.
	landing_tween.tween_property(coin_visual, "position:y", -2.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)  # Vuelve a tocar el piso tras el primer rebote.
	landing_tween.tween_property(coin_visual, "position:y", -13.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)  # Segundo rebote con menos altura.
	landing_tween.tween_property(coin_visual, "position:y", -2.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)  # Asienta la moneda en el suelo después del segundo rebote.
	if not bool(coin_visual.call("is_visible_in_camera")):  # Comprueba si la moneda apareció fuera de cámara.
		landing_tween.pause()  # Espera hasta que el jugador pueda ver la caída y los rebotes.

func _set_landing_tween_visibility(visible_now: bool) -> void:  # Pausa o reanuda el rebote sin afectar el área de recogida.
	if not is_instance_valid(landing_tween) or landing_tween_finished or not landing_tween.is_valid():  # Omite el Tween si ya terminó o fue eliminado.
		return  # Evita controlar una secuencia inexistente.
	if visible_now:  # Comprueba si la moneda volvió al encuadre.
		landing_tween.play()  # Continúa desde el punto donde se había detenido.
	else:  # Trata el estado restante como fuera de cámara.
		landing_tween.pause()  # Detiene el movimiento decorativo mientras no se ve.

func _on_landing_tween_finished() -> void:
	landing_tween_finished = true

func _on_body_entered(body: Node2D) -> void:  # Suma la denominación al dinero del jugador al tocar la moneda.
	if collected or ficha_objeto == null or ficha_objeto.valor <= 0 or not body.has_method("add_gold"):  # Ignora monedas sin valor, contactos repetidos o cuerpos que no sean el jugador.
		return  # Conserva la moneda si no hubo un jugador válido.
	var coin_value := ficha_objeto.valor
	var was_added := bool(body.call("add_gold", coin_value))  # Deposita el valor y lo guarda en el estado persistente del jugador.
	if not was_added:  # Comprueba que la operación monetaria fuera válida.
		return  # Deja el objeto en el mundo si el CSV no reconoce su identificador.
	collected = true  # Marca la moneda como recogida antes de notificar el nivel.
	if body.has_method("show_received_item"):
		body.call("show_received_item", ficha_objeto.icono)
	picked_up.emit(coin_value, body)  # Avisa al nivel mediante una señal, sin guardar una referencia directa al nivel.
	queue_free()  # Retira del mundo la moneda cuyo valor ya se sumó al saldo.
