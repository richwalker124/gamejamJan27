class_name Hud
extends Control
## In-stage HUD: bars, held item, hides, time of day, prompts, messages and the Tab stats panel.

var world: World = null
var _info: Label
var _hp_bar: ProgressBar
var _air_bar: ProgressBar
var _sleep_bar: ProgressBar
var _air_row: HBoxContainer
var _prompt: Label
var _toasts: VBoxContainer
var _stats_panel: PanelContainer
var _stats_label: Label
var _sleep_note: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var box := VBoxContainer.new()
	box.position = Vector2(16, 14)
	box.custom_minimum_size = Vector2(320, 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_hp_bar = _bar(box, "HP", Color(0.85, 0.25, 0.2))
	_sleep_bar = _bar(box, "Sleep", Color(0.45, 0.55, 0.95))
	_air_bar = _bar(box, "Air", Color(0.5, 0.85, 1.0))
	_air_row = _air_bar.get_parent() as HBoxContainer
	_info = Label.new()
	_outline(_info)
	box.add_child(_info)

	_sleep_note = Label.new()
	_outline(_sleep_note)
	_place(_sleep_note, Control.PRESET_CENTER_TOP, -300, 90, 300, 130)
	_sleep_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sleep_note.add_theme_font_size_override("font_size", 22)
	add_child(_sleep_note)

	_prompt = Label.new()
	_outline(_prompt)
	_place(_prompt, Control.PRESET_CENTER_BOTTOM, -300, -100, 300, -70)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 20)
	add_child(_prompt)

	_toasts = VBoxContainer.new()
	_place(_toasts, Control.PRESET_TOP_RIGHT, -520, 14, -16, 300)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)

	var ver := Label.new()
	_outline(ver)
	ver.text = Config.VERSION
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.add_theme_font_size_override("font_size", 14)
	_place(ver, Control.PRESET_BOTTOM_RIGHT, -220, -34, -16, -10)
	add_child(ver)

	var help := Label.new()
	_outline(help)
	help.text = "WASD move  Shift sprint  Space jump/wake  LMB hit  RMB throw  E pick up/eat  Tab stats  V camera  F1 dev menu"
	_place(help, Control.PRESET_BOTTOM_LEFT, 16, -34, 1200, -10)
	help.add_theme_font_size_override("font_size", 14)
	add_child(help)

	_stats_panel = PanelContainer.new()
	_place(_stats_panel, Control.PRESET_CENTER_LEFT, 16, -140, 420, 140)
	_stats_panel.visible = false
	add_child(_stats_panel)
	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 18)
	_stats_panel.add_child(_stats_label)


func _place(c: Control, preset: Control.LayoutPreset, l: float, t: float, r: float, b: float) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b


func _bar(parent: Control, title: String, col: Color) -> ProgressBar:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var l := Label.new()
	l.text = title
	l.custom_minimum_size = Vector2(54, 0)
	_outline(l)
	row.add_child(l)
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(240, 18)
	b.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	b.add_theme_stylebox_override("fill", fill)
	row.add_child(b)
	return b


func _outline(l: Label) -> void:
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


func toggle_stats() -> void:
	_stats_panel.visible = not _stats_panel.visible


func toast(msg: String) -> void:
	var l := Label.new()
	l.text = msg
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_outline(l)
	_toasts.add_child(l)
	while _toasts.get_child_count() > 6:
		_toasts.get_child(0).queue_free()
		_toasts.remove_child(_toasts.get_child(0))
	var tw := l.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)


func _process(_delta: float) -> void:
	if world == null or not is_instance_valid(world) or world.player == null or not is_instance_valid(world.player):
		return
	var p: Caveman = world.player
	_hp_bar.max_value = p.data.hp_max
	_hp_bar.value = p.hp
	_sleep_bar.max_value = p.data.sleep_max
	_sleep_bar.value = maxf(p.sleep, 0.0)
	_air_bar.max_value = p.data.air_seconds()
	_air_bar.value = p.air
	_air_row.visible = p.head_under or p.air < p.data.air_seconds() - 0.05

	var held: String = "nothing"
	if p.held_kind != "":
		held = "%s (%d hits left)" % [p.held_kind, p.held_dur]
	var carriers: int = 0
	for f in world.followers:
		if is_instance_valid(f) and (f.ai_state == Caveman.AI.FOLLOW or f.ai_state == Caveman.AI.FETCH_ITEM or f.ai_state == Caveman.AI.HUNT):
			carriers += 1
	_info.text = "Day %d   %s\nHolding: %s%s\nHides today: %d   Tribe hides: %d / %d\nFollowers free to carry: %d" % [
		Game.stage_number, world.time_text() + ("   >> %.1fx" % world.time_speed if world.time_speed > 1.05 else ""), held,
		"   [carrying HIDE]" if p.carrying_hide else "",
		world.successful_hides(), Game.total_hides, Config.hides_to_win, carriers]

	if p.asleep:
		if p.exhausted or p.sleep <= Config.force_wake_limit:
			_sleep_note.text = "%s is out cold (too tired to wake)." % p.data.caveman_name
		else:
			_sleep_note.text = "%s is asleep. Press Space to force awake." % p.data.caveman_name
	elif p.auto_return:
		_sleep_note.text = "Heading home with the hide..."
	elif world.player_home:
		_sleep_note.text = "Waiting for the others to bring their hides home..."
	else:
		_sleep_note.text = ""

	var near: Pickup = world.nearest_pickup(p.global_position, Config.pickup_range, p)
	if near and not p.asleep:
		var verb: String = "eat" if near.is_edible() else "pick up"
		var extra: String = ""
		if near.is_holdable():
			extra = " (%d hits)" % near.durability
		_prompt.text = "E: %s %s%s" % [verb, Pickup.display_name(near.kind), extra]
	else:
		_prompt.text = ""

	if _stats_panel.visible:
		var lines: PackedStringArray = p.data.stat_lines()
		lines.append("")
		lines.append("Tribe: %d members, total Int %.0f" % [Game.alive_members().size(), Game.tribe_int()])
		lines.append("Weapon score: %.0f  (club %.1f%%, spear %.1f%%)" % [
			Game.weapon_score(), Game.club_chance() * 100.0, Game.spear_chance() * 100.0])
		_stats_label.text = "\n".join(lines)
