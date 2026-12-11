extends Node3D

@export var DEPTH_CAMERA: depth_camera
@export var DEPTH_MESH: MeshInstance3D
@export var DEPTH_VIEWPORT: depth_viewport
@export var GROUND: ground
var SNOW_SHADER: ShaderMaterial

func _ready() -> void:
	if GROUND:
		SNOW_SHADER = GROUND.material_override
		SNOW_SHADER.set_shader_parameter("vertices", GROUND.get_vertices())
		SNOW_SHADER.set_shader_parameter("mesh_size", GROUND.get_size())
	var SNOW_HEIGHT: float = SNOW_SHADER.get_shader_parameter("snow_max_height")
	
	if DEPTH_VIEWPORT:
		SNOW_SHADER.set_shader_parameter("depth_mask", DEPTH_VIEWPORT.get_texture())
	
	if DEPTH_CAMERA:
		DEPTH_CAMERA.far = SNOW_HEIGHT - DEPTH_CAMERA.position.y
		var CAMERA_DIST_TO_GROUND: float = abs(DEPTH_CAMERA.position.y - GROUND.position.y)
		var DEPTH_SHADER: ShaderMaterial = DEPTH_MESH.material_override
		DEPTH_CAMERA.update_size(GROUND.get_size().x)
		DEPTH_SHADER.set_shader_parameter("depth_start_percentage", CAMERA_DIST_TO_GROUND / DEPTH_CAMERA.far)
