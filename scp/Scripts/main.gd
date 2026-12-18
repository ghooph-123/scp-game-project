extends Node3D

const ROOM_WIDTH := 14.0
const ROOM_DEPTH := 18.0
const WALL_HEIGHT := 4.2
const WALK_SPEED := 4.5
const SPRINT_SPEED := 7.0
const MOUSE_SENSITIVITY := 0.002
const CORRIDOR_LENGTH := 22.0
const CORRIDOR_WIDTH := 4.2

var player: CharacterBody3D
var camera: Camera3D
var pitch := 0.0

func _ready() -> void:
	_setup_input()
	_build_environment()
	_build_facility()
	_create_player()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _setup_input() -> void:
	_add_key("move_forward", KEY_W)
	_add_key("move_backward", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("sprint", KEY_SHIFT)
	_add_key("jump", KEY_SPACE)

func _add_key(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.032, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.48, 0.55)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)

func _build_facility() -> void:
	var wall := _material(Color(0.34, 0.37, 0.39))
	var floor_mat := _material(Color(0.17, 0.19, 0.21))
	var ceiling_mat := _material(Color(0.23, 0.26, 0.28))
	var dark := _material(Color(0.055, 0.07, 0.08))
	var stripe := _material(Color(0.72, 0.72, 0.65))
	var metal := _material(Color(0.12, 0.15, 0.17), 0.55)
	var light_mat := StandardMaterial3D.new()
	light_mat.albedo_color = Color(0.82, 0.88, 0.92)
	light_mat.emission_enabled = true
	light_mat.emission = Color(0.72, 0.82, 0.95)
	light_mat.emission_energy_multiplier = 1.8

	# Main room
	_add_box("Main floor", Vector3(ROOM_WIDTH, 0.3, ROOM_DEPTH), Vector3(0, -0.15, 0), floor_mat)
	_add_box("Main ceiling", Vector3(ROOM_WIDTH, 0.3, ROOM_DEPTH), Vector3(0, WALL_HEIGHT, 0), ceiling_mat)
	_add_box("West wall", Vector3(0.3, WALL_HEIGHT, ROOM_DEPTH), Vector3(-ROOM_WIDTH / 2.0, WALL_HEIGHT / 2.0, 0), wall)
	_add_box("East wall", Vector3(0.3, WALL_HEIGHT, ROOM_DEPTH), Vector3(ROOM_WIDTH / 2.0, WALL_HEIGHT / 2.0, 0), wall)
	_add_box("South wall", Vector3(ROOM_WIDTH, WALL_HEIGHT, 0.3), Vector3(0, WALL_HEIGHT / 2.0, ROOM_DEPTH / 2.0), wall)

	# Wide opening leading into the corridor
	var opening := CORRIDOR_WIDTH
	var side_width := (ROOM_WIDTH - opening) / 2.0
	_add_box("North wall left", Vector3(side_width, WALL_HEIGHT, 0.3), Vector3(-(opening + side_width) / 2.0, WALL_HEIGHT / 2.0, -ROOM_DEPTH / 2.0), wall)
	_add_box("North wall right", Vector3(side_width, WALL_HEIGHT, 0.3), Vector3((opening + side_width) / 2.0, WALL_HEIGHT / 2.0, -ROOM_DEPTH / 2.0), wall)
	_add_box("North wall lintel", Vector3(opening, 1.15, 0.3), Vector3(0, WALL_HEIGHT - 0.575, -ROOM_DEPTH / 2.0), wall)

	# Corridor extending from the room
	var corridor_center := -ROOM_DEPTH / 2.0 - CORRIDOR_LENGTH / 2.0
	_add_box("Corridor floor", Vector3(CORRIDOR_WIDTH, 0.3, CORRIDOR_LENGTH), Vector3(0, -0.15, corridor_center), floor_mat)
	_add_box("Corridor ceiling", Vector3(CORRIDOR_WIDTH, 0.3, CORRIDOR_LENGTH), Vector3(0, WALL_HEIGHT, corridor_center), ceiling_mat)
	_add_box("Corridor west wall", Vector3(0.3, WALL_HEIGHT, CORRIDOR_LENGTH), Vector3(-CORRIDOR_WIDTH / 2.0, WALL_HEIGHT / 2.0, corridor_center), wall)
	_add_box("Corridor east wall", Vector3(0.3, WALL_HEIGHT, CORRIDOR_LENGTH), Vector3(CORRIDOR_WIDTH / 2.0, WALL_HEIGHT / 2.0, corridor_center), wall)
	_add_box("Corridor end wall", Vector3(CORRIDOR_WIDTH, WALL_HEIGHT, 0.3), Vector3(0, WALL_HEIGHT / 2.0, -ROOM_DEPTH / 2.0 - CORRIDOR_LENGTH), wall)

	# Industrial wall skirting and floor guidance strips
	_add_box("Room skirting west", Vector3(0.035, 0.22, ROOM_DEPTH - 0.5), Vector3(-ROOM_WIDTH / 2.0 + 0.17, 0.12, 0), dark)
	_add_box("Room skirting east", Vector3(0.035, 0.22, ROOM_DEPTH - 0.5), Vector3(ROOM_WIDTH / 2.0 - 0.17, 0.12, 0), dark)
	_add_box("Corridor guide left", Vector3(0.07, 0.025, CORRIDOR_LENGTH - 0.5), Vector3(-1.45, 0.012, corridor_center), stripe)
	_add_box("Corridor guide right", Vector3(0.07, 0.025, CORRIDOR_LENGTH - 0.5), Vector3(1.45, 0.012, corridor_center), stripe)

	# Ceiling panels and practical lights
	for z in [-6.0, 0.0, 6.0]:
		_add_box("Room ceiling light panel", Vector3(2.4, 0.045, 0.65), Vector3(0, WALL_HEIGHT - 0.18, z), light_mat, false)
		_add_light(Vector3(0, 3.45, z), 1.45, 9.0)
	for z in [-13.0, -19.0, -25.0]:
		_add_box("Corridor ceiling light panel", Vector3(1.7, 0.045, 0.55), Vector3(0, WALL_HEIGHT - 0.18, z), light_mat, false)
		_add_light(Vector3(0, 3.45, z), 1.15, 7.0)

	# End security door and warning indicator
	_add_box("Security door frame", Vector3(2.35, 3.25, 0.22), Vector3(0, 1.65, -ROOM_DEPTH / 2.0 - CORRIDOR_LENGTH + 0.2), dark, false)
	_add_box("Security door", Vector3(2.05, 2.95, 0.16), Vector3(0, 1.5, -ROOM_DEPTH / 2.0 - CORRIDOR_LENGTH + 0.08), metal, false)
	_add_box("Door central seam", Vector3(0.035, 2.85, 0.025), Vector3(0, 1.5, -ROOM_DEPTH / 2.0 - CORRIDOR_LENGTH - 0.01), dark, false)
	_add_box("Door status lamp", Vector3(0.22, 0.12, 0.08), Vector3(1.0, 3.0, -ROOM_DEPTH / 2.0 - CORRIDOR_LENGTH - 0.02), _emission_material(Color(0.75, 0.12, 0.08)), false)

	# Signs
	_add_sign("SECTOR 01  |  ACCESS CORRIDOR", Vector3(0, 3.05, -ROOM_DEPTH / 2.0 + 0.24), 0.24)
	_add_sign("SITE-██  //  RESTRICTED AREA", Vector3(0, 3.0, -ROOM_DEPTH / 2.0 - CORRIDOR_LENGTH + 0.42), 0.18)

