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
var terminal_used := false
var stamina := 100.0
var sprint_locked := false
var stamina_bar: ProgressBar
var stamina_label: Label
var pause_menu: CanvasLayer
var flashlight: SpotLight3D
var flashlight_label: Label
var flashlight_on := true
var gate_open := false
var gate_anim := 0.0
var gate_left: AnimatableBody3D
var gate_right: AnimatableBody3D
var gate_collisions: Array[CollisionShape3D] = []
var gate_blocker: CollisionShape3D
var hud_status: Label
var hud_hint: Label
var hud_objective: Label
var keycard_area: Area3D
var normal_lights: Array[OmniLight3D] = []
var emergency_lights: Array[OmniLight3D] = []
var alarm_beacons: Array[Node3D] = []
var power_failure_active := false
var auxiliary_power_restored := false
var alarm_elapsed := 0.0
var aux_status_lamp: MeshInstance3D
const GATE_Z := -30.8

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_build_environment()
	_build_facility()
	_build_extension()
	_build_auxiliary_room()
	_build_alarm_system()
	_build_keycard()
	_build_hud()
	_create_player()
	_setup_pause_menu()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _setup_input() -> void:
	_add_key("move_forward", KEY_W)
	_add_key("move_backward", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("sprint", KEY_SHIFT)
	_add_key("jump", KEY_SPACE)
	_add_key("interact", KEY_E)
	_add_key("flashlight", KEY_F)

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
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 2.0
	env.ssao_intensity = 0.9
	env.ssil_enabled = true
	env.ssil_intensity = 0.35
	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.24, 0.29, 0.34)
	env.fog_density = 0.16
	env.fog_sky_affect = 0.0
	env.fog_depth_begin = 10.0
	env.fog_depth_end = 72.0
	env.fog_depth_curve = 1.15
	env.tonemap_exposure = 1.04
	world.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_color = Color(0.66, 0.76, 0.9)
	sun.light_energy = 0.07
	sun.shadow_enabled = true
	add_child(sun)
	add_child(world)

