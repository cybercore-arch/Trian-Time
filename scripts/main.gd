extends Node3D

const World := preload("res://scripts/world.gd")
const DayCycle := preload("res://scripts/day_cycle.gd")
const Player := preload("res://scripts/player.gd")
const Prop := preload("res://scripts/prop.gd")
const Human := preload("res://scripts/human.gd")
const Menu := preload("res://scripts/menu.gd")
const Grabber := preload("res://scripts/grabber.gd")

const MAX_PROPS := 400
const MIN_SIZE := 0.2
const MAX_HUMANS := 120
const MIN_HUMAN := 0.25
const REACH := 80.0

var world := World.new()
var cycle := DayCycle.new()
var player := Player.new()
var menu := Menu.new()
var grabber := Grabber.new()
var item := "hand"


func _ready() -> void:
	add_child(world)
	add_child(cycle)
	player.world = world
	player.position = Vector3(0, 1, 6)
	add_child(player)
	grabber.camera = player.camera
	add_child(grabber)
	add_child(menu)
	menu.picked.connect(_on_picked)
	menu.slot_clicked.connect(func(id): item = id)
	menu.time_picked.connect(cycle.set_phase)
	menu.speed_picked.connect(func(v): cycle.speed = v)
	menu.clear_pressed.connect(clear_spawned)
	for i in 5:
		spawn("human", Vector3(i * 2.0 - 4.0, 0.5, -4))
	_set_menu(false)


func _process(_delta: float) -> void:
	menu.show_info(cycle.clock_text(), item, player.flying)


func _set_menu(open: bool) -> void:
	grabber.release()
	menu.panel.visible = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED


func _on_picked(id: String) -> void:
	item = id
	_set_menu(false)


func _unhandled_input(event: InputEvent) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		player.look(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q:
				_set_menu(not menu.panel.visible)
			KEY_ESCAPE:
				grabber.release()
				menu.panel.visible = false
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_SPACE:
				if captured:
					player.jump_pressed()
			_:
				var slot: int = event.physical_keycode - KEY_1
				if slot >= 0 and slot < Menu.HOTBAR.size():
					grabber.release()
					item = Menu.HOTBAR[slot][0]
	elif event is InputEventMouseButton:
		_mouse(event, captured)


func _mouse(event: InputEventMouseButton, captured: bool) -> void:
	if not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			grabber.release()
		return
	if menu.panel.visible:
		return
	if not captured:
		_set_menu(false)
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			use(item)
		MOUSE_BUTTON_RIGHT:
			if grabber.holding():
				grabber.release(true)
			else:
				use("delete")
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
			if grabber.holding():
				grabber.scroll(step)
			else:
				var ids: Array = Menu.HOTBAR.map(func(pair): return pair[0])
				item = ids[posmod(ids.find(item) - step, ids.size())]


func _raycast() -> Dictionary:
	var from := player.camera.global_position
	var to := from - player.camera.global_transform.basis.z * REACH
	var query := PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)


func use(id: String) -> void:
	var hit := _raycast()
	if hit.is_empty():
		return
	var target: Node = hit.collider
	match id:
		"hand":
			grabber.grab(target)
		"cube", "ball", "human":
			spawn(id, hit.position + hit.normal * 0.7)
		"tree":
			if target.get_parent() == world and not target.is_in_group("trees"):
				world.add_tree(hit.position, randf_range(0.8, 1.4))
				world.get_child(-1).add_to_group("spawned")
		"delete":
			if target.is_in_group("props") or target.is_in_group("humans") or target.is_in_group("trees"):
				target.queue_free()
		"heat":
			if target.is_in_group("props"):
				target.heat()
			elif target.is_in_group("humans"):
				target.mind.frozen = 0.0
		"cold":
			if target.is_in_group("props"):
				target.cold()
			elif target.is_in_group("humans"):
				target.mind.frozen = 8.0
		"pord":
			pord(target)


func spawn(id: String, pos: Vector3) -> Node3D:
	var node: Node3D
	if id == "human":
		if get_tree().get_nodes_in_group("humans").size() >= MAX_HUMANS:
			return null
		node = Human.new()
		node.cycle = cycle
		node.world = world
	else:
		if get_tree().get_nodes_in_group("props").size() >= MAX_PROPS:
			return null
		node = Prop.create(id, Vector3.ONE, Color.from_hsv(randf(), 0.7, 0.95))
	node.position = pos
	node.add_to_group("spawned")
	add_child(node)
	return node


# Pord: всё фрактализуется, а части человечка думают одним умом
func pord(target: Node) -> void:
	if target.is_in_group("humans"):
		_split_human(target)
	elif target.is_in_group("props"):
		var half: Vector3 = target.size / 2.0
		var count := get_tree().get_nodes_in_group("props").size()
		if max(half.x, half.z) < MIN_SIZE or count + 7 > MAX_PROPS:
			return
		_split(target.global_transform, target.kind, half, target.color.lerp(Color(0.1, 1.0, 0.4), 0.5))
		_remove(target)
	elif target.is_in_group("trees"):
		var s: float = target.get_meta("size")
		if get_tree().get_nodes_in_group("props").size() + 8 > MAX_PROPS:
			return
		var origin: Transform3D = target.global_transform.translated(Vector3(0, 2.5 * s, 0))
		_split(origin, "cube", Vector3.ONE * 0.8 * s, Color(0.2, 0.9, 0.4))
		_remove(target)


func _split_human(human: Node3D) -> void:
	human.mind.qork = 4.0
	var half: float = human.s * 0.6
	if half < MIN_HUMAN or get_tree().get_nodes_in_group("humans").size() + 3 > MAX_HUMANS:
		return
	for x in [-1, 1]:
		for z in [-1, 1]:
			var part := Human.new()
			part.cycle = cycle
			part.world = world
			part.mind = human.mind
			part.s = half
			part.position = human.position + Vector3(x, 0.3, z) * half * 0.5
			part.add_to_group("spawned")
			add_child(part)
	_remove(human)


func _split(origin: Transform3D, kind: String, half: Vector3, color: Color) -> void:
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				var piece := Prop.create(kind, half, color)
				piece.transform = Transform3D(origin.basis, origin * (Vector3(x, y, z) * (half / 2.0 + Vector3.ONE * 0.02)))
				piece.add_to_group("spawned")
				add_child(piece)


func _remove(node: Node) -> void:
	for group in node.get_groups():
		node.remove_from_group(group)
	node.queue_free()


func clear_spawned() -> void:
	get_tree().call_group("spawned", "queue_free")
