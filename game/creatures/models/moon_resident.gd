extends Node3D
const S = preload("res://scripts/shapes.gd")
const R = preload("res://creatures/models/ribbons.gd")

func build(kind: Resource) -> void:
	var colors: PackedStringArray = kind.cloak
	match kind.display_name:
		"Flarelotus":
			for layer in 2:
				for j in (8 if layer==0 else 6):
					var a := j*TAU/(8 if layer==0 else 6)+layer*0.35
					var points := PackedVector3Array()
					for k in 17:
						var t := k/16.0
						var r := 0.04+t*(0.80-layer*0.32)
						points.append(Vector3(sin(a)*r,-0.35+0.66*t*t+layer*0.25*t,cos(a)*r))
					stroke(points,0.205-layer*0.035,colors[(j+layer)%2],0.67)
			S.ball(self,Vector3(0,0.03,0),Vector3(0.19,0.32,0.18),colors[2])
			S.tube(self,Vector3(0,0.18,0),Vector3(0.09,0.59,-0.04),0.17,0.007,colors[2])
		"AeroCoreWing":
			S.ball(self,Vector3.ZERO,Vector3.ONE*0.23,colors[2])
			for ring in 2:
				var p := PackedVector3Array()
				for k in 49:
					var a := k*TAU/48
					var r := 0.32+ring*0.15
					p.append(Vector3(sin(a)*r,cos(a)*r,0.07*sin(a+ring)))
				stroke(p,0.042,colors[ring],1,false)
			for side in [-1,1]:
				for feather in 5:
					var points := PackedVector3Array()
					for k in 16:
						var t := k/15.0
						points.append(Vector3(side*(0.31+t*(0.38+0.08*feather)),0.10-0.22*sin(t*PI)+t*(feather*0.14-0.20),-t*0.15))
					stroke(points,0.09,colors[feather%3],0.56)
				S.tube(self,Vector3.UP*side*0.39,Vector3.UP*side*0.67,0.095,0.01,colors[1])
		"AetherWeave":
			for j in 3:
				var points := PackedVector3Array()
				for k in 65:
					var a := TAU*k/64
					var x := 0.49*cos(a)+0.19
					var y := 0.31*sin(a)
					var b := TAU*j/3
					points.append(Vector3(x*cos(b)-y*sin(b),x*sin(b)+y*cos(b),0.25*sin(a*2+j)))
				stroke(points,0.084,colors[j],0.70,false)
		"SolarVortexSwirl","InfernoSpiral":
			var solar: bool = kind.display_name=="SolarVortexSwirl"
			for j in 4:
				var points := PackedVector3Array()
				for k in 65:
					var t := k/64.0
					var a := t*TAU*1.5+j*TAU/4
					var r := 0.07+0.64*(t if solar else sin(t*PI*0.70))
					if solar:
						points.append(Vector3(r*cos(a),-0.68+t*1.37+0.11*cos(a),r*sin(a)))
					else:
						points.append(Vector3(r*cos(a),r*sin(a),0.29*sin(t*PI*2+j)))
				stroke(points,0.083 if solar else 0.145,colors[j%3],0.66)
			if not solar:
				S.ball(self,Vector3(-0.46,0.09,0.23),Vector3(0.20,0.16,0.13),"52202b")
				for x in [-0.53,-0.39]:
					S.ball(self,Vector3(x,0.12,0.34),Vector3(0.032,0.055,0.025),colors[2])

func stroke(points: PackedVector3Array, width: float, color: String, depth: float, taper := true) -> void:
	var widths := PackedFloat32Array()
	var colors := []
	for i in points.size():
		var t := i/float(points.size()-1)
		widths.append(width*(0.07+0.93*sin(PI*t)) if taper else width)
		colors.append(color)
	R.strand(self,points,widths,colors,depth)
