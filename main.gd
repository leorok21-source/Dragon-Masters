extends Node2D

const STYLES = ["Jeet Kune Do","Wing Chun","Karate","Kickboxing"]
const WEAPONS = ["Unarmed","Nunchaku","Double nunchaku","Staff","Tonfa","Sword"]
const OUTFITS = [Color("#d8ad40"),Color("#9b393a"),Color("#426879"),Color("#ded0b0")]
const FLOOR = 535.0
const CONTROLS = [
	["left",Rect2(30,570,70,70),"◀"],["right",Rect2(170,570,70,70),"▶"],
	["jump",Rect2(100,500,70,70),"▲"],["duck",Rect2(100,640,70,70),"▼"],
	["block",Rect2(262,605,82,82),"BLOCK"],["weapon",Rect2(850,605,82,82),"WEAPON"],
	["punch",Rect2(960,515,82,82),"P1"],["heavy",Rect2(1070,515,82,82),"P2"],
	["kick",Rect2(960,625,82,82),"K1"],["high",Rect2(1070,625,82,82),"K2"]
]
var font: Font = ThemeDB.fallback_font
var ui: Control
var mode = "menu"
var selected_style = 0
var selected_weapon = 1
var selected_outfit = 0
var player_name = "Dragon"
var player: Dictionary = {}
var enemy: Dictionary = {}
var held: Dictionary = {}
var fingers: Dictionary = {}
var clock = 0.0
var remaining = 90.0
var round_index = 1
var ai_delay = 0.0
var message = ""
var message_time = 0.0
var game_over = false
var training = false
var arcade = false
var shake = 0.0
var hitstop = 0.0
var combo = 0
var combo_time = 0.0
var last_move = ""
var touch_mode = false
var hit_flash = 0.0
var hit_pos = Vector2.ZERO
var tone: AudioStreamPlayer
var rng = RandomNumberGenerator.new()

func _ready():
	rng.randomize()
	touch_mode = OS.has_feature("mobile")
	tone = AudioStreamPlayer.new()
	add_child(tone)
	show_menu()

func label_at(parent: Control, value: String, pos: Vector2, sz: int, tint: Color = Color.WHITE):
	var label = Label.new()
	label.text = value
	label.position = pos
	label.add_theme_font_size_override("font_size",sz)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label

func button_at(parent: Control, value: String, pos: Vector2, dimensions: Vector2, action: Callable):
	var button = Button.new()
	button.text = value
	button.position = pos
	button.size = dimensions
	button.add_theme_font_size_override("font_size",23)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#26373a")
	style.border_color = Color("#bda46b")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	button.add_theme_stylebox_override("normal",style)
	var hover = style.duplicate()
	hover.bg_color = Color("#465b58")
	button.add_theme_stylebox_override("hover",hover)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func chooser(parent: Control, choices: Array, pos: Vector2, current: int, callback: Callable):
	var option = OptionButton.new()
	option.position = pos
	option.size = Vector2(390,55)
	option.add_theme_font_size_override("font_size",24)
	for choice in choices:
		option.add_item(choice)
	option.select(current)
	option.item_selected.connect(callback)
	parent.add_child(option)

func reset_ui():
	if is_instance_valid(ui):
		remove_child(ui)
		ui.queue_free()
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)

func show_menu():
	mode = "menu"
	held.clear()
	fingers.clear()
	reset_ui()
	label_at(ui,"DRAGON MASTERS",Vector2(82,48),64,Color("#f1d491"))
	label_at(ui,"THE WAY OF THE WARRIOR  /  0.2",Vector2(88,130),24,Color("#b8c7bd"))
	label_at(ui,"Fighter name",Vector2(88,200),20)
	var edit = LineEdit.new()
	edit.position = Vector2(88,230)
	edit.size = Vector2(390,52)
	edit.text = player_name
	edit.max_length = 24
	edit.add_theme_font_size_override("font_size",24)
	edit.text_changed.connect(func(value): player_name = value)
	ui.add_child(edit)
	label_at(ui,"Martial art",Vector2(88,299),20)
	chooser(ui,STYLES,Vector2(88,329),selected_style,func(i): selected_style = i)
	label_at(ui,"Weapon",Vector2(88,399),20)
	chooser(ui,WEAPONS,Vector2(88,429),selected_weapon,func(i): selected_weapon = i)
	label_at(ui,"Outfit",Vector2(88,499),20)
	chooser(ui,["Gold","Crimson","Jade blue","Ivory"],Vector2(88,529),selected_outfit,func(i): selected_outfit = i)
	button_at(ui,"QUICK FIGHT",Vector2(760,425),Vector2(360,62),func(): begin(false,false))
	button_at(ui,"ARCADE · 10 opponents",Vector2(760,499),Vector2(360,62),func(): begin(false,true))
	button_at(ui,"TRAINING",Vector2(760,573),Vector2(360,62),func(): begin(true,false))
	label_at(ui,"J K / U I  ·  L block  ·  O weapon",Vector2(88,650),20,Color("#d1d7c8"))

