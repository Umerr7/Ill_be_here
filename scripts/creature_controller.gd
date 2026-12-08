# creature controller by umer
# extends apon the protocontroller by brackeys, a 1st person generalised prototyping character controller

extends CharacterBody3D

## Can we move around?
@export var can_move : bool = true
## Are we affected by gravity?
@export var has_gravity : bool = true
## Can we press to jump?
@export var can_jump : bool = true
## Can we hold to run?
@export var can_sprint : bool = false
## Can we press to enter freefly mode (noclip)?
@export var can_freefly : bool = false
## roll on slopes
@export var can_roll : bool = false
## should the camera lag
@export var camera_lag : bool = false

@export_group("Speeds")
## Look around rotation speed.
@export var look_speed : float = 0.002
## Normal speed.
@export var base_speed : float = 7.0
## Speed of jump.
@export var jump_velocity : float = 4.5
## How fast do we run?
@export var sprint_speed : float = 10.0
## how fast the character speeds up
@export var acceleration : float = 2.0
## How fast do we freefly?
@export var freefly_speed : float = 25.0
## camera follow speed
@export var camera_follow_speed : float = 20
## should the camera have a lead on the player (it zooms out after every movement)
@export var camera_lead_multiplier : float = 1;
## How fast should the character slow down
@export var friction : float = 1.0
## turn speed
@export var turn_speed : float = 0.1
## tilt speed on slopes
@export var slope_tilt_speed : float = 6
## roll speed on slopes
@export var slope_roll_speed : float = 6
## time for idle animation to play
@export var idle_countdown : int = 5
## gravity multiplied when falling
@export var falling_gravity_multiplier : float = 2

@export_group("Input Actions")
## Name of Input Action to move Left.
@export var input_left : String = "ui_left"
## Name of Input Action to move Right.
@export var input_right : String = "ui_right"
## Name of Input Action to move Forward.
@export var input_forward : String = "ui_up"
## Name of Input Action to move Backward.
@export var input_back : String = "ui_down"
## Name of Input Action to Jump.
@export var input_jump : String = "ui_accept"
## Name of Input Action to Sprint.
@export var input_sprint : String = "sprint"
## Name of Input Action to toggle freefly mode.
@export var input_freefly : String = "freefly"


var mouse_captured : bool = false
var look_rotation : Vector2
var move_speed : float = 0.0
var freeflying : bool = false
var speed : float
var time_elapsed : float
var still_threshold : float = 0.1
var jaw_open_small: float = 0.05
var jaw_open_medium : float = 0.033
var jaw_open_large : float = 0.02
var jaw_closed: float = 0.074

## DATA
@export_group("Data")
@export var sticks_collected : int = 0

## IMPORTANT REFERENCES
@onready var tilt: Node3D = $CameraPivot/CameraTilt  ## for up/down tilt
@onready var pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/CameraTilt/SpringArm3D
@onready var fox_model: Node3D = $FoxModel
@onready var fox_skeleton: Skeleton3D = $"FoxModel/SlopeTilt/Sketchfab_model/8e01c080785b49608fd43924e5ed057b_fbx/Object_2/RootNode/Animal_3075_Rig/Object_6/Skeleton3D"
@onready var kindling: BoneAttachment3D = $"FoxModel/SlopeTilt/Sketchfab_model/8e01c080785b49608fd43924e5ed057b_fbx/Object_2/RootNode/Animal_3075_Rig/Object_6/Skeleton3D/Kindling"
@onready var slope_tilt_object: Node3D  = $FoxModel/SlopeTilt
@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var anim_tree = $AnimationTree
@onready var state_machine = anim_tree.get("parameters/playback")
@onready var raycast_front: RayCast3D = $FoxModel/RayCastFront
@onready var raycast_back: RayCast3D = $FoxModel/RayCastBack
@onready var raycast_left: RayCast3D = $FoxModel/RayCastLeft
@onready var raycast_right: RayCast3D = $FoxModel/RayCastRight

