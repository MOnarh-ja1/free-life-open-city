extends Node
var city
var hero
var car
var limbs=[]
var shirt
var cam=Camera3D.new()
var yaw=0.0
var pitch=-.28
var first=false
var speed=0.0
var phase=0.0
var lights=[]
var engine=true
var models
var shell=Node3D.new()
var cooldown=0.0
var drag=0.0

func person(parent,c,skin="bc744f"):
	var parts=[]
	for a in [-1,1]:
		var leg=Node3D.new()
		parent.add_child(leg)
		leg.position=Vector3(.145*a,.82,0)
		city.box(Vector3(0,-.37,0),Vector3(.23,.72,.28),"26345b",leg)
		city.box(Vector3(0,-.745,-.05),Vector3(.25,.15,.4),"faf6e9",leg)
		parts.append(leg)
		var arm=Node3D.new()
		parent.add_child(arm)
		arm.position=Vector3(.39*a,1.36,0)
		city.box(Vector3(0,-.19,0),Vector3(.18,.37,.31),c,arm)
		city.box(Vector3(0,-.48,0),Vector3(.16,.27,.25),skin,arm)
		parts.append(arm)
	city.box(Vector3(0,1.12,0),Vector3(.61,.68,.39),c,parent)
	city.box(Vector3(0,1.68,0),Vector3(.45,.44,.44),skin,parent)
	city.box(Vector3(0,1.9,.02),Vector3(.49,.19,.49),"32233a",parent)
	city.box(Vector3(0,1.75,.18),Vector3(.48,.25,.13),"32233a",parent)
	for a in [-1,1]: city.box(Vector3(.1*a,1.7,-.226),Vector3(.045,.065,.02),"202239",parent)
	return parts

func vehicle(parent,c):
	city.box(Vector3(0,.64,0),Vector3(1.96,.66,4.2),c,parent)
	city.box(Vector3(0,1.23,.18),Vector3(1.71,.66,2.38),"234267",parent)
	city.box(Vector3(0,1.59,.18),Vector3(1.8,.14,2.44),c,parent)
	city.box(Vector3(0,1.23,.27),Vector3(1.75,.66,.15),c,parent)
	city.box(Vector3(0,.54,-2.11),Vector3(.82,.26,.04),"1d263d",parent)
	city.box(Vector3(0,.6,2.11),Vector3(.56,.19,.04),"ffffff",parent)
	for a in [-1,1]:
		city.box(Vector3(a*.67,.76,-2.11),Vector3(.48,.2,.05),"fff3ae",parent)
		city.box(Vector3(a*.67,.76,2.11),Vector3(.5,.2,.05),"ff2436",parent)
		for b in [-1,1]:
			var wheel=MeshInstance3D.new()
			wheel.mesh=CylinderMesh.new()
			wheel.mesh.top_radius=.41
			wheel.mesh.bottom_radius=.41
			wheel.mesh.height=.28
			wheel.mesh.radial_segments=12
			wheel.material_override=city.mat("192036")
			parent.add_child(wheel)
			wheel.position=Vector3(.91*a,.42,b*1.35)
			wheel.rotation.z=PI/2
			city.box(Vector3(1.06*a,.42,b*1.35),Vector3(.04,.31,.31),"bdcbd5",parent)

func build(world):
	city=world
	hero=CharacterBody3D.new()
	city.add_child(hero)
	city.solid(Vector3.UP,Vector3(.69,1.96,.69),hero)
	limbs=person(hero,"ff623d")
	shirt=hero.get_child(5)
	city.box(Vector3(0,1.14,.28),Vector3(.49,.57,.24),"213150",hero)
	city.box(Vector3(0,1.09,.41),Vector3(.37,.2,.03),"ffba45",hero)
	car=CharacterBody3D.new()
	city.add_child(car)
	city.solid(Vector3(0,.85,0),Vector3(2,1.64,4.2),car)
	car.add_child(shell)
	vehicle(shell,"ffac22")
	for a in [-1,1]:
		var l=SpotLight3D.new()
		car.add_child(l)
		l.position=Vector3(.7*a,.83,-2.2)
		l.spot_range=23
		l.visible=false
		l.light_energy=5
		lights.append(l)
	city.add_child(cam)
	cam.far=320
	cam.near=.075

func dress(c):
	shirt.material_override=city.mat(c)
	for i in [1,3]: limbs[i].get_child(0).material_override=city.mat(c)

func seat(on):
	hero.visible=not on
	hero.collision_layer=0 if on else 1
	hero.collision_mask=0 if on else 1
	yaw=car.rotation.y
	speed=0

func model(i):
	var spec=models[i]
	shell.get_child(0).material_override=city.mat(spec[1])
	shell.get_child(2).material_override=city.mat(spec[1])
	for j in [1,2,3]:
		var part=shell.get_child(j)
		part.scale.z=[2.38,1.78,3.15][i] if j!=3 else .15
		part.position.z=[.18,.32,.38][i]
		part.scale.y=[.66,.47,.86][i] if j!=2 else .14
		part.position.y=[1.59,1.39,1.8][i] if j==2 else [1.23,1.13,1.33][i]

func drive(d,v,brake,s):
	var spec=models[s.model]
	var top=spec[2]*(1.2 if s.tuned[s.model] else 1.0)*(.42+.0058*s.health)
	cooldown-=d
	var power=engine and s.fuel>0
	speed=move_toward(speed,-v.y*(top if v.y<0 else 8) if power and not brake else 0.0,d*(26 if brake else spec[3]))
	car.rotation.y-=v.x*d*clampf(speed*.34,-1.7,1.7)
	car.velocity=-car.basis.z*speed
	if car.move_and_slide():
		if absf(speed)>6 and cooldown<=0 and s.mode!=3:
			s.health=maxf(0,s.health-absf(speed)*.85)
			cooldown=1
		speed*=.4
	if s.mode!=3: s.fuel=maxf(0,s.fuel-absf(speed)*d*.018*spec[5])
	drag-=d
	if drag<=0: yaw=lerp_angle(yaw,car.rotation.y,d*4)

func walk(d,v,run,duck,jump,s):
	var fast=run and s.stamina>2 and not duck and v.length()>.1
	s.stamina=clampf(s.stamina+d*(-12 if fast else 7),0,100)
	var dir=Vector3(v.x,0,v.y).rotated(Vector3.UP,yaw)
	hero.scale.y=.68 if duck else 1.0
	if dir.length()>.1: hero.rotation.y=atan2(-dir.x,-dir.z)
	var vel=dir*(2 if duck else (8 if fast else 4.5))
	vel.y=hero.velocity.y-22*d
	if hero.is_on_floor(): vel.y=7 if jump else -.5
	hero.velocity=vel
	hero.move_and_slide()
	phase+=d*vel.length()*2.2
	for i in 4: limbs[i].rotation.x=sin(phase)*dir.length()*.58*([1,-1,-1,1][i])

func camera(on):
	var body=car if on else hero
	var p=body.position+Vector3.UP*(1.85 if on else 1.58*hero.scale.y)
	cam.rotation=Vector3(pitch,yaw,0)
	hero.visible=not on and not first
	if first:
		cam.position=p
	else:
		var end=p+cam.basis.z*(8 if on else 4.9)
		var ray=PhysicsRayQueryParameters3D.create(p,end,1,[body.get_rid()])
		var hit=city.get_world_3d().direct_space_state.intersect_ray(ray)
		cam.position=hit.position-cam.basis.z*.22 if hit else end