func fighter(x: float, style: int, weapon: int, outfit: int, facing: float) -> Dictionary:
	return {"x":x,"y":FLOOR,"vy":0.0,"face":facing,"hp":100.0,"style":style,"weapon":weapon,"armed":false,"outfit":outfit,"move":0.0,"duck":false,"block":false,"attack":"","elapsed":0.0,"duration":0.0,"hit":false,"stun":0.0,"guard":100.0,"buffer":"","buffer_time":0.0,"hit_index":0,"chain":0,"chain_time":0.0,"knock":0.0,"velocity":0.0,"stun_max":0.0}

func begin(is_training: bool,is_arcade: bool):
	training = is_training
	arcade = is_arcade
	round_index = 1
	start_round()

func start_round():
	mode = "fight"
	reset_ui()
	button_at(ui,"MENU",Vector2(584,104),Vector2(112,42),show_menu)
	player = fighter(400,selected_style,selected_weapon,selected_outfit,1.0)
	enemy = fighter(880,rng.randi_range(0,3),rng.randi_range(0,5),(selected_outfit+1+round_index)%4,-1.0)
	remaining = 90.0
	hitstop = 0.0
	combo = 0
	combo_time = 0.0
	last_move = ""
	game_over = false
	ai_delay = 0.5
	held.clear()
	fingers.clear()
	message = "FIGHT"
	message_time = 1.0

func key_action(code: int) -> String:
	match code:
		KEY_A,KEY_LEFT: return "left"
		KEY_D,KEY_RIGHT: return "right"
		KEY_W,KEY_UP: return "jump"
		KEY_S,KEY_DOWN: return "duck"
		KEY_J: return "punch"
		KEY_K: return "heavy"
		KEY_U: return "kick"
		KEY_I: return "high"
		KEY_L: return "block"
		KEY_O: return "weapon"
	return ""

func pad_action(code: int) -> String:
	match code:
		JOY_BUTTON_DPAD_LEFT: return "left"
		JOY_BUTTON_DPAD_RIGHT: return "right"
		JOY_BUTTON_DPAD_UP: return "jump"
		JOY_BUTTON_DPAD_DOWN: return "duck"
		JOY_BUTTON_X: return "punch"
		JOY_BUTTON_Y: return "heavy"
		JOY_BUTTON_A: return "kick"
		JOY_BUTTON_B: return "high"
		JOY_BUTTON_LEFT_SHOULDER: return "block"
		JOY_BUTTON_RIGHT_SHOULDER: return "weapon"
	return ""

func control_at(pos: Vector2) -> String:
	for item in CONTROLS:
		if item[1].has_point(pos):
			return item[0]
	return ""

func _input(event):
	if mode != "fight" or game_over:
		return
	if event is InputEventKey and not event.echo:
		if event.pressed and event.keycode == KEY_ESCAPE:
			show_menu()
			return
		change_control(key_action(event.keycode),event.pressed)
	elif event is InputEventJoypadButton:
		change_control(pad_action(event.button_index),event.pressed)
	elif event is InputEventScreenTouch:
		touch_mode = true
		if event.pressed:
			var action = control_at(event.position)
			fingers[event.index] = action
			change_control(action,true)
		elif fingers.has(event.index):
			var action = fingers[event.index]
			fingers.erase(event.index)
			if not fingers.values().has(action):
				change_control(action,false)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var old = fingers[event.index]
		if old in ["left","right","jump","duck","block",""]:
			var next = control_at(event.position)
			if next != old:
				fingers[event.index] = next
				if not fingers.values().has(old):
					change_control(old,false)
				change_control(next,true)

