extends Control  # Construye el menú de inicio y sus opciones de audio y pantalla.

const GAME_SCENE := "res://scenes/levels/nivel_1.tscn"  # Guarda la ruta del primer nivel jugable.
const GAME_SETTINGS_SCRIPT = preload("res://scripts/game_settings.gd")  # Carga las preferencias persistentes del juego.
const SAVE_DATABASE = preload("res://scripts/game_save_database.gd")  # Reinicia el estado guardado al comenzar una partida nueva.

var main_panel: PanelContainer  # Conserva el panel principal para alternarlo con opciones.
var options_panel: PanelContainer  # Conserva el panel de configuración.
var touch_controls_panel: PanelContainer  # Conserva la guía visual de los controles móviles.
var credits_panel: PanelContainer  # Conserva los créditos de los recursos gráficos incluidos.
var volume_slider: HSlider  # Permite regular el volumen general.
var fullscreen_toggle: CheckButton  # Permite alternar el modo de pantalla.
var touch_controls_toggle: CheckButton  # Permite mostrar u ocultar los controles táctiles durante la partida.
var language_selector: OptionButton  # Permite elegir entre español e inglés.
var save_picker: CanvasLayer

func _ready() -> void:  # Prepara el fondo y construye los controles del menú.
	SAVE_DATABASE.writes_suspended = false
	SAVE_DATABASE.migrate_legacy_slot()
	TranslationServer.set_locale(GAME_SETTINGS_SCRIPT.get_language())  # Aplica el idioma guardado antes de crear los textos.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # Hace que el menú ocupe toda la ventana.
	_build_background()  # Dibuja un paisaje estilizado con formas geométricas.
	resized.connect(queue_redraw)  # Vuelve a dibujar el paisaje cuando cambia el tamaño de ventana.
	_build_main_panel()  # Añade el título y las acciones principales.
	_build_options_panel()  # Añade los controles de configuración.
	_build_touch_controls_panel()  # Añade la guía visual de los controles táctiles.
	_build_credits_panel()  # Añade la atribución de los recursos gráficos.
	save_picker = preload("res://scenes/ui/selector_partidas.tscn").instantiate()
	add_child(save_picker)
	save_picker.slot_selected.connect(_load_selected_slot)
	options_panel.hide()  # Mantiene las opciones ocultas al iniciar.
	touch_controls_panel.hide()  # Mantiene oculta la guía hasta que se solicite desde el menú.
	credits_panel.hide()  # Mantiene los créditos ocultos hasta que se soliciten desde el menú.

func _build_background() -> void:
	var landscape := TextureRect.new()
	landscape.name = "PaisajeValle"
	landscape.texture = preload("res://assets/environment/parallax_fondo_lejano.png")
	landscape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	landscape.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	landscape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(landscape)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.035, 0.025, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
