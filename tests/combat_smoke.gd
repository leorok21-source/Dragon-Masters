extends SceneTree
func _initialize():
	call_deferred("run")
func fail(message: String):
	printerr("COMBAT TEST FAILED: "+message)
	quit(1)
func run():
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var sequences = [["punch","high_punch","kick","high"],["kick","punch","heavy","heavy_kick"],["high_punch","kick","high_punch","heavy_kick"]]
	for style in range(4):
		for armed in [false,true]:
			for sequence in sequences:
				game.begin(true,false)
				game.player.style = style
				game.player.armed = armed
				game.player.weapon = 1
				game.player.x = 400.0
				game.enemy.x = 490.0
				for action in sequence:
					game.change_control(action,true)
					game.change_control(action,false)
				var max_hits = 0
				var max_moves = 0
				for frame in range(210):
					game._physics_process(1.0/60.0)
					max_hits = maxi(max_hits,game.combo)
					max_moves = maxi(max_moves,game.last_sequence.size())
				if max_hits<4 or max_moves<4 or game.last_sequence!=sequence:
					fail("style %s armed %s sequence %s got hits %s moves %s" % [style,armed,sequence,max_hits,game.last_sequence])
					return
				print("COMBO OK ",style," ",armed," ",sequence," hits=",max_hits)
	game.begin(false,false)
	game.player.x = 400.0
	game.enemy.x = 490.0
	game.player.block = true
	game.enemy.attack = "punch"
	game.enemy.face = -1.0
	game.hit(game.enemy,game.player)
	if game.player.counter_window<=0.0:
		fail("block did not open counter")
		return
	game.attack(game.player,"high_punch")
	if not game.player.counter:
		fail("counter attack did not activate")
		return
	game.player.attack = ""
	game.player.armed = false
	game.player.weapon = 1
	game.change_control("weapon",true)
	game.attack(game.player,"punch")
	if game.move_data(game.player)[6]!="weapon_low":
		fail("weapon moves")
		return
	game.player.attack = ""
	game.change_control("weapon",true)
	game.attack(game.player,"punch")
	if game.move_data(game.player)[6]=="weapon_low":
		fail("unarmed moves")
		return
	print("COMBAT SMOKE TEST PASSED")
	quit()