func _ready() -> void:
	capture_mouse()
	check_input_mappings()
	look_rotation.y = rotation.y
	look_rotation.x = tilt.rotation.x
	pivot.top_level = true

func _unhandled_input(event: InputEvent) -> void:
	# Mouse capturing
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		capture_mouse()
	if Input.is_key_pressed(KEY_ESCAPE):
		release_mouse()
	
	# Look around
	if mouse_captured and event is InputEventMouseMotion:
		rotate_cam(event.relative)
	
	# Toggle freefly mode
	if can_freefly and Input.is_action_just_pressed(input_freefly):
		if not freeflying:
			enable_freefly()
		else:
			disable_freefly()

func _physics_process(delta: float) -> void:
	# If freeflying, handle freefly and nothing else
	if can_freefly and freeflying:
		var input_dir := Input.get_vector(input_left, input_right, input_forward, input_back)
		var motion := (tilt.global_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		motion *= freefly_speed * delta
		move_and_collide(motion)
		return
	
	# Apply gravity to velocity
	if has_gravity:
		if not is_on_floor():
			if velocity.y > 0:
				velocity += get_gravity() * delta
			else:
				velocity += get_gravity() * falling_gravity_multiplier * delta

	# Apply jumping
	if can_jump:
		if Input.is_action_just_pressed(input_jump) and is_on_floor():
			velocity.y = jump_velocity

	# Modify speed based on sprinting
	if can_sprint and Input.is_action_pressed(input_sprint):
			move_speed = sprint_speed
	else:
		move_speed = base_speed
	
	# Apply desired movement to velocity
	if can_move:
		var input_dir := Input.get_vector(input_left, input_right, input_forward, input_back)
		var move_dir := (pivot.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		if move_dir:
			velocity.x = move_toward(velocity.x, move_dir.x * move_speed, acceleration * delta)
			velocity.z = move_toward(velocity.z, move_dir.z * move_speed, acceleration * delta)
		else:
			velocity.x = move_toward(velocity.x, 0, friction * delta)
			velocity.z = move_toward(velocity.z, 0, friction * delta)
	else:
		velocity.x = 0
		velocity.z = 0
	
	# Use velocity to actually move
	move_and_slide()
	
	## make camera follow player since currently top_level is set to true
	if camera_lag:
		var horizontal_velocity = Vector3(velocity.x, 0, velocity.z)
		var lead = horizontal_velocity / camera_follow_speed
		var target = global_position + Vector3.UP + (lead * camera_lead_multiplier)
		pivot.position = lerp(pivot.position, target, camera_follow_speed * delta)
		pivot.position.y = target.y
	else:
		pivot.position = global_position + Vector3.UP
		
	
	speed = Vector2(velocity.x, velocity.z).length()
	anim_tree["parameters/move/blend_position"] = speed
	
	if speed > still_threshold or not is_on_floor():
		if(state_machine.get_current_node() == "butterfly" or state_machine.get_current_node() == "look" ):
			state_machine.start("move")
	
	
	if not is_on_floor():
		if velocity.y > 0:
			state_machine.travel("jump")
		else:
			state_machine.travel("down")
	else:
		state_machine.travel("move")
	
	## rotation on yaw when player moves and camera is facing a different direction
	yaw_model(atan2(velocity.x, velocity.z), delta)
	
	## rotaton on pitch when player is on a slope
	var target_tilt = -atan2(raycast_front.get_collision_point().y - raycast_back.get_collision_point().y, raycast_front.position.z - raycast_back.position.z)
	target_tilt = clamp(target_tilt, deg_to_rad(-30), deg_to_rad(30))
	pitch_model(target_tilt, delta)
	
	
	## rotaton on roll when player is on a slope
	if can_roll:
		var target_roll = atan2(raycast_left.get_collision_point().y - raycast_right.get_collision_point().y, raycast_left.position.x - raycast_right.position.x)
		target_roll = clamp(target_roll, deg_to_rad(-15), deg_to_rad(15))
		roll_model(target_roll, delta)
	
	##checking time elapsed since no movement to play idle animation
	if speed <= still_threshold and state_machine.get_current_node() == "move": 
		time_elapsed = time_elapsed + delta
		if time_elapsed >= idle_countdown:
			idling_anim()
			time_elapsed = 0
	else:
		time_elapsed = 0
	


func rotate_cam(rot_input : Vector2):
	look_rotation.x -= rot_input.y * look_speed
	look_rotation.x = clamp(look_rotation.x, deg_to_rad(-45), deg_to_rad(20)) ##maybe switch to -40 
	look_rotation.y -= rot_input.x * look_speed
	pivot.transform.basis = Basis()
	pivot.rotate_y(look_rotation.y)
	tilt.transform.basis = Basis()
	tilt.rotate_x(look_rotation.x)

func yaw_model(target_angle : float, delta: float):
	if speed > still_threshold:
		fox_model.rotation.y = lerp_angle(fox_model.rotation.y, target_angle, turn_speed * delta)

func pitch_model(target_angle: float, delta: float):
	if raycast_front.is_colliding() and raycast_back.is_colliding():
		slope_tilt_object.rotation.x = lerp_angle(slope_tilt_object.rotation.x, target_angle, slope_tilt_speed * delta)
	
func roll_model(target_angle: float, delta: float):
	if raycast_right.is_colliding() and raycast_left.is_colliding():
		slope_tilt_object.rotation.z = lerp_angle(slope_tilt_object.rotation.z, target_angle, slope_roll_speed * delta)
	
	
func idling_anim():
	var choice = round(randf_range(0,1))
	if choice == 1:
		state_machine.travel("butterfly")
	else:
		state_machine.travel("look")

func enable_freefly():
	collider.disabled = true
	freeflying = true
	velocity = Vector3.ZERO

func disable_freefly():
	collider.disabled = false
	freeflying = false


func capture_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	mouse_captured = true


func release_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	mouse_captured = false


## Checks if some Input Actions haven't been created.
## Disables functionality accordingly.
func check_input_mappings():
	if can_move and not InputMap.has_action(input_left):
		push_error("Movement disabled. No InputAction found for input_left: " + input_left)
		can_move = false
	if can_move and not InputMap.has_action(input_right):
		push_error("Movement disabled. No InputAction found for input_right: " + input_right)
		can_move = false
	if can_move and not InputMap.has_action(input_forward):
		push_error("Movement disabled. No InputAction found for input_forward: " + input_forward)
		can_move = false
	if can_move and not InputMap.has_action(input_back):
		push_error("Movement disabled. No InputAction found for input_back: " + input_back)
		can_move = false
	if can_jump and not InputMap.has_action(input_jump):
		push_error("Jumping disabled. No InputAction found for input_jump: " + input_jump)
		can_jump = false
	if can_sprint and not InputMap.has_action(input_sprint):
		push_error("Sprinting disabled. No InputAction found for input_sprint: " + input_sprint)
		can_sprint = false
	if can_freefly and not InputMap.has_action(input_freefly):
		push_error("Freefly disabled. No InputAction found for input_freefly: " + input_freefly)
		can_freefly = false





func _on_area_entered(area: Area3D) -> void:
	area.get_parent_node_3d().queue_free()
	sticks_collected += 1;
	print("sticks: ", sticks_collected)
	if sticks_collected > 0:
		fox_skeleton.set_bone_pose_position(28, Vector3(0,jaw_open_small,0.15))
		kindling.get_child(0).visible = true
		if sticks_collected > 1:
			fox_skeleton.set_bone_pose_position(28, Vector3(0,jaw_open_small,0.15))
			kindling.get_child(1).visible = true
			if sticks_collected > 2:
				kindling.get_child(2).visible = true
				if sticks_collected > 3:
					kindling.get_child(3).visible = true
					fox_skeleton.set_bone_pose_position(28, Vector3(0,jaw_open_large,0.15))
					if sticks_collected > 4:
						kindling.get_child(4).visible = true
