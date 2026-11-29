extends Node3D
const S = preload("res://scripts/shapes.gd")
const HABITAT := "Prismagrot"
const ENTRANCE := Vector3(0.30,0.91,0.29)
const ENTRY := Vector3(0,0,13)
const STATIONS := [Vector3(-7,0,5),Vector3(6,0,5),Vector3(-8,0,-6),Vector3(14.2,0,3.2)]
const ACCENTS := ["79ddd9","e0a6f7","ffc97b","99b5ff"]
const NAMES := ["Opaal","Amethist","Barnsteen","Maansteen"]
var bridge := preload("res://scripts/lichtbrug.gd").new()
var jump_height := 0.0
var rise := 0.0

static func gate(parent: Node3D, pos: Vector3) -> Node3D:
	var root := S.group(parent,pos)
	for i in 11:
		var a := i*PI/10
		var stone := S.ball(root,Vector3(3.1*cos(a),3.4*sin(a),0),Vector3(0.91,0.88,1.5),"595673" if i%2 else "756b88",8)
		stone.rotation.z = a
	for side in [-1,1]:
		S.tube(root,Vector3(side*2.7,0,1.5),Vector3(side*2.3,1.9,1.4),0.40,0.02,"81e7dc",6)
	return root

func build() -> void:
	var rings := []
	for spec in [[16.4,-0.12],[18.5,2],[18.0,6],[13.4,9],[5,11],[0.02,10.5]]:
		rings.append(S.ring(Vector2.ONE*spec[0],spec[1],40,0.3,0.045))
	S.bands(self,rings,["4e496a","4b4567","494164","363455","282c4a","232944"],0.18)
	add_child(bridge)
	bridge.build_floor(rings[0])
	bridge.build()
	var exit_arch := gate(self,Vector3(0,0,18.1))
	S.ball(exit_arch,Vector3(0,1.2,0.3),Vector3(2.45,2.05,0.22),"8aaace",16)
	for i in 4:
		var at: Vector3 = STATIONS[i]
		S.tube(self,at-Vector3.UP*0.12,at+Vector3.UP*0.12,2.35,2.25,"706a80",12)
		for j in i+1:
			var p := at+Vector3((j-i*0.5)*0.44,0.14,1.7)
			S.ball(self,p,Vector3(0.18,0.08,0.18),ACCENTS[i],10)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8721
	for i in 55:
		var a := i*TAU/55
		var p := Vector3(sin(a),0,cos(a))*rng.randf_range(15.5,17.6)
		var h := rng.randf_range(1.3,4.4)
		var shoulder := p+Vector3(sin(a)*0.35,h*0.72,cos(a)*0.35)
		S.tube(self,p,shoulder,0.44,0.35,ACCENTS[i%4],5)
		S.tube(self,shoulder,p+Vector3(sin(a)*0.51,h,cos(a)*0.51),0.35,0.012,ACCENTS[(i+1)%4],5)
		S.tube(self,p,p+Vector3(cos(a)*0.6,h*0.39,-sin(a)*0.6),0.27,0.015,ACCENTS[i%4],5)
		var ceiling := p*0.7+Vector3.UP*9.1
		S.tube(self,ceiling,ceiling-Vector3.UP*h*0.55,0.42,0.015,"84769d",6)
	for i in 19:
		var p := Vector3(1.0*sin(i*0.6),0.025,12.0-i*1.1)
		S.ball(self,p,Vector3(0.15,0.06,0.28),"c5d8d6",8)
	var light := OmniLight3D.new()
	light.position = Vector3.UP*5
	light.light_color = Color("#b6beff")
	light.light_energy = 1.5
	light.omni_range = 24
	add_child(light)
	hide()

func walk(player: Node3D, stick: Vector2, yaw: float, speed: float, jump: bool, dt: float) -> void:
	var dir := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,yaw)
	var local := to_local(player.position)+dir*speed*dt
	var foot := Vector2(local.x,local.z).limit_length(15.4)
	var old := to_local(player.position)
	foot = bridge.move_foot(Vector2(old.x,old.z),foot)
	if jump and jump_height<=0:
		rise = 4.2
	rise -= 3.8*dt
	jump_height = maxf(0,jump_height+rise*dt)
	if jump_height==0:
		rise = 0
	player.position = to_global(Vector3(foot.x,jump_height,foot.y))
	if dir.length_squared()>0.01:
		player.rotation.y = atan2(dir.x,dir.z)
	player.animate(dt*speed/4.55,stick.length(),jump_height>0.06)

func camera_view(cam: Camera3D, player: Node3D,yaw: float,pitch: float) -> void:
	var focus := player.position+Vector3.UP*1.2
	var back := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	var eye := to_local(focus+back*5.8+Vector3.UP*0.45)
	var point := Vector2(eye.x,eye.z).limit_length(16.4)
	cam.position = to_global(Vector3(point.x,minf(eye.y,6.0),point.y))
	cam.look_at(focus)
