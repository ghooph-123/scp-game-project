@tool
extends Node3D

# Editable first-location blockout. North = -Z, south = +Z, west = -X, east = +X.
const H := 4.2
const T := 0.30
const HALL_W := 4.2
const MAIN_Z := -14.0
const MAIN_X_MIN := -48.0
const MAIN_X_MAX := 48.0

var wall_material: StandardMaterial3D
var floor_material: StandardMaterial3D

func _ready() -> void:
	if Engine.is_editor_hint() and get_child_count() == 0:
		_build()

func _build() -> void:
	wall_material = StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.48, 0.50, 0.49)
	wall_material.roughness = 0.9
	floor_material = StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.24, 0.26, 0.27)
	floor_material.roughness = 0.95

	_build_player_office()
	_build_central_corridor()
	_build_office_row()
	_build_north_corridors()
	_build_cafeteria()
	_build_archive()
	_build_south_corridor_and_security()

func _box(label: String, size: Vector3, pos: Vector3, is_floor := false) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = floor_material if is_floor else wall_material
	body.add_child(mesh_instance)
	mesh_instance.owner = self
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	collision.owner = self
	add_child(body)
	body.owner = self

func _floor(label: String, width: float, depth: float, center: Vector3) -> void:
	_box(label, Vector3(width, 0.30, depth), center + Vector3(0, -0.15, 0), true)

func _wall_x(label: String, x1: float, x2: float, z: float) -> void:
	if x2 - x1 > 0.05:
		_box(label, Vector3(x2 - x1, H, T), Vector3((x1 + x2) * 0.5, H * 0.5, z))

func _wall_z(label: String, x: float, z1: float, z2: float) -> void:
	if z2 - z1 > 0.05:
		_box(label, Vector3(T, H, z2 - z1), Vector3(x, H * 0.5, (z1 + z2) * 0.5))

func _wall_x_gaps(label: String, x1: float, x2: float, z: float, openings: Array[Vector2]) -> void:
	var sorted := openings.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var cursor := x1
	for opening in sorted:
		var left := opening.x - opening.y * 0.5
		var right := opening.x + opening.y * 0.5
		_wall_x(label, cursor, left, z)
		cursor = right
	_wall_x(label, cursor, x2, z)

func _wall_z_gaps(label: String, x: float, z1: float, z2: float, openings: Array[Vector2]) -> void:
	var sorted := openings.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var cursor := z1
	for opening in sorted:
		var near_end := opening.x - opening.y * 0.5
		var far_end := opening.x + opening.y * 0.5
		_wall_z(label, x, cursor, near_end)
		cursor = far_end
	_wall_z(label, x, cursor, z2)

func _build_player_office() -> void:
	_floor("Player office floor", 4.4, 4.8, Vector3(0, 0, 0))
	_wall_z("Office west wall", -2.2, -2.4, 2.4)
	_wall_z("Office east wall", 2.2, -2.4, 2.4)
	_wall_x("Office south wall", -2.2, 2.2, 2.4)
	_wall_x_gaps("Office north wall", -2.2, 2.2, -2.4, [Vector2(0, 1.6)])

func _build_central_corridor() -> void:
	_floor("Central corridor floor", MAIN_X_MAX - MAIN_X_MIN, HALL_W, Vector3(0, 0, MAIN_Z))
	_wall_z("Central corridor west end", MAIN_X_MIN, MAIN_Z - 2.1, MAIN_Z + 2.1)
	_wall_x_gaps("Central corridor north wall", MAIN_X_MIN, MAIN_X_MAX, MAIN_Z - 2.1, [Vector2(-42.0, 4.4), Vector2(15.0, 4.4)])
	_wall_x_gaps("Central corridor south wall", MAIN_X_MIN, MAIN_X_MAX, MAIN_Z + 2.1, [Vector2(-28.0, 4.4), Vector2(-10.0, 4.4), Vector2(0.0, 3.2), Vector2(8.0, 3.2), Vector2(15.0, 3.2), Vector2(22.0, 3.2)])
	_floor("Office connector floor", 3.2, 9.6, Vector3(0, 0, -7.2))
	_wall_z("Office connector west wall", -1.6, -12.0, -2.4)
	_wall_z("Office connector east wall", 1.6, -12.0, -2.4)

func _build_office_row() -> void:
	for x in [8.0, 15.0, 22.0]:
		var north := MAIN_Z + 2.1
		var south := north + 9.0
		var width := 5.2
		_floor("Private office floor", width, 9.0, Vector3(x, 0, (north + south) * 0.5))
		_wall_z("Private office west wall", x - width * 0.5, north, south)
		_wall_z("Private office east wall", x + width * 0.5, north, south)
		_wall_x("Private office south wall", x - width * 0.5, x + width * 0.5, south)
		_wall_x_gaps("Private office north wall", x - width * 0.5, x + width * 0.5, north, [Vector2(x, 3.2)])

