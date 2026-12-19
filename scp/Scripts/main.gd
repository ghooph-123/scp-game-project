extends Node3D

# First location blockout. World axes: north = -Z, south = +Z, west = -X, east = +X.
const WALL_H := 4.2
const WALL_T := 0.30
const HALL_W := 4.2
const MAIN_Z := -14.0
const MAIN_X_MIN := -48.0
const MAIN_X_MAX := 48.0

const WALK_SPEED := 4.5
const SPRINT_SPEED := 7.0
const MOUSE_SENSITIVITY := 0.002

var player: CharacterBody3D
var camera: Camera3D
var pitch := 0.0
var stamina := 100.0
var sprint_locked := false
var stamina_bar: ProgressBar
var stamina_label: Label
var pause_menu: CanvasLayer
var flashlight: SpotLight3D
var flashlight_label: Label
var flashlight_on := false
var hud_status: Label
var hud_hint: Label
var message_timer := 0.0

var wall_mat: StandardMaterial3D
var floor_mat: StandardMaterial3D
var ceiling_mat: StandardMaterial3D
var dark_mat: StandardMaterial3D
var metal_mat: StandardMaterial3D
var trim_mat: StandardMaterial3D
var light_mat: StandardMaterial3D
var accent_mat: StandardMaterial3D
var wood_mat: StandardMaterial3D
var upholstery_mat: StandardMaterial3D
var glass_mat: StandardMaterial3D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_create_materials()
	_build_environment()
	_build_first_location()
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

func _create_materials() -> void:
	wall_mat = _mat(Color(0.48, 0.51, 0.50), 0.88)
	floor_mat = _mat(Color(0.20, 0.23, 0.24), 0.82)
	ceiling_mat = _mat(Color(0.34, 0.37, 0.37), 0.9)
	dark_mat = _mat(Color(0.045, 0.060, 0.065), 0.58)
	metal_mat = _mat(Color(0.30, 0.34, 0.35), 0.42)
	trim_mat = _mat(Color(0.085, 0.12, 0.13), 0.5)
	light_mat = _emission(Color(0.92, 0.78, 0.55))
	accent_mat = _mat(Color(0.12, 0.34, 0.34), 0.55)
	wood_mat = _mat(Color(0.32, 0.20, 0.12), 0.72)
	upholstery_mat = _mat(Color(0.20, 0.29, 0.30), 0.9)
	glass_mat = _glass()

func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _emission(color: Color) -> StandardMaterial3D:
	var m := _mat(color, 0.5)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.25
	return m

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.018, 0.025, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.75, 0.70)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 1.5
	env.ssao_intensity = 0.8
	env.glow_enabled = true
	env.glow_intensity = 0.16
	env.fog_enabled = false
	world.environment = env
	add_child(world)

func _box(label: String, size: Vector3, pos: Vector3, material: Material, solid := true, rot := Vector3.ZERO) -> Node3D:
	var body: Node3D = StaticBody3D.new() if solid else Node3D.new()
	body.name = label
	body.position = pos
	body.rotation_degrees = rot
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
	add_child(body)
	return body

func _light(pos: Vector3, energy := 1.15, range_value := 8.0) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.88, 0.70)
	l.light_energy = energy * 1.12
	l.omni_range = range_value
	l.shadow_enabled = false
	add_child(l)

func _room_floor_ceiling(center: Vector3, width: float, depth: float) -> void:
	_box("Room floor", Vector3(width, 0.3, depth), center + Vector3(0, -0.15, 0), floor_mat)
	_box("Room ceiling", Vector3(width, 0.3, depth), center + Vector3(0, WALL_H, 0), ceiling_mat)

func _wall_x(label: String, x1: float, x2: float, z: float, material: Material = null) -> void:
	if x2 - x1 <= 0.05:
		return
	_box(label, Vector3(x2 - x1, WALL_H, WALL_T), Vector3((x1 + x2) * 0.5, WALL_H * 0.5, z), wall_mat if material == null else material)