func change_control(action: String, down: bool):
	if action == "":
		return
	held[action] = down
	if not down:
		return
	if action == "weapon" and player.weapon > 0 and player.attack == "" and player.stun <= 0.0:
		player.armed = not player.armed
	elif action in ["punch","heavy","kick","high"]:
		attack(player,action)

# duration, impact fractions, reach, total damage, forward burst, knockback, animation, name.
const MOVES = [
	[
		[0.23,[0.29],122.0,8.0,105.0,19.0,"lead","Straight lead"],
		[0.34,[0.36],135.0,15.0,115.0,33.0,"backfist","Backfist"],
		[0.32,[0.34],149.0,12.0,95.0,35.0,"stopkick","Stop kick"],
		[0.43,[0.42],151.0,18.0,40.0,47.0,"sidekick","High side kick"]
	],
	[
		[0.39,[0.19,0.43,0.67],107.0,15.0,70.0,5.0,"chain","Chain punches"],
		[0.30,[0.31],106.0,13.0,60.0,28.0,"palm","Palm strike"],
		[0.24,[0.34],108.0,8.0,35.0,13.0,"lowkick","Low snap kick"],
		[0.37,[0.39],118.0,12.0,30.0,23.0,"frontkick","Front kick"]
	],
	[
		[0.31,[0.35],118.0,11.0,50.0,25.0,"reverse","Reverse punch"],
		[0.48,[0.39],119.0,20.0,65.0,45.0,"chop","Knife hand"],
		[0.36,[0.40],138.0,13.0,55.0,30.0,"frontkick","Front snap kick"],
		[0.52,[0.44],150.0,20.0,35.0,44.0,"sidekick","Side kick"]
	],
	[
		[0.26,[0.30],112.0,9.0,65.0,17.0,"jab","Jab"],
		[0.40,[0.40],119.0,16.0,60.0,33.0,"hook","Hook"],
		[0.37,[0.40],137.0,15.0,55.0,31.0,"roundkick","Round kick"],
		[0.49,[0.44],153.0,21.0,55.0,46.0,"roundhigh","High round kick"]
	]
]
func move_data(f: Dictionary) -> Array:
	var idx = ["punch","heavy","kick","high"].find(f.attack)
	return MOVES[int(f.style)][maxi(0,idx)]

func attack(f: Dictionary, action: String):
	if f.hp<=0 or f.stun > 0.0 or f.block:
		return
	if f.attack != "":
		f.buffer = action
		f.buffer_time = 0.26
		return
	f.attack = action
	f.elapsed = 0.0
	f.hit_index = 0
	f.hit = false
	f.buffer = ""
	var data = move_data(f)
	if f.armed:
		var base = 0.32 if action == "punch" else 0.49
		if f.style == 1 and action == "punch":
			base = 0.24
		elif f.style == 2:
			base += 0.08
		f.duration = base + 0.08
	else:
		f.duration = data[0]
	if f == player:
		last_move = data[7] if not f.armed else "Weapon attack"

func hit(attacker: Dictionary,target: Dictionary):
	if target.hp <= 0:
		return
	var kick = attacker.attack in ["kick","high"]
	var data = move_data(attacker)
	var reach: float = data[2]
	var damage: float = data[3]/data[1].size()
	var push: float = data[5]
	if attacker.armed:
		reach = 113.0 if kick else 98.0
		damage = 9.0 if attacker.attack in ["punch","kick"] else 16.0
		if attacker.style == 1 and not kick:
			damage *= 0.85
		if attacker.style == 2:
			damage *= 1.15
		if attacker.style == 3 and kick:
			damage *= 1.2
		if not kick:
			reach += [0.0,33.0,40.0,86.0,23.0,62.0][attacker.weapon]
			damage *= 1.2
		push = 12.0
	if absf(attacker.x-target.x)>reach or absf(attacker.y-target.y)>75.0:
		return
	if target.duck and attacker.attack == "high":
		return
	var guarded = target.block and target.guard > 0.0
	if guarded:
		damage *= 0.18
		target.guard = maxf(0.0,target.guard-(12.0 if data[6]=="chain" and not attacker.armed else 24.0))
		target.knock = attacker.face*push*2.0
	else:
		target.stun = 0.16 if damage<12 else 0.28
		target.stun_max = target.stun
		target.attack = ""
		target.buffer = ""
		target.knock = attacker.face*push*8.0
		if attacker == player:
			combo = combo+1 if combo_time>0 else 1
			combo_time = 0.9
	target.hp = maxf(0.0,target.hp-damage)
	if training and target == enemy:
		target.hp = 100.0
	hit_pos = Vector2(target.x-attacker.face*23,target.y-120)
	hit_flash = 0.09
	shake = 2.0 if guarded else (3.0 if damage<10 else 7.0)
	hitstop = 0.025 if guarded or damage<10 else 0.05
	play_hit(guarded)