func _draw() -> void:  # Pinta montañas, estrellas y vegetación lejana.
	var viewport_size := get_rect().size  # Lee el tamaño disponible de la ventana.
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#09191c"))  # Cubre la ventana con un tono oscuro.
	draw_circle(Vector2(viewport_size.x * 0.79, viewport_size.y * 0.19), 48.0, Color("#c8d9a0", 0.12))  # Sugiere una luna tenue.
	for index in range(34):  # Reparte pequeños puntos de luz en el cielo.
		var star_x := float((index * 193) % int(maxf(viewport_size.x, 1.0)))  # Calcula una posición horizontal repetible.
		var star_y := float((index * 79) % int(maxf(viewport_size.y * 0.58, 1.0)))  # Calcula una posición vertical en el cielo.
		draw_circle(Vector2(star_x, star_y), 1.0 + float(index % 2), Color("#c8d9a0", 0.48))  # Dibuja un punto de luz.
	draw_colored_polygon(PackedVector2Array([Vector2(0, viewport_size.y * 0.64), Vector2(viewport_size.x * 0.23, viewport_size.y * 0.21), Vector2(viewport_size.x * 0.48, viewport_size.y * 0.64)]), Color("#173a36"))  # Dibuja la montaña izquierda.
	draw_colored_polygon(PackedVector2Array([Vector2(viewport_size.x * 0.31, viewport_size.y * 0.67), Vector2(viewport_size.x * 0.57, viewport_size.y * 0.3), Vector2(viewport_size.x * 0.81, viewport_size.y * 0.67)]), Color("#1c4940"))  # Dibuja la montaña central.
	draw_colored_polygon(PackedVector2Array([Vector2(viewport_size.x * 0.63, viewport_size.y * 0.66), Vector2(viewport_size.x * 0.87, viewport_size.y * 0.24), Vector2(viewport_size.x * 1.12, viewport_size.y * 0.66)]), Color("#173a36"))  # Dibuja la montaña derecha.
	draw_rect(Rect2(0.0, viewport_size.y * 0.66, viewport_size.x, viewport_size.y * 0.34), Color("#102a25"))  # Pinta el suelo oscuro del horizonte.
	for index in range(19):  # Coloca siluetas de árboles a los lados del menú.
		var tree_x := float(index) * viewport_size.x / 18.0  # Distribuye los árboles a lo ancho de la pantalla.
		var tree_y := viewport_size.y * (0.67 + float(index % 3) * 0.035)  # Alterna las alturas de los árboles.
		var tree_height := 42.0 + float((index * 7) % 38)  # Alterna el tamaño de las copas.
		draw_colored_polygon(PackedVector2Array([Vector2(tree_x - 23, tree_y), Vector2(tree_x, tree_y - tree_height), Vector2(tree_x + 23, tree_y)]), Color("#204c3e", 0.8))  # Dibuja una copa triangular.
		draw_rect(Rect2(tree_x - 3, tree_y - 3, 6, 19), Color("#473c2c"))  # Dibuja el tronco.