func _build_north_corridors() -> void:
	_build_vertical_corridor("East north corridor", 15.0, MAIN_Z - 2.1, -44.0, 4.2, [])
	_build_vertical_corridor("West north corridor", -42.0, MAIN_Z - 2.1, -44.0, 4.2, [Vector2(-19.0, 3.2)])
	_floor("Northern connector floor", 61.2, 4.2, Vector3(-13.5, 0, -46.1))
	_wall_x_gaps("Northern connector north wall", -44.1, 17.1, -48.2, [Vector2(-42.0, 4.4), Vector2(15.0, 4.4)])
	_wall_x_gaps("Northern connector south wall", -44.1, 17.1, -44.0, [Vector2(-42.0, 4.4), Vector2(15.0, 4.4)])

func _build_vertical_corridor(label: String, x: float, z_start: float, z_end: float, width: float, west_openings: Array[Vector2]) -> void:
	var near_z := minf(z_start, z_end)
	var far_z := maxf(z_start, z_end)
	_floor(label + " floor", width, far_z - near_z, Vector3(x, 0, (near_z + far_z) * 0.5))
	_wall_z_gaps(label + " west wall", x - width * 0.5, near_z, far_z, west_openings)
	_wall_z(label + " east wall", x + width * 0.5, near_z, far_z)

func _build_cafeteria() -> void:
	var x := -57.0
	var z := MAIN_Z
	var w := 18.0
	var d := 16.0
	_floor("Cafeteria floor", w, d, Vector3(x, 0, z))
	_wall_z("Cafeteria west wall", x - w * 0.5, z - d * 0.5, z + d * 0.5)
	_wall_x("Cafeteria north wall", x - w * 0.5, x + w * 0.5, z - d * 0.5)
	_wall_z_gaps("Cafeteria east wall", x + w * 0.5, z - d * 0.5, z + d * 0.5, [Vector2(z - 5.0, 3.2)])
	_wall_x("Cafeteria south wall", x - w * 0.5, x + w * 0.5, z + d * 0.5)
	_floor("Cafeteria connector floor", 4.0, 3.2, Vector3(-46.0, 0, z - 5.0))
	_wall_x("Cafeteria connector north wall", -48.0, -44.1, z - 6.6)
	_wall_x("Cafeteria connector south wall", -48.0, -44.1, z - 3.4)

func _build_archive() -> void:
	var x := 60.0
	var z := MAIN_Z
	var w := 20.0
	var d := 22.0
	_floor("Archive floor", w, d, Vector3(x, 0, z))
	_wall_z_gaps("Archive west wall", x - w * 0.5, z - d * 0.5, z + d * 0.5, [Vector2(z, 3.6)])
	_wall_z("Archive east wall", x + w * 0.5, z - d * 0.5, z + d * 0.5)
	_wall_x("Archive north wall", x - w * 0.5, x + w * 0.5, z - d * 0.5)
	_wall_x("Archive south wall", x - w * 0.5, x + w * 0.5, z + d * 0.5)
	_floor("Archive entrance link floor", 2.0, 3.6, Vector3(49.0, 0, z))

func _build_south_corridor_and_security() -> void:
	var x := -10.0
	var z_start := MAIN_Z + 2.1
	var z_end := 25.0
	var center_z := (z_start + z_end) * 0.5
	_floor("South corridor floor", 4.2, z_end - z_start, Vector3(x, 0, center_z))
	_wall_z("South corridor west wall", x - 2.1, z_start, z_end)
	_wall_z_gaps("South corridor east wall", x + 2.1, z_start, 17.0, [Vector2(10.0, 5.0)])
	_wall_z("South corridor east wall lower", x + 2.1, 17.0, z_end)
	var gx := -3.8
	var gz := 10.0
	var gw := 8.0
	var gd := 13.0
	_floor("Security room floor", gw, gd, Vector3(gx, 0, gz))
	_wall_z("Security room east wall", gx + gw * 0.5, gz - gd * 0.5, gz + gd * 0.5)
	_wall_z_gaps("Security room west wall", gx - gw * 0.5, gz - gd * 0.5, gz + gd * 0.5, [Vector2(10.0, 5.0)])
	_wall_x("Security room north wall", gx - gw * 0.5, gx + gw * 0.5, gz - gd * 0.5)
	_wall_x("Security room south wall", gx - gw * 0.5, gx + gw * 0.5, gz + gd * 0.5)
	_wall_x_gaps("Security checkpoint barrier", x - 2.1, x + 2.1, 21.0, [Vector2(x, 2.4)])
	_floor("Exit passage floor", 4.2, 4.0, Vector3(x, 0, 23.0))
