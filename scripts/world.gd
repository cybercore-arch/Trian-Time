extends Node3D
# Карта: земля с впадинами, озёра и деревья

const HALF := 60            # половина размера карты
const WATER_LEVEL := -0.6
# x, z, радиус
const LAKES := [Vector3(-18, -14, 11), Vector3(22, 8, 9), Vector3(-6, 28, 7), Vector3(30, -32, 13)]
const TREES := 140

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 36
	_make_ground()
	_make_water()
	_make_borders()
	_plant_trees()


func height_at(x: float, z: float) -> float:
	var h := 0.0
	for lake in LAKES:
		var d: float = Vector2(x - lake.x, z - lake.y).length() / lake.z
		if d < 1.0:
			h = min(h, -3.5 * (1.0 - d * d))
	return h


func in_water(pos: Vector3) -> bool:
	return pos.y < WATER_LEVEL and height_at(pos.x, pos.z) < WATER_LEVEL


func _make_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-HALF, HALF):
		for z in range(-HALF, HALF):
			for p in [Vector2(x, z), Vector2(x + 1, z), Vector2(x, z + 1),
					Vector2(x + 1, z), Vector2(x + 1, z + 1), Vector2(x, z + 1)]:
				var h := height_at(p.x, p.y)
				var color := Color(0.36, 0.66, 0.3)
				if h < -0.2:
					color = Color(0.82, 0.74, 0.5)
				st.set_color(color)
				st.add_vertex(Vector3(p.x, h, p.y))
	st.generate_normals()
	var ground := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	var inst := MeshInstance3D.new()
	inst.mesh = ground
	inst.material_override = mat
	var body := StaticBody3D.new()
	body.add_child(inst)
	body.add_child(Shapes.collider(ground.create_trimesh_shape()))
	add_child(body)


func _make_water() -> void:
	for lake in LAKES:
		# радиус, на котором дно пересекает уровень воды
		var r: float = lake.z * sqrt(1.0 + WATER_LEVEL / 3.5) + 0.4
		add_child(Shapes.cylinder(r, r, 0.05, Color(0.2, 0.55, 0.95, 0.6), Vector3(lake.x, WATER_LEVEL, lake.y)))


func _make_borders() -> void:
	for side in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(1, 200, HALF * 2) if side.x != 0 else Vector3(HALF * 2, 200, 1)
		var body := StaticBody3D.new()
		body.add_child(Shapes.collider(shape))
		body.position = side * (HALF + 0.5)
		add_child(body)


func _plant_trees() -> void:
	var planted := 0
	while planted < TREES:
		var x := rng.randf_range(-HALF + 2, HALF - 2)
		var z := rng.randf_range(-HALF + 2, HALF - 2)
		if Vector2(x, z).length() < 8.0 or height_at(x, z) < 0.0:
			continue
		add_tree(Vector3(x, 0, z), rng.randf_range(0.8, 1.4))
		planted += 1


func add_tree(pos: Vector3, s: float) -> void:
	var tree := StaticBody3D.new()
	tree.add_child(Shapes.cylinder(0.2 * s, 0.3 * s, 2.0 * s, Color(0.45, 0.3, 0.18), Vector3(0, s, 0)))
	var leaves := Color(0.18, rng.randf_range(0.45, 0.6), 0.2)
	tree.add_child(Shapes.sphere(1.2 * s, leaves, Vector3(0, 2.6 * s, 0)))
	tree.add_child(Shapes.sphere(0.8 * s, leaves.lightened(0.15), Vector3(0.5 * s, 3.3 * s, 0)))
	var shape := CylinderShape3D.new()
	shape.radius = 0.3 * s
	shape.height = 2.0 * s
	tree.add_child(Shapes.collider(shape, Vector3(0, s, 0)))
	tree.position = pos
	tree.set_meta("size", s)
	tree.add_to_group("trees")
	add_child(tree)
