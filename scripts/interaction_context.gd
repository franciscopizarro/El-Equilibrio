extends RefCounted
class_name InteractionContext

enum Kind { NONE, TEMPLE, GUARDIAN, ITEM, NPC }

var kind: Kind = Kind.NONE
var target: Node

func _init(context_kind: Kind = Kind.NONE, context_target: Node = null) -> void:
	kind = context_kind
	target = context_target

func is_empty() -> bool:
	return kind == Kind.NONE or not is_instance_valid(target)