func _wall_z(label: String, x: float, z1: float, z2: float, material: Material = null) -> void:
	if z2 - z1 <= 0.05:
		return
	_box(label, Vector3(WALL_T, WALL_H, z2 - z1), Vector3(x, WALL_H * 0.5, (z1 + z2) * 0.5), wall_mat if material == null else material)

func _wall_x_gaps(label: String, x1: float, x2: float, z: float, openings: Array[Vector2]) -> void:
	var sorted := openings.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var cursor := x1
	for opening in sorted:
		var left: float = opening.x - opening.y * 0.5
		var right: float = opening.x + opening.y * 0.5
		_wall_x(label, cursor, left, z)
		cursor = right
	_wall_x(label, cursor, x2, z)

func _wall_z_gaps(label: String, x: float, z1: float, z2: float, openings: Array[Vector2]) -> void:
	var sorted := openings.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var cursor := z1
	for opening in sorted:
		var near_end: float = opening.x - opening.y * 0.5
		var far_end: float = opening.x + opening.y * 0.5
		_wall_z(label, x, cursor, near_end)
		cursor = far_end
	_wall_z(label, x, cursor, z2)

func _door_frame(center: Vector3, width: float, height := 2.8, depth := 0.22, vertical := false, closed := false, massive := false) -> void:
	var frame_width := 0.18 if not massive else 0.32
	if not vertical:
		_box("Door frame left", Vector3(frame_width, height + 0.12, depth), center + Vector3(-width * 0.5, (height + 0.12) * 0.5, 0), dark_mat)
		_box("Door frame right", Vector3(frame_width, height + 0.12, depth), center + Vector3(width * 0.5, (height + 0.12) * 0.5, 0), dark_mat)
		_box("Door frame header", Vector3(width + frame_width, 0.18, depth), center + Vector3(0, height + 0.03, 0), dark_mat)
		if closed:
			_box("Closed access door", Vector3(width - 0.08, height, 0.12), center + Vector3(0, height * 0.5, 0), metal_mat)
	else:
		_box("Door frame left", Vector3(depth, height + 0.12, frame_width), center + Vector3(0, (height + 0.12) * 0.5, -width * 0.5), dark_mat)
		_box("Door frame right", Vector3(depth, height + 0.12, frame_width), center + Vector3(0, (height + 0.12) * 0.5, width * 0.5), dark_mat)
		_box("Door frame header", Vector3(depth, 0.18, width + frame_width), center + Vector3(0, height + 0.03, 0), dark_mat)
		if closed:
			_box("Closed access door", Vector3(0.12, height, width - 0.08), center + Vector3(0, height * 0.5, 0), metal_mat)
	if massive:
		_box("Door reinforcement", Vector3(0.08, height * 0.82, 0.035) if not vertical else Vector3(0.035, height * 0.82, 0.08), center + Vector3(0, height * 0.5, -0.09 if not vertical else 0), trim_mat, false)

func _build_first_location() -> void:
	_build_player_office()
	_build_central_corridor()
	_build_office_row()
	_build_north_corridors()
	_build_cafeteria()
	_build_archive()
	_build_south_corridor_and_security()

