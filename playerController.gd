extends RigidBody3D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		apply_impulse(Vector3(0,10,0))
	if Input.is_action_pressed("forward"):
		apply_force(Vector3(1,0,0))