func _build_facility() -> void:
	var wall := _procedural_material(0)
	var floor_mat := _procedural_material(1)
	var ceiling_mat := _procedural_material(2)
	var dark := _material(Color(0.025, 0.035, 0.043), 0.48)
	var metal := _procedural_material(3)
	var trim := _material(Color(0.12, 0.15, 0.17), 0.42)
	var light_mat := _emission_material(Color(0.72, 0.82, 0.95))

	# Main room shell
	_add_box("Main floor", Vector3(ROOM_WIDTH, 0.3, ROOM_DEPTH), Vector3(0, -0.15, 0), floor_mat)
	_add_box("Main ceiling", Vector3(ROOM_WIDTH, 0.3, ROOM_DEPTH), Vector3(0, WALL_HEIGHT, 0), ceiling_mat)
	_add_box("West wall", Vector3(0.3, WALL_HEIGHT, ROOM_DEPTH), Vector3(-ROOM_WIDTH / 2.0, WALL_HEIGHT / 2.0, 0), wall)
	_add_box("East wall", Vector3(0.3, WALL_HEIGHT, ROOM_DEPTH), Vector3(ROOM_WIDTH / 2.0, WALL_HEIGHT / 2.0, 0), wall)
	_add_box("South wall", Vector3(ROOM_WIDTH, WALL_HEIGHT, 0.3), Vector3(0, WALL_HEIGHT / 2.0, ROOM_DEPTH / 2.0), wall)

	# Wide opening to the access corridor
	var opening := CORRIDOR_WIDTH
	var side_width := (ROOM_WIDTH - opening) / 2.0
	_add_box("North wall left", Vector3(side_width, WALL_HEIGHT, 0.3), Vector3(-(opening + side_width) / 2.0, WALL_HEIGHT / 2.0, -ROOM_DEPTH / 2.0), wall)
	_add_box("North wall right", Vector3(side_width, WALL_HEIGHT, 0.3), Vector3((opening + side_width) / 2.0, WALL_HEIGHT / 2.0, -ROOM_DEPTH / 2.0), wall)
	_add_box("North wall lintel", Vector3(opening, 1.15, 0.3), Vector3(0, WALL_HEIGHT - 0.575, -ROOM_DEPTH / 2.0), wall)

	# Corridor ends exactly at the existing security gate.
	var corridor_center := -ROOM_DEPTH / 2.0 - CORRIDOR_LENGTH / 2.0
	_add_box("Corridor floor", Vector3(CORRIDOR_WIDTH, 0.3, CORRIDOR_LENGTH), Vector3(0, -0.15, corridor_center), floor_mat)
	_add_box("Corridor ceiling", Vector3(CORRIDOR_WIDTH, 0.3, CORRIDOR_LENGTH), Vector3(0, WALL_HEIGHT, corridor_center), ceiling_mat)
	_add_box("Corridor west wall", Vector3(0.3, WALL_HEIGHT, CORRIDOR_LENGTH), Vector3(-CORRIDOR_WIDTH / 2.0, WALL_HEIGHT / 2.0, corridor_center), wall)
	_add_box("Corridor east wall", Vector3(0.3, WALL_HEIGHT, CORRIDOR_LENGTH), Vector3(CORRIDOR_WIDTH / 2.0, WALL_HEIGHT / 2.0, corridor_center), wall)
	_add_box("Gate opening left wall", Vector3(0.9, WALL_HEIGHT, 0.3), Vector3(-1.65, WALL_HEIGHT / 2.0, GATE_Z), wall)
	_add_box("Gate opening right wall", Vector3(0.9, WALL_HEIGHT, 0.3), Vector3(1.65, WALL_HEIGHT / 2.0, GATE_Z), wall)
	_add_box("Gate opening lintel", Vector3(2.4, 0.9, 0.3), Vector3(0, 3.75, GATE_Z), wall)

	# Architectural metal framing, wall protection and floor markings.
	for x in [-6.65, 6.65]:
		_add_box("Wall lower impact rail", Vector3(0.07, 0.34, 17.4), Vector3(x, 0.48, 0), trim, false)
		_add_box("Wall upper trim", Vector3(0.09, 0.12, 17.5), Vector3(x, 3.48, 0), metal, false)
	for z in [-7.8, -4.0, 0.0, 4.0, 7.8]:
		_add_box("Ceiling structural crossbeam", Vector3(13.7, 0.13, 0.16), Vector3(0, 3.78, z), trim, false)
	# Subtle construction joints in the floor and wall panel system.
	for z in [-6.0, 0.0, 6.0]:
		_add_box("Main room floor expansion joint", Vector3(13.2, 0.012, 0.025), Vector3(0, 0.008, z), dark, false)
	for z in [-5.0, 0.0, 5.0]:
		for x in [-6.82, 6.82]:
			_add_box("Main room wall panel joint", Vector3(0.018, 2.85, 0.018), Vector3(x, 1.95, z), trim, false)
	_add_box("Corridor floor center marking", Vector3(0.045, 0.018, 20.8), Vector3(0, 0.012, -19.0), _emission_material(Color(0.35, 0.48, 0.52)), false)
	for x in [-1.86, 1.86]:
		_add_box("Corridor floor safety stripe", Vector3(0.08, 0.025, 20.5), Vector3(x, 0.018, -19.0), _material(Color(0.72, 0.58, 0.24), 0.72), false)

	# Recessed service panels on both long walls.
	for z in [-6.2, 1.0, 6.4]:
		_add_box("West service panel surround", Vector3(0.12, 1.25, 1.5), Vector3(-6.78, 1.75, z), dark, false)
		_add_box("West service panel face", Vector3(0.035, 1.08, 1.32), Vector3(-6.70, 1.75, z), metal, false)
		_add_box("East service panel surround", Vector3(0.12, 1.25, 1.5), Vector3(6.78, 1.75, z), dark, false)
		_add_box("East service panel face", Vector3(0.035, 1.08, 1.32), Vector3(6.70, 1.75, z), metal, false)
		_add_box("Panel status indicator", Vector3(0.045, 0.09, 0.09), Vector3(-6.66, 2.05, z - 0.42), _emission_material(Color(0.12, 0.68, 0.48)), false)
		_add_box("Panel status indicator", Vector3(0.045, 0.09, 0.09), Vector3(6.66, 2.05, z - 0.42), _emission_material(Color(0.12, 0.68, 0.48)), false)

	# Ceiling ventilation trunks and repeated grilles.
	_add_box("Main ventilation trunk", Vector3(0.72, 0.42, 15.8), Vector3(-4.9, 3.66, 0), metal, false)
	_add_box("Corridor ventilation trunk", Vector3(0.62, 0.38, 19.0), Vector3(1.28, 3.68, -19.0), metal, false)
	for z in [-6.0, -2.0, 2.0, 6.0]:
		_add_box("Vent grille", Vector3(0.5, 0.035, 0.62), Vector3(-4.9, 3.43, z), dark, false)
	for z in [-12.0, -17.0, -22.0, -27.0]:
		_add_box("Corridor vent grille", Vector3(0.5, 0.035, 0.52), Vector3(1.28, 3.45, z), dark, false)

	# Surface-mounted conduit runs and corner guards.
	_add_box("West wall cable raceway", Vector3(0.13, 0.16, 16.8), Vector3(-6.63, 3.05, 0), dark, false)
	_add_box("East wall cable raceway", Vector3(0.13, 0.16, 16.8), Vector3(6.63, 3.05, 0), dark, false)
	_add_box("Corridor west conduit", Vector3(0.11, 0.12, 20.2), Vector3(-1.92, 3.08, -19.0), trim, false)
	_add_box("Corridor east conduit", Vector3(0.11, 0.12, 20.2), Vector3(1.92, 3.08, -19.0), trim, false)
	for z in [-25.0, -21.0, -17.0, -13.0]:
		_add_box("West conduit clamp", Vector3(0.16, 0.20, 0.10), Vector3(-1.92, 3.08, z), metal, false)
		_add_box("East conduit clamp", Vector3(0.16, 0.20, 0.10), Vector3(1.92, 3.08, z), metal, false)

	# Practical luminaires with shadows and restrained cool-white light.
	for z in [-6.0, 0.0, 6.0]:
		_add_box("Room ceiling light housing", Vector3(2.7, 0.12, 0.88), Vector3(0, 3.78, z), dark, false)
		_add_box("Room ceiling diffuser", Vector3(2.35, 0.035, 0.56), Vector3(0, 3.70, z), light_mat, false)
		_add_light(Vector3(0, 3.42, z), 1.35, 8.5)
	for z in [-12.0, -18.0, -24.0, -29.0]:
		_add_box("Corridor light housing", Vector3(1.95, 0.12, 0.78), Vector3(0, 3.78, z), dark, false)
		_add_box("Corridor light diffuser", Vector3(1.62, 0.035, 0.48), Vector3(0, 3.70, z), light_mat, false)
		_add_light(Vector3(0, 3.42, z), 1.05, 7.0)
	# Repeated structural ribs and floor joints give the passage a measured rhythm.
	for z in [-10.0, -16.0, -22.0, -28.0]:
		for x in [-2.02, 2.02]:
			_add_box("Corridor wall structural rib", Vector3(0.075, 3.55, 0.12), Vector3(x, 1.92, z), metal, false)
		_add_box("Corridor floor expansion joint", Vector3(4.0, 0.012, 0.025), Vector3(0, 0.008, z), dark, false)
	# Small brackets visibly support the existing overhead cable route.
	for z in [-11.0, -15.0, -19.0, -23.0, -27.0]:
		_add_box("Corridor cable tray hanger", Vector3(0.08, 0.16, 0.10), Vector3(1.28, 3.42, z), trim, false)

	# Door frame: side posts and top lintel only. The previous solid box covered
	# the moving panels completely, making their animation invisible.
	_add_box("Security gate left frame", Vector3(0.18, 3.35, 0.24), Vector3(-1.18, 1.65, GATE_Z), dark, false)
	_add_box("Security gate right frame", Vector3(0.18, 3.35, 0.24), Vector3(1.18, 1.65, GATE_Z), dark, false)
	_add_box("Security gate top frame", Vector3(2.55, 0.22, 0.24), Vector3(0, 3.22, GATE_Z), dark, false)
	# Compact access hardware integrated into the gate frame.
	_add_box("Gate left status housing", Vector3(0.30, 0.42, 0.12), Vector3(-1.18, 2.78, GATE_Z + 0.18), dark, false)
	_add_box("Gate right status housing", Vector3(0.30, 0.42, 0.12), Vector3(1.18, 2.78, GATE_Z + 0.18), dark, false)
	_add_box("Gate left status lens", Vector3(0.10, 0.10, 0.035), Vector3(-1.18, 2.86, GATE_Z + 0.105), _emission_material(Color(0.12, 0.62, 0.40)), false)
	_add_box("Gate right status lens", Vector3(0.10, 0.10, 0.035), Vector3(1.18, 2.86, GATE_Z + 0.105), _emission_material(Color(0.12, 0.62, 0.40)), false)
	_create_security_gate(metal, dark)

	_add_sign("SECTOR 01  //  ACCESS CORRIDOR", Vector3(0, 3.05, -ROOM_DEPTH / 2.0 + 0.24), 0.24)
	_add_sign("SITE-■■  //  RESTRICTED AREA", Vector3(0, 3.0, GATE_Z + 0.42), 0.18)
	_add_sign("AUTHORIZED PERSONNEL ONLY", Vector3(0, 2.88, GATE_Z + 0.4), 0.105)
	_add_sign("MAINTENANCE  //  ELECTRICAL", Vector3(-6.48, 2.65, -6.2), 0.09)
	_add_sign("VENTILATION  A-01", Vector3(-4.9, 3.36, -3.2), 0.08)

	# Low-level red emergency strips add depth without washing the room in red.
	_add_box("West emergency strip", Vector3(0.045, 0.045, 16.5), Vector3(-6.55, 0.24, 0), _emission_material(Color(0.42, 0.045, 0.025)), false)
	_add_box("East emergency strip", Vector3(0.045, 0.045, 16.5), Vector3(6.55, 0.24, 0), _emission_material(Color(0.42, 0.045, 0.025)), false)

