extends Node3D
var materials={}
var batches={}
var cube=BoxMesh.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var signs=[]
var rng=RandomNumberGenerator.new()
var walls=[]
var sky=ProceduralSkyMaterial.new()

func mat(c):
	if not materials.has(c):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(c)
		m.roughness=0.82
		materials[c]=m
	return materials[c]

func box(p,s,c,parent=null,angle=0.0):
	var tr=Transform3D(Basis(Vector3.UP,angle).scaled_local(s),p)
	if parent==null:
		if not batches.has(c): batches[c]=[]
		batches[c].append(tr)
		return
	var o=MeshInstance3D.new()
	o.mesh=cube
	o.material_override=mat(c)
	parent.add_child(o)
	o.transform=tr

func solid(p,s,parent=null):
	if parent==null:
		parent=StaticBody3D.new()
		add_child(parent)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=s
	shape.position=p
	parent.add_child(shape)

func bake():
	for c in batches:
		var b=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=cube
		mm.instance_count=batches[c].size()
		for i in mm.instance_count: mm.set_instance_transform(i,batches[c][i])
		b.multimesh=mm
		b.material_override=mat(c)
		add_child(b)
	batches.clear()

func tree(p):
	box(p+Vector3(0,1.3,0),Vector3(.36,2.6,.36),"915842")
	solid(p+Vector3.UP,Vector3(.4,2,.4))
	var h=rng.randf_range(3.1,4.4)
	box(p+Vector3(0,h,0),Vector3(2.4,h,2.4),"31996e",null,.45)
	box(p+Vector3(.3,h*1.38,0),Vector3(2,2,2),"73c969",null,.8)

func tower(p,w,d,n,c):
	var h=n*3.3
	var key="wall"+c
	if not materials.has(key):
		var m=ShaderMaterial.new()
		m.shader=preload("res://shaders/facade.gdshader")
		m.set_shader_parameter("paint",Color(c))
		materials[key]=m
		walls.append(m)
	box(p+Vector3.UP*h/2,Vector3(w,h,d),key)
	solid(p+Vector3.UP*h/2,Vector3(w,h,d))
	box(p+Vector3.UP*(h+.2),Vector3(w+.55,.4,d+.55),"fff2d6")
	box(p+Vector3.UP*(h+1),Vector3(w*.47,1.8,d*.5),"7591a1")
	for side in [-1,1]:
		box(p+Vector3(side*w*.5,2.9,0),Vector3(2,.27,d-.6),c)
		box(p+Vector3(0,2.9,side*d*.5),Vector3(w-.6,.27,2),c)

func build(places):
	rng.seed=75
	var we=WorldEnvironment.new()
	add_child(we)
	we.environment=env
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d4e4ff")
	env.fog_enabled=true
	env.fog_density=.003
	add_child(sun)
	sun.rotation_degrees=Vector3(-47,-38,0)
	sun.shadow_enabled=not OS.has_feature("web")
	sun.directional_shadow_max_distance=58
	box(Vector3(0,-.55,0),Vector3(174,1,174),"49546a")
	solid(Vector3(0,-.5,0),Vector3(174,1,174))
	for k in range(-80,81,40):
		for j in range(-78,80,4):
			if abs(j-round(j/40.0)*40)>5:
				box(Vector3(k,-.025,j),Vector3(.13,.02,2),"ffe294")
				box(Vector3(j,-.025,k),Vector3(2,.02,.13),"ffe294")
		for l in range(-80,81,40):
			for i in range(-4,5):
				box(Vector3(k+i*.92,-.02,l+5),Vector3(.51,.02,1.8),"fff2d6")
				box(Vector3(k-5,-.02,l+i*.92),Vector3(1.8,.02,.51),"fff2d6")
	for x in range(-60,61,40):
		for z in range(-60,61,40):
			var p=Vector3(x,0,z)
			box(p-Vector3.UP*.12,Vector3(31,.24,31),"ccd1cd")
			box(p-Vector3.UP*.135,Vector3(31.4,.24,31.4),"fff2d6")
			for a in [-1,1]:
				tree(p+Vector3(a*13.8,0,0))
				tree(p+Vector3(0,0,a*13.8))
				var lamp=p+Vector3(a*14.8,0,a*14.8)
				box(lamp+Vector3.UP*2.7,Vector3(.14,5.4,.14),"24344a")
				box(lamp+Vector3.UP*5.45,Vector3(.62,.42,.62),"fff3ae")
				box(p+Vector3(a*13.4,.42,3),Vector3(.75,.35,2.1),"a96244")
				box(p+Vector3(a*13,.77,3),Vector3(.13,.65,2.1),"a96244")
			if x==-60 and z==-60:
				box(p,Vector3(24,.07,24),"84ca77")
				for i in 16: tree(p+Vector3(rng.randf_range(-11,11),0,rng.randf_range(-11,11)))
			else:
				for a in [-1,1]:
					for b in [-1,1]:
						var n=rng.randi_range(2,5) if z>0 else rng.randi_range(5,12)
						tower(p+Vector3(a*6,0,b*6),10,10,n,["f09672","fbce83","f5e4d6","77beba","92a6ce"][rng.randi()%5])
	for a in [-1,1]:
		for rot in [false,true]:
			var p=Vector3(0,1,86*a) if rot else Vector3(86*a,1,0)
			var s=Vector3(174,2,1) if rot else Vector3(1,2,174)
			box(p,s,"31996e")
			solid(p,s)
	for loc in places:
		var p=Vector3(loc[1],0,loc[2])
		box(p+Vector3.UP*.04,Vector3(2,.07,2),loc[3])
		var label=Label3D.new()
		add_child(label)
		label.position=p+Vector3.UP*3.4
		label.text=loc[0]
		label.font_size=74
		label.pixel_size=.007
		label.outline_size=16
		label.outline_modulate=Color("142441")
		label.modulate=Color(loc[3])
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.visibility_range_end=38
		signs.append(label)
	bake()

func daylight(hour,rain):
	var f=clampf(sin((hour-6)*PI/12)*2,0,1)
	sun.light_energy=f*(.32 if rain else .78)
	env.ambient_light_energy=.32+f*.26
	sky.sky_top_color=Color("141832").lerp(Color("408fee" if not rain else "7287a2"),f)
	sky.sky_horizon_color=Color("49385f").lerp(Color("acdfff"),f)
	env.fog_light_color=sky.sky_horizon_color
	env.fog_density=.013 if rain else .003
	for wall in walls: wall.set_shader_parameter("night",1-f)
	for c in ["fff3ae"]:
		mat(c).emission_enabled=f<.6
		mat(c).emission=Color("ffb961")*(1-f)*.72
