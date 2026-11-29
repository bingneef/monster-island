extends Control

signal closed
signal won
enum Phase { MENU, LISTEN, ANSWER, COMPLETE }
const COLORS := ["ffcf78","9ed9ff","c3a9fa","8ae1c5"]
const SYMBOLS := ["☀","◆","★","▲"]
const NAMES := ["Zon","Diamant","Ster","Berg"]
const ACTIONS := ["west","north","south","east"]
const ARROWS := ["ui_left","ui_up","ui_down","ui_right"]
var finale: Array = []
var portraits: Array[Texture2D] = []
var tones: Array[AudioStreamWAV] = []
var voice := AudioStreamPlayer.new()
var completed: Array = []
var level := 1
var phase := Phase.MENU
var melody: Array[int] = []
var position_in_song := 0
var lit := -1
var timer := 0.0
var retry := false
var pad := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(voice)
	portraits.assign([preload("res://creatures/portraits/emberflame/Voltarium.png"),preload("res://creatures/portraits/emberflame/Voltarium_shiny.png")])
	for hz in [392.0,493.88,587.33,783.99]:
		tones.append(preload("res://scripts/team_adventures.gd").tone(hz,false))
	hide()

func open(using_pad: bool) -> void:
	pad = using_pad
	level = 1
	while level<4 and level in completed:
		level += 1
	phase = Phase.MENU
	lit = -1
	show()
	queue_redraw()

func start() -> void:
	melody.assign([randi_range(0,3)])
	playback(false)

func playback(again: bool) -> void:
	retry = again
	phase = Phase.LISTEN
	position_in_song = 0
	timer = 0.55
	queue_redraw()

func ring(note: int) -> void:
	lit = note
	voice.stream = tones[note]
	voice.play()
	queue_redraw()

func press_crystal(note: int) -> void:
	if phase!=Phase.ANSWER:
		return
	ring(note)
	timer = 0.24
	if note!=melody[position_in_song]:
		playback(true)
		return
	position_in_song += 1
	if position_in_song==melody.size():
		if melody.size()==level+4:
			phase = Phase.COMPLETE
			if level==4:
				finale = melody.duplicate()
			if level not in completed:
				completed.append(level)
			won.emit()
		else:
			melody.append(randi_range(0,3))
			playback(false)
	queue_redraw()

func navigate(dt: float) -> void:
	if Input.is_action_just_pressed("journal") or Input.is_action_just_pressed("ui_cancel"):
		close()
		return
	timer -= dt
	if phase==Phase.LISTEN:
		if timer<=0:
			if lit>=0:
				lit = -1
				timer = 0.17
			elif position_in_song<melody.size():
				ring(melody[position_in_song])
				position_in_song += 1
				timer = 0.40
			else:
				phase = Phase.ANSWER
				position_in_song = 0
			queue_redraw()
		return
	if lit>=0 and timer<=0:
		lit = -1
		queue_redraw()
	for i in 4:
		if Input.is_action_just_pressed(ACTIONS[i]) or Input.is_action_just_pressed(ARROWS[i]):
			if phase==Phase.ANSWER:
				press_crystal(i)
			elif phase==Phase.MENU and i in [0,3]:
				level = 1+posmod(level-1+(1 if i==3 else -1),4)
				queue_redraw()
			return
	if Input.is_action_just_pressed("offer") or Input.is_action_just_pressed("ui_accept"):
		if phase==Phase.MENU:
			start()
		elif phase==Phase.COMPLETE:
			open(pad)

func close() -> void:
	voice.stop()
	hide()
	closed.emit()

func origin() -> Vector2:
	return (size-Vector2(740,402))*0.5

func tile(i: int) -> Rect2:
	return Rect2(origin()+Vector2(32+172*i,136),Vector2(158,148))

func panel(rect: Rect2, color: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)

func words(s: String,x: int,y: int,px: int,color := Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font,origin()+Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw() -> void:
	var ink := Color("#20263b")
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.03,0.04,0.09,0.72))
	panel(Rect2(origin(),Vector2(740,402)),ink,24)
	words("Echokristallen",32,56,35)
	words("×",694,46,29)
	var status := "Kies je Voltarium"
	match phase:
		Phase.LISTEN: status = "Luister nog eens" if retry else "Luister naar Voltarium"
		Phase.ANSWER: status = "Speel de melodie na"
		Phase.COMPLETE: status = "De melodie is compleet!"
	words(status,32,105,24)
	for i in 4:
		var r := tile(i)
		var bright := (phase==Phase.MENU and level==i+1) or (phase!=Phase.MENU and lit==i)
		panel(r,Color(COLORS[i]) if bright else Color("#38435e"),17)
		var text_color := ink if bright else Color(COLORS[i])
		var x := 45+i*172
		if phase==Phase.MENU:
			words("Niveau %d%s" % [i+1," ★" if i==3 else ""],x,181,23,text_color)
			words("%d tonen" % (i+5),x,219,20,text_color)
			draw_texture_rect(portraits[int(i==3)],Rect2(r.position+Vector2(86,71),Vector2(65,65)),false)
			if i+1 in completed:
				words("Gespeeld",x,263,16,text_color)
		else:
			words(SYMBOLS[i],x,196,42,text_color)
			words(NAMES[i],x,234,21,text_color)
			words(["←","↑","↓","→"][i],x,266,23,text_color)
	if phase==Phase.MENU or phase==Phase.COMPLETE:
		panel(Rect2(origin()+Vector2(32,310),Vector2(196,52)),Color("#e8cf9f"),14)
		words("Speel de echo" if phase==Phase.MENU else "Kies een niveau",49,344,21,ink)
		var hint := "← →   Kies     ·     " if phase==Phase.MENU else ""
		words(hint+"Bevestig met "+("de actieknop" if pad else "Spatie"),252,343,17)
	else:
		words("Niveau %d   ·   %d / %d tonen" % [level,melody.size(),level+4],32,332,20)
		words("Gebruik de richtingen of tik op een kristal.",32,369,17)

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed):
		return
	accept_event()
	var p: Vector2 = event.position-origin()
	if Rect2(665,0,75,75).has_point(p):
		close()
	elif Rect2(32,310,196,52).has_point(p):
		if phase==Phase.MENU:
			start()
		elif phase==Phase.COMPLETE:
			open(pad)
	else:
		for i in 4:
			if tile(i).has_point(event.position):
				if phase==Phase.MENU:
					level = i+1
					queue_redraw()
				else:
					press_crystal(i)
				return
