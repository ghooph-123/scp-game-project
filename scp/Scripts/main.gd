extends Node3D

const ROOM_WIDTH := 14.0
const ROOM_DEPTH := 18.0
const WALL_HEIGHT := 4.0
const WALK_SPEED := 4.5
const SPRINT_SPEED := 7.0
const MOUSE_SENSITIVITY := 0.002

var player: CharacterBody3D
var camera: Camera3D
var pitch := 0.0

func _ready() -> void:
	_setup_input()
	_build_room()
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

func _build_room() -> void:
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.29, 0.31, 0.32)
	concrete.roughness = 0.92
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.20, 0.22, 0.23)
	floor_mat.roughness = 0.95
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.11, 0.13, 0.14)
	trim.roughness = 0.8

	_add_box("Floor", Vector3(ROOM_WIDTH, 0.3, ROOM_DEPTH), Vector3(0, -0.15, 0), floor_mat)
	_add_box("Ceiling", Vector3(ROOM_WIDTH, 0.3, ROOM_DEPTH), Vector3(0, WALL_HEIGHT, 0), concrete)
	_add_box("North wall", Vector3(ROOM_WIDTH, WALL_HEIGHT, 0.3), Vector3(0, WALL_HEIGHT / 2.0, -ROOM_DEPTH / 2.0), concrete)
	_add_box("South wall", Vector3(ROOM_WIDTH, WALL_HEIGHT, 0.3), Vector3(0, WALL_HEIGHT / 2.0, ROOM_DEPTH / 2.0), concrete)
	_add_box("West wall", Vector3(0.3, WALL_HEIGHT, ROOM_DEPTH), Vector3(-ROOM_WIDTH / 2.0, WALL_HEIGHT / 2.0, 0), concrete)
	_add_box("East wall", Vector3(0.3, WALL_HEIGHT, ROOM_DEPTH), Vector3(ROOM_WIDTH / 2.0, WALL_HEIGHT / 2.0, 0), concrete)
	_add_box("Back wall stripe", Vector3(ROOM_WIDTH - 0.5, 0.12, 0.04), Vector3(0, 2.65, -ROOM_DEPTH / 2.0 + 0.18), trim)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -25, 0)
	light.light_energy = 0.55
	add_child(light)
	var ambient := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.46, 0.50)
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambient.environment = environment
	add_child(ambient)

func _add_box(box_name: String, box_size: Vector3, box_position: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.name = box_name
	body.position = box_position
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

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