func play_hit(guarded: bool):
	var wave = AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var bytes = PackedByteArray()
	bytes.resize(2800)
	for i in range(1400):
		var t = float(i)/1400.0
		var sample = (sin(i*0.04 if guarded else i*0.09)*0.55 + rng.randf_range(-0.35,0.35))*pow(1.0-t,3.0)
		bytes.encode_s16(i*2,int(sample*15000))
	wave.data = bytes
	tone.stream = wave
	tone.play()

func step_fighter(f: Dictionary, other: Dictionary, dt: float, movement: float, jump: bool, crouch: bool, guard: bool):
	f.face = 1.0 if other.x>=f.x else -1.0
	f.stun = maxf(0.0,f.stun-dt)
	f.block = guard and f.stun<=0.0 and f.attack==""
	f.duck = crouch and f.y>=FLOOR-1 and f.attack==""
	f.guard = minf(100.0,f.guard+dt*(5.0 if f.block else 25.0))
	f.move = movement if f.attack=="" and f.stun<=0.0 and not f.block and not f.duck else 0.0
	var speed: float = [310.0,255.0,225.0,275.0][f.style]
	f.velocity = move_toward(float(f.velocity),f.move*speed,dt*2300.0)
	f.knock = move_toward(float(f.knock),0.0,dt*1300.0)
	f.x = clampf(f.x+(f.velocity+f.knock)*dt,65.0,1215.0)
	f.buffer_time = maxf(0.0,f.buffer_time-dt)
	if jump and f.y>=FLOOR-1 and f.stun<=0.0 and f.attack=="":
		f.vy = -510.0
	f.vy += 1450.0*dt
	f.y = minf(FLOOR,f.y+f.vy*dt)
	if f.y>=FLOOR:
		f.vy = 0.0
	if f.attack!="":
		f.elapsed += dt
		var data = move_data(f)
		var impacts: Array = [0.44] if f.armed else data[1]
		var progress = f.elapsed/f.duration
		if not f.armed and progress<0.38 and absf(f.x-other.x)>72.0:
			f.x = clampf(f.x+f.face*float(data[4])*dt,65.0,1215.0)
		while f.hit_index<impacts.size() and progress>=impacts[f.hit_index]:
			f.hit_index += 1
			hit(f,other)
		if f.elapsed>=f.duration:
			f.attack = ""
			var queued: String = f.buffer
			f.buffer = ""
			if f.buffer_time>0 and queued!="":
				attack(f,queued)

