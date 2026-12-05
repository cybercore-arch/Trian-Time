class_name Shapes
# Общие помощники для простой графики


static func material(color: Color, unshaded := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


static func mesh(m: PrimitiveMesh, color: Color, pos := Vector3.ZERO, unshaded := false) -> MeshInstance3D:
	m.material = material(color, unshaded)
	var inst := MeshInstance3D.new()
	inst.mesh = m
	inst.position = pos
	return inst


static func box(size: Vector3, color: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh(m, color, pos)


static func sphere(radius: float, color: Color, pos := Vector3.ZERO, unshaded := false) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 16
	m.rings = 8
	return mesh(m, color, pos, unshaded)


static func cylinder(top: float, bottom: float, height: float, color: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 10
	return mesh(m, color, pos)


static func collider(shape: Shape3D, pos := Vector3.ZERO) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = shape
	c.position = pos
	return c
