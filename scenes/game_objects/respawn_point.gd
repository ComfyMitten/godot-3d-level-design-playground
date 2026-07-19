extends Marker3D

@onready var mesh_instance_3d: MeshInstance3D = $MeshInstance3D


func _ready() -> void:
	Globals.respawn_point = self.global_position
	mesh_instance_3d.visible = false
