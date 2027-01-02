extends Node
## Game flow: pick a caveman -> play a day -> results (aging, births) -> next day ... -> win or lose.

var world: World = null
var ui: CanvasLayer
var hud: Hud
var dev_menu: DevMenu
var screen: Control = null   # select / results / win / lose overlay
var _last_report: Dictionary = {}


func _ready() -> void:
	randomize()
	get_window().title = "Tribe Survival %s" % Config.VERSION
	_setup_input()
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	hud = Hud.new()
	hud.visible = false
	ui.add_child(hud)
	dev_menu = DevMenu.new()
	dev_menu.action.connect(_on_dev_action)
	ui.add_child(dev_menu)
	Game.new_game()
	_show_select("A new tribe. Choose who leads the hunt.")
	if "--autotest" in OS.get_cmdline_user_args():
		var tester: Node = load("res://tests/autotest.gd").new()
		tester.set("main", self)
		add_child(tester)
	if "--returnspeed" in OS.get_cmdline_user_args():
		var rsp: Node = load("res://tests/return_speed.gd").new()
		rsp.set("main", self)
		add_child(rsp)
	if "--returntest" in OS.get_cmdline_user_args():
		var rt: Node = load("res://tests/return_test.gd").new()
		rt.set("main", self)
		add_child(rt)
	if "--runsim" in OS.get_cmdline_user_args():
		var rs: Node = load("res://tests/run_sim.gd").new()
		rs.set("main", self)
		add_child(rs)
	if "--boarsim2" in OS.get_cmdline_user_args():
		var sim2: Node = load("res://tests/boar_sim2.gd").new()
		sim2.set("main", self)
		add_child(sim2)
	elif "--boarsim" in OS.get_cmdline_user_args():
		var sim: Node = load("res://tests/boar_sim.gd").new()
		sim.set("main", self)
		add_child(sim)
	if "--shots" in OS.get_cmdline_user_args():
		var shooter: Node = load("res://tests/shots.gd").new()
		shooter.set("main", self)
		add_child(shooter)


# ------------------------------------------------------------------ input

func _setup_input() -> void:
	_key_action("move_forward", [KEY_W, KEY_UP])
	_key_action("move_back", [KEY_S, KEY_DOWN])
	_key_action("move_left", [KEY_A, KEY_LEFT])
	_key_action("move_right", [KEY_D, KEY_RIGHT])
	_key_action("jump", [KEY_SPACE])
	_key_action("sprint", [KEY_SHIFT])
	_key_action("interact", [KEY_E])
	_key_action("stats", [KEY_TAB])
	_key_action("dev_menu", [KEY_F1])
	_key_action("camera_toggle", [KEY_V])
	_mouse_action("attack", MOUSE_BUTTON_LEFT)
	_mouse_action("throw", MOUSE_BUTTON_RIGHT)
	_setup_controller()


func _setup_controller() -> void:
	## Basic gamepad support, laid out for a DualShock 4 (Godot uses the standard SDL layout,
	## so Cross = A, Circle = B, Square = X, Triangle = Y).
	_axis_action("move_left", JOY_AXIS_LEFT_X, -1.0)
	_axis_action("move_right", JOY_AXIS_LEFT_X, 1.0)
	_axis_action("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_axis_action("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_axis_action("look_left", JOY_AXIS_RIGHT_X, -1.0)
	_axis_action("look_right", JOY_AXIS_RIGHT_X, 1.0)
	_axis_action("look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_axis_action("look_down", JOY_AXIS_RIGHT_Y, 1.0)
	_pad_button("move_forward", JOY_BUTTON_DPAD_UP)
	_pad_button("move_back", JOY_BUTTON_DPAD_DOWN)
	_pad_button("move_left", JOY_BUTTON_DPAD_LEFT)
	_pad_button("move_right", JOY_BUTTON_DPAD_RIGHT)
	_pad_button("jump", JOY_BUTTON_A)                 # Cross
	_pad_button("attack", JOY_BUTTON_X)               # Square
	_axis_action("attack", JOY_AXIS_TRIGGER_RIGHT, 1.0)  # R2
	_pad_button("throw", JOY_BUTTON_B)                # Circle
	_pad_button("throw", JOY_BUTTON_RIGHT_SHOULDER)   # R1
	_pad_button("interact", JOY_BUTTON_Y)             # Triangle
	_axis_action("sprint", JOY_AXIS_TRIGGER_LEFT, 1.0)   # L2 (hold)
	_pad_button("sprint", JOY_BUTTON_LEFT_STICK)      # L3 (hold)
	_pad_button("camera_toggle", JOY_BUTTON_RIGHT_STICK)  # R3
	_pad_button("stats", JOY_BUTTON_TOUCHPAD)         # touchpad click
	_pad_button("stats", JOY_BUTTON_BACK)             # Share
	_pad_button("dev_menu", JOY_BUTTON_START)         # Options
	for a in ["move_left", "move_right", "move_forward", "move_back", "look_left", "look_right", "look_up", "look_down", "sprint", "attack"]:
		InputMap.action_set_deadzone(a, 0.25)


func _axis_action(action_name: String, axis: JoyAxis, value: float) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action_name, ev)


func _pad_button(action_name: String, button: JoyButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action_name, ev)


func _key_action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action_name, ev)