func _procedural_material(style: int) -> ShaderMaterial:
	# Subtle, high-frequency surface variation breaks up flat surfaces without
	# introducing the harsh tiled noise that made the earlier materials look blocky.
	var colors := [
		Color(0.39, 0.42, 0.43), # painted wall
		Color(0.16, 0.18, 0.19), # sealed concrete floor
		Color(0.25, 0.28, 0.29), # ceiling
		Color(0.22, 0.25, 0.26)  # brushed metal
	]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base_tint : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform float roughness_value = 0.78;
uniform float metallic_value = 0.0;
uniform float grain_scale = 180.0;
float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void fragment() {
	vec2 p = UV * grain_scale;
	float broad = noise21(p * 0.16);
	float fine = noise21(p * 1.9);
	float variation = (broad - 0.5) * 0.045 + (fine - 0.5) * 0.018;
	ALBEDO = base_tint.rgb * (1.0 + variation);
	ROUGHNESS = clamp(roughness_value + (fine - 0.5) * 0.035, 0.2, 1.0);
	METALLIC = metallic_value;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("base_tint", colors[clampi(style, 0, colors.size() - 1)])
	mat.set_shader_parameter("roughness_value", 0.82 if style != 3 else 0.46)
	mat.set_shader_parameter("metallic_value", 0.0 if style != 3 else 0.42)
	mat.set_shader_parameter("grain_scale", 145.0 if style == 1 else (230.0 if style == 3 else 175.0))
	return mat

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

func _add_box(box_name: String, box_size: Vector3, box_position: Vector3, material: Material, collision_enabled: bool = true, box_rotation: Vector3 = Vector3.ZERO) -> void:
	var node: Node3D
	if collision_enabled:
		node = StaticBody3D.new()
	else:
		node = Node3D.new()
	node.name = box_name
	node.position = box_position
	node.rotation = box_rotation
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

func _add_light(pos: Vector3, energy: float, range_value: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(0.78, 0.86, 1.0)
	light.light_energy = energy
	light.omni_range = range_value
	# A small number of key fixtures cast real shadows; this adds depth while
	# keeping the lighting cost reasonable on mid-range graphics cards.
	light.shadow_enabled = is_zero_approx(pos.x) and (
		is_equal_approx(pos.z, 0.0)
		or is_equal_approx(pos.z, -18.0)
		or is_equal_approx(pos.z, -42.0)
		or is_equal_approx(pos.z, -58.0)
	)
	light.shadow_bias = 0.035
	light.shadow_normal_bias = 1.0
	light.set_meta("normal_energy", energy)
	normal_lights.append(light)
	add_child(light)
	return light

func _add_sign(label_text: String, pos: Vector3, font_size: float) -> void:
	# Physical sign plate: text is mounted onto a surface instead of floating in space.
	var width := maxf(0.9, float(label_text.length()) * font_size * 0.62)
	var height := maxf(0.28, font_size * 1.75)
	var plate := MeshInstance3D.new()
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(width, height, 0.055)
	plate.mesh = plate_mesh
	plate.material_override = _material(Color(0.035, 0.047, 0.055), 0.62)
	plate.position = pos + Vector3(0, 0, -0.035)
	add_child(plate)

	var sign := Label3D.new()
	sign.text = label_text
	sign.position = pos + Vector3(0, 0, 0.0)
	sign.font_size = int(font_size * 100.0)
	sign.modulate = Color(0.78, 0.84, 0.86)
	sign.outline_size = 2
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
	flashlight = SpotLight3D.new()
	flashlight.name = "Player flashlight"
	flashlight.position = Vector3(0.0, 0.0, -0.12)
	flashlight.rotation_degrees = Vector3(-2.0, 0.0, 0.0)
	flashlight.spot_range = 19.0
	flashlight.spot_angle = 34.0
	flashlight.light_energy = 2.1
	flashlight.light_color = Color(0.82, 0.9, 1.0)
	flashlight.shadow_enabled = true
	flashlight.visible = flashlight_on
	camera.add_child(flashlight)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if get_tree().paused:
			_resume_game()
		else:
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			if is_instance_valid(pause_menu):
				pause_menu.visible = true
		get_viewport().set_input_as_handled()
		return
	if get_tree().paused or player == null:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		pitch = clamp(pitch - event.relative.y * MOUSE_SENSITIVITY, deg_to_rad(-85), deg_to_rad(85))
		camera.rotation.x = pitch
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if player == null or get_tree().paused:
		return
	if Input.is_action_just_pressed("interact"):
		_try_interact()
	if Input.is_action_just_pressed("flashlight") and is_instance_valid(flashlight):
		flashlight_on = not flashlight_on
		flashlight.visible = flashlight_on
		if is_instance_valid(flashlight_label):
			flashlight_label.text = "FLASHLIGHT  " + ("ON" if flashlight_on else "OFF")
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := player.global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)
	direction.y = 0
	direction = direction.normalized()
	var moving := input_vector.length() > 0.1
	if stamina <= 0.0:
		sprint_locked = true
	elif sprint_locked and stamina >= 35.0:
		sprint_locked = false
	var sprinting := Input.is_action_pressed("sprint") and moving and stamina > 0.0 and not sprint_locked
	if sprinting:
		stamina = maxf(0.0, stamina - 17.5 * delta)
		if stamina <= 0.0:
			sprint_locked = true
	else:
		stamina = minf(100.0, stamina + 22.0 * delta)
	if is_instance_valid(stamina_bar):
		stamina_bar.value = stamina
	if is_instance_valid(stamina_label):
		stamina_label.text = "STAMINA  %d%%" % int(stamina)
	var speed := SPRINT_SPEED if sprinting else WALK_SPEED
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	if player.is_on_floor():
		if Input.is_action_just_pressed("jump"):
			player.velocity.y = 4.5
	else:
		player.velocity.y -= 9.8 * delta
	player.move_and_slide()

func _create_security_gate(metal: Material, dark: Material) -> void:
	# Each moving door leaf is itself the physics body. This keeps its visual
	# mesh and collision shape on exactly the same transform during animation.
	gate_left = _make_gate_leaf("Sliding gate left", Vector3(-0.52, 1.475, GATE_Z), metal, dark)
	gate_right = _make_gate_leaf("Sliding gate right", Vector3(0.52, 1.475, GATE_Z), metal, dark)

	# Independent collision barrier keeps the closed doorway physically blocked.
	var blocker_body := StaticBody3D.new()
	blocker_body.name = "Security gate closed barrier"
	blocker_body.position = Vector3(0, 1.475, GATE_Z)
	add_child(blocker_body)
	gate_blocker = CollisionShape3D.new()
	var blocker_shape := BoxShape3D.new()
	blocker_shape.size = Vector3(2.24, 2.95, 0.22)
	gate_blocker.shape = blocker_shape
	blocker_body.add_child(gate_blocker)

func _make_gate_leaf(leaf_name: String, leaf_position: Vector3, metal: Material, dark: Material) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.name = leaf_name
	body.position = leaf_position
	body.sync_to_physics = true
	add_child(body)

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.12, 2.95, 0.16)
	mesh_instance.mesh = mesh
	mesh_instance.material_override = metal
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	body.add_child(collision)
	gate_collisions.append(collision)

	var inset := MeshInstance3D.new()
	var inset_mesh := BoxMesh.new()
	inset_mesh.size = Vector3(0.035, 2.7, 0.025)
	inset.mesh = inset_mesh
	inset.material_override = dark
	inset.position = Vector3(0, 0, -0.095)
	body.add_child(inset)
	# Pressed reinforcing ribs and a lower service seam on each sliding leaf.
	for y in [-0.88, 0.0, 0.88]:
		var rib := MeshInstance3D.new()
		var rib_mesh := BoxMesh.new()
		rib_mesh.size = Vector3(0.88, 0.045, 0.035)
		rib.mesh = rib_mesh
		rib.material_override = dark
		rib.position = Vector3(0, y, -0.112)
		body.add_child(rib)
	var lower_seam := MeshInstance3D.new()
	var seam_mesh := BoxMesh.new()
	seam_mesh.size = Vector3(0.88, 0.018, 0.04)
	lower_seam.mesh = seam_mesh
	lower_seam.material_override = dark
	lower_seam.position = Vector3(0, -1.18, -0.115)
	body.add_child(lower_seam)
	return body

