extends RefCounted

enum Kind { DIALOGUE, CHOICE }

var kind: Kind = Kind.DIALOGUE
var speaker: String = ""
var text: String = ""
var lines: PackedStringArray = []
var mode: String = "request"
var inventory_changed: bool = false
var corrupt_world: bool = false

