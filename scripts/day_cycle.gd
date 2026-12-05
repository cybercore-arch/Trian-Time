extends Node3D
# Сутки из 36 часов: День 8:00-19:59, Ночь 20:00-31:59, Триан 32:00-7:59

const DAY_LENGTH := 36.0
const SECONDS_PER_HOUR := 10.0
const NAMES := {"day": "День", "night": "Ночь", "trian": "Триан"}
const STARTS := {"day": 8.0, "night": 20.0, "trian": 32.0}
const SKY := {"day": Color(0.45, 0.7, 1.0), "night": Color(0.03, 0.04, 0.12), "trian": Color(0.3, 0.65, 0.45)}
const LIGHT := {"day": Color(1.0, 0.95, 0.85), "night": Color(0.3, 0.38, 0.65), "trian": Color(0.5, 1.0, 0.6)}
const ENERGY := {"day": 1.0, "night": 0.25, "trian": 0.65}

var hour := 12.0
var speed := 1.0
var env := Environment.new()
var light := DirectionalLight3D.new()
var bodies := {}


func _ready() -> void:
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.45
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	light.shadow_enabled = true
	add_child(light)
	bodies["day"] = Shapes.sphere(5.0, Color(1.0, 0.85, 0.35), Vector3.ZERO, true)
	bodies["night"] = Shapes.sphere(3.5, Color(0.9, 0.93, 1.0), Vector3.ZERO, true)
	bodies["trian"] = _make_trian()
	for body in bodies.values():
		# светила не должны отбрасывать тени на землю
		for part in [body] + body.get_children():
			if part is GeometryInstance3D:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(body)
	_apply(1.0)


func phase() -> String:
	if hour >= 8.0 and hour < 20.0:
		return "day"
	if hour >= 20.0 and hour < 32.0:
		return "night"
	return "trian"


func set_phase(p: String) -> void:
	hour = STARTS[p] + 2.0
	hour = fposmod(hour, DAY_LENGTH)
	_apply(1.0)


func clock_text() -> String:
	return "%s  %d:%02d" % [NAMES[phase()], int(hour), int(fmod(hour, 1.0) * 60.0)]


func _process(delta: float) -> void:
	hour = fposmod(hour + delta * speed / SECONDS_PER_HOUR, DAY_LENGTH)
	_apply(min(delta * 1.5, 1.0))


func _apply(t: float) -> void:
	var p := phase()
	env.background_color = env.background_color.lerp(SKY[p], t)
	env.ambient_light_color = env.ambient_light_color.lerp(SKY[p].lerp(Color.WHITE, 0.5), t)
	light.light_color = light.light_color.lerp(LIGHT[p], t)
	light.light_energy = lerp(light.light_energy, float(ENERGY[p]), t)
	# светило проходит по небу за 12 часов своей части суток
	var progress := fposmod(hour - STARTS[p], DAY_LENGTH) / 12.0
	var angle: float = lerp(0.15, PI - 0.15, progress)
	var dir := Vector3(cos(angle), sin(angle) * 0.8 + 0.15, -0.7).normalized()
	light.look_at_from_position(dir, Vector3.ZERO)
	for key in bodies:
		bodies[key].visible = key == p
		bodies[key].position = dir * 90.0
	bodies["trian"].look_at(Vector3.ZERO)


# Большой зелёный треугольник и три маленьких вокруг
func _make_trian() -> Node3D:
	var root := Node3D.new()
	var parts := [[Vector3.ZERO, 7.0, 0.0], [Vector3(2, 8, 0), 2.0, 0.4],
			[Vector3(-8, -2, 0), 2.0, 1.6], [Vector3(7, -6, 0), 2.2, -0.7]]
	for part in parts:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 3:
			var a: float = part[2] + i * TAU / 3.0
			st.add_vertex(Vector3(cos(a), sin(a), 0) * part[1])
		var mat := Shapes.material(Color(0.5, 1.0, 0.5), true)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		st.set_material(mat)
		var inst := MeshInstance3D.new()
		inst.mesh = st.commit()
		inst.position = part[0]
		root.add_child(inst)
	return root
