extends RefCounted
# Общий ум: один на все части одного человечка

var parts: Array = []
var direction := Vector3.ZERO
var think := 0.0
var qork := 0.0
var frozen := 0.0
var night_owl := randf() < 0.5
var color := Color.from_hsv(randf(), 0.45, 0.95)
var last_frame := -1


# вызывается каждой частью, но думает только один раз за кадр
func update(delta: float) -> void:
	var frame := Engine.get_physics_frames()
	if frame == last_frame:
		return
	last_frame = frame
	frozen = max(frozen - delta, 0.0)
	qork = max(qork - delta, 0.0)
	think -= delta
	if think <= 0.0:
		think = randf_range(1.0, 4.0)
		var a := randf() * TAU
		direction = Vector3(cos(a), 0, sin(a)) if randf() < 0.75 else Vector3.ZERO


func center() -> Vector3:
	var sum := Vector3.ZERO
	for part in parts:
		sum += part.position
	return sum / max(parts.size(), 1)
