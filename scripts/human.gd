extends CharacterBody3D
# Простой "ИИ" человечек: гуляет, спит ночью, в Триан кто-то qorking

var cycle: Node3D
var world: Node3D
var direction := Vector3.ZERO
var think := 0.0
var qork := 0.0
var frozen := 0.0
var night_owl := randf() < 0.5
var body := Node3D.new()
var label := Label3D.new()


func _ready() -> void:
	add_to_group("humans")
	var skin := Color(0.95, 0.95, 0.9)
	body.add_child(Shapes.sphere(0.3, skin, Vector3(0, 1.55, 0)))
	body.add_child(Shapes.box(Vector3(0.12, 0.7, 0.12), Color.BLACK, Vector3(0, 0.95, 0)))
	body.add_child(Shapes.box(Vector3(0.8, 0.09, 0.09), Color.BLACK, Vector3(0, 1.05, 0)))
	for side in [-0.18, 0.18]:
		body.add_child(Shapes.box(Vector3(0.1, 0.65, 0.1), Color.BLACK, Vector3(side, 0.32, 0)))
		body.add_child(Shapes.sphere(0.05, Color.BLACK, Vector3(side * 0.6, 1.6, -0.27)))
	add_child(body)
	label.position.y = 2.2
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	label.pixel_size = 0.006
	label.outline_size = 16
	add_child(label)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	add_child(Shapes.collider(capsule, Vector3(0, 0.9, 0)))


func state() -> String:
	if frozen > 0.0:
		return "frozen"
	if qork > 0.0:
		return "qorking"
	match cycle.phase():
		"night":
			return "sleep"
		"trian":
			return "walk" if night_owl else "sleep"
	return "walk"


func _physics_process(delta: float) -> void:
	frozen = max(frozen - delta, 0.0)
	qork = max(qork - delta, 0.0)
	think -= delta
	if think <= 0.0:
		think = randf_range(1.0, 4.0)
		var a := randf() * TAU
		direction = Vector3(cos(a), 0, sin(a)) if randf() < 0.75 else Vector3.ZERO
	var s := state()
	var move := direction * 1.8
	body.rotation = Vector3(0, body.rotation.y, 0)
	body.position = Vector3.ZERO
	label.text = ""
	match s:
		"sleep":
			move = Vector3.ZERO
			body.rotation.x = PI / 2.0
			body.position = Vector3(0, 0.3, -0.8)
			label.text = "zzz"
		"frozen":
			move = Vector3.ZERO
			label.text = "брр"
		"qorking":
			move = direction * 4.0
			body.rotation.y += delta * 12.0
			body.rotation.z = sin(Time.get_ticks_msec() * 0.012) * 0.6
			label.text = "qork!"
		"walk":
			if move != Vector3.ZERO:
				body.rotation.y = atan2(-move.x, -move.z)
	# не заходит глубоко в озёра
	var ahead := position + move.normalized() * 1.5
	if move != Vector3.ZERO and world.height_at(ahead.x, ahead.z) < -0.8 and world.height_at(ahead.x, ahead.z) < position.y:
		direction = -direction
		move = -move
	velocity.x = move.x
	velocity.z = move.z
	velocity.y -= 18.0 * delta
	move_and_slide()
	if position.y < -20.0:
		queue_free()
