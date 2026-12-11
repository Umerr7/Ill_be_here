class_name depth_camera
extends Camera3D
@onready var DEPTH_MESH: MeshInstance3D = $DepthMesh

func _ready() -> void:
	DEPTH_MESH.mesh.size = Vector2(size, size)


func update_size(new_size: float) -> void:
	size = new_size
	DEPTH_MESH.mesh.size = Vector2(new_size, new_size)