func _build_player_office() -> void:
	var c := Vector3(0, 0, 0)
	# Compact employee office: approximately 4.4 x 4.8 metres.
	_room_floor_ceiling(c, 4.4, 4.8)
	_wall_z("Office west wall", -2.2, -2.4, 2.4)
	_wall_z("Office east wall", 2.2, -2.4, 2.4)
	_wall_x("Office south wall", -2.2, 2.2, 2.4)
	_wall_x_gaps("Office north wall", -2.2, 2.2, -2.4, [Vector2(0, 1.25)])
	_door_frame(Vector3(0, 0, -2.4), 1.25, 2.55, 0.22, false, false)
	# Desk is aligned lengthwise against the east wall.
	_box("Office desk top", Vector3(0.82, 0.12, 1.75), Vector3(1.62, 0.78, 0.75), wood_mat)
	_box("Office desk pedestal", Vector3(0.58, 0.68, 0.62), Vector3(1.45, 0.34, 0.15), dark_mat)
	_box("Office monitor", Vector3(0.10, 0.58, 0.82), Vector3(1.35, 1.18, 0.55), dark_mat)
	_box("Monitor screen", Vector3(0.025, 0.45, 0.70), Vector3(1.29, 1.19, 0.55), _emission(Color(0.12, 0.34, 0.32)), false)
	_box("Office keyboard", Vector3(0.28, 0.035, 0.55), Vector3(1.18, 0.87, 1.05), dark_mat, false)
	# Small filing cabinet and compact visitor corner.
	_box("Document cabinet", Vector3(0.55, 1.25, 0.65), Vector3(-1.72, 0.63, -1.35), metal_mat)
	for i in range(3):
		_box("Cabinet drawer pull", Vector3(0.025, 0.035, 0.30), Vector3(-1.42, 0.35 + float(i) * 0.36, -1.35), dark_mat, false)
	_box("Office coffee table top", Vector3(1.05, 0.10, 0.72), Vector3(-0.95, 0.58, 0.95), wood_mat)
	for leg_x in [-1.38, -0.52]:
		for leg_z in [0.68, 1.22]:
			_box("Coffee table leg", Vector3(0.09, 0.54, 0.09), Vector3(leg_x, 0.27, leg_z), dark_mat)
	# Two upholstered visitor chairs with solid collision bodies.
	for chair_z in [0.05, 1.85]:
		_box("Office visitor chair seat", Vector3(0.72, 0.18, 0.68), Vector3(-1.0, 0.52, chair_z), upholstery_mat)
		_box("Office visitor chair back", Vector3(0.72, 0.78, 0.14), Vector3(-1.0, 0.98, chair_z - 0.27), upholstery_mat)
	_box("Wall television", Vector3(0.10, 0.82, 1.45), Vector3(-2.04, 2.35, 0.1), dark_mat)
	_box("Television screen", Vector3(0.025, 0.68, 1.28), Vector3(-1.98, 2.35, 0.1), _emission(Color(0.055, 0.12, 0.13)), false)
	_box("Office accent wall panel", Vector3(0.08, 2.7, 1.9), Vector3(-2.02, 1.75, -1.35), accent_mat, false)
	_box("Office ceiling light", Vector3(1.8, 0.10, 0.55), Vector3(0, 3.85, 0), dark_mat, false)
	_box("Office ceiling diffuser", Vector3(1.55, 0.035, 0.38), Vector3(0, 3.78, 0), light_mat, false)
	_light(Vector3(0, 3.35, 0), 1.15, 7.0)
	_add_sign("PERSONNEL OFFICE  /  01", Vector3(0, 2.95, -2.18), 0.09)

func _build_central_corridor() -> void:
	var length := MAIN_X_MAX - MAIN_X_MIN
	_box("Central corridor floor", Vector3(length, 0.3, HALL_W), Vector3(0, -0.15, MAIN_Z), floor_mat)
	_box("Central corridor ceiling", Vector3(length, 0.3, HALL_W), Vector3(0, WALL_H, MAIN_Z), ceiling_mat)
	_wall_z("Central corridor west end wall", MAIN_X_MIN, MAIN_Z - HALL_W * 0.5, MAIN_Z + HALL_W * 0.5)
	_wall_x_gaps("Central corridor north wall", MAIN_X_MIN, MAIN_X_MAX, MAIN_Z - HALL_W * 0.5, [Vector2(-42.0, 4.4), Vector2(15.0, 4.4)])
	_wall_x_gaps("Central corridor south wall", MAIN_X_MIN, MAIN_X_MAX, MAIN_Z + HALL_W * 0.5, [Vector2(-28.0, 4.4), Vector2(-10.0, 4.4), Vector2(0.0, 3.2), Vector2(8.0, 3.2), Vector2(15.0, 3.2), Vector2(22.0, 3.2)])
	# Office-to-corridor connector, aligned with the office's north door.
	_box("Office connector floor", Vector3(3.2, 0.3, 9.6), Vector3(0, -0.15, -7.2), floor_mat)
	_box("Office connector ceiling", Vector3(3.2, 0.3, 9.6), Vector3(0, WALL_H, -7.2), ceiling_mat)
	_wall_z("Office connector west wall", -1.6, -12.0, -2.4)
	_wall_z("Office connector east wall", 1.6, -12.0, -2.4)
	for x in [-35.0, -22.0, -8.0, 7.0, 29.0, 42.0]:
		_box("Corridor light housing", Vector3(2.5, 0.12, 0.8), Vector3(x, 3.82, MAIN_Z), dark_mat, false)
		_box("Corridor light diffuser", Vector3(2.2, 0.035, 0.55), Vector3(x, 3.74, MAIN_Z), light_mat, false)
		_light(Vector3(x, 3.35, MAIN_Z), 1.05, 8.0)
	_add_sign("ADMINISTRATION  /  STAFF CORRIDOR", Vector3(0, 3.1, MAIN_Z - 1.95), 0.14)

