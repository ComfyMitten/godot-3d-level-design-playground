extends Node3D


func _on_area_3d_body_entered(body: Node3D) -> void:
	if body is PlayerCharacter:
		Globals.level_completed = true
		Globals.completed.emit()