func _build_main_panel() -> void:  # Crea el título y los botones del inicio.
	main_panel = _make_panel(Vector2(540.0, 650.0))  # Crea una tarjeta centrada para las acciones principales.
	var column := VBoxContainer.new()  # Ordena el contenido del menú verticalmente.
	column.add_theme_constant_override("separation", 7)  # Deja espacio entre los controles.
	main_panel.add_child(column)  # Inserta la columna dentro de la tarjeta.
	var emblem := Label.new()  # Crea un emblema sencillo del equilibrio.
	emblem.text = "✦"  # Usa una estrella como símbolo natural.
	emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # Centra el emblema.
	emblem.add_theme_font_size_override("font_size", 38)  # Ajusta el tamaño del emblema.
	emblem.add_theme_color_override("font_color", Color("#70d5b5"))  # Colorea el emblema en verde agua.
	column.add_child(emblem)  # Añade el símbolo sobre el título.
	var title := Label.new()  # Crea el título del juego.
	title.text = tr("EL EQUILIBRIO")  # Escribe el nombre del juego traducible.
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # Centra el título.
	title.add_theme_font_size_override("font_size", 40)  # Da jerarquía visual al título.
	title.add_theme_color_override("font_color", Color("#e7d5a7"))  # Usa un tono marfil cálido.
	column.add_child(title)  # Añade el título al menú.
	var subtitle := Label.new()  # Crea el subtítulo atmosférico.
	subtitle.text = tr("Una decisión puede cambiar el valle")  # Describe brevemente la aventura.
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # Centra el subtítulo.
	subtitle.add_theme_font_size_override("font_size", 15)  # Ajusta el subtítulo para que acompañe al título.
	subtitle.add_theme_color_override("font_color", Color("#a8c7b2"))  # Usa un verde pálido de bajo contraste.
	column.add_child(subtitle)  # Añade el subtítulo bajo el nombre.
	var spacer := Control.new()  # Crea un espacio visual antes de los botones.
	spacer.custom_minimum_size.y = 15.0  # Define la altura del espacio.
	column.add_child(spacer)  # Inserta el espacio en la columna.
	var new_game := _make_button(tr("NUEVA PARTIDA"))  # Crea el botón para empezar.
	new_game.pressed.connect(_start_game)  # Conecta el botón con la carga del nivel.
	column.add_child(new_game)  # Añade el botón al panel.
	var continue_game := _make_button("CONTINUAR PARTIDA")
	continue_game.disabled = SAVE_DATABASE.latest_slot() == 0
	continue_game.pressed.connect(func(): _load_selected_slot(SAVE_DATABASE.latest_slot()))
	column.add_child(continue_game)
	var load_game := _make_button("CARGAR PARTIDA")
	load_game.disabled = SAVE_DATABASE.latest_slot() == 0
	load_game.pressed.connect(func(): save_picker.show_slots(false))
	column.add_child(load_game)
	var touch_help := _make_button(tr("CONTROLES TÁCTILES"))  # Crea la opción que muestra la distribución de controles móviles.
	touch_help.pressed.connect(_show_touch_controls)  # Abre la guía visual de la palanca y los botones.
	column.add_child(touch_help)  # Añade la opción de controles al menú principal.
	var credits := _make_button(tr("CRÉDITOS DE ARTE"))  # Crea una opción para consultar las atribuciones incluidas.
	credits.pressed.connect(_show_credits)  # Abre el listado de autores, licencias y fuentes.
	column.add_child(credits)  # Añade el acceso a los créditos junto a las demás opciones.
	var options := _make_button(tr("OPCIONES"))  # Crea el botón de opciones.
	options.pressed.connect(_show_options)  # Abre la tarjeta de configuración.
	column.add_child(options)  # Añade el botón de opciones.
	var exit := _make_button(tr("SALIR"))  # Crea el botón de salida.
	exit.pressed.connect(_quit_game)  # Conecta el botón con el cierre del programa.
	column.add_child(exit)  # Añade el botón de salida.
	var footer := Label.new()  # Crea una nota de controles.
	footer.text = tr("A / D mover  ·  ESPACIO saltar  ·  J espada  ·  K magia  ·  E interactuar")  # Resume las teclas en el idioma activo.
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.custom_minimum_size.y = 32
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # Centra la nota.
	footer.add_theme_font_size_override("font_size", 11)  # Reduce su tamaño para mantenerla discreta.
	footer.add_theme_color_override("font_color", Color("#829d8c"))  # Aplica un verde grisáceo.
	column.add_child(footer)  # Añade la nota al pie del panel.
	add_child(main_panel)  # Añade la tarjeta sobre el paisaje.

