extends Node3D
var city=preload("res://scripts/world/city.gd").new()
var actors=preload("res://scripts/player/actors.gd").new()
var life=preload("res://scripts/core/life.gd").new()
var ui=preload("res://scripts/ui/hud.gd").new()
var menus=preload("res://scripts/ui/menus.gd").new()
var street=preload("res://scripts/world/street.gd").new()
var active=false
var autosave=0.0
var jump=false
var keys={KEY_E:"use",KEY_F:"car",KEY_I:"bag",KEY_M:"map",KEY_P:"phone",KEY_ESCAPE:"pause",KEY_V:"view",KEY_J:"jobs",KEY_TAB:"stats",KEY_SPACE:"jump",KEY_X:"engine",KEY_L:"lights",KEY_H:"horn",KEY_G:"phone",KEY_R:"use",KEY_F2:"hud"}
var horn=AudioStreamPlayer.new()
var clock=0.0

func _ready():
	for n in [city,actors,life,menus,ui,horn,street]: add_child(n)
	life.reset(0)
	city.build(life.data.places)
	actors.models=life.data.cars
	actors.build(city)
	street.setup(self)
	ui.init(self)
	menus.g=self
	menus.u=ui
	life.message.connect(ui.toast)
	menus.load_settings()
	actors.hero.position=life.s.pos
	actors.car.position=life.s.car
	city.daylight(9,false)
	menus.show_page("home")
	if not OS.is_userfs_persistent(): ui.toast("Браузер может удалить сохранения после выхода")
	var wav=AudioStreamWAV.new()
	wav.mix_rate=22050
	var bytes=PackedByteArray()
	for i in 5500:
		bytes.append(int(45*(sin(i*.125)+sin(i*.16))*(1-i/5500.0))&255)
	wav.data=bytes
	horn.stream=wav

func start(mode,slot=0):
	if mode<0:
		var old=SaveManager.read(slot)
		if old.is_empty():
			ui.toast("Нет сохранения")
			return
		life.s=old
	else: life.reset(mode)
	var s=life.s
	actors.hero.position=s.pos
	actors.hero.velocity=Vector3.ZERO
	actors.car.position=s.car
	actors.car.rotation.y=s.angle
	actors.model(s.model)
	actors.seat(s.driving)
	actors.yaw=s.yaw
	actors.first=false
	actors.pitch=-.28
	actors.engine=true
	actors.dress(life.data.colors[s.outfit])
	active=true
	ui.hide_hud=false
	ui.close()
	ui.toast("Идите к метке «Экспресс» и возьмите заказ" if mode>=0 else "Игра загружена")

func save_game(slot=0):
	var s=life.s
	s.pos=actors.hero.position
	s.yaw=actors.yaw
	s.car=actors.car.position
	s.angle=actors.car.rotation.y
	autosave=0
	return SaveManager.write(s,slot)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and active:
		save_game()
		ui.held.clear()
		ui.stick=Vector2.ZERO

func body():
	return actors.car if life.s.driving else actors.hero

func nearby():
	if body().position.x>100: return 2
	for i in life.data.places.size():
		if body().position.distance_to(life.point(i))<3.25: return i
	return -1

func hint():
	var i=nearby()
	if life.s.driving: return "Авто • выйти" if ui.touch else "F   Выйти     X   Мотор     L   Фары"
	if i>=0:
		return ("Дело   " if ui.touch else "E   ")+("Передать посылку" if life.s.job==i else life.data.places[i][0])
	var who=street.closest()
	if who>=0: return ("Дело   " if ui.touch else "E   ")+street.names_list[who]
	if actors.car.position.distance_to(body().position)<4: return "Авто • сесть" if ui.touch else "F   За руль"
	if life.s.job<0 and life.s.gps==0: return "Первый заказ   •   найдите «Экспресс»" if life.s.done==0 else "Вернитесь за заказом в «Экспресс»"
	return ""

func toggle_car():
	var s=life.s
	if s.driving:
		for off in [Vector3(1.9,0,0),Vector3(-1.9,0,0),Vector3(0,0,3.2),Vector3(0,0,-3.2)]:
			var p=actors.car.position+actors.car.basis*off
			var q=PhysicsShapeQueryParameters3D.new()
			q.shape=BoxShape3D.new()
			q.shape.size=Vector3(.74,1.94,.74)
			q.transform.origin=p+Vector3.UP*1.04
			if get_world_3d().direct_space_state.intersect_shape(q).is_empty():
				actors.hero.position=p+Vector3.UP*.06
				s.driving=false
				actors.seat(false)
				return
		ui.toast("Нет места для выхода")
	elif actors.car.position.distance_to(body().position)<4:
		s.driving=true
		actors.seat(true)
	else: ui.toast("Подойдите к жёлтой машине")

