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
var has_keycard := false
var gate_open := false
var gate_anim := 0.0
var gate_left: Node3D
var gate_right: Node3D
var hud_status: Label
var hud_hint: Label
var hud_objective: Label
var keycard_area: Area3D
const GATE_Z := -30.8

func _ready() -> void:
	_setup_input()
	_build_environment()
	_build_facility()
	_build_extension()
	_build_keycard()
	_build_hud()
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
	_add_box("Gate opening left wall", Vector3(0.9, WALL_HEIGHT, 0.3), Vector3(-1.65, WALL_HEIGHT / 2.0, GATE_Z), wall)
	_add_box("Gate opening right wall", Vector3(0.9, WALL_HEIGHT, 0.3), Vector3(1.65, WALL_HEIGHT / 2.0, GATE_Z), wall)
	_add_box("Gate opening lintel", Vector3(2.4, 0.9, 0.3), Vector3(0, 3.75, GATE_Z), wall)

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
	_add_box("Security door frame", Vector3(2.55, 3.35, 0.24), Vector3(0, 1.65, GATE_Z), dark, false)
	_create_security_gate(metal, dark)
	_add_box("Door status lamp", Vector3(0.22, 0.12, 0.08), Vector3(1.0, 3.0, GATE_Z - 0.2), _emission_material(Color(0.75, 0.12, 0.08)), false)

	# Signs
	_add_sign("SECTOR 01  |  ACCESS CORRIDOR", Vector3(0, 3.05, -ROOM_DEPTH / 2.0 + 0.24), 0.24)
	_add_sign("SITE-██  //  RESTRICTED AREA", Vector3(0, 3.0, GATE_Z + 0.42), 0.18)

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
	if event is InputEventKey and event.pressed and event.keycode == KEY_E:
		_try_interact()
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

func _create_security_gate(metal: Material, dark: Material) -> void:
	gate_left = Node3D.new()
	gate_left.name = "Sliding gate left"
	gate_left.position = Vector3(-0.53, 0, GATE_Z)
	add_child(gate_left)
	gate_right = Node3D.new()
	gate_right.name = "Sliding gate right"
	gate_right.position = Vector3(0.53, 0, GATE_Z)
	add_child(gate_right)
	for panel in [gate_left, gate_right]:
		var body := StaticBody3D.new()
		panel.add_child(body)
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.05, 2.95, 0.16)
		mesh_instance.mesh = mesh
		mesh_instance.material_override = metal
		body.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = mesh.size
		collision.shape = shape
		body.add_child(collision)
		var inset := MeshInstance3D.new()
		var inset_mesh := BoxMesh.new()
		inset_mesh.size = Vector3(0.035, 2.7, 0.025)
		inset.mesh = inset_mesh
		inset.material_override = dark
		inset.position = Vector3(0, 0, -0.095)
		body.add_child(inset)

