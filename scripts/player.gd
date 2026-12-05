extends CharacterBody3D
# Игрок: WASD, прыжок, двойной пробел - полёт

const WALK := 6.0
const RUN := 10.0
const FLY := 14.0
const JUMP := 7.0
const GRAVITY := 18.0
const DOUBLE_TAP := 0.3
const SENSITIVITY := 0.0025

var world: Node3D
var camera := Camera3D.new()
var flying := false
var last_jump := -10.0


func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	add_child(Shapes.collider(capsule, Vector3(0, 0.9, 0)))
	camera.position.y = 1.6
	camera.far = 400.0
	add_child(camera)
	camera.make_current()


func look(relative: Vector2) -> void:
	rotation.y -= relative.x * SENSITIVITY
	camera.rotation.x = clamp(camera.rotation.x - relative.y * SENSITIVITY, -1.55, 1.55)


func jump_pressed() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - last_jump < DOUBLE_TAP:
		flying = not flying
		velocity.y = 0.0
		last_jump = -10.0
		return
	last_jump = now
	if not flying and is_on_floor():
		velocity.y = JUMP


func _key(code: Key) -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_physical_key_pressed(code)


func _physics_process(delta: float) -> void:
	var input := Vector2(float(_key(KEY_D)) - float(_key(KEY_A)), float(_key(KEY_S)) - float(_key(KEY_W)))
	var dir := (basis * Vector3(input.x, 0, input.y)).normalized()
	var speed := FLY if flying else (RUN if _key(KEY_CTRL) else WALK)
	var swimming: bool = not flying and world.in_water(position + Vector3.UP * 0.8)
	if swimming:
		speed *= 0.5
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if flying:
		velocity.y = (float(_key(KEY_SPACE)) - float(_key(KEY_SHIFT))) * FLY * 0.7
	elif swimming:
		var target := 4.0 if _key(KEY_SPACE) else -1.5
		velocity.y = move_toward(velocity.y, target, 20.0 * delta)
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	# приземлился с зажатым Shift - полёт выключается
	if flying and is_on_floor() and _key(KEY_SHIFT):
		flying = false
	if position.y < -20.0:
		position = Vector3(0, 2, 0)
		velocity = Vector3.ZERO
