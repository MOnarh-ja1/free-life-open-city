extends Node
var g
var walkers=[]
var cars=[]
var lamps=[]
var elapsed=0.0
var names_list=["Лена","Антон","Майя","Денис"]
var sofa=Node3D.new()
var room=Vector3(230,0,0)
var drops=MultiMeshInstance3D.new()

func setup(game):
	g=game
	var city=g.city
	for i in 4:
		var npc=Node3D.new()
		city.add_child(npc)
		var limbs=g.actors.person(npc,g.life.data.colors[(i+1)%5],["f3b283","965137","c48159","fdc69a"][i])
		var label=Label3D.new()
		npc.add_child(label)
		label.position.y=2.45
		label.text=names_list[i]
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size=55
		label.visibility_range_end=14
		walkers.append([npc,limbs])
	for i in 8:
		var vehicle=StaticBody3D.new()
		city.add_child(vehicle)
		g.actors.vehicle(vehicle,g.life.data.colors[i%5])
		city.solid(Vector3(0,.84,0),Vector3(2,1.58,4.2),vehicle)
		cars.append([vehicle,i*42.0])
	for k in 4:
		var p=Vector3(45,0,5).rotated(Vector3.UP,k*PI/2)
		city.box(p+Vector3.UP*1.6,Vector3(.17,3.2,.17),"24344a")
		city.box(p+Vector3.UP*3.4,Vector3(.6,1.15,.6),"192036")
		var head=Node3D.new()
		city.add_child(head)
		head.position=p+Vector3.UP*3.4
		city.box(Vector3.ZERO,Vector3(.63,.39,.63),"45efba",head)
		lamps.append(head.get_child(0))
	build_room(city)
	city.bake()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=BoxMesh.new()
	mm.mesh.size=Vector3(.015,.42,.015)
	mm.instance_count=320
	drops.multimesh=mm
	drops.material_override=city.mat("a1d6f9")
	city.add_child(drops)
	drops.visible=false
	update(0)

func build_room(city):
	for wall in [[Vector3(0,-.2,0),Vector3(12,.4,12),"d8a878"],[Vector3(0,2,-6),Vector3(12,4,.2),"569ca7"],[Vector3(0,2,6),Vector3(12,4,.2),"efe0c8"],[Vector3(6,2,0),Vector3(.2,4,12),"efe0c8"],[Vector3(-6,2,0),Vector3(.2,4,12),"efe0c8"],[Vector3(0,4,0),Vector3(12,.2,12),"fff2d6"],[Vector3(-3,.35,-3),Vector3(3,.7,4),"eee4da"],[Vector3(4,.98,-4),Vector3(2,1.96,1.4),"915842"]]:
		city.box(room+wall[0],wall[1],wall[2])
		city.solid(room+wall[0],wall[1])
	city.box(room+Vector3(-3,.76,-2.35),Vector3(3,.16,2.7),"419faf")
	city.box(room+Vector3(-3,.8,-4.42),Vector3(2,.2,.79),"fff2d6")
	city.box(room+Vector3(0,1.3,5.86),Vector3(2,2.6,.12),"915842")
	city.box(room+Vector3(0,.02,0),Vector3(4,.04,3),"ffba45")
	city.add_child(sofa)
	sofa.position=room+Vector3(4,0,1)
	city.box(Vector3(0,.4,0),Vector3(1.7,.8,3.5),"ff623d",sofa)
	city.box(Vector3(.76,.88,0),Vector3(.4,1.2,3.5),"ff623d",sofa)

func closest():
	for i in walkers.size():
		if walkers[i][0].position.distance_to(g.body().position)<2.6: return i
	return -1

func chat(i):
	var u=g.ui
	var s=g.life.s
	var level=s.friends[i]
	u.open("chat",names_list[i])
	u.line("Дружба   %d / 10"%level)
	u.line(["Привет! Ты уже видел парк на северо-западе?","Если пойдёт дождь, в кофейне выручка вдвое выше.","Не забудь про аренду в полночь.","В «Экспрессе» доплачивают за скорость."][i])
	if level<10:
		u.opt("Поговорить   /   15 мин",func():
			for j in 15: g.life.tick(.625)
			s.friends[i]+=1
			u.close()
			u.toast("Дружба +1"))
		if s.bag[2]>0:
			u.opt("Угостить яблоком",func():s.bag[2]-=1;s.friends[i]=mini(10,level+3);u.close())
	else:
		u.opt("Отдохнуть вместе   /   30 мин",func():
			for j in 30: g.life.tick(.625)
			s.energy=minf(100,s.energy+30)
			u.close())

func update(d):
	elapsed+=d
	sofa.visible=g.life.s.sofa
	for i in walkers.size():
		var pair=walkers[i]
		var step=fmod(elapsed*1.35+i*13,48)
		pair[0].position=Vector3(5.65,0,8+absf(step-24)).rotated(Vector3.UP,i*PI/2)
		pair[0].rotation.y=i*PI/2+(PI if step>24 else 0)
		for j in 4: pair[1][j].rotation.x=sin(elapsed*5+i)*.37*[1,-1,-1,1][j]
	for i in 4:
		var green=int(elapsed/7)%2==i%2
		lamps[i].material_override=g.city.mat("45efba" if green else "ff2436")
		lamps[i].position.y=-.24 if green else .24
	for pair in cars:
		var dist=pair[1]
		var side=int(dist/84)%4
		var along=fmod(dist,84)
		var vehicle=pair[0]
		vehicle.rotation.y=side*PI/2
		vehicle.position=Vector3(42,0,42-along).rotated(Vector3.UP,vehicle.rotation.y)
		var ahead=vehicle.position-vehicle.basis.z*3.5
		if int(elapsed/7)%2!=side%2 and along>=34 and along<35: continue
		if ahead.distance_to(g.actors.car.position)<4.4 or ahead.distance_to(g.body().position)<3.5: continue
		var blocked=false
		for other in cars:
			if other!=pair and fposmod(other[1]-dist,336)<6: blocked=true
		if not blocked: pair[1]=fmod(dist+d*7,336)
	drops.visible=g.life.s.rain and g.body().position.x<100
	if drops.visible:
		drops.position=g.body().position
		for i in 320:
			var p=Vector3(fposmod(i*2.83,20)-10,fposmod(i*8.15-elapsed*14,12),fposmod(i*4.77,20)-10)
			drops.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