func _build_extension() -> void:
	var wall := _material(Color(0.29, 0.33, 0.36))
	var floor_mat := _material(Color(0.13, 0.16, 0.18))
	var ceiling := _material(Color(0.2, 0.23, 0.25))
	var trim := _material(Color(0.07, 0.09, 0.1))
	var floor_z := -42.0
	# A second corridor continues beyond the security checkpoint.
	_add_box("Beyond gate floor", Vector3(CORRIDOR_WIDTH, 0.3, 22.0), Vector3(0, -0.15, floor_z), floor_mat)
	_add_box("Beyond gate ceiling", Vector3(CORRIDOR_WIDTH, 0.3, 22.0), Vector3(0, WALL_HEIGHT, floor_z), ceiling)
	_add_box("Beyond gate west wall", Vector3(0.3, WALL_HEIGHT, 22.0), Vector3(-CORRIDOR_WIDTH / 2.0, WALL_HEIGHT / 2.0, floor_z), wall)
	_add_box("Beyond gate east wall", Vector3(0.3, WALL_HEIGHT, 22.0), Vector3(CORRIDOR_WIDTH / 2.0, WALL_HEIGHT / 2.0, floor_z), wall)
	# A wider observation / processing room at the end of the new corridor.
	var room_z := -58.0
	_add_box("Control room floor", Vector3(12.0, 0.3, 12.0), Vector3(0, -0.15, room_z), floor_mat)
	_add_box("Control room ceiling", Vector3(12.0, 0.3, 12.0), Vector3(0, WALL_HEIGHT, room_z), ceiling)
	_add_box("Control room west wall", Vector3(0.3, WALL_HEIGHT, 12.0), Vector3(-6.0, WALL_HEIGHT / 2.0, room_z), wall)
	_add_box("Control room east wall", Vector3(0.3, WALL_HEIGHT, 12.0), Vector3(6.0, WALL_HEIGHT / 2.0, room_z), wall)
	_add_box("Control room north wall", Vector3(12.0, WALL_HEIGHT, 0.3), Vector3(0, WALL_HEIGHT / 2.0, room_z - 6.0), wall)
	_add_box("Control room south wall left", Vector3(4.5, WALL_HEIGHT, 0.3), Vector3(-3.75, WALL_HEIGHT / 2.0, room_z + 6.0), wall)
	_add_box("Control room south wall right", Vector3(4.5, WALL_HEIGHT, 0.3), Vector3(3.75, WALL_HEIGHT / 2.0, room_z + 6.0), wall)
	_add_box("Control room south lintel", Vector3(3.0, 1.0, 0.3), Vector3(0, 3.7, room_z + 6.0), wall)
	# Visible industrial details make the new space readable.
	_add_box("Control desk base", Vector3(3.8, 1.0, 1.0), Vector3(-2.6, 0.5, room_z - 1.8), trim)
	_add_box("Control desk top", Vector3(4.0, 0.12, 1.15), Vector3(-2.6, 1.06, room_z - 1.8), _material(Color(0.35, 0.39, 0.4), 0.45))
	_add_box("Terminal screen", Vector3(1.2, 0.8, 0.08), Vector3(-2.6, 1.55, room_z - 2.1), _emission_material(Color(0.12, 0.55, 0.48)), false)
	_add_box("Wall console", Vector3(2.0, 1.4, 0.18), Vector3(5.65, 1.65, room_z - 2.0), trim, false)
	_add_sign("CONTROL / OBSERVATION", Vector3(0, 3.05, room_z - 5.7), 0.22)
	_add_sign("AUTHORIZED PERSONNEL ONLY", Vector3(0, 2.9, GATE_Z - 0.5), 0.13)
	for z in [-36.0, -42.0, -48.0]:
		_add_box("Extension light panel", Vector3(1.7, 0.045, 0.55), Vector3(0, WALL_HEIGHT - 0.18, z), _emission_material(Color(0.72, 0.82, 0.9)), false)
		_add_light(Vector3(0, 3.4, z), 1.1, 7.5)
	for x in [-3.5, 0.0, 3.5]:
		_add_box("Control room light panel", Vector3(1.7, 0.045, 0.55), Vector3(x, WALL_HEIGHT - 0.18, room_z), _emission_material(Color(0.72, 0.82, 0.9)), false)
		_add_light(Vector3(x, 3.4, room_z), 1.2, 8.0)

func _build_keycard() -> void:
	var pedestal := Node3D.new()
	pedestal.name = "Keycard pedestal"
	pedestal.position = Vector3(4.0, 0.0, -1.0)
	add_child(pedestal)
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.28
	base_mesh.bottom_radius = 0.34
	base_mesh.height = 0.85
	base.mesh = base_mesh
	base.material_override = _material(Color(0.12, 0.15, 0.17), 0.45)
	base.position.y = 0.425
	pedestal.add_child(base)
	var card := MeshInstance3D.new()
	var card_mesh := BoxMesh.new()
	card_mesh.size = Vector3(0.34, 0.035, 0.22)
	card.mesh = card_mesh
	card.material_override = _emission_material(Color(0.12, 0.65, 0.48))
	card.position = Vector3(0, 0.9, 0)
	pedestal.add_child(card)
	keycard_area = Area3D.new()
	keycard_area.name = "Level 1 keycard pickup"
	keycard_area.position = Vector3(0, 0.95, 0)
	var pickup_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	pickup_shape.shape = sphere
	keycard_area.add_child(pickup_shape)
	keycard_area.body_entered.connect(_on_keycard_body_entered)
	pedestal.add_child(keycard_area)
	_add_sign("SECURITY KEYCARD", Vector3(4.0, 1.55, -1.0), 0.13)

