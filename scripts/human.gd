extends CharacterBody3D
# Человечек-капсула. Может быть целым или частью после Pord

const Mind := preload("res://scripts/mind.gd")
const RADIUS := 0.4
const HEIGHT := 1.4

var cycle: Node3D
var world: Node3D
var mind: Mind
var s := 1.0               # размер части
var held := false
var thrown := false
var body: MeshInstance3D
var label := Label3D.new()


func _ready() -> void:
	add_to_group("humans")
	if mind == null:
		mind = Mind.new()
	mind.parts.append(self)
	var m := CapsuleMesh.new()
	m.radius = RADIUS * s
	m.height = HEIGHT * s
	body = Shapes.mesh(m, mind.color, Vector3(0, HEIGHT * s / 2.0, 0))
	add_child(body)
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS * s
	capsule.height = HEIGHT * s
	add_child(Shapes.collider(capsule, Vector3(0, HEIGHT * s / 2.0, 0)))
	label.position.y = HEIGHT * s + 0.3
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	label.pixel_size = 0.006
	label.outline_size = 16
	add_child(label)


func _exit_tree() -> void:
	mind.parts.erase(self)


func state() -> String:
	if mind.frozen > 0.0:
		return "frozen"
	if mind.qork > 0.0:
		return "qorking"
	match cycle.phase():
		"night":
			return "sleep"
		"trian":
			return "walk" if mind.night_owl else "sleep"
	return "walk"


func throw(v: Vector3) -> void:
	held = false
	thrown = true
	velocity = v


func _physics_process(delta: float) -> void:
	mind.update(delta)
	var now := state()
	var move := mind.direction * 1.8
	body.rotation = Vector3.ZERO
	body.position = Vector3(0, HEIGHT * s / 2.0, 0)
	label.text = ""
	match now:
		"sleep":
			move = Vector3.ZERO
			body.rotation.x = PI / 2.0
			body.position.y = RADIUS * s
			label.text = "zzz"
		"frozen":
			move = Vector3.ZERO
			label.text = "брр"
		"qorking":
			move = mind.direction * 4.0
			body.rotation.z = sin(Time.get_ticks_msec() * 0.012) * 0.7
			body.rotation.x = cos(Time.get_ticks_msec() * 0.012) * 0.7
			label.text = "qork!"
	if mind.parts[0] != self:   # одна подпись на один ум
		label.text = ""
	if held:               # скорость задаёт рука игрока
		move_and_slide()
		return
	# части одного ума держатся рядом друг с другом
	if mind.parts.size() > 1 and (now == "walk" or now == "qorking"):
		var to_center := mind.center() - position
		to_center.y = 0.0
		if to_center.length() > 2.0:
			move += to_center.normalized() * 1.5
	# не заходит глубоко в озёра
	if move != Vector3.ZERO:
		var ahead := position + move.normalized() * 1.5
		var h: float = world.height_at(ahead.x, ahead.z)
		if h < -0.8 and h < position.y:
			mind.direction = -mind.direction
			move = -move
	if not thrown:
		velocity.x = move.x
		velocity.z = move.z
	velocity.y -= 18.0 * delta
	move_and_slide()
	if thrown and is_on_floor():
		thrown = false
	if position.y < -20.0:
		queue_free()
