extends Node3D
const S = preload("res://scripts/shapes.gd")
const NEAR := 9.0
const FAR := 13.2
const WIDTH := 1.25
const SOURCE := Vector3(2,1.35,-2)
const MIRRORS := [Vector3(2,1.35,-7),Vector3(7,1.35,-7),Vector3(7,1.35,0)]
const RECEIVER := Vector3(14.2,1.35,0)
const COLORS := ["65e4ec","ac99ff","ffce75"]
var flipped := [false,true,true]
var lit := 0
var mirrors: Array[Node3D] = []
var crystals: Array[MeshInstance3D] = []
var spans: Array[Node3D] = []
var rays: Node3D

func glow(mesh: MeshInstance3D, color: String) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(color)
	mesh.material_override = material

func build() -> void:
	S.tube(self,SOURCE-Vector3.UP*1.47,SOURCE,0.52,0.31,"786b90",8)
	glow(S.ball(self,SOURCE,Vector3.ONE*0.32,"ffffff",8),"dfffff")
	for i in MIRRORS.size():
		var p: Vector3 = MIRRORS[i]
		S.tube(self,p-Vector3.UP*1.47,p-Vector3.UP*0.5,0.68,0.36,"806d90",8)
		var pivot := S.group(self,p)
		S.box(pivot,Vector3.ZERO,Vector3(1.43,1.05,0.15),"bf9654")
		glow(S.box(pivot,Vector3.ZERO,Vector3(1.26,0.90,0.18),"ffffff"),"c2dcec")
		mirrors.append(pivot)
		var end: Vector3 = MIRRORS[i+1] if i<2 else RECEIVER
		var at := p.lerp(end,0.55) if i<2 else end
		S.tube(self,at-Vector3.UP*1.47,at-Vector3.UP*0.36,0.34,0.24,"71617c",6)
		crystals.append(S.ball(self,at,Vector3(0.36,0.7,0.36),"57546b",6))
		var length := (FAR-NEAR)/3
		var span := S.group(self,Vector3(NEAR+(i+0.5)*length,0,0))
		S.box(span,Vector3.DOWN*0.07,Vector3(length-0.035,0.19,WIDTH*2),"64718b")
		for side in [-1,1]:
			var inlay := S.box(span,Vector3(0,0.034,side*0.25),Vector3(0.7,0.025,0.085),"ffffff")
			inlay.rotation.y = side*PI/4
			glow(inlay,COLORS[i])
			glow(S.box(span,Vector3(0,0.05,side*WIDTH),Vector3(length,0.10,0.12),"ffffff"),COLORS[i])
		spans.append(span)
	var signpost := Label3D.new()
	add_child(signpost)
	signpost.position = SOURCE+Vector3.UP
	signpost.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	signpost.font_size = 30
	signpost.pixel_size = 0.012
	signpost.text = "Lichtbrug\nRicht het licht op de kristallen"
	refresh()

func beam(a: Vector3,b: Vector3,color: String) -> void:
	glow(S.tube(rays,a,b,0.055,0.055,"ffffff",8),color)

func refresh() -> void:
	if rays:
		remove_child(rays)
		rays.queue_free()
	rays = S.group(self)
	beam(SOURCE,MIRRORS[0],"dfffff")
	lit = 0
	var incoming: Vector3 = (MIRRORS[0]-SOURCE).normalized()
	for i in MIRRORS.size():
		# The two diagonal mirror planes exchange the horizontal ray axes.
		var slope := -1.0 if flipped[i] else 1.0
		mirrors[i].rotation.y = -PI/4*slope
		if lit==i:
			var at: Vector3 = MIRRORS[i]
			var target: Vector3 = MIRRORS[i+1] if i<2 else RECEIVER
			var reflected := Vector3(incoming.z,0,incoming.x)*slope
			if reflected.dot((target-at).normalized())>0.99:
				beam(at,target,COLORS[i])
				lit += 1
				incoming = reflected
			else:
				beam(at,at+reflected*4,COLORS[i])
		spans[i].visible = lit>i
		if lit>i:
			glow(crystals[i],COLORS[i])
		else:
			crystals[i].material_override = S.mat("57546b")

func nearby(p: Vector3) -> int:
	if lit==3:
		return -1
	for i in MIRRORS.size():
		if Vector2(p.x,p.z).distance_to(Vector2(MIRRORS[i].x,MIRRORS[i].z))<1.8:
			return i
	return -1

func rotate_mirror(i: int) -> void:
	if lit<3:
		flipped[i] = not flipped[i]
		refresh()

func restore(saved: Variant) -> void:
	if saved is Array and saved.size()==3 and saved.all(func(v): return v is bool):
		flipped = saved.duplicate()
		refresh()

func walkable(p: Vector2) -> bool:
	if p.x<=NEAR or p.x>=FAR:
		return true
	return absf(p.y)<=WIDTH and p.x<=NEAR+(FAR-NEAR)*lit/3.0

func move_foot(from: Vector2, target: Vector2) -> Vector2:
	var foot := from
	# Substeps also guard the shore when a long frame spans the whole gap.
	var steps := maxi(1,ceili(from.distance_to(target)/0.35))
	var delta := (target-from)/steps
	for i in steps:
		var x := Vector2(foot.x+delta.x,foot.y)
		if walkable(x):
			foot.x = x.x
		var z := Vector2(foot.x,foot.y+delta.y)
		if walkable(z):
			foot.y = z.y
	return foot

func build_floor(edge: PackedVector3Array) -> void:
	var outline := PackedVector2Array()
	for p in edge:
		outline.append(Vector2(p.x,p.z))
	for bounds in [Vector2(-24,NEAR),Vector2(FAR,24)]:
		var clip := PackedVector2Array([Vector2(bounds.x,-24),Vector2(bounds.y,-24),Vector2(bounds.y,24),Vector2(bounds.x,24)])
		var bank := Geometry2D.intersect_polygons(outline,clip)[0]
		var floor_mesh := CSGPolygon3D.new()
		floor_mesh.polygon = bank
		floor_mesh.depth = 3.2
		floor_mesh.material = S.mat("494664")
		# Local XY is the floor. Flip the polygon's second axis into world Z.
		floor_mesh.rotation.x = PI/2
		floor_mesh.position.y = -3.32
		add_child(floor_mesh)
	S.box(self,Vector3((NEAR+FAR)*0.5,-3.45,0),Vector3(FAR-NEAR,0.3,31),"27223e")
