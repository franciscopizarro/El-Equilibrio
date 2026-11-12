extends Resource
class_name PlayerEquipmentAppearance

## Cada clave es una ranura. El valor vacío exige que esa ranura esté libre.
@export var required_equipment: Dictionary = {}
## Puede contener solo las animaciones que cambian con esta combinación.
@export var sprite_frames: SpriteFrames
## Corrección visual en píxeles del mundo, sin mover la colisión.
@export var visual_offset := Vector2.ZERO
@export var visual_scale := Vector2.ONE

func matches_equipment(equipped: Dictionary) -> bool:
	if required_equipment.is_empty():
		return false
	for slot in required_equipment:
		if str(equipped.get(str(slot), "")) != str(required_equipment[slot]):
			return false
	return true

func specificity() -> int:
	return required_equipment.size()

func covered_slots() -> PackedStringArray:
	var slots := PackedStringArray()
	for slot in required_equipment:
		if not str(required_equipment[slot]).is_empty():
			slots.append(str(slot))
	return slots
