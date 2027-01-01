class_name DevMenu
extends PanelContainer
## F1 dev menu: live sliders and toggles for the numbers in Config, plus test buttons.

signal action(name: String)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -470
	offset_right = -10
	offset_top = 10
	offset_bottom = -10
	visible = false
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	var title := Label.new()
	title.text = "DEV MENU (F1 to close)"
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)

	for spec in Config.DEV_TOGGLES:
		var cb := CheckBox.new()
		cb.text = str(spec[1])
		cb.button_pressed = bool(Config.get(str(spec[0])))
		var key: String = str(spec[0])
		cb.focus_mode = Control.FOCUS_NONE
		cb.toggled.connect(func(on: bool) -> void: Config.set(key, on))
		box.add_child(cb)

	for spec in Config.DEV_SLIDERS:
		_add_slider(box, str(spec[0]), str(spec[1]), float(spec[2]), float(spec[3]), float(spec[4]))

	box.add_child(HSeparator.new())
	for b in [["give_hide", "Add 1 hide to the tribe"], ["fill_sleep", "Fill my sleep"], ["zero_sleep", "Set my sleep to 0"],
			["heal", "Heal me"], ["toggle_camera", "Toggle camera (V)"], ["end_stage", "Finish this day now (counts hides so far)"]]:
		var btn := Button.new()
		btn.text = str(b[1])
		var act: String = str(b[0])
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void: action.emit(act))
		box.add_child(btn)


func _add_slider(box: VBoxContainer, key: String, label_text: String, lo: float, hi: float, step: float) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(210, 0)
	l.add_theme_font_size_override("font_size", 13)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(150, 0)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	s.value = float(Config.get(key))
	row.add_child(s)
	var v := Label.new()
	v.custom_minimum_size = Vector2(52, 0)
	v.text = _fmt(s.value, step)
	row.add_child(v)
	var is_int: bool = typeof(Config.get(key)) == TYPE_INT
	s.value_changed.connect(func(val: float) -> void:
		if is_int:
			Config.set(key, int(round(val)))
		else:
			Config.set(key, val)
		v.text = _fmt(val, step))


func _fmt(val: float, step: float) -> String:
	if step >= 1.0:
		return str(int(round(val)))
	if step >= 0.1:
		return "%.1f" % val
	return "%.3f" % val
