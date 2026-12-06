extends Node2D

const STYLES = ["Jeet Kune Do","Wing Chun","Karate","Kickboxing"]
const WEAPONS = ["Unarmed","Nunchaku","Double nunchaku","Staff","Tonfa","Sword"]
const OUTFITS = [Color("#f1bf43"),Color("#c24a48"),Color("#649eb1"),Color("#f3e6c7")]
const RIG = {
	"thigh":preload("res://art/thigh.svg"),
	"shin":preload("res://art/shin.svg"),
	"shoe":preload("res://art/shoe.svg"),
	"sleeve":preload("res://art/sleeve.svg"),
	"forearm":preload("res://art/forearm.svg"),
	"fist":preload("res://art/fist.svg"),
	"jacket":preload("res://art/jacket.svg"),
	"gi":preload("res://art/gi.svg"),
	"neck":preload("res://art/neck.svg"),
	"head_0":preload("res://art/head_0.svg"),
	"head_1":preload("res://art/head_1.svg"),
	"head_2":preload("res://art/head_2.svg"),
	"head_3":preload("res://art/head_3.svg")
}
const FLOOR = 535.0
const ATTACKS = ["punch","high_punch","heavy","kick","high","heavy_kick"]
const HAND_ATTACKS = ["punch","high_punch","heavy"]
const HIGH_ATTACKS = ["high_punch","high"]
const CONTROLS = [
	["left",Rect2(30,570,70,70),"◀"],["right",Rect2(170,570,70,70),"▶"],
	["jump",Rect2(100,500,70,70),"▲"],["duck",Rect2(100,640,70,70),"▼"],
	["block",Rect2(262,605,82,82),"BLOCK"],["weapon",Rect2(855,610,88,82),"WEAPON"],
	["punch",Rect2(960,515,88,82),"LOW P"],["high_punch",Rect2(1060,515,88,82),"HIGH P"],["heavy",Rect2(1160,515,88,82),"POWER P"],
	["kick",Rect2(960,610,88,82),"LOW K"],["high",Rect2(1060,610,88,82),"HIGH K"],["heavy_kick",Rect2(1160,610,88,82),"POWER K"]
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
var damage_total = 0.0
var combo_moves: Array = []
var last_sequence: Array = []
var pose_cache: Dictionary = {}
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
	label_at(ui,"THE WAY OF THE WARRIOR  /  0.4",Vector2(88,130),24,Color("#b8c7bd"))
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
	label_at(ui,"T G B / Y H N  ·  TAB weapon  ·  Back guard",Vector2(88,650),20,Color("#d1d7c8"))

func fighter(x: float, style: int, weapon: int, outfit: int, facing: float) -> Dictionary:
	return {"x":x,"y":FLOOR,"vy":0.0,"face":facing,"hp":100.0,"style":style,"weapon":weapon,"armed":false,"outfit":outfit,"move":0.0,"duck":false,"block":false,"attack":"","elapsed":0.0,"duration":0.0,"hit":false,"stun":0.0,"guard":100.0,"buffer":"","buffer_time":0.0,"hit_index":0,"chain":0,"chain_time":0.0,"knock":0.0,"velocity":0.0,"stun_max":0.0,"queue":[],"queue_time":0.0,"counter_window":0.0,"counter":false,"guard_held":false,"weapon_pending":false,"connected":false,"linked":false,"attack_serial":0,"last_impact":0.0}

func begin(is_training: bool,is_arcade: bool):
	training = is_training
	arcade = is_arcade
	round_index = 1
	start_round()

func start_round():
	mode = "fight"
	reset_ui()
	button_at(ui,"MENU",Vector2(584,104),Vector2(112,42),show_menu).focus_mode = Control.FOCUS_NONE
	player = fighter(400,selected_style,selected_weapon,selected_outfit,1.0)
	enemy = fighter(880,rng.randi_range(0,3),rng.randi_range(0,5),(selected_outfit+1+round_index)%4,-1.0)
	remaining = 90.0
	hitstop = 0.0
	combo = 0
	combo_time = 0.0
	last_move = ""
	damage_total = 0.0
	combo_moves.clear()
	last_sequence.clear()
	pose_cache.clear()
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
		KEY_T: return "punch"
		KEY_G: return "high_punch"
		KEY_B: return "heavy"
		KEY_Y: return "kick"
		KEY_H: return "high"
		KEY_N: return "heavy_kick"
		KEY_L: return "block"
		KEY_TAB: return "weapon"
	return ""

func pad_action(code: int) -> String:
	match code:
		JOY_BUTTON_DPAD_LEFT: return "left"
		JOY_BUTTON_DPAD_RIGHT: return "right"
		JOY_BUTTON_DPAD_UP: return "jump"
		JOY_BUTTON_DPAD_DOWN: return "duck"
		JOY_BUTTON_X: return "punch"
		JOY_BUTTON_Y: return "high_punch"
		JOY_BUTTON_A: return "kick"
		JOY_BUTTON_B: return "high"
		JOY_BUTTON_LEFT_SHOULDER: return "heavy"
		JOY_BUTTON_RIGHT_SHOULDER: return "heavy_kick"
		JOY_BUTTON_RIGHT_STICK: return "weapon"
		JOY_BUTTON_LEFT_STICK: return "block"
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
		var action = key_action(event.physical_keycode if event.physical_keycode!=0 else event.keycode)
		if action!="":
			change_control(action,event.pressed)
			get_viewport().set_input_as_handled()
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
	if action == "weapon" and player.weapon > 0:
		if player.attack=="" and player.stun<=0.0:
			player.armed = not player.armed
		else:
			player.weapon_pending = not player.weapon_pending
	elif action in ATTACKS:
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
# Additional high hand and heavy leg moves for each school.
const EXTRA_MOVES = [
	[[0.24,[0.30],122.0,10.0,90.0,18.0,"high_lead","High lead"],[0.48,[0.42],155.0,23.0,70.0,51.0,"power_side","Power side kick"]],
	[[0.27,[0.24,0.56],109.0,12.0,60.0,5.0,"high_chain","High chain punches"],[0.43,[0.43],125.0,19.0,40.0,40.0,"power_front","Power front kick"]],
	[[0.28,[0.32],121.0,12.0,60.0,22.0,"high_reverse","High reverse punch"],[0.56,[0.44],153.0,25.0,50.0,52.0,"power_side","Power side kick"]],
	[[0.27,[0.30],116.0,11.0,60.0,20.0,"high_jab","High jab"],[0.52,[0.42],150.0,25.0,60.0,52.0,"power_round","Power round kick"]]
]
# Weapon hand moves: low sweep, high strike, power strike. Kicks stay school-specific.
const WEAPON_MOVES = [
	[],
	[[0.28,[0.34],145.0,11.0,60.0,16.0,"weapon_low","Nunchaku low sweep"],[0.30,[0.35],150.0,13.0,55.0,21.0,"weapon_high","Nunchaku high swing"],[0.49,[0.28,0.60],156.0,23.0,65.0,32.0,"weapon_power","Nunchaku double swing"]],
	[[0.31,[0.23,0.56],152.0,13.0,60.0,8.0,"weapon_low","Twin low strikes"],[0.32,[0.24,0.57],155.0,15.0,60.0,10.0,"weapon_high","Twin high strikes"],[0.50,[0.22,0.46,0.68],162.0,26.0,65.0,19.0,"weapon_power","Twin flurry"]],
	[[0.34,[0.36],190.0,14.0,40.0,23.0,"weapon_low","Staff low sweep"],[0.36,[0.37],195.0,15.0,40.0,25.0,"weapon_high","Staff high thrust"],[0.54,[0.44],200.0,26.0,55.0,48.0,"weapon_power","Staff power swing"]],
	[[0.25,[0.32],132.0,11.0,65.0,16.0,"weapon_low","Tonfa low strike"],[0.29,[0.35],138.0,13.0,60.0,22.0,"weapon_high","Tonfa high strike"],[0.44,[0.40],145.0,22.0,65.0,40.0,"weapon_power","Tonfa power swing"]],
	[[0.32,[0.35],166.0,14.0,45.0,20.0,"weapon_low","Sword low slash"],[0.35,[0.36],173.0,16.0,45.0,26.0,"weapon_high","Sword high slash"],[0.53,[0.43],180.0,27.0,55.0,46.0,"weapon_power","Sword power slash"]]
]
func move_data(f: Dictionary) -> Array:
	var action: String = f.attack
	var style: int = f.style
	if f.armed and f.weapon>0 and action in HAND_ATTACKS:
		return WEAPON_MOVES[f.weapon][HAND_ATTACKS.find(action)]
	if action=="high_punch":
		return EXTRA_MOVES[style][0]
	if action=="heavy_kick":
		return EXTRA_MOVES[style][1]
	var idx = ["punch","heavy","kick","high"].find(action)
	return MOVES[style][maxi(0,idx)]

func attack(f: Dictionary, action: String):
	if f.hp<=0 or not action in ATTACKS:
		return
	if f.attack!="" or f.stun>0.0:
		if f.queue.size()<5:
			f.queue.append(action)
			f.queue_time = 2.5
		return
	f.linked = f.chain_time>0.0
	f.attack_serial += 1
	f.attack = action
	f.elapsed = 0.0
	f.hit_index = 0
	f.hit = false
	f.last_impact = 0.0
	f.connected = false
	f.counter = f.counter_window>0.0
	if f.counter:
		f.counter_window = 0.0
	var data = move_data(f)
	f.duration = float(data[0])*(0.80 if f.linked else (0.85 if f.counter else 1.0))
	if f == player:
		last_move = ("COUNTER · " if f.counter else "")+str(data[7])

func hit(attacker: Dictionary,target: Dictionary):
	if target.hp <= 0:
		return
	var data = move_data(attacker)
	var reach: float = data[2]
	var damage: float = data[3]/data[1].size()
	var push: float = data[5]
	if attacker.counter:
		damage *= 1.25
		push *= 1.2
	if attacker.linked and target.stun>0 and absf(attacker.x-target.x)<=reach+25.0:
		reach += 25.0
	if absf(attacker.x-target.x)>reach or absf(attacker.y-target.y)>75.0:
		return
	if target.duck and attacker.attack in HIGH_ATTACKS:
		return
	var guarded = target.block and target.guard > 0.0
	if guarded:
		damage *= 0.08
		target.guard = maxf(0.0,target.guard-(10.0 if data[1].size()>1 else 20.0))
		target.counter_window = 0.65
		target.knock = attacker.face*minf(45.0,push*1.5)
		attacker.chain_time = 0.0
	else:
		attacker.connected = true
		attacker.last_impact = attacker.elapsed
		attacker.chain = attacker.chain+1 if attacker.chain_time>0.0 else 1
		attacker.chain_time = 0.82
		damage *= maxf(0.55,1.0-0.045*(attacker.chain-1))
		# Keep the defender in hitstun through the next linked attack, not just the current punch.
		target.stun = 0.43 if attacker.queue.is_empty() else 0.55
		target.stun_max = target.stun
		target.attack = ""
		target.buffer = ""
		target.queue.clear()
		target.counter_window = 0.0
		target.chain_time = 0.0
		target.velocity = 0.0
		var finisher = attacker.attack in ["heavy","heavy_kick"] and attacker.queue.is_empty()
		target.knock = attacker.face*(minf(180.0,push*3.5) if finisher else minf(42.0,push*1.5))
		if attacker == player:
			if combo_time<=0.0:
				combo = 0
				combo_moves.clear()
				damage_total = 0.0
			combo += 1
			combo_time = 1.15
			damage_total += damage
			if attacker.hit_index==1:
				combo_moves.append(attacker.attack)
				last_sequence = combo_moves.duplicate()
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
	f.chain_time = maxf(0.0,f.chain_time-dt)
	f.guard_held = guard
	f.counter_window = maxf(0.0,f.counter_window-dt)
	# Attack out of guard; protect only during the initial wind-up, not the active strike.
	f.block = guard and f.stun<=0.0 and f.y>=FLOOR-1 and (f.attack=="" or (f.counter and f.elapsed<f.duration*0.17))
	f.duck = crouch and f.y>=FLOOR-1 and f.attack==""
	f.guard = minf(100.0,f.guard+dt*(5.0 if f.block else 25.0))
	f.move = movement if f.attack=="" and f.stun<=0.0 and not f.block and not f.duck else 0.0
	var speed: float = [310.0,255.0,225.0,275.0][f.style]
	f.velocity = move_toward(float(f.velocity),f.move*speed,dt*2300.0)
	f.knock = move_toward(float(f.knock),0.0,dt*1300.0)
	f.x = clampf(f.x+(f.velocity+f.knock)*dt,65.0,1215.0)
	f.queue_time = maxf(0.0,f.queue_time-dt)
	if f.queue_time<=0.0:
		f.queue.clear()
	if f.attack=="" and f.stun<=0.0:
		if f.weapon_pending:
			f.armed = not f.armed
			f.weapon_pending = false
		if not f.queue.is_empty():
			var next_attack: String = f.queue.pop_front()
			attack(f,next_attack)
	if jump and f.y>=FLOOR-1 and f.stun<=0.0 and f.attack=="":
		f.vy = -510.0
	f.vy += 1450.0*dt
	f.y = minf(FLOOR,f.y+f.vy*dt)
	if f.y>=FLOOR:
		f.vy = 0.0
	if f.attack!="":
		f.elapsed += dt
		var data = move_data(f)
		var impacts: Array = data[1]
		var progress = f.elapsed/f.duration
		if progress<0.45 and absf(f.x-other.x)>82.0:
			var burst: float = data[4]
			if f.linked and other.stun>0.0 and absf(f.x-other.x)<float(data[2])+110.0:
				burst = maxf(burst,720.0)
			var advance = minf(burst*dt, maxf(0.0,absf(f.x-other.x)-82.0))
			f.x = clampf(f.x+f.face*advance,65.0,1215.0)
		while f.hit_index<impacts.size() and progress>=impacts[f.hit_index]:
			f.hit_index += 1
			hit(f,other)
		var can_link = f.connected and f.hit_index>=impacts.size() and f.elapsed>=f.last_impact+0.055
		if f.elapsed>=f.duration or (not f.queue.is_empty() and can_link):
			f.attack = ""
			f.counter = false
			if f.weapon_pending:
				f.armed = not f.armed
				f.weapon_pending = false
			if not f.queue.is_empty():
				var queued: String = f.queue.pop_front()
				f.queue_time = 2.5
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
	if combo_time<=0.0:
		combo = 0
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
	var player_face = 1.0 if enemy.x>=player.x else -1.0
	var away = move*player_face < -0.15
	var back_guard = away and absf(player.x-enemy.x)<235.0
	step_fighter(player,enemy,dt,move,held.get("jump",false),held.get("duck",false),held.get("block",false) or back_guard)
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
			if enemy.weapon>0 and not enemy.armed and enemy.attack=="" and enemy.stun<=0.0 and rng.randf()<0.12:
				enemy.armed = true
			elif gap<ideal+22:
				var choices: Array = [["punch","kick","high_punch","heavy","high","heavy_kick"],["punch","punch","high_punch","heavy","kick","high"],["heavy","punch","high_punch","kick","high","heavy_kick"],["kick","high","heavy_kick","heavy","punch","high_punch"]][enemy.style]
				if gap>115 and not enemy.armed:
					attack(enemy,"kick" if rng.randf()<0.7 else "high")
				else:
					attack(enemy,choices[rng.randi_range(0,choices.size()-1)])
	step_fighter(enemy,player,dt,ai_move,false,false,ai_guard)
	if absf(player.x-enemy.x)<82 and absf(player.y-enemy.y)<95:
		var mid = (player.x+enemy.x)*0.5
		var face = 1.0 if enemy.x>=player.x else -1.0
		player.x = clampf(mid-face*41.0,65.0,1215.0)
		enemy.x = clampf(mid+face*41.0,65.0,1215.0)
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
	if f.attack!="" and move_data(f)[1].size()==1:
		var peak: float = move_data(f)[1][0]
		strike = smoothstep(0.0,peak,progress) if progress<=peak else 1.0-smoothstep(peak,1.0,progress)
	var anim: String = move_data(f)[6] if f.attack!="" else ""
	var crouch = 45.0 if f.duck else 0.0
	var recoil = -24.0*float(f.stun)/maxf(0.01,f.stun_max) if f.stun>0 else 0.0
	var ground = Vector2(f.x,FLOOR)
	draw_set_transform(ground,0,Vector2(1,0.26))
	draw_circle(Vector2.ZERO,57,Color(0,0,0,0.27))
	draw_set_transform(Vector2(f.x+recoil*face,f.y),0,Vector2(face,1))
	var hip = Vector2(0,-91+crouch+s*2)
	var shoulder = Vector2(7,-167+crouch+s*3)
	var head = shoulder+Vector2(4,-30)
	var backfoot = Vector2(-35+walk*29, -5-maxf(0.0,walk)*14.0)
	var frontfoot = Vector2(40-walk*29,-5-maxf(0.0,-walk)*14.0)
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
	if f.armed and f.attack in HAND_ATTACKS:
		var level = 47.0 if f.attack=="punch" else (-22.0 if f.attack=="high_punch" else 8.0)
		var pulse = sin(fmod(progress*2.0,1.0)*PI) if f.attack=="heavy" and f.weapon in [1,2] else strike
		hand = hand.lerp(shoulder+Vector2(87,level),pulse)
		elbow = elbow.lerp(shoulder+Vector2(48,level*0.6+12),pulse)
		hand2 = hand2.lerp(shoulder+Vector2(16,-9),pulse)
	if not f.armed or f.attack not in HAND_ATTACKS:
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
			var snap = pow(clampf(strike,0.0,1.0),0.65)
			var a = snap
			match anim:
				"chain","high_chain":
					var phase = progress*(2.0 if anim=="high_chain" else 3.0)
					var pulse = sin(fmod(phase,1.0)*PI)
					if int(phase)%2==0:
						hand = hand.lerp(shoulder+Vector2(94,-19 if anim=="high_chain" else 36),pulse)
						elbow = elbow.lerp(shoulder+Vector2(56,16),pulse)
					else:
						hand2 = hand2.lerp(shoulder+Vector2(84,-18 if anim=="high_chain" else 34),pulse)
						elbow2 = elbow2.lerp(shoulder+Vector2(47,16),pulse)
				"lead","jab","high_lead","high_jab":
					hand = hand.lerp(shoulder+Vector2(106,-25 if anim.begins_with("high") else 38),a)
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
				"reverse","high_reverse":
					hand2 = hand2.lerp(shoulder+Vector2(90,-25 if anim=="high_reverse" else 38),a)
					elbow2 = elbow2.lerp(shoulder+Vector2(45,21),a)
					hand += Vector2(-48,47)*a
				"chop":
					hand = hand.lerp(shoulder+Vector2(92,-15+cos(progress*PI)*40),a)
					elbow = elbow.lerp(shoulder+Vector2(53,-13),a)
				"stopkick","lowkick","frontkick","sidekick","roundkick","roundhigh","power_side","power_front","power_round":
					var level: float = {"stopkick":42.0,"lowkick":58.0,"frontkick":-19.0,"sidekick":-85.0,"roundkick":40.0,"roundhigh":-90.0,"power_side":-55.0,"power_front":-32.0,"power_round":-60.0}[anim]
					if f.attack=="kick":
						level = maxf(level,40.0)
					elif f.attack=="high":
						level = minf(level,-85.0)
					var chamber = strike
					var extension = pow(chamber,1.5)
					frontknee = frontknee.lerp(hip+Vector2(49,level*0.55),chamber)
					frontfoot = frontfoot.lerp(hip+Vector2(125 if anim!="lowkick" else 100,level),extension)
					if anim in ["roundkick","roundhigh","power_round"]:
						backfoot.x -= 14*a
						hand2 += Vector2(-28,35)*a
					else:
						hand2 += Vector2(-15,8)*a
					shoulder.x -= a*18
					head.x -= a*18
		if f.block and f.attack=="":
			hand = shoulder+Vector2(25,-28)
			hand2 = shoulder+Vector2(15,-13)
	# Blend pose across attack cancels rather than snapping back to idle.
	var pose = [hip,shoulder,head,backfoot,frontfoot,backknee,frontknee,elbow,hand,elbow2,hand2]
	var pose_key = "preview" if mode=="menu" else ("p1" if f==player else "p2")
	var previous: Dictionary = pose_cache.get(pose_key,{})
	var serial: int = f.attack_serial
	if not previous.is_empty():
		var old: Array = previous.pose
		if previous.serial!=serial:
			previous = {"serial":serial,"pose":old,"from":old}
		if previous.has("from") and f.attack!="" and f.elapsed<0.075:
			var blend = smoothstep(0.0,0.075,f.elapsed)
			for i in range(pose.size()):
				pose[i] = previous["from"][i].lerp(pose[i],blend)
		else:
			previous.erase("from")
	previous["serial"] = serial
	previous["pose"] = pose
	pose_cache[pose_key] = previous
	hip=pose[0]; shoulder=pose[1]; head=pose[2]; backfoot=pose[3]; frontfoot=pose[4]
	backknee=pose[5]; frontknee=pose[6]; elbow=pose[7]; hand=pose[8]; elbow2=pose[9]; hand2=pose[10]
	var size_scale = 1.18
	var rotation = -face*1.36 if f.hp<=0 else 0.0
	var base = Transform2D(rotation,Vector2(face*size_scale,size_scale),0.0,Vector2(f.x+recoil*face,f.y-(16 if f.hp<=0 else 0)))
	var far_tint = Color(0.72,0.76,0.79)
	var suit: Color = OUTFITS[f.outfit]
	var skin_tint = Color("#ffd4ae") if f.outfit!=2 else Color("#cead8e")
	var leg_tint = suit.darkened(0.20) if f.style==0 else Color("#5e6570") if f.style==3 else suit.darkened(0.45)
	var torso_tint = suit
	var far_shoulder = shoulder+Vector2(-16,4)
	var near_shoulder = shoulder+Vector2(12,0)
	var far_hip = hip+Vector2(-10,0)
	var near_hip = hip+Vector2(10,0)
	rig_segment(base,"thigh",far_hip,backknee,32,leg_tint*far_tint)
	rig_segment(base,"shin",backknee,backfoot,24,leg_tint*far_tint)
	rig_piece(base,"shoe",backfoot+Vector2(-11,-12),Vector2(35,20),far_tint)
	rig_segment(base,"sleeve",far_shoulder,elbow2,25,torso_tint*far_tint)
	rig_segment(base,"forearm",elbow2,hand2,19,skin_tint*far_tint)
	rig_piece(base,"fist",hand2-Vector2(10,9),Vector2(23,19),skin_tint*far_tint)
	rig_segment(base,"thigh",near_hip,frontknee,33,leg_tint)
	rig_segment(base,"shin",frontknee,frontfoot,25,leg_tint)
	rig_piece(base,"shoe",frontfoot+Vector2(-11,-12),Vector2(37,21),Color.WHITE)
	# Garment art follows shoulder/hip orientation, not a flat rectangle.
	var spine = hip-shoulder
	var torso_transform = base*Transform2D(spine.angle()-PI/2.0,shoulder)
	draw_set_transform_matrix(torso_transform)
	var torso_asset = "jacket" if f.style==0 or f.style==3 else "gi"
	draw_texture_rect(RIG[torso_asset],Rect2(-30,-10,63,spine.length()+24),false,torso_tint)
	rig_piece(base,"neck",head+Vector2(-12,13),Vector2(26,25),skin_tint)
	var head_asset: String = ["head_0","head_1","head_2","head_3"][f.outfit]
	rig_piece(base,head_asset,head-Vector2(23,29),Vector2(51,58),skin_tint)
	rig_segment(base,"sleeve",near_shoulder,elbow,27,torso_tint)
	rig_segment(base,"forearm",elbow,hand,20,skin_tint)
	rig_piece(base,"fist",hand-Vector2(10,9),Vector2(24,20),skin_tint)
	draw_set_transform_matrix(base)
	if f.armed:
		draw_weapon(hand,int(f.weapon),strike,anim,progress,hand2)
	draw_set_transform(Vector2.ZERO)

func rig_segment(base: Transform2D, part: String, start: Vector2, end: Vector2, width: float, tint: Color):
	var d = end-start
	draw_set_transform_matrix(base*Transform2D(d.angle(),start))
	draw_texture_rect(RIG[part],Rect2(-width*0.19,-width*0.5,d.length()+width*0.40,width),false,tint)

func rig_piece(base: Transform2D, part: String, pos: Vector2, dimensions: Vector2, tint: Color):
	draw_set_transform_matrix(base)
	draw_texture_rect(RIG[part],Rect2(pos,dimensions),false,tint)

func draw_weapon(hand: Vector2,weapon: int,strike: float,anim: String,progress: float,other_hand: Vector2):
	var angle = -0.65
	match anim:
		"weapon_low": angle = lerpf(-0.9,1.1,strike)
		"weapon_high": angle = lerpf(-1.6,0.05,strike)
		"weapon_power": angle = -1.9+progress*TAU if weapon in [1,2] else lerpf(-1.9,1.1,strike)
	var v = Vector2(cos(angle),sin(angle))
	match weapon:
		1,2:
			var tip = hand+v*37
			limb(hand,tip,8,Color("#95603b"))
			var chain = tip+Vector2(10,7)
			draw_line(tip,chain,Color("#c2c6bf"),4,true)
			limb(chain,chain+Vector2(18,32).rotated(strike*3.0),8,Color("#a46c40"))
			if weapon==2:
				var second = other_hand+v.rotated(0.9)*35
				limb(other_hand,second,8,Color("#95603b"))
				var link = second+Vector2(8,6)
				draw_line(second,link,Color("#c2c6bf"),4,true)
				limb(link,link+Vector2(18,29).rotated(-progress*TAU),8,Color("#a46c40"))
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
		text_at(Vector2(38,685),"ARROWS/WASD   T G B PUNCH   Y H N KICK   TAB WEAPON   BACK GUARD",19,Color("#e2d5b8"))
	if player.counter_window>0 and player.attack=="":
		centered(Vector2(640,152),"COUNTER READY",23,Color("#f5d58b"))
	if combo_time>0 and combo>1:
		centered(Vector2(640,191),str(combo)+" HIT COMBO  /  "+str(roundi(damage_total))+" DMG",29,Color("#f5d58b"))
	if training and not last_sequence.is_empty():
		var keys = PackedStringArray()
		for action in last_sequence:
			keys.append(["T","G","B","Y","H","N"][ATTACKS.find(action)])
		centered(Vector2(640,259),"HITS: "+" > ".join(keys),20,Color("#d8e2c7"))
	if player.attack!="" and last_move!="":
		centered(Vector2(640,230),last_move,24,Color("#f5d58b"))
	for item in CONTROLS:
		if not touch_mode:
			break
		var rect: Rect2 = item[1]
		var active = held.get(item[0],false)
		draw_rect(rect,Color(0.12,0.22,0.22,0.85) if active else Color(0.04,0.08,0.09,0.57))
		draw_rect(rect,Color("#b0b6a7"),false,2)
		centered(rect.get_center()+Vector2(0,7),item[2],16,Color("#f2e5c6"))
	if message_time>0:
		centered(Vector2(640,280),message,64,Color("#f5d58b"))