func _build_office_row() -> void:
	# Three private offices with locked doors, all branching from the south side.
	for x in [8.0, 15.0, 22.0]:
		var north := MAIN_Z + HALL_W * 0.5
		var south := north + 9.0
		var width := 5.2
		_box("Private office floor", Vector3(width, 0.3, 9.0), Vector3(x, -0.15, (north + south) * 0.5), floor_mat)
		_box("Private office ceiling", Vector3(width, 0.3, 9.0), Vector3(x, WALL_H, (north + south) * 0.5), ceiling_mat)
		_wall_z("Private office west wall", x - width * 0.5, north, south)
		_wall_z("Private office east wall", x + width * 0.5, north, south)
		_wall_x("Private office south wall", x - width * 0.5, x + width * 0.5, south)
		_door_frame(Vector3(x, 0, north), 3.2, 2.8, 0.24, false, true)
		_box("Private office desk", Vector3(2.0, 0.12, 0.8), Vector3(x, 0.78, south - 2.0), metal_mat)
		_box("Private office chair", Vector3(0.65, 0.9, 0.65), Vector3(x, 0.45, south - 3.0), dark_mat)
		_add_sign("PRIVATE OFFICE  /  ACCESS RESTRICTED", Vector3(x, 3.05, north + 0.18), 0.075)

func _build_north_corridors() -> void:
	# East branch: exactly north from the main corridor.
	_build_vertical_corridor("East north corridor", 15.0, MAIN_Z - 2.1, -44.0, 4.2)
	# West branch: west of the cafeteria, also exactly north.
	_build_vertical_corridor("West north corridor", -42.0, MAIN_Z - 2.1, -44.0, 4.2)
	# Shared northern connector. This is the provisional physical connection
	# that makes both north corridors lead to the same destination.
	_box("Northern connector floor", Vector3(61.2, 0.3, 4.2), Vector3(-13.5, -0.15, -46.1), floor_mat)
	_box("Northern connector ceiling", Vector3(61.2, 0.3, 4.2), Vector3(-13.5, WALL_H, -46.1), ceiling_mat)
	_wall_x_gaps("Northern connector north wall", -44.1, 17.1, -48.2, [Vector2(-42.0, 4.4), Vector2(15.0, 4.4)])
	_wall_x_gaps("Northern connector south wall", -44.1, 17.1, -44.0, [Vector2(-42.0, 4.4), Vector2(15.0, 4.4)])
	for x in [-35.0, -20.0, -5.0, 10.0]:
		_light(Vector3(x, 3.35, -46.1), 0.95, 7.0)
	_add_sign("NORTH LINK  /  STAFF ACCESS", Vector3(-13.5, 3.05, -48.0), 0.11)

