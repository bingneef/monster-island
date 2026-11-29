extends RefCounted
const S = preload("res://scripts/shapes.gd")
const NAMES := ["Schedel","Ribben","Staart"]
const SITES := [Vector3(-0.38,0.88,0.28),Vector3(0.91,-0.32,0.26),Vector3(-0.46,-0.57,-0.68)]
const BONE := "ffe6bd"
var found: Array[String] = []
var fragments: Array[Node3D] = []
var skeleton: Node3D

func build(moon: Node3D) -> void:
	# The exhibit uses the same bones, assembled nose to tail on a basalt plinth.
	var exhibit := S.group(moon.cave,Vector3(0,0,-4))
	S.box(exhibit,Vector3(0,0.15,0),Vector3(6.9,0.5,2.1),"69617b")
	skeleton = S.group(exhibit,Vector3(0,1.1,0))
	for i in SITES.size():
		var axis: Vector3 = SITES[i].normalized()
		var site := S.group(moon,axis*moon.radius(axis))
		site.basis = moon.frame(axis,Vector3.FORWARD)
		S.ball(site,Vector3.DOWN*0.12,Vector3(1.4,0.42,1.2),"8d7983",10)
		var piece := S.group(site,Vector3.UP*0.68)
		piece.scale *= 0.78
		make_bones(piece,i)
		fragments.append(piece)
		var assembly := S.group(skeleton,Vector3([-1.86,0,1.85][i],0,0))
		make_bones(assembly,i)
	skeleton.hide()

func make_bones(root: Node3D, part: int) -> void:
	match part:
		0:
			S.ball(root,Vector3.ZERO,Vector3(0.67,0.52,0.47),BONE,10)
			S.ball(root,Vector3(-0.56,-0.12,0),Vector3(0.54,0.19,0.36),BONE,8)
			for side in [-1,1]:
				S.ball(root,Vector3(-0.22,0.09,side*0.39),Vector3(0.21,0.17,0.07),"554956",8)
				S.tube(root,Vector3(0.19,0.26,side*0.23),Vector3(0.54,0.79,side*0.52),0.12,0.015,BONE)
		1:
			for j in 7:
				var x := (j-3)*0.40
				var h := 0.45+0.23*sin(j*PI/6)
				S.ball(root,Vector3(x,0,0),Vector3(0.27,0.2,0.20),BONE,8)
				for side in [-1,1]:
					var elbow := Vector3(x+0.10,-0.24,side*h)
					S.tube(root,Vector3(x,0,0),elbow,0.12,0.085,BONE,7)
					S.tube(root,elbow,Vector3(x+0.16,-h,side*h*0.64),0.085,0.028,BONE,7)
		2:
			for j in 8:
				var t := j/7.0
				var v := lerpf(0.24,0.065,t)
				S.ball(root,Vector3(-0.47+j*0.19,t*t*0.52,t*t*0.32),Vector3(0.16,v,v),BONE,8)

func nearby(position: Vector3) -> int:
	for i in fragments.size():
		if NAMES[i] not in found and position.distance_to(fragments[i].global_position)<2.8:
			return i
	return -1

func collect(i: int) -> void:
	if NAMES[i] not in found:
		found.append(NAMES[i])
	fragments[i].hide()
	skeleton.visible = found.size()==NAMES.size()

func restore(saved: Array) -> void:
	for i in NAMES.size():
		if NAMES[i] in saved:
			collect(i)
