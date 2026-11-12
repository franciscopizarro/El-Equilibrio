extends RefCounted  # Ofrece funciones de configuración compartidas sin añadir un nodo a la escena.

const SETTINGS_PATH := "user://el_equilibrio_settings.cfg"  # Guarda los ajustes fuera del proyecto para conservarlos entre partidas.
const CONTROLS_SECTION := "controls"  # Agrupa las preferencias relacionadas con los controles.
const TOUCH_CONTROLS_KEY := "touch_enabled"  # Identifica la preferencia para mostrar controles táctiles.
const LANGUAGE_SECTION := "language"  # Agrupa las preferencias de idioma.
const LANGUAGE_KEY := "locale"  # Identifica el idioma guardado.

static func get_language() -> String:  # Recupera el idioma guardado y usa español como valor inicial.
	var settings := ConfigFile.new()  # Crea un lector para las preferencias locales.
	if settings.load(SETTINGS_PATH) != OK:  # Comprueba si existe una configuración previa.
		return "es"  # Mantiene español como idioma inicial del juego.
	var locale := str(settings.get_value(LANGUAGE_SECTION, LANGUAGE_KEY, "es"))  # Lee el código guardado.
	return locale if locale in ["es", "en"] else "es"  # Limita la selección a los idiomas disponibles.

static func set_language(locale: String) -> void:  # Guarda y aplica el idioma seleccionado.
	var safe_locale := locale if locale in ["es", "en"] else "es"  # Evita guardar idiomas sin traducción.
	var settings := ConfigFile.new()  # Abre las preferencias existentes para conservar otros ajustes.
	settings.load(SETTINGS_PATH)  # Carga también controles táctiles y opciones previas.
	settings.set_value(LANGUAGE_SECTION, LANGUAGE_KEY, safe_locale)  # Guarda la preferencia de idioma.
	settings.save(SETTINGS_PATH)  # Persiste el cambio entre ejecuciones.
	TranslationServer.set_locale(safe_locale)  # Cambia el idioma del juego inmediatamente.

static func get_touch_controls_enabled() -> bool:  # Recupera la preferencia o elige un valor inicial según el dispositivo.
	var settings := ConfigFile.new()  # Crea un lector para el archivo local de preferencias.
	var load_result := settings.load(SETTINGS_PATH)  # Intenta abrir el archivo guardado por el juego.
	var default_value := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()  # Activa los controles por defecto en pantallas táctiles.
	if load_result != OK:  # Comprueba si todavía no hay un archivo de preferencias válido.
		return default_value  # Usa la detección del dispositivo como ajuste inicial.
	return bool(settings.get_value(CONTROLS_SECTION, TOUCH_CONTROLS_KEY, default_value))  # Devuelve lo guardado o el valor inicial.

static func set_touch_controls_enabled(enabled: bool) -> void:  # Guarda la opción elegida desde el menú.
	var settings := ConfigFile.new()  # Crea un lector para conservar las demás preferencias existentes.
	settings.load(SETTINGS_PATH)  # Carga los ajustes previos si el archivo ya existe.
	settings.set_value(CONTROLS_SECTION, TOUCH_CONTROLS_KEY, enabled)  # Escribe el estado encendido o apagado.
	settings.save(SETTINGS_PATH)  # Persiste el cambio para la siguiente ejecución del juego.
