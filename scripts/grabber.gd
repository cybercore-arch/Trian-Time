extends Node
# Рука: взять, носить, бросить

const THROW_SPEED := 25.0

var camera: Camera3D
var target: PhysicsBody3D
var distance := 4.0


func holding() -> bool:
	return is_instance_valid(target) and not target.is_queued_for_deletion()


func grab(body: Node) -> void:
	if not (body.is_in_group("props") or body.is_in_group("humans")):
		return
	target = body
	distance = clamp(camera.global_position.distance_to(_center()), 2.0, 20.0)
	if target.is_in_group("humans"):
		target.held = true


func scroll(step: float) -> void:
	distance = clamp(distance + step, 2.0, 20.0)


func release(throw := false) -> void:
	if holding():
		var forward := -camera.global_transform.basis.z
		if target.is_in_group("humans"):
			target.throw(forward * THROW_SPEED if throw else target.velocity.limit_length(12.0))
		elif throw and not target.freeze:
			target.linear_velocity = forward * THROW_SPEED
	target = null


func _center() -> Vector3:
	if target.is_in_group("humans"):
		return target.global_position + Vector3.UP * target.HEIGHT * target.s / 2.0
	return target.global_position


func _physics_process(_delta: float) -> void:
	if not holding():
		target = null
		return
	var goal := camera.global_position - camera.global_transform.basis.z * distance
	var pull := ((goal - _center()) * 12.0).limit_length(30.0)
	if target.is_in_group("humans"):
		target.velocity = pull
	elif target.freeze:     # лёд просто переносится
		target.global_position = target.global_position.lerp(goal, 0.25)
	else:
		target.sleeping = false
		target.linear_velocity = pull
		target.angular_velocity *= 0.9