func _build_options_panel() -> void:  # Construye las opciones de volumen y pantalla.
	options_panel = _make_panel(Vector2(410.0, 410.0))  # Crea una tarjeta de configuración centrada.
	var column := VBoxContainer.new()  # Ordena los controles verticalmente.
	column.add_theme_constant_override("separation", 16)  # Define el espacio entre los controles.
	options_panel.add_child(column)  # Inserta la columna dentro de la tarjeta.
	var title := Label.new()  # Crea el encabezado de opciones.
	title.text = tr("OPCIONES")  # Define el texto del encabezado traducible.
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # Centra el encabezado.
	title.add_theme_font_size_override("font_size", 28)  # Destaca el encabezado.
	title.add_theme_color_override("font_color", Color("#e7d5a7"))  # Usa el color cálido del título principal.
	column.add_child(title)  # Añade el encabezado.
	var volume_label := Label.new()  # Crea la etiqueta del volumen.
	volume_label.text = tr("VOLUMEN GENERAL")  # Identifica el ajuste de audio.
	volume_label.add_theme_color_override("font_color", Color("#a8c7b2"))  # Mantiene la paleta del menú.
	column.add_child(volume_label)  # Añade la etiqueta sobre el deslizador.
	volume_slider = HSlider.new()  # Crea el deslizador de volumen.
	volume_slider.min_value = -30.0  # Define el nivel mínimo audible.
	volume_slider.max_value = 0.0  # Define el volumen máximo como nivel de referencia.
	volume_slider.step = 1.0  # Ajusta el volumen en pasos de un decibel.
	volume_slider.value = clampf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master")), -30.0, 0.0)  # Lee el volumen actual del bus principal.
	volume_slider.value_changed.connect(_set_volume)  # Aplica cada cambio de volumen al audio.
	column.add_child(volume_slider)  # Añade el deslizador.
	fullscreen_toggle = CheckButton.new()  # Crea la opción de pantalla completa.
	fullscreen_toggle.text = tr("Pantalla completa")  # Define la etiqueta traducible del interruptor.
	fullscreen_toggle.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN  # Lee el modo de ventana actual.
	fullscreen_toggle.toggled.connect(_set_fullscreen)  # Aplica los cambios de modo de pantalla.
	column.add_child(fullscreen_toggle)  # Añade el interruptor.
	var language_label := Label.new()  # Crea la etiqueta del selector de idioma.
	language_label.text = tr("IDIOMA")  # Nombra la preferencia de idioma.
	language_label.add_theme_color_override("font_color", Color("#a8c7b2"))  # Mantiene la paleta del menú.
	column.add_child(language_label)  # Añade la etiqueta encima del selector.
	language_selector = OptionButton.new()  # Crea el control con los dos idiomas disponibles.
	language_selector.add_item("Español", 0)  # Añade español como primera opción.
	language_selector.add_item("English", 1)  # Añade inglés como segunda opción.
	language_selector.select(0 if GAME_SETTINGS_SCRIPT.get_language() == "es" else 1)  # Refleja el idioma guardado.
	language_selector.item_selected.connect(_set_language)  # Aplica el idioma elegido.
	column.add_child(language_selector)  # Añade el selector al panel de opciones.
	var back := _make_button(tr("VOLVER"))  # Crea el botón traducible de regreso al menú.
	back.pressed.connect(_hide_options)  # Cierra opciones sin abandonar el inicio.
	column.add_child(back)  # Añade el botón al panel.
	add_child(options_panel)  # Añade la tarjeta de opciones sobre el paisaje.

func _build_touch_controls_panel() -> void:  # Construye una vista previa legible de los controles táctiles.
	touch_controls_panel = _make_panel(Vector2(760.0, 540.0))  # Crea una tarjeta ancha para el esquema.
	var column := VBoxContainer.new()  # Ordena título, esquema, instrucciones y regreso.
	column.add_theme_constant_override("separation", 12)  # Mantiene una separación clara entre secciones.
	touch_controls_panel.add_child(column)  # Inserta la columna dentro de la tarjeta.
	var title := Label.new()  # Crea el encabezado de la guía.
	title.text = tr("CONTROLES TÁCTILES")  # Define el título traducible de la pantalla de ayuda.
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # Centra el título.
	title.add_theme_font_size_override("font_size", 28)  # Destaca el encabezado.
	title.add_theme_color_override("font_color", Color("#e7d5a7"))  # Reutiliza el color marfil del menú.
	column.add_child(title)  # Añade el encabezado a la guía.
	var diagram := Control.new()  # Crea un área para dibujar la palanca y los botones.
	diagram.custom_minimum_size = Vector2(680.0, 300.0)  # Reserva espacio para el esquema de controles.
	diagram.draw.connect(_draw_touch_controls_preview.bind(diagram))  # Dibuja el esquema cuando el control se renderiza.
	column.add_child(diagram)  # Añade el dibujo entre el título y la explicación.
	touch_controls_toggle = CheckButton.new()  # Crea el interruptor para activar o desactivar los controles en partida.
	touch_controls_toggle.text = tr("Mostrar controles durante la partida")  # Explica qué cambia la opción.
	touch_controls_toggle.button_pressed = GAME_SETTINGS_SCRIPT.get_touch_controls_enabled()  # Muestra el valor guardado para este dispositivo.
	touch_controls_toggle.toggled.connect(_set_touch_controls_enabled)  # Guarda cada cambio del interruptor.
	touch_controls_toggle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER  # Centra el interruptor debajo del esquema.
	column.add_child(touch_controls_toggle)  # Añade el interruptor a la pantalla de controles.
	var description := Label.new()  # Crea una leyenda para explicar cada control.
	description.text = tr("Palanca: moverse y saltar  ·  Verde: inventario  ·  Azul: atacar  ·  Naranja E: interactuar  ·  Rojo 1: magia 1  ·  Amarillo 2: magia 2")  # Describe cada control en el idioma activo.
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # Centra la leyenda.
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Permite que la leyenda ocupe más de una línea.
	description.add_theme_color_override("font_color", Color("#b9d0bb"))  # Mantiene la lectura cómoda sobre el panel.
	column.add_child(description)  # Añade las instrucciones debajo del dibujo.
	var keyboard_note := Label.new()  # Crea una nota breve para teclas no representadas en el esquema.
	keyboard_note.text = tr("Pausa: botón Ⅱ  ·  Interactuar: tecla E")  # Explica las acciones adicionales traducibles.
	keyboard_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # Centra la nota.
	keyboard_note.add_theme_color_override("font_color", Color("#93aa9b"))  # Usa un tono secundario de la paleta.
	column.add_child(keyboard_note)  # Añade la nota de ayuda.
	var back := _make_button(tr("VOLVER"))  # Crea el botón traducible para regresar al menú principal.
	back.pressed.connect(_hide_touch_controls)  # Conecta el botón con el regreso al menú.
	column.add_child(back)  # Añade el botón de regreso.
	add_child(touch_controls_panel)  # Añade la guía sobre el fondo del menú.