func _physics_process(dt):
	clock += dt
	queue_redraw()
	if mode!="fight" or game_over:
		return
	if hitstop>0.0:
		hitstop = maxf(0.0,hitstop-dt)
		return
	combo_time = maxf(0.0,combo_time-dt)
	message_time = maxf(0.0,message_time-dt)
	hit_flash = maxf(0.0,hit_flash-dt)
	shake = maxf(0.0,shake-dt*40.0)
	if not training:
		remaining = maxf(0.0,remaining-dt)
	var move = float(held.get("right",false))-float(held.get("left",false))
	var pads = Input.get_connected_joypads()
	if not pads.is_empty():
		var axis = Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_X)
		if absf(axis)>0.22:
			move = axis
	step_fighter(player,enemy,dt,move,held.get("jump",false),held.get("duck",false),held.get("block",false))
	var gap = absf(player.x-enemy.x)
	var direction = signf(player.x-enemy.x)
	var ai_move = 0.0
	var ai_guard = false
	if not training:
		ai_delay -= dt
		var ideal: float = [128.0,94.0,117.0,139.0][enemy.style]
		if enemy.armed:
			ideal = 125.0
		if gap>ideal+12.0:
			ai_move = direction
		elif gap<ideal-22.0 and sin(clock*4.0)>0.1:
			ai_move = -direction
		if player.attack!="" and gap<155.0 and sin(clock*7.0)>0.52:
			ai_guard = true
		if ai_delay<=0.0:
			ai_delay = rng.randf_range(0.14,0.46)
			if enemy.weapon>0 and not enemy.armed and rng.randf()<0.12:
				enemy.armed = true
			elif gap<ideal+22:
				var choices: Array = [["punch","kick","heavy","high"],["punch","punch","heavy","kick"],["heavy","punch","kick","high"],["kick","high","heavy","punch"]][enemy.style]
				if gap>115 and not enemy.armed:
					attack(enemy,"kick" if rng.randf()<0.7 else "high")
				else:
					attack(enemy,choices[rng.randi_range(0,3)])
	step_fighter(enemy,player,dt,ai_move,false,false,ai_guard)
	if absf(player.x-enemy.x)<76 and absf(player.y-enemy.y)<95:
		var mid = (player.x+enemy.x)*0.5
		var face = 1.0 if enemy.x>=player.x else -1.0
		player.x = clampf(mid-face*38.0,65.0,1215.0)
		enemy.x = clampf(mid+face*38.0,65.0,1215.0)
	if not training and (player.hp<=0 or enemy.hp<=0 or remaining<=0):
		finish_round()

func finish_round():
	game_over = true
	held.clear()
	var won = player.hp>enemy.hp
	message = "VICTORY" if won else ("DRAW" if player.hp==enemy.hp else "DEFEAT")
	message_time = 999
	if won and arcade and round_index<10:
		button_at(ui,"NEXT OPPONENT",Vector2(480,330),Vector2(320,65),func(): round_index+=1; start_round())
	else:
		button_at(ui,"REMATCH",Vector2(480,330),Vector2(320,65),func(): begin(training,arcade))
	button_at(ui,"MAIN MENU",Vector2(480,410),Vector2(320,65),show_menu)

func polygon(points: Array,color: Color):
	draw_colored_polygon(PackedVector2Array(points),color)

func text_at(pos: Vector2,value: String,size: int,color: Color=Color.WHITE):
	draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func centered(pos: Vector2,value: String,size: int,color: Color=Color.WHITE):
	var width = font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	text_at(pos-Vector2(width/2,0),value,size,color)

func stage():
	draw_rect(Rect2(0,0,1280,720),Color("#182b30"))
	for i in range(40):
		draw_rect(Rect2(0,i*14,1280,15),Color("#233f49").lerp(Color("#c6a67e"),i/40.0))
	draw_circle(Vector2(976,154),73,Color("#e7caa0"))
	for j in range(3):
		var points = [Vector2(0,540)]
		for i in range(17):
			points.append(Vector2(i*80,260+j*50+sin(i*1.8+j*4)*60+cos(i*0.61)*48))
		points.append(Vector2(1280,540))
		polygon(points,[Color("#839391"),Color("#617b77"),Color("#3d5956")][j])
	draw_rect(Rect2(0,474,1280,70),Color("#4c5046"))
	for i in range(9):
		var x = i*160.0
		draw_rect(Rect2(x,205,16,285),Color("#69463a"))
		draw_rect(Rect2(x-4,205,24,10),Color("#b29263"))
	draw_rect(Rect2(0,175,1280,32),Color("#473b34"))
	for i in range(33):
		var x = i*40.0
		polygon([Vector2(x-20,175),Vector2(x+10,120),Vector2(x+43,175)],Color("#303d3d"))
	draw_rect(Rect2(0,535,1280,185),Color("#544f43"))
	for i in range(8):
		draw_line(Vector2(0,535+i*i*4),Vector2(1280,535+i*i*4),Color("#777367"),2)
	for i in range(-6,15):
		draw_line(Vector2(640+(i-4)*52,535),Vector2(i*200-500,720),Color("#777367"),2)

