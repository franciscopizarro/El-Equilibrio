extends AnimatedSprite2D  # Pausa únicamente los fotogramas cuando el sprite sale de la cámara.

signal screen_visibility_changed(is_visible: bool)  # Informa a efectos visuales asociados cuándo entran o salen de cámara.

const SCREEN_MARGIN := 24.0  # Evita parar el sprite en el borde visible durante pequeños movimientos de cámara.

var screen_notifier: VisibleOnScreenNotifier2D  # Detecta si el rectángulo animado intersecta la vista.
var is_on_screen := false  # Conserva el estado visible para pausar o continuar la animación.

func _ready() -> void:  # Configura el área de visibilidad al entrar al árbol de escenas.
	refresh_screen_bounds()  # Calcula el área que pueden ocupar los cuadros de todas sus animaciones.
	call_deferred("_sync_initial_visibility")  # Consulta el primer estado después del primer cálculo de cámara.

func play_when_visible(animation_name: StringName = &"", custom_speed: float = 1.0, from_end: bool = false) -> void:  # Conserva el estado solicitado aunque el actor esté fuera de cámara.
	play(animation_name, custom_speed, from_end)  # Deja que AnimatedSprite2D procese normalmente la animación.
	if not is_on_screen:  # Comprueba si el sprite todavía está fuera del encuadre.
		pause()  # Mantiene el cuadro actual sin gastar tiempo reproduciendo frames invisibles.

func refresh_screen_bounds() -> void:  # Actualiza el rectángulo si se sustituye una hoja por otra de diferente tamaño.
	if not is_instance_valid(screen_notifier):  # Crea el detector solo una vez.
		screen_notifier = VisibleOnScreenNotifier2D.new()  # Usa el detector nativo de Godot para la cámara activa.
		screen_notifier.name = "VisibleEnPantalla"  # Identifica el nodo de optimización al inspeccionar la escena.
		add_child(screen_notifier)  # Hace que el detector herede la posición y escala del sprite.
		screen_notifier.screen_entered.connect(_resume_visible_animation)  # Reanuda al volver al encuadre.
		screen_notifier.screen_exited.connect(_pause_hidden_animation)  # Pausa al salir completamente del encuadre.
	var maximum_size := Vector2.ONE  # Prepara el tamaño máximo usado por cualquiera de sus cuadros.
	if sprite_frames != null:  # Comprueba que la hoja se haya asignado.
		for animation_name in sprite_frames.get_animation_names():  # Recorre las animaciones disponibles.
			for frame_index in range(sprite_frames.get_frame_count(animation_name)):  # Recorre los cuadros de cada animación.
				var texture := sprite_frames.get_frame_texture(animation_name, frame_index)  # Obtiene la textura del cuadro actual.
				if texture != null:  # Omite cuadros vacíos por seguridad.
					maximum_size.x = maxf(maximum_size.x, texture.get_width())  # Amplía el límite horizontal si el cuadro es mayor.
					maximum_size.y = maxf(maximum_size.y, texture.get_height())  # Amplía el límite vertical si el cuadro es mayor.
	var bounds_origin := offset  # Incorpora el desplazamiento usado al dibujar el sprite.
	if centered:  # Comprueba si las texturas se dibujan alrededor del centro.
		bounds_origin -= maximum_size * 0.5  # Alinea el área de detección con un sprite centrado.
	screen_notifier.rect = Rect2(bounds_origin - Vector2.ONE * SCREEN_MARGIN, maximum_size + Vector2.ONE * SCREEN_MARGIN * 2.0)  # Añade un pequeño margen al tamaño visual real.

func _sync_initial_visibility() -> void:  # Inicializa el estado si el detector nació ya dentro de la cámara.
	if is_instance_valid(screen_notifier) and screen_notifier.is_on_screen():  # Comprueba la intersección inicial con la vista.
		_resume_visible_animation()  # Deja la animación reproduciéndose mientras sea visible.
	else:  # Trata el resto de casos como fuera de cámara.
		_pause_hidden_animation()  # Pausa el sprite hasta que entre al encuadre.

func _resume_visible_animation() -> void:  # Reanuda desde el mismo cuadro al volver a la pantalla.
	var changed := not is_on_screen  # Recuerda si el sprite acaba de regresar al encuadre.
	is_on_screen = true  # Actualiza el estado para permitir nuevas llamadas a play().
	if changed:  # Evita señales repetidas mientras sigue visible.
		screen_visibility_changed.emit(true)  # Notifica para reanudar Tweens visuales asociados.
	if not animation.is_empty():  # Evita reproducir un recurso que todavía no tenga animación seleccionada.
		play(animation)  # Continúa el estado actual sin reiniciar su posición si ya estaba pausado.

func _pause_hidden_animation() -> void:  # Congela los fotogramas cuando el sprite no aparece en la vista.
	var changed := is_on_screen  # Recuerda si acaba de salir del encuadre.
	is_on_screen = false  # Actualiza el estado para que las solicitudes futuras queden pausadas.
	pause()  # Detiene solo el reproductor visual, nunca el procesamiento ni las físicas del personaje.
	if changed:  # Evita señales repetidas mientras sigue fuera.
		screen_visibility_changed.emit(false)  # Notifica para pausar Tweens visuales asociados.

func is_visible_in_camera() -> bool:  # Expone el estado inicial al configurar efectos visuales asociados.
	return is_on_screen  # Devuelve si el detector está dentro del encuadre actual.
