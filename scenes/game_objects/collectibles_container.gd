extends Node


func _ready() -> void:
	Globals.total_collectible_count = 0
	for child in get_children():
		Globals.total_collectible_count += 1