func _build_vertical_corridor(label: String, x: float, z_start: float, z_end: float, width: float) -> void:
	var center_z := (z_start + z_end) * 0.5
	var length := absf(z_end - z_start)
	_box(label + " floor", Vector3(width, 0.3, length), Vector3(x, -0.15, center_z), floor_mat)
	_box(label + " ceiling", Vector3(width, 0.3, length), Vector3(x, WALL_H, center_z), ceiling_mat)
	if label == "West north corridor":
		_wall_z_gaps(label + " west wall", x - width * 0.5, minf(z_start, z_end), maxf(z_start, z_end), [Vector2(-19.0, 3.2)])
	else:
		_wall_z(label + " west wall", x - width * 0.5, minf(z_start, z_end), maxf(z_start, z_end))
	_wall_z(label + " east wall", x + width * 0.5, minf(z_start, z_end), maxf(z_start, z_end))
	for z in range(int(minf(z_start, z_end) + 5.0), int(maxf(z_start, z_end)), 9):
		_light(Vector3(x, 3.35, float(z)), 0.95, 7.0)

func _build_cafeteria() -> void:
	# Cafeteria is on the WEST end of the facility. The window faces west;
	# the entrance is reached from the west-north corridor.
	var x := -57.0
	var z := MAIN_Z
	var w := 18.0
	var d := 16.0
	_room_floor_ceiling(Vector3(x, 0, z), w, d)
	_wall_z("Cafeteria west wall", x - w * 0.5, z - d * 0.5, z + d * 0.5)
	_wall_z_gaps("Cafeteria panoramic west wall", x - w * 0.5, z - d * 0.5, z + d * 0.5, [Vector2(z, 5.0)])
	_box("Cafeteria panoramic glass", Vector3(0.10, 3.92, 5.0), Vector3(x - w * 0.5 + 0.04, 1.96, z), glass_mat, true)
	_wall_x("Cafeteria north wall", x - w * 0.5, x + w * 0.5, z - d * 0.5)
	_wall_z_gaps("Cafeteria east wall", x + w * 0.5, z - d * 0.5, z + d * 0.5, [Vector2(z - 5.0, 3.2)])
	_door_frame(Vector3(x + w * 0.5, 0, z - 5.0), 3.2, 2.9, 0.24, true, false)
	_wall_x("Cafeteria south wall", x - w * 0.5, x + w * 0.5, z + d * 0.5)
	# Short, broad connector from the cafeteria entrance to the west-north corridor.
	_box("Cafeteria connector floor", Vector3(4.0, 0.3, 3.2), Vector3(-46.0, -0.15, z - 5.0), floor_mat)
	_box("Cafeteria connector ceiling", Vector3(4.0, 0.3, 3.2), Vector3(-46.0, WALL_H, z - 5.0), ceiling_mat)
	_wall_x("Cafeteria connector north wall", -48.0, -44.1, z - 6.6)
	_wall_x("Cafeteria connector south wall", -48.0, -44.1, z - 3.4)
	for px in [-62.0, -57.0, -52.0]:
		_box("Cafeteria dining table", Vector3(3.0, 0.12, 1.35), Vector3(px, 0.78, z + 2.5), wood_mat)
		_box("Cafeteria table pedestal", Vector3(0.22, 0.68, 0.22), Vector3(px, 0.38, z + 2.5), dark_mat)
		for pz in [z + 1.4, z + 3.6]:
			_box("Cafeteria chair seat", Vector3(0.72, 0.15, 0.72), Vector3(px, 0.48, pz), upholstery_mat)
			_box("Cafeteria chair back", Vector3(0.72, 0.8, 0.12), Vector3(px, 0.9, pz + 0.3), upholstery_mat)
	_box("Cafeteria serving counter", Vector3(5.5, 1.0, 0.85), Vector3(-57.0, 0.5, z + 6.0), accent_mat)
	_box("Cafeteria counter top", Vector3(5.65, 0.10, 0.95), Vector3(-57.0, 1.05, z + 6.0), wood_mat)
	_box("Cafeteria ceiling light", Vector3(5.0, 0.12, 0.9), Vector3(x, 3.82, z), dark_mat, false)
	_box("Cafeteria diffuser", Vector3(4.5, 0.035, 0.65), Vector3(x, 3.74, z), light_mat, false)
	_light(Vector3(x, 3.3, z), 1.55, 12.0)
	_add_sign("STAFF CAFETERIA", Vector3(x, 3.05, z - d * 0.5 + 0.2), 0.14)