func limb(a: Vector2,b: Vector2,width: float,color: Color):
	draw_line(a,b,Color("#222526"),width+5,true)
	draw_circle(a,(width+5)*0.5,Color("#222526"))
	draw_circle(b,(width+5)*0.5,Color("#222526"))
	draw_line(a,b,color,width,true)
	draw_circle(a,width*0.5,color)
	draw_circle(b,width*0.5,color)
	draw_line(a+Vector2(-2,-2),b+Vector2(-2,-2),color.lightened(0.11),width*0.22,true)

func draw_fighter(f: Dictionary):
	var cloth: Color = OUTFITS[f.outfit]
	var pants = cloth.darkened(0.34)
	var skin = Color("#c88e62") if f.outfit!=2 else Color("#ae7955")
	var face: float = f.face
	var s = sin(clock*([12.0,5.0,4.0,9.0][f.style]))
	var walk = sin(clock*13.0)*absf(f.move)
	var progress = 0.0 if f.attack=="" else clampf(f.elapsed/maxf(f.duration,0.001),0,1)
	var strike = sin(progress*PI)
	var crouch = 45.0 if f.duck else 0.0
	var recoil = -24.0*float(f.stun)/maxf(0.01,f.stun_max) if f.stun>0 else 0.0
	var ground = Vector2(f.x,FLOOR)
	draw_set_transform(ground,0,Vector2(1,0.26))
	draw_circle(Vector2.ZERO,57,Color(0,0,0,0.27))
	draw_set_transform(Vector2(f.x+recoil*face,f.y),0,Vector2(face,1))
	var hip = Vector2(0,-91+crouch+s*2)
	var shoulder = Vector2(7,-167+crouch+s*3)
	var head = shoulder+Vector2(4,-30)
	var backfoot = Vector2(-35+walk*29, -5)
	var frontfoot = Vector2(40-walk*29,-5)
	var backknee = hip+Vector2(-27+walk*14,44-crouch*0.4)
	var frontknee = hip+Vector2(35-walk*14,45-crouch*0.4)
	var elbow = shoulder+Vector2(23,31)
	var hand = shoulder+Vector2(54,5)
	var elbow2 = shoulder+Vector2(-18,28)
	var hand2 = shoulder+Vector2(18,16)
	match int(f.style):
		1:
			hand = shoulder+Vector2(59,18)
			hand2 = shoulder+Vector2(35,28)
		2:
			hand = shoulder+Vector2(42,24)
			hand2 = shoulder+Vector2(-12,45)
		3:
			hand = shoulder+Vector2(42,-7)
			hand2 = shoulder+Vector2(8,-10)
	if f.block:
		hand = shoulder+Vector2(25,-28)
		hand2 = shoulder+Vector2(15,-13)
	if f.armed and f.attack in ["punch","heavy"]:
		hand = hand.lerp(shoulder+Vector2(104.0 if not f.armed else 85.0,4 if f.attack=="punch" else -17),strike)
		elbow = elbow.lerp(shoulder+Vector2(52,12),strike)
		hand2 = hand2.lerp(shoulder+Vector2(-4,30),strike)
	elif f.armed and f.attack in ["kick","high"]:
		frontknee = frontknee.lerp(hip+Vector2(48,-10 if f.attack=="kick" else -38),strike)
		frontfoot = frontfoot.lerp(hip+Vector2(117,2 if f.attack=="kick" else -75),strike)
		shoulder.x -= strike*16
		head.x -= strike*16
	if not f.armed:
		match int(f.style):
			0:
				frontfoot.x += 15
				backfoot.x -= 10
				hand += Vector2(8,s*4)
				hand2 += Vector2(-8,-8)
			1:
				frontfoot.x -= 12
				backfoot.x += 10
				elbow = shoulder+Vector2(18,38)
				elbow2 = shoulder+Vector2(2,38)
				hand = shoulder+Vector2(52,16)
				hand2 = shoulder+Vector2(30,19)
			2:
				frontfoot.x += 17
				backfoot.x -= 18
				hand2 = shoulder+Vector2(-10,64)
			3:
				hand += Vector2(-4,-6)
				hand2 += Vector2(-3,-7)
		if f.attack!="":
			var anim: String = move_data(f)[6]
			var snap = pow(sin(progress*PI),0.65)
			var a = snap
			match anim:
				"chain":
					var phase = progress*3.0
					var pulse = sin(fmod(phase,1.0)*PI)
					if int(phase)%2==0:
						hand = hand.lerp(shoulder+Vector2(94,11),pulse)
						elbow = elbow.lerp(shoulder+Vector2(56,16),pulse)
					else:
						hand2 = hand2.lerp(shoulder+Vector2(84,13),pulse)
						elbow2 = elbow2.lerp(shoulder+Vector2(47,16),pulse)
				"lead","jab":
					hand = hand.lerp(shoulder+Vector2(106,-3),a)
					elbow = elbow.lerp(shoulder+Vector2(59,2),a)
					hand2 += Vector2(0,-13)*a
				"backfist","hook":
					var swing = sin(progress*TAU)
					hand2 = hand2.lerp(shoulder+Vector2(85,-19+swing*27),a)
					elbow2 = elbow2.lerp(shoulder+Vector2(39,5+swing*20),a)
					hand += Vector2(-24,-10)*a
				"palm":
					hand = hand.lerp(shoulder+Vector2(94,19),a)
					elbow = elbow.lerp(shoulder+Vector2(52,27),a)
					hand2 += Vector2(10,-13)*a
				"reverse":
					hand2 = hand2.lerp(shoulder+Vector2(90,17),a)
					elbow2 = elbow2.lerp(shoulder+Vector2(45,21),a)
					hand += Vector2(-48,47)*a
				"chop":
					hand = hand.lerp(shoulder+Vector2(92,-15+cos(progress*PI)*40),a)
					elbow = elbow.lerp(shoulder+Vector2(53,-13),a)
				"stopkick","lowkick","frontkick","sidekick","roundkick","roundhigh":
					var level: float = {"stopkick":16.0,"lowkick":42.0,"frontkick":-19.0,"sidekick":-85.0,"roundkick":-31.0,"roundhigh":-90.0}[anim]
					var chamber = sin(progress*PI)
					var extension = pow(chamber,1.5)
					frontknee = frontknee.lerp(hip+Vector2(49,level*0.55),chamber)
					frontfoot = frontfoot.lerp(hip+Vector2(125 if anim!="lowkick" else 100,level),extension)
					if anim in ["roundkick","roundhigh"]:
						backfoot.x -= 14*a
						hand2 += Vector2(-28,35)*a
					else:
						hand2 += Vector2(-15,8)*a
					shoulder.x -= a*18
					head.x -= a*18
		if f.block:
			hand = shoulder+Vector2(25,-28)
			hand2 = shoulder+Vector2(15,-13)
	if f.hp<=0:
		draw_set_transform(Vector2(f.x,f.y-16),-face*1.36,Vector2(face,1))
	limb(hip+Vector2(-10,0),backknee,30,pants.darkened(0.15))
	limb(backknee,backfoot,23,pants.darkened(0.15))
	limb(backfoot,backfoot+Vector2(17,0),14,Color("#26292a"))
	limb(shoulder+Vector2(-14,2),elbow2,23,cloth.darkened(0.18))
	limb(elbow2,hand2,17,skin.darkened(0.12))
	draw_circle(hand2,10,skin.darkened(0.12))
	polygon([shoulder+Vector2(-29,-9),shoulder+Vector2(24,-9),hip+Vector2(24,5),hip+Vector2(-24,5)],Color("#222526"))
	polygon([shoulder+Vector2(-25,-6),shoulder+Vector2(20,-6),hip+Vector2(20,2),hip+Vector2(-20,2)],cloth)
	polygon([shoulder+Vector2(-19,-5),shoulder+Vector2(0,25),hip+Vector2(12,-5),hip+Vector2(-19,-5)],cloth.lightened(0.13))
	draw_line(hip+Vector2(-23,-5),hip+Vector2(23,-5),Color("#2c2c2a"),8,true)
	limb(hip+Vector2(10,0),frontknee,30,pants)
	limb(frontknee,frontfoot,23,pants)
	limb(frontfoot,frontfoot+Vector2(18,0),15,Color("#272929"))
	limb(shoulder+Vector2(14,0),elbow,25,cloth)
	limb(elbow,hand,18,skin)
	draw_circle(hand,10,skin)
	draw_circle(head,23,Color("#222526"))
	draw_circle(head,21,skin)
	polygon([head+Vector2(-22,-2),head+Vector2(-22,-20),head+Vector2(-8,-26),head+Vector2(16,-22),head+Vector2(23,-11),head+Vector2(8,-13),head+Vector2(-8,-5),head+Vector2(-17,9)],Color("#242625"))
	draw_line(head+Vector2(7,-6),head+Vector2(18,-7),Color("#30251f"),3,true)
	draw_circle(head+Vector2(15,-2),2.5,Color("#1d1b1b"))
	draw_line(head+Vector2(11,10),head+Vector2(19,9),Color("#754535"),2,true)
	if f.armed:
		draw_weapon(hand,int(f.weapon),strike)
	draw_set_transform(Vector2.ZERO)