func _build_extension() -> void:
	var wall := _procedural_material(0)
	var floor_mat := _procedural_material(1)
	var ceiling := _procedural_material(2)
	var trim := _material(Color(0.07, 0.09, 0.1))
	var dark := _material(Color(0.025, 0.035, 0.043), 0.48)
	var metal := _procedural_material(3)
	var floor_z := -42.0
	# A second corridor continues beyond the security checkpoint.
	_add_box("Beyond gate floor", Vector3(CORRIDOR_WIDTH, 0.3, 22.0), Vector3(0, -0.15, floor_z), floor_mat)
	_add_box("Beyond gate ceiling", Vector3(CORRIDOR_WIDTH, 0.3, 22.0), Vector3(0, WALL_HEIGHT, floor_z), ceiling)
	_add_box("Beyond gate west wall", Vector3(0.3, WALL_HEIGHT, 22.0), Vector3(-CORRIDOR_WIDTH / 2.0, WALL_HEIGHT / 2.0, floor_z), wall)
	_add_box("Beyond gate east wall", Vector3(0.3, WALL_HEIGHT, 22.0), Vector3(CORRIDOR_WIDTH / 2.0, WALL_HEIGHT / 2.0, floor_z), wall)
	# Service infrastructure in the post-checkpoint corridor.
	for z in [-34.0, -40.0, -46.0, -52.0]:
		_add_box("Post gate floor expansion joint", Vector3(4.0, 0.012, 0.025), Vector3(0, 0.008, z), trim, false)
		_add_box("Post gate west wall panel surround", Vector3(0.10, 1.15, 0.92), Vector3(-1.92, 1.82, z), dark, false)
		_add_box("Post gate west wall panel face", Vector3(0.035, 0.98, 0.76), Vector3(-1.855, 1.82, z), metal, false)
		_add_box("Post gate east wall panel surround", Vector3(0.10, 1.15, 0.92), Vector3(1.92, 1.82, z), dark, false)
		_add_box("Post gate east wall panel face", Vector3(0.035, 0.98, 0.76), Vector3(1.855, 1.82, z), metal, false)
		_add_box("Post gate panel status lamp", Vector3(0.035, 0.08, 0.08), Vector3(-1.825, 2.12, z - 0.28), _emission_material(Color(0.12, 0.62, 0.42)), false)
		_add_box("Post gate panel status lamp", Vector3(0.035, 0.08, 0.08), Vector3(1.825, 2.12, z - 0.28), _emission_material(Color(0.12, 0.62, 0.42)), false)
	_add_box("Post gate west ceiling service rail", Vector3(0.10, 0.12, 20.0), Vector3(-1.35, 3.70, -42.0), trim, false)
	_add_box("Post gate east ceiling service rail", Vector3(0.10, 0.12, 20.0), Vector3(1.35, 3.70, -42.0), trim, false)
	for z in [-35.0, -39.0, -43.0, -47.0, -51.0]:
		_add_box("Post gate service rail hanger", Vector3(2.8, 0.08, 0.08), Vector3(0, 3.58, z), metal, false)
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
	for x in [-3.55, -1.65]:
		_add_box("Control desk equipment access cover", Vector3(0.82, 0.42, 0.025), Vector3(x, 0.52, room_z - 1.275), trim, false)
		_add_box("Control desk access latch", Vector3(0.12, 0.035, 0.025), Vector3(x, 0.52, room_z - 1.255), metal, false)
	_add_box("Terminal monitor housing", Vector3(1.34, 0.94, 0.12), Vector3(-2.6, 1.55, room_z - 2.14), trim, false)
	_add_box("Terminal screen", Vector3(1.2, 0.8, 0.035), Vector3(-2.6, 1.55, room_z - 2.065), _emission_material(Color(0.12, 0.55, 0.48)), false)
	_add_box("Desk cable outlet", Vector3(0.24, 0.035, 0.18), Vector3(-2.6, 1.135, room_z - 1.8), dark, false)
	_add_box("Control room floor cable channel", Vector3(0.12, 0.025, 3.4), Vector3(-2.6, 0.018, room_z + 0.55), dark, false)
	# Full wall-mounted enclosure: broad grey backplate plus a smaller control face.
	_add_box("Auxiliary panel grey enclosure", Vector3(1.55, 1.12, 0.16), Vector3(5.78, 1.78, room_z), _material(Color(0.34, 0.37, 0.38), 0.48), false, Vector3(0, deg_to_rad(90.0), 0))
	_add_box("Auxiliary power reset panel", Vector3(0.92, 0.70, 0.07), Vector3(5.675, 1.78, room_z), _material(Color(0.075, 0.095, 0.10), 0.38), false, Vector3(0, deg_to_rad(90.0), 0))
	aux_status_lamp = MeshInstance3D.new()
	var aux_lamp_mesh := BoxMesh.new()
	aux_lamp_mesh.size = Vector3(0.12, 0.12, 0.045)
	aux_status_lamp.mesh = aux_lamp_mesh
	aux_status_lamp.material_override = _emission_material(Color(0.12, 0.72, 0.42))
	aux_status_lamp.position = Vector3(5.625, 2.08, room_z)
	add_child(aux_status_lamp)
	_add_sign("CONTROL / OBSERVATION", Vector3(0, 3.05, room_z - 5.7), 0.22)
	_add_sign("AUTHORIZED PERSONNEL ONLY", Vector3(0, 2.9, GATE_Z - 0.5), 0.13)
	for z in [-36.0, -42.0, -48.0]:
		_add_box("Extension light panel", Vector3(1.7, 0.045, 0.55), Vector3(0, WALL_HEIGHT - 0.18, z), _emission_material(Color(0.72, 0.82, 0.9)), false)
		_add_light(Vector3(0, 3.4, z), 1.1, 7.5)
	for x in [-3.5, 0.0, 3.5]:
		_add_box("Control room light panel", Vector3(1.7, 0.045, 0.55), Vector3(x, WALL_HEIGHT - 0.18, room_z), _emission_material(Color(0.72, 0.82, 0.9)), false)
		_add_light(Vector3(x, 3.4, room_z), 1.2, 8.0)
	# Consistent wall seams and service plinths finish the room without clutter.
	for z in [room_z - 3.8, room_z - 1.0, room_z + 1.8, room_z + 4.6]:
		for x in [-5.82, 5.82]:
			_add_box("Control room wall panel seam", Vector3(0.018, 2.95, 0.018), Vector3(x, 1.95, z), trim, false)
	_add_box("Control room west wall service plinth", Vector3(0.08, 0.22, 11.4), Vector3(-5.78, 0.20, room_z), trim, false)
	_add_box("Control room east wall service plinth", Vector3(0.08, 0.22, 11.4), Vector3(5.78, 0.20, room_z), trim, false)
	# Equipment cabinet against the north wall: enclosure, door, display and vents.
	_add_box("Control room equipment rack", Vector3(1.18, 2.35, 0.72), Vector3(4.45, 1.175, room_z - 5.25), dark, false)
	_add_box("Equipment rack front door", Vector3(1.04, 2.18, 0.045), Vector3(4.45, 1.175, room_z - 4.875), metal, false)
	_add_box("Equipment rack upper display", Vector3(0.62, 0.20, 0.025), Vector3(4.45, 2.02, room_z - 4.845), _emission_material(Color(0.10, 0.42, 0.38)), false)
	for y in [1.68, 1.48, 1.28, 1.08, 0.88]:
		_add_box("Equipment rack ventilation slot", Vector3(0.72, 0.035, 0.025), Vector3(4.45, y, room_z - 4.842), dark, false)
	_add_box("Equipment rack handle", Vector3(0.045, 0.42, 0.035), Vector3(4.88, 1.18, room_z - 4.84), trim, false)
	_add_box("Equipment rack base plinth", Vector3(1.24, 0.12, 0.76), Vector3(4.45, 0.08, room_z - 5.25), trim, false)
	_add_box("Rack vertical cable trunk", Vector3(0.18, 2.55, 0.18), Vector3(5.25, 2.0, room_z - 5.62), metal, false)
	_add_box("Rack cable entry cover", Vector3(0.28, 0.16, 0.25), Vector3(5.25, 0.62, room_z - 5.62), dark, false)
	# Narrow inspection bench opposite the main control desk.
	_add_box("Inspection bench top", Vector3(2.1, 0.10, 0.72), Vector3(2.75, 0.92, room_z + 2.6), trim, false)
	_add_box("Inspection bench pedestal", Vector3(0.18, 0.86, 0.18), Vector3(2.75, 0.45, room_z + 2.6), metal, false)
	_add_box("Inspection bench lower shelf", Vector3(1.82, 0.06, 0.56), Vector3(2.75, 0.34, room_z + 2.6), dark, false)
	# Utility enclosures flank the room entrance.
	_add_box("Control room west utility box", Vector3(0.10, 0.72, 0.62), Vector3(-5.78, 1.72, room_z + 4.65), dark, false)
	_add_box("Control room east utility box", Vector3(0.10, 0.72, 0.62), Vector3(5.78, 1.72, room_z + 4.65), dark, false)
	_add_box("Control room west utility indicator", Vector3(0.035, 0.07, 0.07), Vector3(-5.715, 1.92, room_z + 4.45), _emission_material(Color(0.12, 0.62, 0.42)), false)
	_add_box("Control room east utility indicator", Vector3(0.035, 0.07, 0.07), Vector3(5.715, 1.92, room_z + 4.45), _emission_material(Color(0.12, 0.62, 0.42)), false)