func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.22, 0.24)
	m.roughness = 0.18
	m.metallic = 0.45
	return m

func _build_archive() -> void:
	# The archive is beyond the massive door at the EAST END of the central corridor.
	var x := 60.0
	var z := MAIN_Z
	var w := 20.0
	var d := 22.0
	_room_floor_ceiling(Vector3(x, 0, z), w, d)
	_wall_z_gaps("Archive west wall", x - w * 0.5, z - d * 0.5, z + d * 0.5, [Vector2(z, 3.6)])
	_wall_z("Archive east wall", x + w * 0.5, z - d * 0.5, z + d * 0.5)
	_wall_x("Archive north wall", x - w * 0.5, x + w * 0.5, z - d * 0.5)
	_wall_x("Archive south wall", x - w * 0.5, x + w * 0.5, z + d * 0.5)
	# Opening through the west wall; massive frame sits at the corridor end.
	# The central corridor ends at x=48 and the archive begins at x=50.
	_box("Archive entrance floor link", Vector3(2.0, 0.3, 3.6), Vector3(49.0, -0.15, z), floor_mat)
	_door_frame(Vector3(50.0, 0, z), 3.6, 3.2, 0.38, true, false, true)
	# Long, quiet rows of tall archive shelving with clear walking aisles.
	for sx in [54.0, 59.0, 64.0, 68.0]:
		for sz in [-22.0, -14.0, -6.0]:
			_box("Archive shelving frame", Vector3(3.5, 3.2, 0.16), Vector3(sx, 1.6, sz), dark_mat)
			for level in [0.55, 1.25, 1.95, 2.65]:
				_box("Archive shelf", Vector3(3.35, 0.07, 0.72), Vector3(sx, level, sz), metal_mat)
				for k in range(5):
					var book_x: float = float(sx) - 1.35 + float(k) * 0.65
					_box("Archive document binder", Vector3(0.48, 0.48, 0.52), Vector3(book_x, level + 0.27, sz), _mat(Color(0.22 + 0.025 * float(k), 0.20, 0.16), 0.9))
	for lx in [54.0, 61.0, 68.0]:
		_light(Vector3(lx, 3.35, -14.0), 0.75, 7.0)
	_add_sign("CENTRAL RECORDS ARCHIVE", Vector3(60.0, 3.05, -24.0), 0.14)

