class_name ground
extends MeshInstance3D

func get_size() -> Vector2i:
	return mesh.size


func get_vertices() -> Vector2:
	return Vector2(mesh.subdivide_width + 2, mesh.subdivide_depth + 2)
