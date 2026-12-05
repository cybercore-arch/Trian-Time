extends CanvasLayer
# HUD и меню спавна/инструментов на Q

signal picked(item: String)
signal slot_clicked(item: String)
signal time_picked(phase: String)
signal speed_picked(speed: float)
signal clear_pressed

const SPAWN := [["cube", "Кубик"], ["ball", "Шар"], ["human", "Человечек"], ["tree", "Дерево"]]
const TOOLS := [["hand", "Рука"], ["heat", "Жар"], ["cold", "Холод"], ["pord", "Pord"], ["delete", "Удалить"]]
const HOTBAR := [["hand", "Рука"], ["cube", "Кубик"], ["ball", "Шар"], ["human", "Человечек"],
		["tree", "Дерево"], ["heat", "Жар"], ["cold", "Холод"], ["pord", "Pord"], ["delete", "Удалить"]]
const HELP := "WASD - ходить   Пробел x2 - полёт (Shift - вниз)   Ctrl - бег\n1-9 / колесо - выбор   Q - меню   ЛКМ - применить   ПКМ - удалить / бросить из руки"

var panel := PanelContainer.new()
var info := Label.new()
var names := {}
var slots := {}


func _ready() -> void:
	info.position = Vector2(16, 12)
	info.add_theme_constant_override("outline_size", 6)
	info.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(info)
	var cross := Label.new()
	cross.text = "+"
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(cross)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	margin.add_child(list)
	panel.add_child(margin)
	center.add_child(panel)
	panel.visible = false

	_section(list, "Спавн", SPAWN, func(id): picked.emit(id))
	_section(list, "Инструменты", TOOLS, func(id): picked.emit(id))
	_section(list, "Время", [["day", "День"], ["night", "Ночь"], ["trian", "Триан"]], func(id): time_picked.emit(id))
	_section(list, "Скорость времени", [[0.0, "Стоп"], [1.0, "x1"], [10.0, "x10"]], func(v): speed_picked.emit(v))
	_section(list, "Мир", [["clear", "Убрать всё созданное"]], func(_id): clear_pressed.emit())
	for pair in SPAWN + TOOLS:
		names[pair[0]] = pair[1]
	_make_hotbar()


func _make_hotbar() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 12)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(bar)
	for i in HOTBAR.size():
		var button := Button.new()
		button.text = "%d\n%s" % [i + 1, HOTBAR[i][1]]
		button.custom_minimum_size = Vector2(112, 60)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func(): slot_clicked.emit(HOTBAR[i][0]))
		bar.add_child(button)
		slots[HOTBAR[i][0]] = button


func _section(parent: Control, title: String, items: Array, action: Callable) -> void:
	var label := Label.new()
	label.text = title
	parent.add_child(label)
	var row := HBoxContainer.new()
	parent.add_child(row)
	for item in items:
		var button := Button.new()
		button.text = item[1]
		button.custom_minimum_size = Vector2(130, 44)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(action.bind(item[0]))
		row.add_child(button)


func show_info(clock: String, item: String, flying: bool) -> void:
	for id in slots:
		slots[id].modulate = Color(0.5, 1.0, 0.5) if id == item else Color.WHITE
	info.text = "%s%s\nВ руке: %s\n%s" % [clock, "   [полёт]" if flying else "", names[item], HELP]