func _build_auxiliary_room() -> void:
	# A separate electrical service room branches off the control room.
	# Its doorway is aligned with the opening cut into the control-room east wall.
	var wall := _procedural_material(0)
	var floor_mat := _procedural_material(1)
	var ceiling := _procedural_material(2)
	var dark := _material(Color(0.025, 0.035, 0.043), 0.48)
	var metal := _procedural_material(3)
	var room_center := Vector3(12.5, 0.0, -58.0)

	_add_box("Auxiliary room floor", Vector3(13.0, 0.3, 12.0), room_center + Vector3(0, -0.15, 0), floor_mat)
	_add_box("Auxiliary room ceiling", Vector3(13.0, 0.3, 12.0), room_center + Vector3(0, WALL_HEIGHT, 0), ceiling)
	_add_box("Auxiliary room east wall", Vector3(0.3, WALL_HEIGHT, 12.0), room_center + Vector3(6.5, WALL_HEIGHT / 2.0, 0), wall)
	_add_box("Auxiliary room north wall", Vector3(13.0, WALL_HEIGHT, 0.3), room_center + Vector3(0, WALL_HEIGHT / 2.0, -6.0), wall)
	_add_box("Auxiliary room south wall", Vector3(13.0, WALL_HEIGHT, 0.3), room_center + Vector3(0, WALL_HEIGHT / 2.0, 6.0), wall)
	_add_box("Auxiliary room west wall north", Vector3(0.3, WALL_HEIGHT, 4.8), room_center + Vector3(-6.5, WALL_HEIGHT / 2.0, -3.6), wall)
	_add_box("Auxiliary room west wall south", Vector3(0.3, WALL_HEIGHT, 4.8), room_center + Vector3(-6.5, WALL_HEIGHT / 2.0, 3.6), wall)
	_add_box("Auxiliary room doorway lintel", Vector3(0.3, 1.4, 2.4), room_center + Vector3(-6.5, 3.5, 0), wall)

	# Reinforced doorway frame and a restrained room identification plate.
	_add_box("Auxiliary doorway north jamb", Vector3(0.18, 2.9, 0.18), room_center + Vector3(-6.25, 1.45, -1.2), dark)
	_add_box("Auxiliary doorway south jamb", Vector3(0.18, 2.9, 0.18), room_center + Vector3(-6.25, 1.45, 1.2), dark)
	_add_box("Auxiliary doorway header", Vector3(0.18, 0.18, 2.55), room_center + Vector3(-6.25, 2.82, 0), dark)
	_add_sign("ELECTRICAL / AUXILIARY POWER", room_center + Vector3(-6.28, 3.22, -1.85), 0.12)

	# Two substantial switchgear cabinets with service fronts and access handles.
	for x in [9.4, 15.5]:
		_add_box("Auxiliary switchgear cabinet", Vector3(2.0, 2.65, 1.05), room_center + Vector3(x - 12.5, 1.325, -4.85), dark)
		_add_box("Switchgear cabinet front", Vector3(1.72, 2.35, 0.08), room_center + Vector3(x - 12.5, 1.35, -4.28), metal)
		_add_box("Switchgear status display", Vector3(0.58, 0.28, 0.035), room_center + Vector3(x - 12.5, 2.15, -4.22), _emission_material(Color(0.10, 0.42, 0.36)), false)
		_add_box("Switchgear handle", Vector3(0.055, 0.48, 0.07), room_center + Vector3(x - 11.88, 1.35, -4.20), dark, false)

	# Central maintenance island: a solid work surface with a lower equipment base.
	_add_box("Auxiliary maintenance island base", Vector3(3.2, 0.82, 1.25), room_center + Vector3(0, 0.41, 0.65), dark)
	_add_box("Auxiliary maintenance island top", Vector3(3.35, 0.12, 1.38), room_center + Vector3(0, 0.88, 0.65), metal)
	_add_box("Maintenance console screen housing", Vector3(0.9, 0.68, 0.12), room_center + Vector3(0, 1.28, 0.10), dark)
	_add_box("Maintenance console screen", Vector3(0.78, 0.52, 0.035), room_center + Vector3(0, 1.28, 0.175), _emission_material(Color(0.10, 0.38, 0.34)), false)

	# A single overhead cable ladder and two practical ceiling fixtures.
	_add_box("Auxiliary cable ladder", Vector3(0.42, 0.16, 8.8), room_center + Vector3(4.7, 3.62, 0), metal)
	for z in [-2.8, 2.8]:
		_add_box("Auxiliary ceiling light housing", Vector3(2.0, 0.12, 0.72), room_center + Vector3(0, 3.78, z), dark, false)
		_add_box("Auxiliary ceiling light diffuser", Vector3(1.7, 0.035, 0.5), room_center + Vector3(0, 3.70, z), _emission_material(Color(0.72, 0.82, 0.9)), false)
		_add_light(room_center + Vector3(0, 3.42, z), 1.0, 7.5)