func draw_weapon(hand: Vector2,weapon: int,strike: float):
	var angle = -0.65+strike*1.9
	var v = Vector2(cos(angle),sin(angle))
	match weapon:
		1,2:
			var tip = hand+v*37
			limb(hand,tip,8,Color("#95603b"))
			var chain = tip+Vector2(10,7)
			draw_line(tip,chain,Color("#c2c6bf"),4,true)
			limb(chain,chain+Vector2(18,32).rotated(strike*3.0),8,Color("#a46c40"))
			if weapon==2:
				limb(hand-Vector2(20,20),hand-Vector2(48,32),8,Color("#95603b"))
		3:
			limb(hand-v*67,hand+v*92,9,Color("#aa7545"))
		4:
			limb(hand-v*46,hand+v*36,11,Color("#885538"))
		5:
			limb(hand-v*12,hand+v*14,10,Color("#543925"))
			polygon([hand+v*13+v.orthogonal()*5,hand+v*100,hand+v*13-v.orthogonal()*5],Color("#dce6e4"))

func bar(pos: Vector2,f: Dictionary,reverse: bool):
	draw_rect(Rect2(pos,Vector2(460,24)),Color("#171c1c"))
	var w = 454.0*f.hp/100.0
	draw_rect(Rect2(pos+Vector2(3+(454-w if reverse else 0),3),Vector2(w,18)),Color("#b6d18a").lerp(Color("#b34c42"),1-f.hp/100.0))
	draw_rect(Rect2(pos+Vector2(0,29),Vector2(460,5)),Color("#222b2b"))
	draw_rect(Rect2(pos+Vector2(0,29),Vector2(460*f.guard/100.0,5)),Color("#c3a464"))

