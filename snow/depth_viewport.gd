class_name depth_viewport
extends SubViewport
var SHADER: ShaderMaterial
var previous_frame_texture: Texture2D

var cur_frame: Texture2D
var prev_frame: Texture2D

@export var fill_speed: float = 0.2

@onready var DEPTH_CAMERA: depth_camera = $DepthCamera
@onready var DEPTH_MESH: MeshInstance3D = $DepthCamera/DepthMesh

func _ready() -> void:
	await get_tree().process_frame
	SHADER = DEPTH_MESH.get_active_material(0)
	
	
	var texture = get_texture()
	if SHADER:
		SHADER.set_shader_parameter("previous_frame_texture", texture)
		cur_frame = texture
		prev_frame = texture


func _process(delta: float) -> void:
	
	SHADER.set_shader_parameter("fill_amount", fill_speed * delta)
	
	if SHADER:
		SHADER.set_shader_parameter("previous_frame_texture", prev_frame)
		previous_frame_texture = cur_frame
		cur_frame = get_texture()