func _build_alarm_system() -> void:
	# Coverage is distributed through every built space: the main room,
	# access corridor, post-gate corridor and control room.
	var emergency_positions: Array[Vector3] = [
		Vector3(-4.2, 3.2, -5.0), Vector3(4.2, 3.2, -5.0),
		Vector3(-4.2, 3.2, 5.0), Vector3(4.2, 3.2, 5.0),
		Vector3(0.0, 3.2, -13.0), Vector3(0.0, 3.2, -20.0), Vector3(0.0, 3.2, -27.0),
		Vector3(0.0, 3.2, -36.0), Vector3(0.0, 3.2, -43.0), Vector3(0.0, 3.2, -50.0),
		Vector3(-3.5, 3.2, -56.5), Vector3(3.5, 3.2, -56.5), Vector3(0.0, 3.2, -60.0)
	]
	for pos in emergency_positions:
		var emergency := OmniLight3D.new()
		emergency.name = "Emergency red light"
		emergency.position = pos
		emergency.light_color = Color(1.0, 0.035, 0.018)
		emergency.light_energy = 0.0
		emergency.omni_range = 8.5
		emergency.shadow_enabled = false
		emergency.visible = false
		add_child(emergency)
		emergency_lights.append(emergency)

	# Multiple physical alarm beacons are installed along the entire route.
	var beacon_positions: Array[Vector3] = [
		Vector3(-5.6, 3.98, -6.0), Vector3(5.6, 3.98, -6.0),
		Vector3(-1.55, 3.98, -18.0), Vector3(1.55, 3.98, -27.0),
		Vector3(-1.55, 3.98, -38.0), Vector3(1.55, 3.98, -48.0),
		Vector3(-4.8, 3.98, -55.5), Vector3(4.8, 3.98, -55.5)
	]
	for pos in beacon_positions:
		var beacon := Node3D.new()
		beacon.name = "Emergency ceiling beacon"
		beacon.position = pos
		beacon.rotation.x = PI
		var base := MeshInstance3D.new()
		var base_mesh := CylinderMesh.new()
		base_mesh.top_radius = 0.19
		base_mesh.bottom_radius = 0.22
		base_mesh.height = 0.12
		base.mesh = base_mesh
		base.material_override = _material(Color(0.055, 0.065, 0.07), 0.35)
		beacon.add_child(base)
		var lens := MeshInstance3D.new()
		var lens_mesh := CylinderMesh.new()
		lens_mesh.top_radius = 0.13
		lens_mesh.bottom_radius = 0.16
		lens_mesh.height = 0.24
		lens.mesh = lens_mesh
		lens.position.y = 0.17
		lens.material_override = _emission_material(Color(0.65, 0.018, 0.008))
		beacon.add_child(lens)
		var beacon_light := OmniLight3D.new()
		beacon_light.light_color = Color(1.0, 0.025, 0.01)
		beacon_light.light_energy = 0.0
		beacon_light.omni_range = 5.5
		beacon_light.position.y = 0.18
		beacon_light.visible = false
		beacon.add_child(beacon_light)
		beacon.set_meta("light", beacon_light)
		beacon.visible = false
		add_child(beacon)
		alarm_beacons.append(beacon)

