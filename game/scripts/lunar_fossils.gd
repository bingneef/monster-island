extends RefCounted
const S = preload("res://scripts/shapes.gd")
const NAMES := ["Schedel","Ribben","Staart"]
const SITES := [Vector3(-0.38,0.88,0.28),Vector3(0.91,-0.32,0.26),Vector3(-0.46,-0.57,-0.68)]
const BONE := "ffe6bd"
var found: Array[String] = []
var dig_sites: Array[Vector3] = []
var skeleton: Node3D
var target := -1
var readings: Array[Vector3] = []
var min_spacing: float # Angular distance for an eight-metre baseline.


func build(moon: Node3D) -> void:
	# The exhibit uses the same bones, assembled nose to tail on a basalt plinth.
	min_spacing = 8.0/moon.RADIUS
	var exhibit := S.group(moon.cave,Vector3(0,0,-4))
	S.box(exhibit,Vector3(0,0.15,0),Vector3(6.9,0.5,2.1),"69617b")
	skeleton = S.group(exhibit,Vector3(0,1.1,0))
	for i in SITES.size():
		var axis: Vector3 = SITES[i].normalized()
		dig_sites.append(moon.surface(axis))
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
	if target>=0 and readings.size()>=2 and position.distance_to(dig_sites[target])<2.8:
		return target
	return -1

func scan(axis: Vector3) -> String:
	if found.size()==SITES.size():
		return "Alle fossielen zijn opgegraven."
	for station in readings:
		if station.angle_to(axis)<min_spacing:
			return "Loop minstens acht meter van je eerdere meetpunten."
	if target<0:
		for i in SITES.size():
			if NAMES[i] not in found and (target<0 or axis.dot(SITES[i].normalized())>axis.dot(SITES[target].normalized())):
				target = i
	if readings.size()==3:
		readings.pop_front()
	readings.append(axis.normalized())
	return ""

func scan_snapshot() -> Dictionary:
	var points := []
	for v in readings:
		points.append([v.x,v.y,v.z])
	return {"target":target,"points":points}

func restore_scan(data: Variant) -> void:
	if not data is Dictionary or not data.get("points") is Array or not data.get("target") is float and not data.get("target") is int:
		return
	var index := int(data.target)
	if index<0 or index>=SITES.size() or NAMES[index] in found or data.points.size()>3:
		return
	var restored: Array[Vector3] = []
	for point in data.points:
		if not point is Array or point.size()!=3 or not point.all(func(n): return n is float or n is int):
			return
		var axis := Vector3(point[0],point[1],point[2])
		if not axis.is_finite() or not is_equal_approx(axis.length(),1.0):
			return
		restored.append(axis.normalized())
	if not restored.is_empty():
		target = index
		readings = restored

func collect(i: int) -> void:
	if NAMES[i] not in found:
		found.append(NAMES[i])
	if target==i:
		target = -1
		readings.clear()
	skeleton.visible = found.size()==NAMES.size()

func restore(saved: Array) -> void:
	for i in NAMES.size():
		if NAMES[i] in saved:
			collect(i)
