extends Node3D
const S = preload("res://scripts/shapes.gd")
const PAINT := {
	"Appelavine":[["846042","65ba45","f99b35"],["526c88","e8f4ff","67c7ef"]],
	"Nidareon":[["71523a","7da951","fff0bc"],["52627e","73c7ed","f2f7ff"]],
	"Tijgersport":[["e6f4fa","3675c7","ff962e"],["382e64","b491ec","ffcf73"]],
	"Magnetrekor":[["f2a22e","637c94","e8eff2"],["bf454e","383b48","f9df9b"]],
	"Sonnekrater":[["492d30","ff9533","fff278"],["283263","78b5ff","eafaff"]],
	"Psychogator":[["61296c","df61bb","ffc263"],["255968","5bbcc0","dcebef"]],
	"Aeriovitre":[["dbf6ff","82b7ed","d1a2ef"],["ffddd4","e798a5","fdd876"]],
	"Veertienduizendijspeer":[["284e90","66ccef","effaff"],["57347f","ac7ce0","8ff4c0"]]
}
var c: PackedStringArray

func gem(at: Vector3, tip: Vector3, width: float, color: String) -> void:
	var mid := at.lerp(tip,0.44)
	S.tube(self,at,mid,0.012,width,color,5)
	S.tube(self,mid,tip,width,0.008,color,5)

func eyes(center: Vector3, spread: float) -> void:
	for sign_x: int in [-1,1]:
		var at := center+Vector3.RIGHT*sign_x*spread
		S.ball(self,at,Vector3(0.061,0.078,0.032),"252338",10)
		S.ball(self,at+Vector3(0.011,0.025,0.025),Vector3.ONE*0.018,"fff9d9",8)