func _build_credits_panel() -> void:  # Construye una pantalla desplazable con los créditos LPC.
	credits_panel = _make_panel(Vector2(920.0, 620.0))  # Reserva espacio para autores, licencias y fuentes.
	var column := VBoxContainer.new()  # Ordena el título, el listado desplazable y el botón de regreso.
	column.add_theme_constant_override("separation", 12)  # Deja espacio entre las secciones del panel.
	credits_panel.add_child(column)  # Inserta la columna dentro de la tarjeta.
	var title := Label.new()  # Crea el encabezado de los créditos.
	title.text = tr("CRÉDITOS DE ARTE · UNIVERSAL LPC")  # Identifica el paquete de animaciones en el idioma activo.
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # Centra el encabezado.
	title.add_theme_font_size_override("font_size", 24)  # Destaca el título.
	title.add_theme_color_override("font_color", Color("#e7d5a7"))  # Mantiene la paleta visual del menú.
	column.add_child(title)  # Añade el encabezado arriba del listado.
	var scroll := ScrollContainer.new()  # Permite leer todas las atribuciones en pantallas pequeñas.
	scroll.custom_minimum_size = Vector2(820.0, 450.0)  # Define el área desplazable dentro de la tarjeta.
	column.add_child(scroll)  # Añade el área de lectura al panel.
	var credits_text := Label.new()  # Muestra los créditos específicos de cada imagen seleccionada.
	credits_text.text = _load_lpc_attributions()  # Lee autores, licencias y enlaces del CSV conservado.
	credits_text.custom_minimum_size = Vector2(790.0, 3000.0)  # Da altura suficiente para desplazar el contenido completo.
	credits_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Ajusta nombres y enlaces al ancho disponible.
	credits_text.add_theme_font_size_override("font_size", 12)  # Mantiene legible el texto detallado.
	credits_text.add_theme_color_override("font_color", Color("#c7d6c4"))  # Usa un tono claro sobre el fondo oscuro.
	scroll.add_child(credits_text)  # Inserta el listado dentro del área desplazable.
	var back := _make_button(tr("VOLVER"))  # Crea el botón traducible para regresar al menú principal.
	back.pressed.connect(_hide_credits)  # Conecta el regreso con la pantalla de inicio.
	column.add_child(back)  # Añade el botón debajo de las atribuciones.
	add_child(credits_panel)  # Añade el panel de créditos a la interfaz.