func _build_south_corridor_and_security() -> void:
	# The south corridor runs straight south (+Z). The guard booth is on its LEFT
	# when walking south: the east (+X) side of the corridor.
	var x := -10.0
	var z_start := MAIN_Z + 2.1
	var z_end := 25.0
	var center_z := (z_start + z_end) * 0.5
	var length := z_end - z_start
	_box("South corridor floor", Vector3(4.2, 0.3, length), Vector3(x, -0.15, center_z), floor_mat)
	_box("South corridor ceiling", Vector3(4.2, 0.3, length), Vector3(x, WALL_H, center_z), ceiling_mat)
	_wall_z("South corridor west wall", x - 2.1, z_start, z_end)
	# East wall has a large observation window facing the security room.
	_wall_z_gaps("South corridor east wall", x + 2.1, z_start, 17.0, [Vector2(10.0, 5.0)])
	_wall_z("South corridor east wall lower section", x + 2.1, 17.0, z_end)
	for z in [0.0, 9.0, 18.0]:
		_light(Vector3(x, 3.35, z), 0.95, 7.0)
	# Security room sits beside the corridor, not in the corridor.
	var gx := -3.8
	var gz := 10.0
	var gw := 8.0
	var gd := 13.0
	_room_floor_ceiling(Vector3(gx, 0, gz), gw, gd)
	_wall_z("Security room east wall", gx + gw * 0.5, gz - gd * 0.5, gz + gd * 0.5)
	_wall_z_gaps("Security room west wall", gx - gw * 0.5, gz - gd * 0.5, gz + gd * 0.5, [Vector2(10.0, 5.0)])
	_wall_x("Security room north wall", gx - gw * 0.5, gx + gw * 0.5, gz - gd * 0.5)
	_wall_x("Security room south wall", gx - gw * 0.5, gx + gw * 0.5, gz + gd * 0.5)
	# Desk and monitors are behind the observation glass.
	_box("Security desk", Vector3(5.4, 0.16, 1.15), Vector3(gx, 0.92, gz + 1.0), wood_mat)
	_box("Security desk front", Vector3(5.4, 0.85, 0.16), Vector3(gx, 0.45, gz + 1.58), trim_mat)
	for sx in [-5.2, -3.8, -2.4]:
		_box("Security monitor housing", Vector3(1.15, 0.82, 0.12), Vector3(sx, 1.62, gz + 0.75), dark_mat)
		_box("Security monitor display", Vector3(1.0, 0.65, 0.025), Vector3(sx, 1.63, gz + 0.68), _emission(Color(0.12, 0.30, 0.25)), false)
	# Wide, low observation window in the wall facing the corridor.
	_box("Security observation window", Vector3(0.10, 1.25, 4.8), Vector3(-7.82, 2.25, 10.0), glass_mat, false)
	_box("Security window lower sill", Vector3(0.24, 0.18, 5.1), Vector3(-7.82, 1.55, 10.0), dark_mat)
	_box("Security window upper frame", Vector3(0.20, 0.16, 5.1), Vector3(-7.82, 2.95, 10.0), dark_mat)
	_light(Vector3(gx, 3.35, gz), 1.25, 9.0)
	_add_sign("SECURITY CONTROL", Vector3(gx, 3.05, gz - gd * 0.5 + 0.2), 0.11)
	# The checkpoint door is farther down the corridor, beyond the booth.
	_wall_x_gaps("Security checkpoint barrier", x - 2.1, x + 2.1, 21.0, [Vector2(x, 2.4)])
	_door_frame(Vector3(x, 0, 21.0), 2.4, 3.1, 0.32, false, true, true)
	_add_sign("AUTHORIZED ACCESS ONLY", Vector3(x, 3.05, 20.7), 0.09)
	# Short continuation beyond the checkpoint leads to the sealed zone transition.
	_box("Exit passage floor", Vector3(4.2, 0.3, 4.0), Vector3(x, -0.15, 23.0), floor_mat)
	_box("Exit passage ceiling", Vector3(4.2, 0.3, 4.0), Vector3(x, WALL_H, 23.0), ceiling_mat)

func _add_sign(text_value: String, pos: Vector3, size_value: float) -> void:
	var label := Label3D.new()
	label.text = text_value
	label.position = pos
	label.font_size = int(size_value * 100.0)
	label.pixel_size = 0.004
	label.modulate = Color(0.78, 0.83, 0.84)
	label.outline_size = 3
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(label)

func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.0, 0.0)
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
	camera.near = 0.05
	camera.far = 500.0
	player.add_child(camera)
	camera.set_cull_mask(0xFFFFFFFF)
	# Re-assert the active camera after the scene has completed its first frame.
	camera.make_current()
	call_deferred("_activate_game_camera")
	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0, 0, -0.12)
	flashlight.spot_range = 19.0
	flashlight.spot_angle = 34.0
	flashlight.light_energy = 2.1
	flashlight.light_color = Color(0.82, 0.9, 1.0)
	flashlight.shadow_enabled = true
	flashlight.visible = false
	camera.add_child(flashlight)