func _draw():
	stage()
	if mode=="menu":
		draw_rect(Rect2(0,0,1280,720),Color(0.03,0.06,0.07,0.69))
		var preview = fighter(945,selected_style,selected_weapon,selected_outfit,1.0)
		preview.y = 390.0
		preview.armed = selected_weapon>0
		draw_fighter(preview)
		return
	if player.is_empty() or enemy.is_empty():
		return
	draw_fighter(enemy)
	draw_fighter(player)
	if hit_flash>0:
		draw_arc(hit_pos,20,0,TAU,16,Color(1,0.85,0.45,hit_flash*7),3,true)
	bar(Vector2(38,30),player,false)
	bar(Vector2(782,30),enemy,true)
	text_at(Vector2(38,92),player_name+"  /  "+STYLES[player.style],22)
	text_at(Vector2(782,92),"Rival "+str(round_index)+"  /  "+STYLES[enemy.style],22)
	centered(Vector2(640,78),"∞" if training else str(ceili(remaining)),49,Color("#f1d491"))
	if not touch_mode:
		text_at(Vector2(38,685),"ARROWS / WASD   J K U I   L BLOCK   O WEAPON",19,Color("#e2d5b8"))
	if combo_time>0 and combo>1:
		centered(Vector2(640,191),str(combo)+" HIT COMBO",32,Color("#f5d58b"))
	if player.attack!="" and last_move!="":
		centered(Vector2(640,230),last_move,24,Color("#f5d58b"))
	for item in CONTROLS:
		if not touch_mode:
			break
		var rect: Rect2 = item[1]
		var active = held.get(item[0],false)
		draw_rect(rect,Color(0.12,0.22,0.22,0.85) if active else Color(0.04,0.08,0.09,0.57))
		draw_rect(rect,Color("#b0b6a7"),false,2)
		centered(rect.get_center()+Vector2(0,7),item[2],19,Color("#f2e5c6"))
	if message_time>0:
		centered(Vector2(640,280),message,64,Color("#f5d58b"))
