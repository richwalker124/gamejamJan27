extends Node
## Saves a few screenshots to user://shots for checking the look. Run with a display:
## godot --path . --rendering-driver opengl3 -- --shots

var main: Node
var t: float = 0.0
var phase: int = 0


func _shot(n: String) -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("user://shots/%s.png" % n)
	print("[shots] saved ", ProjectSettings.globalize_path("user://shots/%s.png" % n))


func _process(delta: float) -> void:
	t += delta
	match phase:
		0:
			if t > 1.0:
				_shot("1_select")
				Game.leader = Game.alive_members()[0]
				Game.leader.intel = 150.0
				main._start_stage()
				phase = 1
				t = 0.0
		1:
			Input.action_press("move_forward")
			if t > 2.5:
				Input.action_release("move_forward")
				main.hud.toggle_stats()
				phase = 2
				t = 0.0
		2:
			if t > 1.0:
				_shot("2_iso")
				main.hud.toggle_stats()
				main.world.toggle_camera()
				phase = 3
				t = 0.0
		3:
			if t > 1.0:
				_shot("3_third_person")
				main.world.toggle_camera()
				Config.iso_zoom = 80.0
				var w: World = main.world
				var lc: Vector2 = w.terrain.lake_center
				w.player.global_position = Vector3(lc.x * 0.8, 30.0, lc.y * 0.8)
				phase = 4
				t = 0.0
		4:
			if t > 2.0:
				_shot("4_lake_zoomed_out")
				main.dev_menu.visible = true
				main.world.cycle_time = Config.day_length + 30.0
				phase = 5
				t = 0.0
		5:
			if t > 1.0:
				_shot("5_night_devmenu")
				get_tree().quit()