func back():
	if not active: menus.show_page("home")
	if not OS.is_userfs_persistent(): ui.toast("Браузер может удалить сохранения после выхода")
	else: ui.close()

func action(a):
	if ui.page!="":
		if a=="pause" and ui.page!="home": back()
		return
	var s=life.s
	if s.driving and a=="run": a="lights"
	if s.driving and a=="duck": a="engine"
	match a:
		"pause","phone","map","bag","stats","jobs": menus.show_page(a)
		"view": actors.first=not actors.first
		"hud": ui.hide_hud=not ui.hide_hud
		"car": toggle_car()
		"jump": jump=true
		"engine": actors.engine=not actors.engine
		"lights":
			for l in actors.lights: l.visible=not l.visible
		"horn": horn.play()
		"use":
			if s.driving:
				horn.play()
				return
			var i=nearby()
			if i<0 and street.closest()>=0: street.chat(street.closest())
			elif i<0: ui.toast("Встаньте на цветную площадку")
			elif s.job==i: life.delivery()
			elif i==0:
				if s.job==-1: life.delivery()
				else: s.gps=s.job
			else: menus.place(i)

func _input(e):
	if e is InputEventScreenTouch and not e.pressed and ui.finger==e.index:
		ui.finger=-1
		ui.stick=Vector2.ZERO

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		var k=e.physical_keycode
		if keys.has(k): action(keys[k])
		elif ui.page=="" and k>=KEY_1 and k<=KEY_3: life.eat(k-KEY_1)
	if ui.page!="": return
	if e is InputEventScreenTouch:
		if e.pressed and e.position.x<ui.size.x*.45:
			ui.finger=e.index
			ui.origin=e.position
		elif not e.pressed and ui.finger==e.index:
			ui.finger=-1
			ui.stick=Vector2.ZERO
	if e is InputEventScreenDrag:
		if e.index==ui.finger: ui.stick=((e.position-ui.origin)/65).limit_length()
		else: rotate_view(e.relative)
	elif e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not ui.touch:
		rotate_view(e.relative)

func rotate_view(diff):
	actors.yaw-=diff.x*.005*ui.sensitivity
	actors.pitch=clampf(actors.pitch-diff.y*.004*ui.sensitivity,-1.15,.42)
	actors.drag=1.5

func down(k):
	return Input.is_physical_key_pressed(k)

func _physics_process(d):
	if not active:
		clock+=d
		actors.cam.position=Vector3(30+sin(clock*.1)*5,24,51)
		actors.cam.look_at(Vector3(-6,7,-24))
		return
	if ui.page!="": return
	autosave+=d
	if autosave>120: save_game()
	var s=life.s
	life.tick(d)
	street.update(d)
	city.daylight(fmod(s.time/60,24),s.rain)
	var v=Vector2(int(down(KEY_D))-int(down(KEY_A)),int(down(KEY_S))-int(down(KEY_W)))
	v=(v+ui.stick).limit_length()
	if s.driving: actors.drive(d,v,down(KEY_SPACE) or ui.held.get("jump",false),s)
	else: actors.walk(d,v,down(KEY_SHIFT) or ui.held.get("run",false),down(KEY_CTRL) or ui.held.get("duck",false),jump,s)
	jump=false
	actors.camera(s.driving)
	if s.driving and s.race>=0:
		s.gps=menus.route[s.race]
		var goal=life.point(menus.route[s.race])
		if body().position.distance_to(goal)<6.5:
			s.race+=1
			if s.race==menus.route.size():
				s.race=-1
				s.gps=maxi(0,s.job)
				if s.best==0 or s.timer<s.best: s.best=s.timer
				var prize=500 if s.timer<45 else 140
				s.cash+=prize
				ui.toast("Финиш   %.1f с   +%d руб."%[s.timer,prize])
			else:
				s.gps=menus.route[s.race]
				ui.toast("Ворота %d из %d"%[s.race,menus.route.size()])