func _on_keycard_body_entered(body: Node3D) -> void:
	if body == player and not has_keycard:
		has_keycard = true
		if is_instance_valid(keycard_area):
			keycard_area.get_parent().queue_free()
		_update_hud("KEYCARD ACQUIRED — RETURN TO THE SECURITY GATE")

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Game HUD"
	add_child(layer)
	hud_status = Label.new()
	hud_status.position = Vector2(24, 22)
	hud_status.add_theme_font_size_override("font_size", 18)
	hud_status.add_theme_color_override("font_color", Color(0.72, 0.88, 0.82))
	layer.add_child(hud_status)
	hud_objective = Label.new()
	hud_objective.position = Vector2(24, 52)
	hud_objective.add_theme_font_size_override("font_size", 16)
	hud_objective.add_theme_color_override("font_color", Color(0.85, 0.86, 0.82))
	layer.add_child(hud_objective)
	hud_hint = Label.new()
	hud_hint.anchor_left = 0.5
	hud_hint.anchor_top = 0.82
	hud_hint.anchor_right = 0.5
	hud_hint.anchor_bottom = 0.82
	hud_hint.offset_left = -220
	hud_hint.offset_right = 220
	hud_hint.add_theme_font_size_override("font_size", 18)
	hud_hint.add_theme_color_override("font_color", Color(0.95, 0.95, 0.9))
	hud_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(hud_hint)
	_update_hud("FIND THE SECURITY KEYCARD IN THE MAIN ROOM")

func _update_hud(message: String = "") -> void:
	if not is_instance_valid(hud_status):
		return
	hud_status.text = "SITE-██  |  ACCESS: " + ("LEVEL 1" if has_keycard else "UNAUTHORIZED")
	hud_objective.text = "OBJECTIVE: " + ("PROCEED TO THE CONTROL ROOM" if gate_open else ("OPEN THE SECURITY GATE" if has_keycard else "LOCATE A LEVEL 1 KEYCARD"))
	if message != "":
		hud_hint.text = message

func _try_interact() -> void:
	if player == null:
		return
	var gate_point := Vector3(0, 1.0, GATE_Z)
	var distance := player.global_position.distance_to(gate_point)
	if distance > 3.8:
		return
	if gate_open:
		_update_hud("SECURITY GATE IS OPEN")
		return
	if not has_keycard:
		_update_hud("ACCESS DENIED — LEVEL 1 KEYCARD REQUIRED")
		return
	gate_open = true
	_update_hud("ACCESS GRANTED — GATE OPENING")

func _process(delta: float) -> void:
	if gate_open:
		gate_anim = minf(gate_anim + delta * 1.15, 1.0)
	if is_instance_valid(gate_left) and is_instance_valid(gate_right):
		var slide := 1.25 * gate_anim
		gate_left.position.x = lerpf(-0.53, -1.25, gate_anim)
		gate_right.position.x = lerpf(0.53, 1.25, gate_anim)
	if player != null and is_instance_valid(hud_hint):
		if not gate_open and player.global_position.distance_to(Vector3(0, 1.0, GATE_Z)) < 3.8:
			hud_hint.text = "E  —  USE SECURITY GATE"
		elif not has_keycard and player.global_position.distance_to(Vector3(4.0, 1.0, -1.0)) < 2.5:
			hud_hint.text = "WALK CLOSER TO COLLECT KEYCARD"
		else:
			hud_hint.text = ""