func _material(color: Color, roughness: float = 0.88) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func _emission_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.5
	return mat

func _add_box(box_name: String, box_size: Vector3, box_position: Vector3, material: Material, collision_enabled: bool = true) -> void:
	var node: Node3D
	if collision_enabled:
		node = StaticBody3D.new()
	else:
		node = Node3D.new()
	node.name = box_name
	node.position = box_position
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	node.add_child(mesh_instance)
	if collision_enabled:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box_size
		collision.shape = shape
		node.add_child(collision)
	add_child(node)

func _add_light(pos: Vector3, energy: float, range_value: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(0.78, 0.86, 1.0)
	light.light_energy = energy
	light.omni_range = range_value
	light.shadow_enabled = false
	add_child(light)

func _add_sign(label_text: String, pos: Vector3, font_size: float) -> void:
	var sign := Label3D.new()
	sign.text = label_text
	sign.position = pos
	sign.font_size = int(font_size * 100.0)
	sign.modulate = Color(0.78, 0.84, 0.88)
	sign.outline_size = 8
	sign.pixel_size = 0.004
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(sign)

func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.0, 5.0)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.55, 0)
	camera.fov = 85.0
	camera.current = true
	player.add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
	if player == null:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		pitch = clamp(pitch - event.relative.y * MOUSE_SENSITIVITY, deg_to_rad(-85), deg_to_rad(85))
		camera.rotation.x = pitch
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := player.global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)
	direction.y = 0
	direction = direction.normalized()
	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	if player.is_on_floor():
		if Input.is_action_just_pressed("jump"):
			player.velocity.y = 4.5
	else:
		player.velocity.y -= 9.8 * delta
	player.move_and_slide()