func build(kind: Resource) -> void:
	c = kind.cloak
	match kind.display_name:
		"Appelavine":
			S.tube(self,Vector3.DOWN*0.48,Vector3(0.08,0.48,0),0.18,0.11,c[0],8)
			for i in 6:
				var d := Vector3(sin(i*TAU/6),0,cos(i*TAU/6))
				var joint := d*0.43-Vector3.UP*0.27
				S.tube(self,Vector3.DOWN*0.35,joint,0.11,0.10,c[0])
				S.tube(self,joint,d*0.65-Vector3.UP*0.66,0.10,0.04,c[2])
			for i in 10:
				var blade := S.ball(self,Vector3.UP*0.47,Vector3(0.13,0.06,0.43),c[1] if i%2 else "a5cd75",10)
				blade.rotation.y = i*TAU/10
				blade.translate_object_local(Vector3(0,0,0.34))
			S.ball(self,Vector3(0.08,0.51,0),Vector3.ONE*0.18,c[2])
			eyes(Vector3(0,0.16,0.14),0.064)
		"Nidareon":
			S.ball(self,Vector3.ZERO,Vector3(0.54,0.24,0.45),c[0])
			for i in 12:
				var a := TAU*i/12
				var d := Vector3(sin(a),0,cos(a))
				var twig := S.ball(self,d*0.46,Vector3(0.3,0.085,0.12),c[0],8)
				twig.rotation.y = a
				gem(d*0.41,d*0.64-Vector3.UP*0.30,0.12,c[1])
				if i%2==0:
					var end := d*0.72+Vector3.UP*(0.35+0.17*cos(a))
					S.tube(self,d*0.36,end,0.042,0.022,c[1])
					S.ball(self,end,Vector3(0.11,0.15,0.11),c[2])
			S.ball(self,Vector3(0,0.22,0.09),Vector3(0.29,0.24,0.25),c[2])
			eyes(Vector3(0,0.23,0.31),0.105)
		"Aeriovitre","Tijgersport":
			var glass: bool = kind.display_name=="Aeriovitre"
			S.ball(self,Vector3.ZERO,Vector3(0.24,0.36,0.26),c[0])
			S.ball(self,Vector3(0,0.34,0.15),Vector3(0.21,0.21,0.20),c[0])
			gem(Vector3(0,0.30,0.26),Vector3(0,0.24,0.53),0.08,"e7ac55")
			eyes(Vector3(0,0.37,0.31),0.097)
			for side: int in [-1,1]:
				for j in 6:
					var start := Vector3(side*0.17,0.12,-0.025*j)
					var end := Vector3(side*(0.70+0.085*j),0.03+j*0.107,-0.04*j)
					gem(start,end,0.13,c[j%3])
					if not glass:
						gem(start.lerp(end,0.36),start.lerp(end,0.62)+Vector3.FORWARD*0.02,0.094,c[2])
				gem(Vector3(0,0.44,0.10),Vector3(side*0.20,0.66,-0.14),0.078,c[1])
				gem(Vector3.ZERO,Vector3(side*0.17,-0.52,-0.68 if glass else -0.4),0.13,c[1])
		"Magnetrekor":
			for side: int in [-1,1]:
				var at := Vector3(side*0.53,0.25,0)
				S.box(self,at,Vector3(0.49,0.36,0.35),c[0] if side==-1 else c[1])
				S.box(self,at-Vector3.UP*0.48,Vector3(0.22,0.75,0.25),c[1] if side==-1 else c[0])
				S.tube(self,at,at+Vector3(side*0.10,0.37,0),0.04,0.03,c[1])
				S.ball(self,at+Vector3(side*0.1,0.37,0),Vector3.ONE*0.08,c[2])
				eyes(at+Vector3.BACK*0.17,0.095)
				for j in 10:
					var a := j*PI/10
					var b := (j+1)*PI/10
					S.tube(self,at+Vector3(side*0.22*sin(a),-0.36+0.24*cos(a),0),at+Vector3(side*0.22*sin(b),-0.36+0.24*cos(b),0),0.065,0.065,c[0],8)
			for j in 36:
				var a := j*TAU/12
				var b := (j+1)*TAU/12
				S.tube(self,Vector3(-0.43+j*0.024,0.02+0.10*cos(a),0.1*sin(a)),Vector3(-0.43+(j+1)*0.024,0.02+0.10*cos(b),0.1*sin(b)),0.032,0.032,c[1])
		"Sonnekrater":
			S.ball(self,Vector3.ZERO,Vector3.ONE*0.4,c[1],12)
			for j in 18:
				var y := 1-(j+0.5)/9
				var d := Vector3(cos(j*2.4)*sqrt(1-y*y),y,sin(j*2.4)*sqrt(1-y*y))
				S.ball(self,d*0.32,Vector3.ONE*0.16,c[0],6)
				gem(d*0.39,d*0.68,0.046,c[2])
			for side: int in [-1,1]:
				S.tube(self,Vector3.ZERO,Vector3.RIGHT*side*0.8,0.052,0.033,c[1])
				S.ball(self,Vector3.RIGHT*side*0.8,Vector3.ONE*0.16,c[1])
		"Psychogator":
			S.ball(self,Vector3.ZERO,Vector3(0.32,0.21,0.58),c[0])
			S.ball(self,Vector3(0,0.1,0.44),Vector3(0.25,0.22,0.33),c[0])
			S.ball(self,Vector3(0,0.04,0.75),Vector3(0.22,0.11,0.35),c[1])
			eyes(Vector3(0,0.21,0.66),0.14)
			for side: int in [-1,1]:
				for z in [-0.27,0.22]:
					S.tube(self,Vector3(0,0,z),Vector3(side*0.42,-0.21,z+0.12),0.11,0.07,c[0])
				for j in 3:
					gem(Vector3(side*0.16,0.03,0.65+j*0.11),Vector3(side*0.18,-0.06,0.65+j*0.11),0.028,"ffeab1")
			S.tube(self,Vector3(0,0,-0.35),Vector3(0.29,0.12,-1.0),0.18,0.014,c[0])
			for k in 3:
				for j in 16:
					var a := j*0.34
					var b := a+0.34
					var at := Vector3(k*0.15-0.15,0.37,-0.18+k*0.12)
					S.tube(self,at+Vector3(0.14*sin(a),-0.20*cos(a),0),at+Vector3(0.14*sin(b),-0.20*cos(b),0),0.023,0.018,c[1])
		"Veertienduizendijspeer":
			S.ball(self,Vector3.ZERO,Vector3(0.17,0.23,0.18),c[0],8)
			eyes(Vector3(0,0.07,0.15),0.074)
			for side: int in [-1,1]:
				for up: int in [-1,1]:
					var end := Vector3(side*(0.91 if up==1 else 0.74),up*0.67,-0.16)
					gem(Vector3.ZERO,end,0.20,c[2])
					gem(Vector3.BACK*0.05,end*0.90+Vector3.BACK*0.06,0.14,c[1])
			gem(Vector3.UP*0.08,Vector3.UP*0.64,0.075,c[1])
			gem(Vector3.DOWN*0.12,Vector3.DOWN*0.63,0.09,c[0])
