extends Node3D
const S = preload("res://scripts/shapes.gd")
const Kind = preload("res://scripts/species.gd")
const Book = preload("res://scripts/questions.gd")
const CENTER := Vector3(0,1800,0)
const RADIUS := 31.0
const PAD := preload("res://scripts/emberflame.gd").CENTER+Vector3(-13,0,5)
const REGIONS := ["IJskom","Sporenvallei","Vleugelkam","Atoomkloof","Zonnekrater"]
const HOMES := [Vector3(0.50,0.84,-0.2),Vector3(-0.86,0.30,-0.40),Vector3(0.6,0.03,0.8),Vector3(-0.20,-0.96,0.18),Vector3(0.55,-0.28,-0.78)]
const PALETTES := [
	[["7bdaef","8972ef","f399ee"],["7aa8ff","ff9ddd","ffcc61"]],
	[["f05b27","ffae27","fff173"],["674ee3","98a7ff","d9fcff"]],
	[["7bcaff","ffe2a4","9cfff5"],["ffbe49","fff3b0","91ddff"]],
	[["ec452b","ffa824","ffdf66"],["bc44c7","ff6740","fff289"]],
	[["abdd2c","fff949","faffab"],["fda0df","ffe380","75f1cd"]],
]
const Cerebrarix = preload("res://creatures/models/cerebrarix.gd")
const Cave = preload("res://scripts/lunar_cavern.gd")
const Fossils = preload("res://scripts/lunar_fossils.gd")
var fossils := Fossils.new()
var cave := Cave.new()
var rotors: Array[Node3D] = []
var pages: Array = []
var up := Vector3.UP
var north := Vector3.FORWARD
var facing := Vector3.FORWARD
var altitude := 0.0
var lift := 0.0
var previous_yaw := 0.0
var arrival := 0.0
var sky := Environment.new()
var shuttle: Node3D
var earth_shuttle: Node3D

static func radius(n: Vector3) -> float:
	var h := 0.58*sin(n.x*8+n.z*3)*cos(n.y*9)+0.25*cos(n.z*17+n.y*6)
	for center: Vector3 in [HOMES[0],HOMES[4],Vector3(-0.4,0.4,0.82)]:
		var d := n.distance_to(center.normalized())
		h += 1.35*exp(-pow((d-0.32)/0.075,2))-1.6*exp(-pow(d/0.27,2))
	h += 4.2*exp(-pow(n.distance_to(HOMES[2].normalized())/0.32,2))
	h -= 1.65*exp(-pow((n.x+0.20*sin(n.z*7))/0.065,2))*smoothstep(0.05,0.6,-n.y)
	return lerpf(RADIUS/maxf(n.y,0.9),RADIUS+h,smoothstep(0.10,0.20,n.distance_to(Vector3.UP)))

static func surface(n: Vector3) -> Vector3:
	return CENTER+n*radius(n)

static func frame(n: Vector3, forward: Vector3) -> Basis:
	var f := forward.slide(n)
	if f.length_squared()<0.0001:
		f = Vector3.RIGHT.slide(n)
	if f.length_squared()<0.0001:
		f = Vector3.UP.slide(n)
	return Basis.looking_at(f.normalized(),n,true)

func residents() -> Array:
	var result := []
	for i in 5:
		var entry: Dictionary = Book.bank[REGIONS[i]]
		var axis: Vector3 = HOMES[i].normalized()
		var base := frame(axis,Vector3.FORWARD)
		for j in 4:
			var kind := Kind.new()
			kind.display_name = entry.soort
			kind.shiny_name = entry.zeldzaam
			kind.question_group = REGIONS[i]
			kind.habitat = REGIONS[i]
			kind.theme = entry.thema
			kind.cloak = PackedStringArray(PALETTES[i][int(j==3)])
			kind.model = preload("res://creatures/models/moon_resident.gd")
			kind.portrait = load("res://creatures/portraits/moon/%s.png" % (entry.zeldzaam if j==3 else entry.soort))
			var a := j*TAU/4
			kind.home = surface((axis+(base.x*cos(a)+base.z*sin(a))*0.125).normalized())
			kind.hover_height = 1.05
			result.append(kind)
			if j==0:
				pages.append(kind)
	for j in 4:
		var kind := Kind.new()
		kind.display_name = "Cerebrarix"
		kind.shiny_name = "Cerebrarix Zilver"
		kind.model = Cerebrarix
		kind.hover_height = 1.05
		kind.cloak = PackedStringArray(Cerebrarix.PALETTES[int(j==3)])
		kind.portrait = load("res://creatures/portraits/moon/%s.png" % (kind.shiny_name if j==3 else kind.display_name))
		kind.habitat = Cave.HABITAT
		kind.theme = "Mastermind"
		kind.question_group = "Mastermind"
		kind.home = cave.to_global(Cave.STATIONS[j])
		result.append(kind)
		if j==0:
			pages.append(kind)
	return result