func _mouse_action(action_name: String, button: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action_name, ev)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dev_menu"):
		dev_menu.visible = not dev_menu.visible
		if world:
			world.set_mouse_free(dev_menu.visible)
	elif event.is_action_pressed("stats") and world:
		hud.toggle_stats()
	elif event.is_action_pressed("camera_toggle") and world and not dev_menu.visible:
		world.toggle_camera()
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE and world:
		world.set_mouse_free(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


# ------------------------------------------------------------------ stages

func _start_stage() -> void:
	_clear_screen()
	Game.stage_number += 1
	world = World.new()
	add_child(world)
	world.start_stage(Game.leader)
	world.stage_succeeded.connect(_on_stage_succeeded)
	world.stage_failed.connect(_on_stage_failed)
	world.toast_requested.connect(hud.toast)
	hud.world = world
	hud.visible = true
	hud.toast("Day %d. Find mammoth hides! (%d in camp, %d to win)" % [Game.stage_number, Game.total_hides, Config.hides_to_win])


func _end_world() -> void:
	hud.visible = false
	hud.world = null
	if world:
		world.queue_free()
		world = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_stage_succeeded(hides: int) -> void:
	var leader_name: String = Game.leader.caveman_name if Game.leader else "?"
	_end_world()
	Game.total_hides += hides
	if Game.leader:
		Game.leader.hides_brought += 1
	if Game.total_hides >= Config.hides_to_win:
		_show_end(true)
		return
	var report: Dictionary = Game.end_of_stage()
	var lines := PackedStringArray()
	lines.append("Day %d done! %s's hunt brought back %d hide(s)." % [Game.stage_number, leader_name, hides])
	lines.append("Tribe hides: %d / %d" % [Game.total_hides, Config.hides_to_win])
	_append_report(lines, report)
	_after_day(lines)


func _on_stage_failed(cause: String) -> void:
	var leader_name: String = Game.leader.caveman_name if Game.leader else "?"
	_end_world()
	if Game.leader:
		Game.kill(Game.leader)
	var report: Dictionary = Game.end_of_stage()
	var lines := PackedStringArray()
	lines.append("%s %s. The day is lost, and nothing from it counts." % [leader_name, cause])
	lines.append("Tribe hides: %d / %d" % [Game.total_hides, Config.hides_to_win])
	_append_report(lines, report)
	_after_day(lines)


func _append_report(lines: PackedStringArray, report: Dictionary) -> void:
	var aged: Array = report.get("aged_out", [])
	var born: Array = report.get("born", [])
	lines.append("")
	lines.append("Everyone got older.")
	for n in aged:
		lines.append("%s passed away of old age." % str(n))
	if born.is_empty():
		lines.append("No new tribe members this time (%d pair(s) rolled)." % int(report.get("pairs", 0)))
	for b in born:
		lines.append("New tribe member: %s" % str(b))
	lines.append("Tribe size: %d" % Game.alive_members().size())


func _after_day(lines: PackedStringArray) -> void:
	if Game.alive_members().is_empty():
		_show_end(false)
		return
	var c := _make_screen()
	var box: VBoxContainer = c.get_meta("box")
	_add_label(box, "\n".join(lines), 20)
	if Game.leader and Game.leader.alive:
		_add_button(box, "Next day with %s" % Game.leader.caveman_name, _start_stage)
	else:
		_add_button(box, "Choose a new leader", func() -> void: _show_select("Who leads the tribe now?"))


# ------------------------------------------------------------------ screens

func _clear_screen() -> void:
	if screen:
		screen.queue_free()
		screen = null


func _make_screen() -> Control:
	_clear_screen()
	var root := ColorRect.new()
	root.color = Color(0.08, 0.06, 0.05, 0.92)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(root)
	ui.move_child(root, 0)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	root.set_meta("box", box)
	var ver := Label.new()
	ver.text = Config.VERSION
	ver.add_theme_font_size_override("font_size", 14)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -220
	ver.offset_top = -34
	ver.offset_right = -16
	ver.offset_bottom = -10
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(ver)
	screen = root
	return root


func _add_label(box: Control, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	box.add_child(l)
	return l


func _add_button(box: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 48)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	b.ready.connect(b.grab_focus)   # so a controller can press it right away
	var row := CenterContainer.new()
	row.add_child(b)
	box.add_child(row)
	return b


func _show_select(subtitle: String) -> void:
	var c := _make_screen()
	var box: VBoxContainer = c.get_meta("box")
	_add_label(box, "TRIBE SURVIVAL  %s" % Config.VERSION, 16)
	_add_label(box, "CHOOSE YOUR CAVEMAN", 36)
	_add_label(box, "%s\nTribe hides: %d / %d    Day %d next" % [subtitle, Game.total_hides, Config.hides_to_win, Game.stage_number + 1], 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var members: Array[CavemanData] = Game.alive_members()
	var first: bool = true
	for m in members:
		var card: Control = _caveman_card(m)
		row.add_child(card)
		if first:
			var btn: Button = card.get_meta("button")
			btn.ready.connect(btn.grab_focus)   # controller: d-pad to pick, Cross to choose
			first = false
	if members.size() > 6:
		# Big tribes: wrap into more rows is a later job; this keeps it readable for now.
		row.add_theme_constant_override("separation", 6)


func _caveman_card(m: CavemanData) -> Control:
	var card := VBoxContainer.new()
	card.custom_minimum_size = Vector2(190, 0)
	card.add_theme_constant_override("separation", 6)
	var name_l := Label.new()
	name_l.text = m.caveman_name
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_size_override("font_size", 24)
	card.add_child(name_l)
	# The "pill": a rounded capsule in the caveman's color.
	var pill_row := CenterContainer.new()
	var pill := Panel.new()
	pill.custom_minimum_size = Vector2(70, 150) if m.gender == CavemanData.Gender.MALE else Vector2(70, 138)
	var sb := StyleBoxFlat.new()
	sb.bg_color = m.color
	sb.set_corner_radius_all(35)
	pill.add_theme_stylebox_override("panel", sb)
	pill_row.add_child(pill)
	card.add_child(pill_row)
	var stats := Label.new()
	var lines: PackedStringArray = m.stat_lines()
	lines.remove_at(0)
	stats.text = "%s, age %d\n%s" % [m.gender_text(), m.age, "\n".join(lines)]
	stats.add_theme_font_size_override("font_size", 14)
	card.add_child(stats)
	var b := Button.new()
	b.text = "Lead the hunt"
	b.pressed.connect(func() -> void:
		Game.leader = m
		_start_stage())
	card.add_child(b)
	card.set_meta("button", b)
	return card


func _show_end(won: bool) -> void:
	var c := _make_screen()
	var box: VBoxContainer = c.get_meta("box")
	if won:
		_add_label(box, "YOU WIN!", 56)
		_add_label(box, "The tribe gathered %d mammoth hides in %d days.\nTribe size: %d" % [Game.total_hides, Game.stage_number, Game.alive_members().size()], 22)
	else:
		_add_label(box, "YOUR TRIBE IS GONE", 48)
		_add_label(box, "They gathered %d of %d hides over %d days." % [Game.total_hides, Config.hides_to_win, Game.stage_number], 22)
	_add_button(box, "Play again", func() -> void:
		Game.new_game()
		_show_select("A new tribe. Choose who leads the hunt."))


# ------------------------------------------------------------------ dev actions

func _on_dev_action(act: String) -> void:
	match act:
		"give_hide":
			Game.total_hides += 1
			hud.toast("Dev: tribe hides now %d" % Game.total_hides)
		"toggle_camera":
			if world:
				world.toggle_camera()
				world.set_mouse_free(dev_menu.visible)
		"fill_sleep":
			if world and world.player:
				world.player.sleep = world.player.data.sleep_max
				world.player.asleep = false
		"zero_sleep":
			if world and world.player:
				world.player.sleep = 0.0
		"heal":
			if world and world.player:
				world.player.hp = world.player.data.hp_max
				world.player.air = world.player.data.air_seconds()
		"end_stage":
			if world and not world.finished:
				world.finished = true
				_on_stage_succeeded(world.successful_hides())
