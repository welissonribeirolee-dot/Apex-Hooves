extends Node3D

var racers: Array[Node3D] = []
var progress: Array[float] = []
var stamina = 100.0
var sprint = false
var lane = 3
var running = false
var hud: Label
var camera: Camera3D
var speed = 0.0
var elapsed = 0.0
var rng = RandomNumberGenerator.new()

func mesh(parent: Node3D, shape: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	m.mesh = shape
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	return m

func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color):
	var b = BoxMesh.new()
	b.size = size
	return mesh(parent,b,pos,color)

func horse(i: int) -> Node3D:
	var h = Node3D.new()
	add_child(h)
	var coat = Color.from_hsv(0.06 + i * 0.008,0.65,0.35 + i * 0.05)
	var body = SphereMesh.new()
	body.radius = 0.5
	body.height = 1.0
	var torso = mesh(h,body,Vector3(0,1.25,0),coat)
	torso.scale = Vector3(0.8,1.0,2.2)
	var neck = mesh(h,body,Vector3(0,1.65,-0.75),coat)
	neck.scale = Vector3(0.5,1.4,0.6)
	neck.rotation.x = -0.4
	var head = mesh(h,body,Vector3(0,2.0,-1.1),coat)
	head.scale = Vector3(0.5,0.5,1.0)
	for x in [-0.28,0.28]:
		for z in [-0.65,0.65]:
			box(h,Vector3(0.15,1.0,0.17),Vector3(x,0.6,z),coat)
	box(h,Vector3(0.5,0.2,0.7),Vector3(0,1.75,0),Color(0.12,0.12,0.12))
	var rider = mesh(h,body,Vector3(0,2.1,0),Color.from_hsv(float(i)/8.0,0.8,0.8))
	rider.scale = Vector3(0.55,0.9,0.5)
	mesh(h,body,Vector3(0,2.65,-0.15),Color(0.15,0.15,0.15)).scale = Vector3(0.42,0.42,0.42)
	return h

func _ready():
	rng.randomize()
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.52,0.72,0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85,0.85,0.85)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45,-30,0)
	sun.shadow_enabled = true
	add_child(sun)
	box(self,Vector3(100,0.2,1100),Vector3(0,-0.2,-500),Color(0.17,0.36,0.14))
	box(self,Vector3(16,0.12,1040),Vector3(0,-0.05,-500),Color(0.48,0.35,0.22))
	for side in [-1,1]:
		box(self,Vector3(0.12,0.12,1040),Vector3(side*8,0.9,-500),Color.WHITE)
		for j in range(105):
			box(self,Vector3(0.12,1.1,0.12),Vector3(side*8,0.5,-j*10),Color.WHITE)
	for i in range(8):
		racers.append(horse(i))
		progress.append(0.0)
		racers[i].position.x = (i-3.5)*1.8
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	var canvas = CanvasLayer.new()
	add_child(canvas)
	hud = Label.new()
	canvas.add_child(hud)
	hud.position = Vector2(24,18)
	hud.add_theme_font_size_override("font_size",24)
	var start = Button.new()
	start.text = "INICIAR CORRIDA"
	start.position = Vector2(350,230)
	start.size = Vector2(260,70)
	canvas.add_child(start)
	start.pressed.connect(func(): running=true; start.hide())
	var boost = Button.new()
	boost.text = "SPRINT"
	boost.position = Vector2(740,420)
	boost.size = Vector2(190,90)
	canvas.add_child(boost)
	boost.button_down.connect(func(): sprint=true)
	boost.button_up.connect(func(): sprint=false)
	for i in range(2):
		var b = Button.new()
		b.text = "ESQUERDA" if i == 0 else "DIREITA"
		b.position = Vector2(20+i*155,420)
		b.size = Vector2(145,90)
		canvas.add_child(b)
		var delta_lane = -1 if i == 0 else 1
		b.pressed.connect(func(): lane=clampi(lane+delta_lane,0,7))

func _process(dt):
	var player = racers[3]
	if running:
		elapsed += dt
		var active = sprint and stamina > 0.5
		stamina = clampf(stamina + (-18.0 if active else 4.0)*dt,0,100)
		speed = move_toward(speed,20.0 if active else (12.0 if stamina < 1 else 16.0),dt*5)
		for i in range(8):
			var v = speed if i == 3 else 15.7+sin(elapsed*0.35+i)*1.3
			progress[i] += v*dt
			racers[i].position.z = -progress[i]
			racers[i].position.y = abs(sin(elapsed*12+i))*0.12
		player.position.x = move_toward(player.position.x,(lane-3.5)*1.8,dt*4)
	var rank = 1
	for i in range(8):
		if progress[i] > progress[3]:
			rank += 1
	hud.text = "APEX HOOVES   |   %d/8   |   %d km/h   |   Energia %d%%   |   %d m" % [rank,speed*3.6,stamina,maxf(0,1000-progress[3])]
	if progress[3] >= 1000:
		running = false
		hud.text = "CHEGADA! Posição: %d/8" % rank
	camera.position = player.position + Vector3(0,4.2,7.5)
	camera.look_at(player.position + Vector3(0,1.2,-5))
