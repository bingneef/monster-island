extends Node3D
const S = preload("res://scripts/shapes.gd")
const R = preload("res://creatures/models/ribbons.gd")
const PALETTES := [["37134f","8330aa","ffc759","ff55ce"],["10384e","147a93","d5e5ee","64edff"]]

func build(kind: Resource) -> void:
	var c: PackedStringArray = kind.cloak
	# The crescent mantle sweeps up around the two hand-held orbs.
	for side in [-1,1]:
		var mantle := PackedVector3Array()
		var piping := PackedVector3Array()
		var widths := PackedFloat32Array()
		for i in 30:
			var t := i/29.0
			var p := Vector3(side*1.08*t,-0.45-0.17*sin(PI*t)+0.54*pow(t,3),-0.10+0.25*t*t)
			var w := 0.17*(1-t)+0.13*sin(PI*t)+0.018
			mantle.append(p)
			piping.append(p+Vector3(0,w*0.75,w*0.68))
			widths.append(w)
		R.strand(self,mantle,widths,repeated(c[0],mantle.size()),0.85)
		line(piping,0.021,c[2])
		S.ball(self,mantle[-1]+Vector3.UP*0.08,Vector3.ONE*0.115,c[2])
		S.ball(self,mantle[-1]+Vector3(0,0.12,0.055),Vector3.ONE*0.082,c[3])
		var curl := PackedVector3Array()
		for i in 32:
			var a := i*TAU/31
			var r := lerpf(0.16,0.028,i/31.0)
			curl.append(Vector3(side*(0.23-r*cos(a)),0.11+r*sin(a),0.12))
		line(curl,0.031,c[2])
		for j in 5:
			var points := PackedVector3Array()
			var taper := PackedFloat32Array()
			for i in 26:
				var t := i/25.0
				points.append(Vector3(side*(0.06+t*(0.36+j*0.135)),0.35+sin(t*PI*0.77)*(0.78-j*0.12)+0.14*sin(t*TAU),-0.02-j*0.035+0.10*sin(t*PI*1.4+j)))
				taper.append(lerpf(0.041,0.008,t))
			R.strand(self,points,taper,repeated(c[3] if j%2==0 else c[1],points.size()),0.92)
	S.tube(self,Vector3.DOWN*0.5,Vector3.UP*0.31,0.21,0.10,c[0],12)
	# A pointed ivory mask and inset, slanted eyes.
	S.bands(self,[S.ring(Vector2(0.02,0.03),0.12,10),S.ring(Vector2(0.20,0.16),0.35,10),S.ring(Vector2(0.18,0.12),0.52,10)],["f5dbad","fff2d8"])
	for side in [-1,1]:
		S.tube(self,Vector3(side*0.13,0.44,0.01),Vector3(side*0.245,0.62,0),0.085,0.006,"fff1d5",7)
		var eye := S.ball(self,Vector3(side*0.085,0.35,0.133),Vector3(0.075,0.040,0.032),"251634")
		eye.rotation.z = side*0.55
		S.ball(self,Vector3(side*0.093,0.35,0.162),Vector3(0.026,0.022,0.009),c[2])
		var lobe := S.ball(self,Vector3(side*0.064,-0.44,0.179),Vector3(0.103,0.104,0.061),c[3])
		lobe.rotation.z = -side*0.39
		var fold := PackedVector3Array()
		for i in 18:
			var a := i*0.23
			fold.append(Vector3(side*(0.065+0.045*cos(a)),-0.43+0.058*sin(a),0.237))
		line(fold,0.012,"ffeffa")
	S.tube(self,Vector3.DOWN*0.54,Vector3.DOWN*0.77,0.078,0.004,c[2],7)

func repeated(color: String, count: int) -> Array:
	var colors := []
	colors.resize(count)
	colors.fill(color)
	return colors

func line(points: PackedVector3Array, width: float, color: String) -> void:
	var widths := PackedFloat32Array()
	widths.resize(points.size())
	widths.fill(width)
	R.strand(self,points,widths,repeated(color,points.size()),0.88)
