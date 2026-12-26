extends Node
## Takes pictures of the game, for looking it over: run tests/shots.tscn with a list after --.
## Each one is <name>=<screen>[:room[:acts]], such as ceil=room:ceiling:0,0,20 or walk=guide:0. "best<n>"
## as acts plays n acts of the best way through the first stage, "way<n>" of the whole room's,
## and a fourth part calls the screen, such as help+help. SHOTS says where the pictures go.

func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	# A machine with no graphics card is always "too slow": keep the picture a phone gets.
	Settings.picture = int(OS.get_environment("PICTURE")) if OS.has_environment("PICTURE") else 1
	Settings.apply()
	Game.forget()
	Settings.tap = OS.has_environment("TAP")
	var out := OS.get_environment("SHOTS")
	for arg in OS.get_cmdline_user_args():
		var name_ := arg.get_slice("=", 0)
		var parts := arg.get_slice("=", 1).split(":")
		match parts[0]:
			"menu":
				main.open_menu()
			"map":
				main.open_map()
			"free":
				main.open_free()
				await get_tree().create_timer(0.3).timeout
				if parts.size() > 1 and parts[1] == "map":
					main.screen._open_plan()
				elif parts.size() > 1:
					main.screen._stand(Game.free_data.places[int(parts[1])])
					main.screen.show_.jump(main.screen.state)
					main.world.rig.cut()
					main.screen._listen()
					main.screen._refresh()
					for a in parts[2].split(",") if parts.size() > 2 else PackedStringArray():
						main.screen.do(int(a))
			"done":
				for r: Room in Game.rooms.slice(0, int(parts[1])):
					Game.done[r.id] = {"moves": 9, "shifts": 0, "powers": 0, "stars": [true, true, false]}
				Game.scenes = ["flat", "deep"]
				if parts.size() > 2:
					Game.scenes.append_array(["open", "end", parts[2]])
				continue
			"scene":
				main.open_scene(parts[1], -1)
				while main.screen._shown < main.screen._figures.size():
					await get_tree().create_timer(0.2).timeout
					main.screen._go()
			"page":
				main.open_menu()
				main.screen._open(parts[1])
			"room", "guide":
				var i := 0
				if parts[0] == "guide":
					i = int(parts[1])
					main.open_guide(i)
				else:
					while Game.rooms[i].id != parts[1]:
						i += 1
					main.open_room(i)
				await get_tree().create_timer(0.3).timeout
				if parts.size() > 2:
					var acts := PackedInt32Array()
					if parts[2].begins_with("best"):
						var s := Solver.new(main.screen.room, main.screen.state)
						s.run(-1)
						acts = s.acts.slice(0, int(parts[2].substr(4)))
					elif parts[2].begins_with("way"):
						acts = main.screen.room.way.slice(0, int(parts[2].substr(3)))
					else:
						for a in parts[2].split(","):
							acts.append(int(a))
					for a in acts:
						# A new stage has to come up before he can go on.
						while main.screen.show_.lost > 0:
							await get_tree().process_frame
						main.screen.do(a)
						await get_tree().process_frame
				if parts.size() > 3:
					for what in parts[3].split("+"):
						main.screen.call(what)
		await get_tree().create_timer(float(OS.get_environment("WAIT")) if OS.has_environment("WAIT") else 1.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name_])
	get_tree().quit()
