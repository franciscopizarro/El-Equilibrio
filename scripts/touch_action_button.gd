extends Button

enum Behavior { ACTION, ATTACK, INTERACT, INVENTORY_TOGGLE, PAUSE, MAGIC, INVENTORY_CLOSE, TOGGLE_ACTION, CURACION, POCION_MANA }

@export var behavior: Behavior = Behavior.ACTION
@export var action_name: StringName
@export_range(0, 3, 1) var magic_slot := 0