func _trigger_power_failure() -> void:
	if power_failure_active or auxiliary_power_restored:
		return
	power_failure_active = true
	alarm_elapsed = 0.0
	for light in normal_lights:
		if is_instance_valid(light):
			light.light_energy = float(light.get_meta("normal_energy", 1.0)) * 0.055
	for light in emergency_lights:
		if is_instance_valid(light):
			light.visible = true
			light.light_energy = 1.0
	for beacon in alarm_beacons:
		beacon.visible = true
		var beacon_light = beacon.get_meta("light")
		if is_instance_valid(beacon_light):
			beacon_light.visible = true
			beacon_light.light_energy = 1.2
	if is_instance_valid(aux_status_lamp):
		aux_status_lamp.material_override = _emission_material(Color(0.9, 0.035, 0.012))
	_update_hud("CRITICAL POWER FAILURE — RESTORE AUXILIARY POWER AT THE CONTROL PANEL")

func _restore_auxiliary_power() -> void:
	auxiliary_power_restored = true
	power_failure_active = false
	for light in normal_lights:
		if is_instance_valid(light):
			light.light_energy = float(light.get_meta("normal_energy", 1.0))
	for light in emergency_lights:
		if is_instance_valid(light):
			light.visible = false
	for beacon in alarm_beacons:
		beacon.visible = false
		var beacon_light = beacon.get_meta("light")
		if is_instance_valid(beacon_light):
			beacon_light.visible = false
	if is_instance_valid(aux_status_lamp):
		aux_status_lamp.material_override = _emission_material(Color(0.12, 0.72, 0.42))
	_update_hud("AUXILIARY POWER RESTORED — CONTROL SYSTEMS ONLINE")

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

func _setup_pause_menu() -> void:
	var menu_script = load("res://Scripts/pause_menu.gd")
	pause_menu = menu_script.new()
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_menu)
	pause_menu.resume_requested.connect(_resume_game)
	pause_menu.quit_requested.connect(_quit_game)

