extends RefCounted
## Estado compartido por las seis escenas; nunca conserva referencias a escenas.
const DB = preload("res://scripts/game_save_database.gd")
const SECTION := "templo_cinco_ecos"
const PATHS := {
	"umbral": "res://scenes/levels/water_temple.tscn",
	"pendulos": "res://scenes/levels/temple/pendulos.tscn",
	"santuario": "res://scenes/levels/temple/santuario.tscn",
	"jardin": "res://scenes/levels/temple/jardin.tscn",
	"ecos": "res://scenes/levels/temple/ecos.tscn",
	"corazon": "res://scenes/levels/temple/corazon.tscn",
}

static func read() -> Dictionary:
	return DB.load_progress(SECTION)

static func commit(changes: Dictionary) -> bool:
	var state := read()
	state.merge(changes, true)
	return DB.guardar_secciones({SECTION: state})

static func has_flag(key: String) -> bool:
	return bool(read().get(key, false))
