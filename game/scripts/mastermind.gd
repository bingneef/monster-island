extends Control

signal finished(resident: Node3D)
signal closed
const COLORS := ["fc796a","69b9fc","fcce64","68d6a7","b692f4","ff9bc7","f49c61","99e6ee"]
const INK := Color("#182037")
const PALE := Color("#eff3ff")
const MUTED := Color("#b7c6df")
const GOLD := Color("#ffd77e")
const ROWS := 8
var resident: Node3D
var secret: Array[int] = []
var guess: Array[int] = []
var history: Array = []
var marks: Array[Vector2i] = []
var cursor := 0
var options := 5
var lost := false
var pad := false
var solo := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func begin(c: Node3D, using_pad: bool, single: bool) -> void:
	resident = c
	options = c.level+4
	pad = using_pad
	solo = single
	reset_board()
	show()

func reset_board() -> void:
	secret.clear()
	for i in 4:
		secret.append(randi_range(0,options-1))
	guess.assign([0,0,0,0])
	history.clear()
	marks.clear()
	cursor = 0
	lost = false
	queue_redraw()

static func score(code: Array, attempt: Array) -> Vector2i:
	var exact := 0
	var remaining := []
	var unmatched := []
	for i in code.size():
		if code[i]==attempt[i]:
			exact += 1
		else:
			remaining.append(code[i])
			unmatched.append(attempt[i])
	var misplaced := 0
	for color in unmatched:
		if color in remaining:
			remaining.erase(color)
			misplaced += 1
	return Vector2i(exact,misplaced)

func submit() -> void:
	if lost:
		reset_board()
		return
	var feedback := score(secret,guess)
	history.append(guess.duplicate())
	marks.append(feedback)
	if feedback.x==4:
		finished.emit(resident)
		return
	lost = history.size()==ROWS
	cursor = 0
	queue_redraw()

func navigate() -> void:
	if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("journal"):
		closed.emit()
		return
	if Input.is_action_just_pressed("offer") or Input.is_action_just_pressed("ui_accept"):
		submit()
		return
	if lost:
		return
	var side := int(Input.is_action_just_pressed("east") or Input.is_action_just_pressed("ui_right"))-int(Input.is_action_just_pressed("west") or Input.is_action_just_pressed("ui_left"))
	var change := int(Input.is_action_just_pressed("north") or Input.is_action_just_pressed("ui_up"))-int(Input.is_action_just_pressed("south") or Input.is_action_just_pressed("ui_down"))
	cursor = posmod(cursor+side,4)
	guess[cursor] = posmod(guess[cursor]+change,options)
	if side or change:
		queue_redraw()

func origin() -> Vector2:
	return (size-Vector2(780,512))*0.5

func panel(x: int,y: int,w: int,h: int,color: Color,r: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(r)
	draw_style_box(style,Rect2(Vector2(x,y)+origin(),Vector2(w,h)))

func words(s: String,x: int,y: int,px: int,color := PALE) -> void:
	draw_string(ThemeDB.fallback_font,origin()+Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func clue_cell(value: String, column: int, baseline: int, px: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font,origin()+Vector2(225+column*86,baseline),value,HORIZONTAL_ALIGNMENT_CENTER,86,px,color)

func peg(center: Vector2, color: int, radius: int) -> void:
	draw_circle(origin()+center,radius,Color(COLORS[color]),true,-1,true)
	draw_string(ThemeDB.fallback_font,origin()+center+Vector2(-radius,5),str(color+1),HORIZONTAL_ALIGNMENT_CENTER,radius*2,15,INK)

func _draw() -> void:
	if not resident:
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.03,0.10,0.73))
	panel(0,0,780,512,INK,23)
	words("Mastermind",29,51,35)
	words(resident.nickname+"   ·   Niveau "+str(resident.level),31,79,17,MUTED)
	words("×",735,44,29)
	clue_cell("Juiste plek",0,99,14,GOLD)
	clue_cell("Andere plek",1,99,14,GOLD)
	for row in ROWS:
		var y := 106+row*46
		var active := row==history.size() and not lost
		panel(24,y,368,41,Color("#435675") if active else Color("#29344e"),10)
		words(str(row+1),38,y+27,16,MUTED)
		for col in 4:
			var center := Vector2(88+col*46,y+20)
			if active or row<history.size():
				peg(center,guess[col] if active else history[row][col],14)
				if active and col==cursor:
					draw_arc(origin()+center,18,0,TAU,32,GOLD,2,true)
			else:
				draw_circle(origin()+center,10,INK,true,-1,true)
		if row<marks.size():
			clue_cell(str(marks[row].x),0,y+27,18,GOLD)
			clue_cell(str(marks[row].y),1,y+27,18,GOLD)
	words("Kraak de code",414,137,25,GOLD)
	words("Vier plekken, acht beurten.",414,167,19)
	words("Een kleur mag vaker voorkomen.",414,193,18)
	words("Hint na elke beurt",414,238,18,GOLD)
	words("Juiste plek: kleur en plek kloppen.",414,266,18)
	words("Andere plek: de kleur hoort elders.",414,291,18)
	if lost:
		words("De code was",414,338,19)
		for i in 4:
			peg(Vector2(437+i*47,369),secret[i],16)
	else:
		words("Kies een plek en dan een kleur",414,337,17,MUTED)
		for i in options:
			peg(Vector2(430+i*42,371),i,17)
	panel(411,408,339,49,GOLD,12)
	words("Opnieuw spelen" if lost else "Controleer mijn code",434,440,22,INK)
	var action := ("SR" if solo else "A") if pad else "Spatie"
	words("← →  plek     ↑ ↓  kleur     "+action+"  bevestigen",31,489,16,MUTED)

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = event.position-origin()
	if Rect2(708,0,72,70).has_point(p):
		closed.emit()
	elif Rect2(411,408,339,49).has_point(p):
		submit()
	elif not lost:
		for i in 4:
			if p.distance_to(Vector2(88+i*46,126+history.size()*46))<=22:
				cursor = i
		for i in options:
			if p.distance_to(Vector2(430+i*42,371))<=20:
				guess[cursor] = i
				cursor = (cursor+1)%4
		queue_redraw()
	accept_event()