func _activate_game_camera() -> void:
	if not is_instance_valid(camera) or not camera.is_inside_tree():
		return
	camera.make_current()
	var active_camera := get_viewport().get_camera_3d()
	if active_camera != camera:
		push_error("SCP: The player camera did not become the active viewport camera.")
	else:
		print("SCP: Player camera is active. 3D viewport size: ", get_viewport().get_visible_rect().size)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Game HUD"
	add_child(layer)
	hud_status = Label.new()
	hud_status.position = Vector2(22, 18)
	hud_status.text = "SITE-■■  /  ADMINISTRATION WING"
	hud_status.add_theme_font_size_override("font_size", 17)
	hud_status.add_theme_color_override("font_color", Color(0.78, 0.86, 0.84))
	layer.add_child(hud_status)
	hud_hint = Label.new()
	hud_hint.anchor_left = 0.5
	hud_hint.anchor_top = 0.82
	hud_hint.anchor_right = 0.5
	hud_hint.anchor_bottom = 0.82
	hud_hint.offset_left = -300
	hud_hint.offset_right = 300
	hud_hint.add_theme_font_size_override("font_size", 17)
	hud_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_hint.add_theme_color_override("font_color", Color(0.92, 0.94, 0.91))
	layer.add_child(hud_hint)
	var stamina_back := ColorRect.new()
	stamina_back.anchor_top = 1.0
	stamina_back.anchor_bottom = 1.0
	stamina_back.position = Vector2(18, -62)
	stamina_back.size = Vector2(230, 44)
	stamina_back.color = Color(0.01, 0.02, 0.025, 0.72)
	stamina_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stamina_back)
	stamina_label = Label.new()
	stamina_label.anchor_top = 1.0
	stamina_label.anchor_bottom = 1.0
	stamina_label.position = Vector2(27, -54)
	stamina_label.text = "STAMINA  100%"
	stamina_label.add_theme_font_size_override("font_size", 13)
	stamina_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.83))
	layer.add_child(stamina_label)
	stamina_bar = ProgressBar.new()
	stamina_bar.anchor_top = 1.0
	stamina_bar.anchor_bottom = 1.0
	stamina_bar.position = Vector2(27, -28)
	stamina_bar.size = Vector2(205, 8)
	stamina_bar.min_value = 0
	stamina_bar.max_value = 100
	stamina_bar.value = 100
	stamina_bar.show_percentage = false
	layer.add_child(stamina_bar)
	flashlight_label = Label.new()
	flashlight_label.position = Vector2(22, 48)
	flashlight_label.text = "FLASHLIGHT  OFF"
	flashlight_label.add_theme_font_size_override("font_size", 13)
	flashlight_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.83))
	layer.add_child(flashlight_label)
	var reticle := ColorRect.new()
	reticle.anchor_left = 0.5
	reticle.anchor_top = 0.5
	reticle.anchor_right = 0.5
	reticle.anchor_bottom = 0.5
	reticle.offset_left = -2
	reticle.offset_top = -2
	reticle.offset_right = 2
	reticle.offset_bottom = 2
	reticle.color = Color.WHITE
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(reticle)

func _setup_pause_menu() -> void:
	var menu_script = load("res://Scripts/pause_menu.gd")
	if menu_script == null:
		return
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
	if Input.is_action_just_pressed("flashlight"):
		flashlight_on = not flashlight_on
		flashlight.visible = flashlight_on
		flashlight_label.text = "FLASHLIGHT  " + ("ON" if flashlight_on else "OFF")
	if Input.is_action_just_pressed("interact"):
		_interact()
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
	else:
		stamina = minf(100.0, stamina + 22.0 * delta)
	player.velocity.x = direction.x * (SPRINT_SPEED if sprinting else WALK_SPEED)
	player.velocity.z = direction.z * (SPRINT_SPEED if sprinting else WALK_SPEED)
	if player.is_on_floor():
		if Input.is_action_just_pressed("jump"):
			player.velocity.y = 4.5
	else:
		player.velocity.y -= 9.8 * delta
	player.move_and_slide()
	stamina_bar.value = stamina
	stamina_label.text = "STAMINA  %d%%" % int(stamina)
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			hud_hint.text = ""

func _interact() -> void:
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * 3.2
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_show_message("Здесь нечего использовать.")
		return
	var collider: Object = hit.get("collider")
	if collider is Node and collider is Node3D:
		var node := collider as Node3D
		if node.name.contains("Closed access door"):
			_show_message("ДОСТУП ЗАПРЕЩЁН  /  ТРЕБУЕТСЯ ПЕРСОНАЛЬНЫЙ ПРОПУСК")
			return
	_show_message("Дверь не реагирует на нажатие.")

func _show_message(value: String) -> void:
	hud_hint.text = value
	message_timer = 3.0
