extends Node
## A strip of pictures of one act, to see how it moves: run tests/film.tscn with <room>:<acts before>:<act> after --.
## SHOTS says where the pictures go. Time stands still between them, so a slow machine sees the same.

const EVERY := 0.1
const MANY := 12


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	Settings.picture = 1
	Settings.apply()
	Game.forget()
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split(":")
		var i := 0
		while Game.rooms[i].id != parts[0]:
			i += 1
		main.open_room(i)
		await get_tree().create_timer(0.6).timeout
		for a in parts[1].split(",", false):
			main.screen.do(int(a))
		for n in 60:
			main.world._process(0.05)
		main.world.set_process(false)
		main.screen.do(int(parts[2]))
		for n in MANY:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s-%02d.png" % [OS.get_environment("SHOTS"), parts[0], n])
			for m in 4:
				main.world._process(EVERY / 4)
		main.world.set_process(true)
	get_tree().quit()