func _load_lpc_attributions() -> String:  # Convierte cada fila CSV en una atribución legible.
	var csv_paths := PackedStringArray(["res://assets/characters/player/lpc/credits.csv", "res://assets/characters/guardian/lpc/credits/credits.csv"])  # Incluye atribuciones del jugador y de la Guardiana.
	var attributions := PackedStringArray()  # Acumula los datos de cada imagen utilizada.
	for csv_path in csv_paths:  # Lee por separado los créditos de cada personaje.
		if not FileAccess.file_exists(csv_path):  # Comprueba que el archivo acompañe al juego exportado.
			continue  # Sigue con los créditos disponibles.
		var csv := FileAccess.open(csv_path, FileAccess.READ)  # Abre el archivo con soporte para campos entrecomillados.
		if csv == null:  # Comprueba que el CSV se haya podido abrir.
			continue  # Sigue con el otro archivo de atribuciones.
		csv.get_csv_line()  # Omite los nombres de las columnas.
		while not csv.eof_reached():  # Recorre las filas del CSV hasta el final.
			var fields := csv.get_csv_line()  # Lee una fila respetando comas y comillas.
			if fields.size() < 5 or fields[0].is_empty():  # Omite filas vacías o incompletas.
				continue  # Pasa a la siguiente fila válida.
			attributions.append("ELEMENTO: %s\nAUTORES: %s\nLICENCIAS: %s\nFUENTES: %s" % [fields[0], fields[2], fields[3], fields[4]])  # Conserva los metadatos de cada componente.
		csv.close()  # Libera el archivo tras leer todos sus registros.
	if attributions.is_empty():  # Comprueba si faltan ambos archivos de créditos.
		return "Universal LPC Spritesheet Character Generator · créditos completos en ATTRIBUTION.md"  # Muestra una referencia de respaldo.
	return "Animaciones generadas con Universal LPC Spritesheet Character Generator.\nConserva los créditos de cada componente y respeta las condiciones de su licencia.\n\n" + "\n\n".join(attributions)  # Devuelve el texto completo para la interfaz.

func _draw_touch_controls_preview(diagram: Control) -> void:  # Dibuja un esquema de palanca y botones con los mismos colores del juego.
	diagram.draw_circle(Vector2(105.0, 185.0), 70.0, Color(0.035, 0.12, 0.11, 0.75))  # Dibuja la base de la palanca analógica.
	diagram.draw_arc(Vector2(105.0, 185.0), 70.0, 0.0, TAU, 40, Color("#c6dfbb"), 2.0, true)  # Marca el borde de recorrido de la palanca.
	diagram.draw_circle(Vector2(105.0, 185.0), 30.0, Color("#39765d"))  # Dibuja la perilla centrada.
	var pause_center := Vector2(650.0, 34.0)  # Sitúa la pausa en la esquina superior derecha del esquema.
	var green_center := Vector2(472.0, 208.0)  # Sitúa el botón verde a la izquierda del grupo.
	var yellow_center := Vector2(548.0, 142.0)  # Sitúa el botón amarillo arriba.
	var red_center := Vector2(532.0, 242.0)  # Sitúa el botón rojo abajo a la izquierda.
	var blue_center := Vector2(625.0, 222.0)  # Sitúa el botón azul grande abajo a la derecha.
	var orange_center := Vector2(625.0, 105.0)  # Sitúa el botón naranja de interacción encima del grupo de acciones.
	diagram.draw_circle(pause_center, 22.0, Color("#344640"))  # Dibuja el botón de pausa.
	diagram.draw_circle(orange_center, 27.0, Color("#f08a32"))  # Dibuja el botón naranja para interactuar.
	diagram.draw_circle(yellow_center, 34.0, Color("#f2dc18"))  # Dibuja la magia dos amarilla.
	diagram.draw_circle(red_center, 29.0, Color("#e62935"))  # Dibuja la magia uno roja.
	diagram.draw_circle(blue_center, 42.0, Color("#174ce8"))  # Dibuja el botón azul de ataque.
	diagram.draw_colored_polygon(PackedVector2Array([green_center + Vector2(0.0, -26.0), green_center + Vector2(-24.0, 20.0), green_center + Vector2(24.0, 20.0)]), Color("#20b64d"))  # Dibuja el botón triangular verde del inventario.
	var font := ThemeDB.fallback_font  # Usa la tipografía incorporada por Godot.
	diagram.draw_string(font, Vector2(22.0, 286.0), "MOVER / SALTAR", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Color("#c6dfbb"))  # Identifica el control izquierdo.
	diagram.draw_string(font, green_center + Vector2(-4.0, 5.0), "I", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color.WHITE)  # Rotula el botón verde del inventario.
	diagram.draw_string(font, yellow_center + Vector2(-5.0, 6.0), "2", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color("#243127"))  # Rotula la magia dos.
	diagram.draw_string(font, red_center + Vector2(-5.0, 6.0), "1", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color.WHITE)  # Rotula la magia uno.
	diagram.draw_string(font, blue_center + Vector2(-8.0, 6.0), "⚔", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, Color.WHITE)  # Rotula el botón de ataque.
	diagram.draw_string(font, orange_center + Vector2(-6.0, 6.0), "E", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color.WHITE)  # Rotula la interacción equivalente a la tecla E.
	diagram.draw_string(font, pause_center + Vector2(-8.0, 6.0), "Ⅱ", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color.WHITE)  # Rotula la pausa.

