extends Node
func _ready():
	var g=load("res://scenes/main/main.tscn").instantiate()
	add_child(g)
	g.start(0)
	await get_tree().physics_frame
	g.action("car")
	assert(g.life.s.driving)
	g.actors.drive(.2,Vector2.UP,false,g.life.s)
	assert(g.actors.speed>0)
	g.action("car")
	assert(not g.life.s.driving)
	g.actors.hero.position=g.life.point(0)
	g.action("use")
	assert(g.life.s.job==3)
	g.actors.hero.position=g.life.point(3)
	g.action("use")
	assert(g.life.s.cash==760)
	g.menus.show_page("store")
	g.ui.stack.get_child(1).pressed.emit()
	assert(g.life.s.cash==735 and g.life.s.bag[0]==2)
	g.life.eat(0)
	assert(g.life.s.water==100)
	assert(g.save_game(99))
	g.start(-1,99)
	assert(g.life.s.cash==735 and g.life.s.done==1)
	for id in ["auto","phone","map","shop","jobs","cafe","bank","flat","stats","settings","help","pause","bag"]:
		g.menus.show_page(id)
		await get_tree().process_frame
	for i in range(1,10): g.menus.place(i)
	g.ui.close()
	g.start(2)
	g.action("car")
	g.menus.show_page("auto")
	g.ui.stack.get_child(4).pressed.emit()
	assert(g.life.s.model==1 and g.life.s.cash==996800)
	g.ui.stack.get_child(1).pressed.emit()
	for gate in g.menus.route:
		g.actors.car.position=g.life.point(gate)
		await get_tree().physics_frame
		await get_tree().physics_frame
	assert(g.life.s.race==-1 and g.life.s.best>0)
	g.start(0)
	g.actors.hero.position=g.life.point(2)
	g.action("use")
	g.ui.stack.get_child(0).pressed.emit()
	assert(g.body().position.x>100)
	g.life.s.rain=true
	g.life.s.time=1360
	g.life.s.business=true
	for i in 100: g.life.tick(.625)
	assert(g.life.s.bank>0 and g.life.s.cash==360)
	SaveManager.erase(99)
	for i in 12: await get_tree().physics_frame
	print("SMOKE OK")
	get_tree().quit()
