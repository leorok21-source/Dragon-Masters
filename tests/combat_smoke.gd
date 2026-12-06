extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.begin(false,false)
	game.set_physics_process(false)
	game.player.x = 400.0
	game.enemy.x = 485.0
	assert(game.key_action(KEY_T)=="punch")
	assert(game.key_action(KEY_G)=="high_punch")
	assert(game.key_action(KEY_Y)=="kick")
	assert(game.key_action(KEY_H)=="high")
	assert(game.key_action(KEY_B)=="heavy")
	assert(game.key_action(KEY_N)=="heavy_kick")
	assert(game.key_action(KEY_TAB)=="weapon")
	for style in range(4):
		game.player.style = style
		for armed in [false,true]:
			game.player.armed = armed
			game.player.weapon = 1
			for action in game.ATTACKS:
				game.player.attack = ""
				game.attack(game.player,action)
				assert(game.player.attack==action)
				assert(game.move_data(game.player).size()==8)
	game.player.attack = ""
	game.player.armed = false
	game.player.queue.clear()
	game.player.block = true
	game.player.counter_window = 0.5
	game.attack(game.player,"punch")
	assert(game.player.counter)
	game.attack(game.player,"high_punch")
	game.attack(game.player,"heavy_kick")
	assert(game.player.queue.size()==2)
	game.change_control("weapon",true)
	assert(game.player.weapon_pending)
	game.player.attack=""
	game.step_fighter(game.player,game.enemy,0.016,0.0,false,false,false)
	assert(game.player.armed)
	print("COMBAT SMOKE TEST PASSED")
	quit()