func build(land: Node3D) -> void:
	position = CENTER
	earth_shuttle = rocket(land,PAD)
	var label := Label3D.new()
	label.text = "Maanbasis"
	label.font_size = 44
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = PAD+Vector3(0,2.2,2.6)
	land.add_child(label)
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("#0c1129")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("#b1bfea")
	sky.ambient_light_energy = 0.73
	build_globe()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9274
	var rocks := MultiMesh.new()
	rocks.transform_format = MultiMesh.TRANSFORM_3D
	var basalt := SphereMesh.new()
	basalt.radial_segments = 6
	basalt.rings = 2
	basalt.material = S.mat("615d70")
	rocks.mesh = basalt
	rocks.instance_count = 650
	for i in rocks.instance_count:
		var axis := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		var size := rng.randf_range(0.13,0.92)
		var rock_basis := frame(axis,Vector3.FORWARD).rotated(axis,rng.randf_range(0,TAU))
		rock_basis = rock_basis.scaled_local(Vector3(1.2,0.64,0.85)*size)
		rocks.set_instance_transform(i,Transform3D(rock_basis,axis*radius(axis)))
	var debris := MultiMeshInstance3D.new()
	debris.multimesh = rocks
	add_child(debris)
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	var dot := SphereMesh.new()
	dot.radial_segments = 5
	dot.rings = 2
	dot.material = S.mat("eef5ff").duplicate()
	dot.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stars.mesh = dot
	stars.instance_count = 1100
	for i in stars.instance_count:
		var n := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		stars.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*rng.randf_range(0.15,0.78)),n*250))
	var starfield := MultiMeshInstance3D.new()
	starfield.multimesh = stars
	add_child(starfield)
	var planet := S.group(self,Vector3(-65,80,-125))
	S.ball(planet,Vector3.ZERO,Vector3.ONE*15,"73a8bf",40)
	var halo := TorusMesh.new()
	halo.inner_radius = 18
	halo.outer_radius = 22
	var ring := S.add(planet,halo,Vector3.ZERO,Vector3(1,0.13,1),"e6caaa")
	ring.rotation.z = 0.27
	for i in 5:
		var axis: Vector3 = HOMES[i].normalized()
		var camp := S.group(self,surface(axis)-CENTER)
		camp.basis = frame(axis,Vector3.FORWARD)
		for j in 8:
			var a := TAU*j/8
			var p := Vector3(cos(a)*2.6,0,sin(a)*2.6)
			var height := 0.65+0.60*sin(j*2.3)
			S.tube(camp,p-Vector3.UP*0.4,p+Vector3.UP*height,0.33,0.06,PALETTES[i][0][j%3],6)
	# An open basalt arch marks the valley trail; the central passage is walkable.
	var n := Vector3(-0.73,0.58,-0.37).normalized()
	var arch := S.group(self,surface(n)-CENTER)
	arch.basis = frame(n,Vector3.FORWARD)
	for j in 13:
		var a := PI*j/12
		S.ball(arch,Vector3(4*cos(a),3.9*sin(a),0),Vector3(1.15,1.0,2.0),"716b82",8)
	add_child(cave)
	cave.position = Vector3.UP*7
	cave.build()
	fossils.build(self)
	var entrance := Cave.ENTRANCE.normalized()
	var mouth := Cave.gate(self,entrance*radius(entrance))
	mouth.basis = frame(entrance,Vector3.FORWARD)
	S.ball(mouth,Vector3(0,0.9,-0.4),Vector3(2.55,2.35,0.52),"302c4a",12)
	rotors = preload("res://scripts/lunar_artifacts.gd").populate(self)
	shuttle = rocket(self,Vector3.UP*radius(Vector3.UP))
	hide()

func build_globe() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(material)
	# Six subdivided faces avoid longitude seams and degenerate polar triangles.
	var start := 0
	for normal: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
		var ax := Vector3.RIGHT if absf(normal.x)<0.5 else Vector3.UP
		var ay := normal.cross(ax)
		var steps := 52
		for y in range(steps+1):
			for x in range(steps+1):
				var n := (normal+ax*(2.0*x/steps-1)+ay*(2.0*y/steps-1)).normalized()
				var h := radius(n)
				var tone := Color("#817c93").lerp(Color("#cdc0b8"),clampf((h-RADIUS+2.0)/5,0,1))
				tone = tone.darkened(0.08+0.07*sin(n.dot(Vector3(43,19,73)))*cos(n.dot(Vector3(65,38,28))))
				var ice := smoothstep(0.94,0.99,n.dot(HOMES[0].normalized()))
				st.set_color(tone.lerp(Color("#85c3cd"),ice).srgb_to_linear())
				st.add_vertex(n*h)
		for y in steps:
			for x in steps:
				var i := start+y*(steps+1)+x
				for k in [i,i+steps+1,i+1,i+1,i+steps+1,i+steps+2]:
					st.add_index(k)
		start += (steps+1)*(steps+1)
	st.generate_normals()
	S.add(self,st.commit(),Vector3.ZERO,Vector3.ONE,"")

