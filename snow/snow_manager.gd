extends Node3D

@export var DEPTH_CAMERA: depth_camera
@export var DEPTH_MESH: MeshInstance3D
@export var DEPTH_VIEWPORT: depth_viewport
@export var GROUND: ground
@export var CHARACTER: CharacterBody3D
var SNOW_SHADER: ShaderMaterial
var last_snap= Vector2.ZERO
@onready var DEPTH_SHADER: ShaderMaterial = DEPTH_MESH.material_override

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
		DEPTH_CAMERA.update_size(GROUND.get_size().x)
		DEPTH_SHADER.set_shader_parameter("depth_start_percentage", CAMERA_DIST_TO_GROUND / DEPTH_CAMERA.far)
	
	last_snap = Vector2(GROUND.global_position.x, GROUND.global_position.z)

func _process(delta: float) -> void:
	
	# if the ground moves, then the trailmap gets redrawn half way between pixels so it gets blurry
	# so i need to snap movement so that the trailmap only gets drawn after every pixel
	var step = GROUND.get_size().x / float(GROUND.get_vertices().x - 1)
	var snapped_x = snappedf(CHARACTER.global_position.x, step) 
	var snapped_z = snappedf(CHARACTER.global_position.z, step) 
	GROUND.global_position = Vector3(snapped_x, GROUND.global_position.y, snapped_z)
	DEPTH_CAMERA.global_position = Vector3(snapped_x, DEPTH_CAMERA.global_position.y, snapped_z)
	
	
	var moved = Vector2(snapped_x - last_snap.x, snapped_z - last_snap.y)
	var pixel_size = GROUND.get_size().x / float(DEPTH_VIEWPORT.size.x)
	var pixels_moved = Vector2(round(moved.x / pixel_size), round(moved.y / pixel_size))
	var offset = pixels_moved / Vector2(DEPTH_VIEWPORT.size)  ## turn it into "UV units"
	last_snap = Vector2(snapped_x, snapped_z)
	
	
	DEPTH_SHADER.set_shader_parameter("snap_offset", offset)
