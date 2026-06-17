extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5

var gravity = 9.8

var camera: Camera3D
var raycast: RayCast3D
var mouse_sensitivity = 0.002

var current_interactable = null

func _ready():
	# Setup Collision
	var coll = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	coll.shape = shape
	add_child(coll)
	
	# Setup Camera
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.6, 0)
	camera.current = true
	add_child(camera)
	
	# Setup RayCast
	raycast = RayCast3D.new()
	raycast.target_position = Vector3(0, 0, -2.5)
	raycast.collision_mask = 1
	camera.add_child(raycast)
	
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2.5, PI/2.5)
		
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			
	if event.is_action_pressed("interact"):
		if current_interactable and current_interactable.has_method("interact"):
			current_interactable.interact()

func _physics_process(delta):
	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Handle Jump.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	
	_check_interaction()

func _check_interaction():
	if raycast.is_colliding():
		var collider = raycast.get_collider()
		var parent = collider.get_parent() # Parent is MeshInstance3D where we attach the script
		if parent and parent.has_method("interact"):
			if current_interactable != parent:
				current_interactable = parent
				_update_ui_prompt(current_interactable.prompt_text)
		elif collider and collider.has_method("interact"):
			if current_interactable != collider:
				current_interactable = collider
				_update_ui_prompt(current_interactable.prompt_text)
		else:
			_clear_interaction()
	else:
		_clear_interaction()

func _update_ui_prompt(text: String):
	var ui = get_tree().root.get_node_or_null("Main/UI")
	if ui and ui.has_method("show_prompt"):
		ui.show_prompt(text)

func _clear_interaction():
	if current_interactable:
		current_interactable = null
		var ui = get_tree().root.get_node_or_null("Main/UI")
		if ui and ui.has_method("hide_prompt"):
			ui.hide_prompt()
