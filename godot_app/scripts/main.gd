extends Node3D

var living_room_light: OmniLight3D
var http_request: HTTPRequest

func _ready():
	_setup_input()
	_setup_environment()
	
	# Create HTTP Request node
	http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_house_generated)
	
	print("Requesting house generation from backend...")
	var error = http_request.request("http://127.0.0.1:8000/generate_house")
	if error != OK:
		push_error("An error occurred in the HTTP request.")

func _on_house_generated(result, response_code, headers, body):
	if response_code != 200:
		push_error("Failed to generate house. Server returned: " + str(response_code))
		return
		
	var json = JSON.new()
	var err = json.parse(body.get_string_from_utf8())
	if err == OK:
		var response = json.data
		if response.has("model_path"):
			_load_house_from_path(response["model_path"])
		else:
			push_error("No model_path in response")
	else:
		push_error("JSON Parse Error")

func _load_house_from_path(path: String):
	print("Loading house from: ", path)
	var gltf = GLTFDocument.new()
	var state = GLTFState.new()
	var err = gltf.append_from_file(path, state)
	if err == OK:
		var house_node = gltf.generate_scene(state)
		house_node.name = "House"
		
		add_child(house_node)
		
		# Generate collisions for all meshes
		_generate_collisions(house_node)
		
		# Now that house is loaded, spawn everything else
		_spawn_basic_lights()
		_spawn_player()
		_spawn_ui()
	else:
		push_error("Failed to load GLTF file")

func _apply_material(node: Node, mat: Material):
	if node is MeshInstance3D:
		node.material_override = mat
	for child in node.get_children():
		_apply_material(child, mat)

func _generate_collisions(node: Node):
	if node is MeshInstance3D:
		node.create_trimesh_collision()
	for child in node.get_children():
		_generate_collisions(child)

func _setup_input():
	var actions = {
		"move_forward": KEY_W,
		"move_backward": KEY_S,
		"move_left": KEY_A,
		"move_right": KEY_D,
		"jump": KEY_SPACE,
		"interact": KEY_E
	}
	for action in actions.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var event = InputEventKey.new()
		event.physical_keycode = actions[action]
		InputMap.action_add_event(action, event)
		if action == "interact":
			var mouse_event = InputEventMouseButton.new()
			mouse_event.button_index = MOUSE_BUTTON_LEFT
			InputMap.action_add_event(action, mouse_event)

func _setup_environment():
	var env_node = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.3, 0.5, 0.8) # Sky blue
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 1.0, 1.0)
	env.ambient_light_energy = 0.5 
	
	env.sdfgi_enabled = false # SDFGI causes pitch-black artifacts on dynamically loaded meshes at runtime!
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	
	env_node.environment = env
	add_child(env_node)

	var sun = DirectionalLight3D.new()
	sun.position = Vector3(5, 10, 5)
	sun.rotation_degrees = Vector3(-45, 45, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.0
	add_child(sun)

func _spawn_basic_lights():
	var lights = Node3D.new()
	lights.name = "Lights"
	add_child(lights)
	
	var warm_color = Color(1.0, 0.9, 0.8)
	
	var l1 = OmniLight3D.new()
	l1.position = Vector3(-4, 2.5, -3) # Kitchen
	l1.light_color = warm_color
	l1.light_energy = 1.0
	l1.omni_range = 10.0
	l1.shadow_enabled = true
	lights.add_child(l1)
	
	living_room_light = OmniLight3D.new()
	living_room_light.position = Vector3(-4, 2.5, 3) # Living Room
	living_room_light.light_color = warm_color
	living_room_light.light_energy = 1.0
	living_room_light.omni_range = 10.0
	living_room_light.shadow_enabled = true
	lights.add_child(living_room_light)
	
	var l3 = OmniLight3D.new()
	l3.position = Vector3(4, 2.5, -3) # Bedroom
	l3.light_color = warm_color
	l3.light_energy = 1.0
	l3.omni_range = 10.0
	l3.shadow_enabled = true
	lights.add_child(l3)
	
	var l4 = OmniLight3D.new()
	l4.position = Vector3(4, 2.5, 3) # Bathroom
	l4.light_color = warm_color
	l4.light_energy = 1.0
	l4.omni_range = 10.0
	l4.shadow_enabled = true
	lights.add_child(l4)

func _spawn_player():
	var player_script = load("res://scripts/player.gd")
	if player_script:
		var player = player_script.new()
		player.name = "Player"
		# Spawn inside the Living Room, clear of any walls
		player.position = Vector3(-4, 1, 3)
		add_child(player)

func _spawn_ui():
	var ui_script = load("res://scripts/ui.gd")
	if ui_script:
		var ui = CanvasLayer.new()
		ui.name = "UI"
		ui.set_script(ui_script)
		add_child(ui)
