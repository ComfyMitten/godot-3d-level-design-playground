extends Node3D

@onready var player: PlayerCharacter = $PlayerCharacter


func _physics_process(_delta: float) -> void:
	# Reset player if they fall too far
	if player.global_position.y < -40.0:
		player.global_position = Globals.respawn_point
		player.reset()