func rocket(parent: Node3D, at: Vector3) -> Node3D:
	var pad := S.group(parent,at)
	S.tube(pad,Vector3.DOWN*0.1,Vector3.UP*0.10,2.85,2.85,"596478",12)
	for j in 8:
		var a := TAU*j/8
		S.ball(pad,Vector3(2.57*cos(a),0.14,2.57*sin(a)),Vector3(0.14,0.11,0.14),"ffc96d",8)
	var ship := S.group(pad)
	S.tube(ship,Vector3.UP*0.65,Vector3.UP*3.6,0.77,0.63,"e8e8df",16)
	S.tube(ship,Vector3.UP*3.6,Vector3.UP*5.0,0.65,0.04,"dd7257",16)
	S.ball(ship,Vector3(0,2.8,0.62),Vector3(0.37,0.37,0.17),"469dbb",18)
	for j in 3:
		var a := j*TAU/3
		var fin := S.ball(ship,Vector3(sin(a)*0.73,0.74,cos(a)*0.73),Vector3(0.22,0.71,0.45),"d97659",8)
		fin.rotation.y = a
	var exhaust := S.group(ship)
	exhaust.name = "Uitlaat"
	S.tube(exhaust,Vector3.DOWN*2.0,Vector3.UP*0.66,0.02,0.49,"ffad43",10)
	S.tube(exhaust,Vector3.DOWN*0.96,Vector3.UP*0.65,0.04,0.52,"fff3a5",10)
	exhaust.hide()
	return ship

func land_player(player: Node3D) -> void:
	up = Vector3(0,1,0.12).normalized()
	north = Vector3.FORWARD.slide(up).normalized()
	facing = north
	previous_yaw = 0
	altitude = 0
	lift = 0
	arrival = 1.0
	player.basis = frame(up,facing)
	player.position = surface(up)

func walk(player: Node3D, stick: Vector2, yaw: float, speed: float, jump: bool, dt: float) -> void:
	north = north.rotated(up,yaw-previous_yaw)
	previous_yaw = yaw
	var tangent := north.cross(up)*stick.x-north*stick.y
	if tangent.length_squared()>0.00001:
		var axis := up.cross(tangent).normalized()
		var angle := speed*dt*tangent.length()/radius(up)
		var next := up.rotated(axis,angle).normalized()
		if next.distance_to(Vector3.UP)*RADIUS>1.15 or altitude>5:
			north = north.rotated(axis,angle).slide(next).normalized()
			facing = tangent.normalized().rotated(axis,angle)
			up = next
	if jump and altitude<=0.001:
		lift = 4.2
	lift -= 3.8*dt
	altitude = maxf(0,altitude+lift*dt)
	if altitude==0:
		lift = 0
	player.basis = frame(up,facing)
	player.position = surface(up)+up*altitude
	player.animate(dt*speed/4.55,stick.length(),altitude>0.06)

func camera_view(camera: Camera3D, player: Node3D, pitch: float, dt: float) -> void:
	arrival = maxf(0,arrival-dt*0.43)
	var focus := player.position+up*1.10
	var back := -north*cos(pitch)+up*sin(pitch)
	camera.position = focus+back*(6.6+arrival*20)+up*(0.65+arrival*25)
	var ray := (camera.position-CENTER).normalized()
	var min_height := radius(ray)+0.65
	if camera.position.distance_to(CENTER)<min_height:
		camera.position = CENTER+ray*min_height
	camera.look_at(focus,up)

func follower_spot(slot: Vector2) -> Vector3:
	return surface((up+(-facing*slot.y+facing.cross(up)*slot.x)/RADIUS).normalized())

func tick_resident(c: Node3D, dt: float) -> void:
	c.clock += dt
	var n := (c.position-CENTER).normalized()
	var goal: Vector3
	if c.following:
		goal = follower_spot(c.follow_slot)
	else:
		var home_n: Vector3 = (c.home-CENTER).normalized()
		var axes := frame(home_n,Vector3.FORWARD)
		goal = c.home+axes.x*sin(c.clock*0.55)*0.65+axes.z*cos(c.clock*0.4)*0.38
	var target := (goal-CENTER).normalized()
	var tangent := target.slide(n)
	if tangent.length_squared()>0.000001:
		var axis := n.cross(tangent).normalized()
		n = n.rotated(axis,minf(n.angle_to(target),dt*(8.5 if c.following else 0.8)/RADIUS))
	c.position = surface(n)
	var look := up.slide(n)
	c.basis = frame(n,look if look.length_squared()>0.00001 else north)
	c.model.rotation = Vector3(0,0,0.045*sin(c.clock*1.7))
	c.model.position.y = c.species.hover_height+sin(c.clock*2.3)*0.13
	c.marker.position.y = c.species.hover_height+1.18
