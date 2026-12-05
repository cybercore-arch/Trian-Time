extends RigidBody3D
# Кубик или шар, на который действуют жар, холод и Pord

var kind := "cube"
var size := Vector3.ONE
var color := Color.WHITE
var melt := 0          # сколько раз плавили


static func create(p_kind: String, p_size: Vector3, p_color: Color) -> RigidBody3D:
	var prop = load("res://scripts/prop.gd").new()
	prop.kind = p_kind
	prop.size = p_size
	prop.color = p_color
	return prop


func _ready() -> void:
	add_to_group("props")
	_rebuild()


func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if kind == "ball":
		var s := SphereShape3D.new()
		s.radius = size.x / 2.0
		add_child(Shapes.sphere(size.x / 2.0, color))
		add_child(Shapes.collider(s))
	else:
		var b := BoxShape3D.new()
		b.size = size
		add_child(Shapes.box(size, color))
		add_child(Shapes.collider(b))
	mass = max(size.x * size.y * size.z, 0.05)


func heat() -> void:
	if freeze:          # сначала оттаивает
		freeze = false
		color = color.darkened(0.2)
	elif melt < 3:      # растекается в лужу
		melt += 1
		kind = "cube"
		size = Vector3(size.x * 1.3, size.y * 0.55, size.z * 1.3)
		color = color.lerp(Color(1.0, 0.35, 0.1), 0.35)
	else:
		queue_free()
		return
	sleeping = false
	_rebuild()


func cold() -> void:
	if freeze:
		return
	freeze = true
	color = color.lerp(Color(0.75, 0.9, 1.0), 0.7)
	_rebuild()
