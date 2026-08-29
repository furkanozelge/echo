class_name PlayerColorDef
extends RefCounted

var id: StringName
var display_name: String
var base_color: Color
var accent_color: Color
var price_gold: int
var unlocked_by_default: bool
var sort_order: int

func _init(p: Dictionary = {}) -> void:
	for key in p:
		set(key, p[key])
