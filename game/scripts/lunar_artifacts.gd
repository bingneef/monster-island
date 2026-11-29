extends RefCounted
const S = preload("res://scripts/shapes.gd")
const HUES := ["77e3e8","f2a39a","c6adff","ffd085","a8edc7"]

# Bake repeated relic parts into batches; each mesh/material pair takes one draw call.
static func populate(moon: Node3D) -> Array[Node3D]:
	var batches := {}
	var rotors: Array[Node3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 70143
	for i in 96:
		# A golden-angle spiral leaves something to find on either hemisphere.
		var y := 1.0-(i+0.5)*2/96
		var a := i*2.399963
		var r := sqrt(1-y*y)
		var n := Vector3(r*cos(a),y,r*sin(a))
		if n.distance_to(Vector3.UP)<0.24 or n.distance_to(moon.cave.ENTRANCE.normalized())<0.21:
			continue
		var near_home := false
		for home: Vector3 in moon.HOMES:
			near_home = near_home or n.distance_to(home.normalized())<0.23
		if near_home:
			continue
		var site := S.group(moon,n*moon.radius(n))
		site.basis = moon.frame(n,Vector3.FORWARD).rotated(n,a)
		site.scale *= rng.randf_range(0.7,1.25)
		var hue: String = HUES[i%5]
		match i%6:
			0: # A broken aqueduct
				for j in 3:
					var x := (j-1)*1.25
					S.tube(site,Vector3(x,-0.35,0),Vector3(x,1.7-j*0.18,0),0.42,0.30,"877b92",7)
				S.box(site,Vector3(-0.63,1.76,0),Vector3(2.1,0.35,0.82),hue)
			1: # A brass orrery
				S.tube(site,Vector3.DOWN*0.3,Vector3.UP*1.6,0.64,0.20,"826e7f",8)
				var rotor := S.group(site,Vector3.UP*1.8)
				S.ball(rotor,Vector3.ZERO,Vector3.ONE*0.43,"ffcb75")
				S.tube(rotor,Vector3(-1,0.28,0),Vector3(1,-0.28,0),0.065,0.065,"edd399")
				S.ball(rotor,Vector3(-1,0.28,0),Vector3.ONE*0.26,hue)
				S.ball(rotor,Vector3(1,-0.28,0),Vector3.ONE*0.19,"8fbcdd")
				rotors.append(rotor)
			2: # Moon blossoms on curved stalks
				for j in 4:
					var p := Vector3(cos(j*2),0,sin(j*2))
					var tip := p+Vector3(0.3,1+j*0.26,0)
					S.tube(site,p-Vector3.UP*0.25,tip,0.12,0.055,"669b91")
					S.ball(site,tip,Vector3(0.50,0.22,0.50),hue,8)
					S.ball(site,tip+Vector3.UP*0.15,Vector3.ONE*0.17,"ffda94")
			3: # A partly exposed fossil spine and ribs
				for j in 5:
					var p := Vector3(0.18*sin(j),0,j*0.53-1.1)
					S.ball(site,p,Vector3(0.36,0.32,0.36),"eed2ab",8)
					for side in [-1,1]:
						S.tube(site,p,p+Vector3(side*(1.1-absf(j-2)*0.18),0.38,0.22),0.14,0.05,"d9bbaa",7)
			4: # Signal mast with coloured pennants
				S.tube(site,Vector3.DOWN*0.4,Vector3.UP*3.2,0.18,0.10,"baac9c",8)
				for j in 3:
					S.box(site,Vector3(0.56-j*0.1,2.8-j*0.45,0),Vector3(1.2-j*0.2,0.31,0.09),HUES[(i+j)%5])
			5: # Monument carved around a suspended gem
				for side in [-1,1]:
					S.tube(site,Vector3(side*0.68,-0.3,0),Vector3(side*0.43,2.65,0),0.39,0.13,"817895",5)
				S.tube(site,Vector3.UP*1.0,Vector3.UP*1.62,0.04,0.44,hue,5)
				S.tube(site,Vector3.UP*1.62,Vector3.UP*2.35,0.44,0.02,hue,5)
		for child in site.get_children():
			if child is MeshInstance3D:
				var key := str(child.mesh.get_instance_id())+"/"+str(child.material_override.get_instance_id())
				if not batches.has(key):
					batches[key] = [child.mesh,child.material_override,[]]
				batches[key][2].append(site.transform*child.transform)
				child.free()
		if site.get_child_count()==0:
			site.free()
	for batch: Array in batches.values():
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.mesh = batch[0]
		mesh.instance_count = batch[2].size()
		for j in mesh.instance_count:
			mesh.set_instance_transform(j,batch[2][j])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mesh
		instance.material_override = batch[1]
		moon.add_child(instance)
	return rotors
