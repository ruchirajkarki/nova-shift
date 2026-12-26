extends Node
## Only on the trial branch: goes to the coins by itself and asks for an ad.


func _ready() -> void:
	await get_tree().create_timer(8).timeout
	var main := get_tree().root.get_node("Main") if get_tree().root.has_node("Main") else get_tree().root.get_child(-1)
	print("TRY ads here: ", Ads.here(), " coins: ", Game.coins)
	Game.done["ahead"] = {"moves": 9, "shifts": 0, "powers": 0, "stars": [true, true, false]}
	main.open_menu()
	await get_tree().create_timer(1).timeout
	main.screen._open("coins")
	await get_tree().create_timer(6).timeout
	var c: Coins = main.screen.find_children("*", "Coins", true, false)[0]
	print("TRY asks")
	c._ask()
	while is_instance_valid(c) and c._watch.disabled:
		await get_tree().create_timer(0.2).timeout
	print("TRY ended, coins: ", Game.coins, " note: ", c._note.text)