func _make_panel(panel_size: Vector2) -> PanelContainer:  # Crea una tarjeta centrada con bordes y relleno.
	var panel := preload("res://scripts/menu_art_panel.gd").new()  # Crea el contenedor con fondo estilizado.
	panel.anchor_left = 0.5  # Fija el borde izquierdo al centro horizontal de la ventana.
	panel.anchor_top = 0.5  # Fija el borde superior al centro vertical de la ventana.
	panel.anchor_right = 0.5  # Fija el borde derecho al centro horizontal de la ventana.
	panel.anchor_bottom = 0.5  # Fija el borde inferior al centro vertical de la ventana.
	panel.offset_left = -panel_size.x * 0.5  # Centra horizontalmente la tarjeta.
	panel.offset_top = -panel_size.y * 0.5  # Centra verticalmente la tarjeta.
	panel.offset_right = panel_size.x * 0.5  # Define el ancho de la tarjeta.
	panel.offset_bottom = panel_size.y * 0.5  # Define el alto de la tarjeta.
	var style := StyleBoxEmpty.new()
	style.set_content_margin_all(40.0)
	panel.add_theme_stylebox_override("panel", style)  # Aplica el estilo de tarjeta.
	return panel  # Devuelve el panel listo para usar.

func _make_button(caption: String) -> Button:  # Crea botones consistentes para las pantallas del menú.
	var button := Button.new()  # Crea el botón interactivo.
	button.text = caption  # Define el texto visible.
	button.custom_minimum_size = Vector2(300.0, 40.0)  # Establece un tamaño cómodo para seleccionar.
	button.add_theme_font_size_override("font_size", 16)  # Ajusta el tamaño de la etiqueta.
	button.add_theme_color_override("font_color", Color("#eee2c4"))  # Colorea el texto en marfil.
	var normal := StyleBoxTexture.new()  # Crea el estilo normal del botón.
	normal.texture = preload("res://assets/ui/inventario/casilla_mochila_recortado.tres")
	normal.texture_margin_left = 0
	normal.texture_margin_right = 0
	normal.texture_margin_top = 0
	normal.texture_margin_bottom = 0
	normal.set_content_margin_all(10)
	button.add_theme_stylebox_override("normal", normal)  # Aplica el estilo normal.
	var hover := normal.duplicate() as StyleBoxTexture  # Copia el estilo para el cursor encima.
	hover.modulate_color = Color(1.22, 1.18, 1.05, 1)
	button.add_theme_stylebox_override("hover", hover)  # Aplica el estilo resaltado.
	button.add_theme_stylebox_override("pressed", hover)  # Mantiene el resaltado mientras se pulsa.
	button.add_theme_stylebox_override("focus", hover)
	return button  # Devuelve el botón configurado.