func _resume_game() -> void:
	if is_instance_valid(pause_menu):
		pause_menu.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _quit_game() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().quit()

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Game HUD"
	add_child(layer)

	# Restrained glass-dark information plates keep the HUD readable without
	# covering the scene or looking like a generic game overlay.
	var status_back := ColorRect.new()
	status_back.position = Vector2(16, 14)
	status_back.size = Vector2(390, 76)
	status_back.color = Color(0.012, 0.022, 0.028, 0.76)
	status_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(status_back)
	var status_accent := ColorRect.new()
	status_accent.position = Vector2(16, 14)
	status_accent.size = Vector2(3, 76)
	status_accent.color = Color(0.19, 0.58, 0.52, 0.95)
	status_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(status_accent)
	var status_divider := ColorRect.new()
	status_divider.position = Vector2(28, 48)
	status_divider.size = Vector2(360, 1)
	status_divider.color = Color(0.34, 0.48, 0.49, 0.42)
	status_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(status_divider)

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
	var stamina_back := ColorRect.new()
	stamina_back.anchor_top = 1.0
	stamina_back.anchor_bottom = 1.0
	stamina_back.position = Vector2(16, -104)
	stamina_back.size = Vector2(250, 84)
	stamina_back.color = Color(0.012, 0.022, 0.028, 0.76)
	stamina_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stamina_back)
	var stamina_accent := ColorRect.new()
	stamina_accent.anchor_top = 1.0
	stamina_accent.anchor_bottom = 1.0
	stamina_accent.position = Vector2(16, -104)
	stamina_accent.size = Vector2(3, 84)
	stamina_accent.color = Color(0.19, 0.58, 0.52, 0.95)
	stamina_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stamina_accent)
	stamina_label = Label.new()
	stamina_label.anchor_top = 1.0
	stamina_label.anchor_bottom = 1.0
	stamina_label.position = Vector2(24, -76)
	stamina_label.add_theme_font_size_override("font_size", 13)
	stamina_label.add_theme_color_override("font_color", Color(0.68, 0.78, 0.82))
	layer.add_child(stamina_label)
	stamina_bar = ProgressBar.new()
	stamina_bar.anchor_top = 1.0
	stamina_bar.anchor_bottom = 1.0
	stamina_bar.position = Vector2(24, -48)
	stamina_bar.size = Vector2(220, 12)
	stamina_bar.min_value = 0
	stamina_bar.max_value = 100
	stamina_bar.value = 100
	stamina_bar.show_percentage = false
	layer.add_child(stamina_bar)
	flashlight_label = Label.new()
	flashlight_label.position = Vector2(24, 132)
	flashlight_label.add_theme_font_size_override("font_size", 13)
	flashlight_label.add_theme_color_override("font_color", Color(0.68, 0.78, 0.82))
	flashlight_label.text = "FLASHLIGHT  ON"
	layer.add_child(flashlight_label)

	# Minimal white aiming dot, centered on the viewport.
	var reticle := ColorRect.new()
	reticle.name = "Center aiming dot"
	reticle.anchor_left = 0.5
	reticle.anchor_top = 0.5
	reticle.anchor_right = 0.5
	reticle.anchor_bottom = 0.5
	reticle.offset_left = -2.0
	reticle.offset_top = -2.0
	reticle.offset_right = 2.0
	reticle.offset_bottom = 2.0
	reticle.color = Color(1.0, 1.0, 1.0, 0.95)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(reticle)
	_update_hud("FIND THE SECURITY KEYCARD IN THE MAIN ROOM")

func _update_hud(message: String = "") -> void:
	if not is_instance_valid(hud_status):
		return
	hud_status.text = "SITE-■■  |  ACCESS: " + ("LEVEL 1" if has_keycard else "UNAUTHORIZED")
	hud_objective.text = "OBJECTIVE: " + ("AUXILIARY POWER RESTORED" if auxiliary_power_restored else ("RESTORE AUXILIARY POWER" if power_failure_active else ("ACCESS THE CONTROL TERMINAL" if gate_open else ("OPEN THE SECURITY GATE" if has_keycard else "LOCATE A LEVEL 1 KEYCARD"))))
	if message != "":
		hud_hint.text = message

func _try_interact() -> void:
	if player == null:
		return
	# The control-room terminal triggers a facility-wide power incident.
	var terminal_point := Vector3(-2.6, 1.55, -60.1)
	if gate_open and player.global_position.distance_to(terminal_point) <= 2.5:
		if not terminal_used:
			terminal_used = true
			_trigger_power_failure()
		else:
			_update_hud("TERMINAL LINK ACTIVE — AUXILIARY POWER REQUIRED")
		return
	var auxiliary_panel_point := Vector3(5.35, 1.6, -58.0)
	if power_failure_active and player.global_position.distance_to(auxiliary_panel_point) <= 2.5:
		_restore_auxiliary_power()
		return
	var gate_point := Vector3(0, 1.0, GATE_Z)
	var distance := player.global_position.distance_to(gate_point)
	if distance > 5.0:
		_update_hud("MOVE CLOSER TO THE SECURITY GATE  |  %.1f m" % distance)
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
	if power_failure_active and not get_tree().paused:
		alarm_elapsed += delta
		var pulse := 0.58 + absf(sin(alarm_elapsed * 5.2)) * 0.72
		for light in emergency_lights:
			if is_instance_valid(light):
				light.light_energy = pulse
		for beacon in alarm_beacons:
			if is_instance_valid(beacon):
				var beacon_light = beacon.get_meta("light")
				if is_instance_valid(beacon_light):
					beacon_light.light_energy = 0.45 + absf(sin(alarm_elapsed * 4.0)) * 1.3
	if gate_open and not get_tree().paused:
		gate_anim = minf(gate_anim + delta * 1.25, 1.0)
	if is_instance_valid(gate_left) and is_instance_valid(gate_right):
		# Smooth ease-in/ease-out and enough travel to clear the full doorway.
		var eased := gate_anim * gate_anim * (3.0 - 2.0 * gate_anim)
		gate_left.position = Vector3(lerpf(-0.52, -2.05, eased), 1.475, GATE_Z)
		gate_right.position = Vector3(lerpf(0.52, 2.05, eased), 1.475, GATE_Z)
		# Fail-safe: once the panels have visibly cleared the opening, remove
		# their collision so a stale physics transform cannot trap the player.
		if gate_anim >= 1.0:
			if is_instance_valid(gate_blocker):
				gate_blocker.set_deferred("disabled", true)
			for shape in gate_collisions:
				if is_instance_valid(shape):
					shape.set_deferred("disabled", true)
	if player != null and is_instance_valid(hud_hint):
		if gate_open and not terminal_used and player.global_position.distance_to(Vector3(-2.6, 1.55, -60.1)) < 3.0:
			hud_hint.text = "E  —  ACCESS CONTROL TERMINAL"
		elif power_failure_active and player.global_position.distance_to(Vector3(5.35, 1.6, -58.0)) < 3.0:
			hud_hint.text = "E  —  RESET AUXILIARY POWER"
		elif not gate_open and player.global_position.distance_to(Vector3(0, 1.0, GATE_Z)) < 3.8:
			hud_hint.text = "E  —  OPEN SECURITY GATE" if has_keycard else "ACCESS DENIED  —  LEVEL 1 KEYCARD REQUIRED"
		elif not has_keycard and player.global_position.distance_to(Vector3(4.0, 1.0, -1.0)) < 2.5:
			hud_hint.text = "WALK CLOSER TO COLLECT KEYCARD"
		else:
			hud_hint.text = ""
