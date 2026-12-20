extends Node3D
var player: CharacterBody3D
var pivot: Node3D
var avatar: Node3D
var camera: Camera3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var coins: Array[Node3D] = []
var hud: Label
var score := 0
var phase := 0.0
func mesh_box(parent: Node3D, p: Vector3, s: Vector3, c: Color, solid: bool = false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	m.material_override = mat
	parent.add_child(m)
	m.position = p
	if solid:
		var body := StaticBody3D.new()
		m.add_child(body)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = s
		shape.shape = box
		body.add_child(shape)
	return m
func _ready():
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#91b9d8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#dce8ff")
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-55,-35,0)
	sun.shadow_enabled = true
	mesh_box(self,Vector3(0,-0.5,0),Vector3(40,1,40),Color("#343c44"),true)
	
	player = CharacterBody3D.new()
	add_child(player)
	player.position = Vector3(0,1,0)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.36
	collision.shape = capsule
	player.add_child(collision)
	avatar = Node3D.new()
	player.add_child(avatar)
	mesh_box(avatar,Vector3(0,0.28,0),Vector3(0.58,0.65,0.32),Color("#24354b"))
	mesh_box(avatar,Vector3(0,0.78,0),Vector3(0.31,0.31,0.31),Color("#c68d65"))
	for side in [-1,1]:
		var leg := Node3D.new()
		avatar.add_child(leg)
		leg.position = Vector3(side*0.16,-0.08,0)
		mesh_box(leg,Vector3(0,-0.32,0),Vector3(0.25,0.65,0.26),Color("#526477"))
		legs.append(leg)
		var arm := Node3D.new()
		avatar.add_child(arm)
		arm.position = Vector3(side*0.39,0.48,0)
		mesh_box(arm,Vector3(0,-0.28,0),Vector3(0.18,0.56,0.19),Color("#c68d65"))
		arms.append(arm)
	pivot = Node3D.new()
	player.add_child(pivot)
	pivot.position.y = 0.6
	pivot.rotation.x = -0.25
	var spring := SpringArm3D.new()
	spring.spring_length = 5.0
	spring.add_excluded_object(player.get_rid())
	pivot.add_child(spring)
	camera = Camera3D.new()
	spring.add_child(camera)
	camera.current = true
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Label.new()
	ui.add_child(hud)
	hud.position = Vector2(20,20)
	hud.add_theme_font_size_override("font_size",22)
	update_hud()
func update_hud():
	hud.text = "FREE LIFE | WASD move | Shift run | C crouch | Space jump | Click camera"
func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		pivot.rotation.y -= event.relative.x*0.003
		pivot.rotation.x = clampf(pivot.rotation.x-event.relative.y*0.003,-1.0,0.25)
func _physics_process(delta):
	var v := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var dir := Vector3(v.x,0,v.y).rotated(Vector3.UP,pivot.rotation.y).normalized()
	var crouch := Input.is_physical_key_pressed(KEY_C) or Input.is_physical_key_pressed(KEY_CTRL)
	var speed := 1.5 if crouch else (5.5 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.5)
	avatar.scale.y = lerpf(avatar.scale.y, 0.65 if crouch else 1.0, minf(delta*12,1.0))
	avatar.position.y = -0.3 if crouch else 0.0
	player.velocity.x = dir.x*speed
	player.velocity.z = dir.z*speed
	if not player.is_on_floor():
		player.velocity.y -= 20.0*delta
	elif Input.is_physical_key_pressed(KEY_SPACE) and not crouch:
		player.velocity.y = 7.0
	player.move_and_slide()
	if player.position.y < -10:
		player.position = Vector3(0,2,0)
		player.velocity = Vector3.ZERO
	if dir.length() > 0.1:
		avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(-dir.x,-dir.z),delta*12)
		phase += delta*speed*2
	for i in range(2):
		var swing := sin(phase+i*PI)*0.65 if dir.length()>0.1 else 0.0
		legs[i].rotation.x = swing
		arms[i].rotation.x = -swing