func _start_game() -> void:  # Abre el primer nivel para iniciar una partida nueva.
	if not SAVE_DATABASE.migrate_legacy_slot():
		var notice := AcceptDialog.new()
		notice.dialog_text = "No se pudo conservar la partida anterior. Revisá el espacio disponible antes de comenzar una nueva."
		add_child(notice)
		notice.popup_centered()
		return
	SAVE_DATABASE.reset_player_state()  # Borra el progreso guardado para iniciar con los valores base de la escena.
	get_node("/root/WorldObjectDatabase").call("reset_inventory")  # Restablece la mochila después de limpiar el guardado unificado.
	SAVE_DATABASE.reset_equipment_state()  # Evita que una partida nueva herede equipo de otra.
	get_tree().change_scene_to_file(GAME_SCENE)  # Cambia desde el menú al nivel principal.

func _load_selected_slot(slot: int) -> void:
	if SAVE_DATABASE.load_slot(slot):
		get_tree().change_scene_to_file(GAME_SCENE)
	else:
		push_error("No se pudo cargar la partida seleccionada.")

func _show_options() -> void:  # Cambia la tarjeta principal por la configuración.
	main_panel.hide()  # Oculta los botones de inicio.
	options_panel.show()  # Muestra los ajustes disponibles.

func _show_touch_controls() -> void:  # Abre la guía de controles desde el menú principal.
	main_panel.hide()  # Oculta las acciones principales.
	options_panel.hide()  # Oculta las opciones si estaban abiertas.
	touch_controls_panel.show()  # Muestra la guía visual para móviles.

func _hide_touch_controls() -> void:  # Regresa desde la guía de controles al menú principal.
	touch_controls_panel.hide()  # Oculta el esquema táctil.
	main_panel.show()  # Restaura las acciones principales.

func _show_credits() -> void:  # Abre la pantalla de atribución artística.
	main_panel.hide()  # Oculta el menú principal.
	credits_panel.show()  # Muestra autores, licencias y fuentes de los archivos usados.

func _hide_credits() -> void:  # Regresa desde los créditos al menú principal.
	credits_panel.hide()  # Oculta la lista de atribuciones.
	main_panel.show()  # Restaura las acciones principales.

func _set_touch_controls_enabled(enabled: bool) -> void:  # Persiste si la partida debe dibujar los controles táctiles.
	GAME_SETTINGS_SCRIPT.set_touch_controls_enabled(enabled)  # Guarda la preferencia para que el nivel la lea al iniciar.

func _set_language(selected_index: int) -> void:  # Guarda el idioma elegido y reconstruye los textos del menú.
	var locale := "es" if selected_index == 0 else "en"  # Convierte la opción seleccionada en un código de idioma.
	GAME_SETTINGS_SCRIPT.set_language(locale)  # Persiste la selección y actualiza TranslationServer.
	get_tree().reload_current_scene()  # Recrea los controles para que todas las etiquetas adopten el idioma nuevo.

func _hide_options() -> void:  # Regresa de las opciones a la tarjeta principal.
	options_panel.hide()  # Oculta los ajustes.
	main_panel.show()  # Restaura el menú principal.

func _set_volume(value: float) -> void:  # Ajusta el volumen general del juego.
	var master_bus := AudioServer.get_bus_index("Master")  # Busca el bus de mezcla principal.
	if master_bus >= 0:  # Comprueba que el bus exista en el proyecto.
		AudioServer.set_bus_volume_db(master_bus, value)  # Aplica el nivel elegido en decibelios.
		AudioServer.set_bus_mute(master_bus, value <= -30.0)  # Silencia el bus en el límite inferior.

func _set_fullscreen(enabled: bool) -> void:  # Cambia entre ventana y pantalla completa.
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED  # Elige el modo solicitado.
	DisplayServer.window_set_mode(mode)  # Aplica el modo de visualización.

func _quit_game() -> void:  # Cierra el juego desde el menú principal.
	get_tree().quit()  # Solicita salir de la aplicación.
