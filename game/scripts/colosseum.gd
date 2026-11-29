extends Control

signal closed
signal champion
enum Phase { GATE, FIGHT, SWITCH, REST, LOST, WON }
const TYPES := ["Vuur","Natuur","Lucht","Energie","Water"]
const COLORS := ["ff9b73","a2d795","a8dff1","efcb73","8ab9fc"]
# Each entry gives the arena element and the resident's signature move.
const MOVES := {
	"Flamelingo":[0,"Vlamdans"], "AquaPouch":[4,"Vloedgolf"], "BlazeGlyph":[0,"Vuurrune"],
	"CycloVolt":[3,"Donderwiel"], "SpiralButterfly":[2,"Wervelwind"], "Appelavine":[1,"Bladrotor"],
	"Nidareon":[1,"Eierzwerm"], "Tijgersport":[4,"IJslawine"], "Sylvendra":[1,"Bladenzwerm"],
	"Voltaris":[3,"Krachtpuls"], "Voltarium":[3,"Bliksemflits"], "Aurelon":[2,"Luchtstroom"],
	"Gyralune":[2,"Windrotatie"], "Magnetrekor":[3,"Magneetstoot"], "Sonnekrater":[0,"Zonnegloed"],
	"Psychogator":[4,"Moerasgolf"], "AetherWeave":[2,"Lintenwervel"], "Flarelotus":[1,"Vlambloei"],
	"AeroCoreWing":[2,"Stormvlucht"], "InfernoSpiral":[0,"Vuurspiraal"], "SolarVortexSwirl":[3,"Lichtspiraal"],
	"Aeriovitre":[2,"Glasvleugel"], "Veertienduizendijspeer":[4,"IJsregen"], "Cerebrarix":[3,"Gedachtegolf"]
}
const TRAINERS := ["De nieuweling","De sprinter","De wachter","Het trainersduo","De kampioen"]
const LINEUPS := [["Flamelingo"],["Gyralune"],["Voltarium"],["Appelavine","AquaPouch"],["InfernoSpiral","AeroCoreWing","Voltaris"]]
const INK := Color("#202637")
const GOLD := Color("#ffcf78")
var medal := false
var phase := Phase.GATE
var trainer := 0
var team: Array = []
var field := {}
var hp: Array[int] = []
var charged: Array[bool] = []
# Only one follower can use a signature move per turn.
var cooling_follower := -1
var lead := 0
var enemy := 0
var enemy_hp: Array[int] = []
var turn := 0
var cursor := 0
var report := ""
var glow := 0.0
var burst := 0.0
var buttons: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func open(residents: Array) -> void:
	field.clear()
	team.clear()
	for c in residents:
		if c.level==1:
			field[c.species.display_name] = c
		if c.following:
			team.append(c)
	reset_run()

func reset_run() -> void:
	hp.clear()
	charged.clear()
	cooling_follower = -1
	for c in team:
		hp.append(capacity(c))
		charged.append(false)
	trainer = 0
	lead = 0
	report = "Kies je eerste vechter. Trainer 1 brengt Flamelingo (Vuur)."
	show()
	menu(Phase.GATE)

func capacity(c) -> int:
	return 100 + 10 * (c.level - 1)

func move_set(c) -> Array:
	return MOVES[c.species.display_name]

func foe():
	return field[LINEUPS[trainer][enemy]]

func advantage(a, b) -> bool:
	return (int(move_set(a)[0])+1)%5 == move_set(b)[0]

func matchup(a,b) -> String:
	if advantage(a,b):
		return "%s tegen %s · +25%% aanval" % [TYPES[move_set(a)[0]],TYPES[move_set(b)[0]]]
	if advantage(b,a):
		return "Let op: %s krijgt +25%% tegen %s" % [TYPES[move_set(b)[0]],TYPES[move_set(a)[0]]]
	return "Geen elementvoordeel"

func enemy_max() -> int:
	return 31 + 5*trainer

func intent() -> String:
	if trainer==2 and turn%3==0 or trainer==4 and turn%4==0:
		return "schild"
	if turn % (3 if trainer==1 else 2)==(2 if trainer==1 else 0):
		return "kracht"
	return "snel"

func begin_fight() -> void:
	enemy = 0
	enemy_hp.clear()
	for kind in LINEUPS[trainer]:
		enemy_hp.append(enemy_max())
	turn = 0
	report = "De bel klinkt!"
	entrance()
	menu(Phase.FIGHT)

func entrance() -> void:
	burst = 0.0
	glow = 1.0 if team[lead].shiny else 0.0

func menu(next: Phase) -> void:
	phase = next
	cursor = 0
	buttons.clear()
	match phase:
		Phase.GATE, Phase.REST, Phase.SWITCH:
			for i in team.size():
				var available := hp[i]>0 and (phase!=Phase.SWITCH or i!=lead)
				buttons.append([team[i].card_name(),available,i])
			if phase!=Phase.SWITCH:
				if not team.is_empty():
					buttons.append(["Start duel",true,-1])
			if phase!=Phase.SWITCH or hp[lead]>0:
				buttons.append(["Terug" if phase==Phase.SWITCH else "Arena verlaten",true,-2])
		Phase.FIGHT:
			buttons = [["Aanval",true,0],["Verdedig",true,1],[move_set(team[lead])[1],charged[lead],2],["Wissel",hp.filter(func(n): return n>0).size()>1,3]]
		Phase.LOST, Phase.WON:
			buttons = [["Opnieuw spelen",true,0],["Arena verlaten",true,-2]]
	while not buttons[cursor][1]:
		cursor += 1
	queue_redraw()

func select(i: int) -> void:
	if i<0 or i>=buttons.size() or not buttons[i][1]:
		return
	var action: int = buttons[i][2]
	if action==-2:
		if phase==Phase.SWITCH:
			menu(Phase.FIGHT)
		else:
			close()
		return
	match phase:
		Phase.GATE,Phase.REST:
			if action==-1:
				begin_fight()
			else:
				lead = action
				cursor = i
				queue_redraw()
		Phase.SWITCH:
			var was_tired := hp[lead]==0
			lead = action
			entrance()
			report = team[lead].card_name()+" neemt over."
			if was_tired:
				menu(Phase.FIGHT)
			else:
				resolve_turn(3)
		Phase.FIGHT:
			if action==3:
				menu(Phase.SWITCH)
			else:
				resolve_turn(action)
		Phase.WON,Phase.LOST:
			reset_run()

func resolve_turn(action: int) -> void:
	var c = team[lead]
	var tell := intent()
	if cooling_follower>=0:
		charged[cooling_follower] = true
		cooling_follower = -1
	if action==0 or action==2:
		var damage := roundi((36 if action==2 else 14)*capacity(c)/100.0*(1.25 if advantage(c,foe()) else 1.0))
		if tell=="schild":
			damage = maxi(1,roundi(damage*0.25))
		enemy_hp[enemy] = maxi(0,enemy_hp[enemy]-damage)
		report = "%s raakt voor %d." % [move_set(c)[1] if action==2 else c.card_name(),damage]
		if action==2:
			charged[lead] = false
			cooling_follower = lead
			glow = 1.6 if c.shiny else 0.45
			burst = 1.0
	if enemy_hp[enemy]==0:
		if enemy_hp.max()==0:
			finish_duel()
			return
		next_enemy()
		report += " De volgende tegenstander komt op."
	elif tell!="schild":
		var damage := 19+trainer if tell=="kracht" else 6+trainer
		damage = roundi(damage*(1.25 if advantage(foe(),c) else 1.0))
		if action==1:
			if tell=="kracht":
				damage = 0
				charged[lead] = true
				report = "Perfect geblokkeerd! Je speciale aanval is klaar."
			else:
				damage = ceili(damage/3.0)
				report = "Je vangt de snelle aanval op."
		hp[lead] = maxi(0,hp[lead]-damage)
		if damage:
			report += "  −%d leven." % damage
	elif action==1:
		report = "Beide monsters houden hun schild omhoog."
	if trainer==3 and turn%3==1 and enemy_hp.min()>0:
		next_enemy()
		report += " Het duo wisselt!"
	turn += 1
	if hp.max()==0:
		report = "Je team is moe. Al je vrienden herstellen bij de poort."
		menu(Phase.LOST)
	elif hp[lead]==0:
		report = c.card_name()+" is moe. Kies een andere vriend."
		menu(Phase.SWITCH)
	else:
		menu(Phase.FIGHT)

func next_enemy() -> void:
	enemy = (enemy+1)%enemy_hp.size()
	while enemy_hp[enemy]==0:
		enemy = (enemy+1)%enemy_hp.size()

func finish_duel() -> void:
	if trainer==4:
		medal = true
		report = "Vijf trainers verslagen! Je medaille staat op de eilandkaart."
		menu(Phase.WON)
		champion.emit()
		return
	trainer += 1
	for i in hp.size():
		if hp[i]>0:
			hp[i] = mini(capacity(team[i]),hp[i]+24)
	report = "Duel gewonnen! Fitte vrienden herstellen tot 24 leven. Kies je koploper."
	menu(Phase.REST)

func close() -> void:
	hide()
	closed.emit()

func origin() -> Vector2:
	return (size-Vector2(920,560))*0.5

func button_rect(i: int) -> Rect2:
	if phase in [Phase.GATE,Phase.REST,Phase.SWITCH] and i<team.size():
		return Rect2(origin()+Vector2(36+170*i,206),Vector2(164,194))
	var first := team.size() if phase in [Phase.GATE,Phase.REST,Phase.SWITCH] else 0
	return Rect2(origin()+Vector2(36+214*(i-first),448),Vector2(202,56))

func panel(rect: Rect2, color: Color, radius := 12) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)

func words(s: String,x: float,y: float,px: int,color := Color.WHITE,width := 850) -> void:
	var font := ThemeDB.fallback_font
	while px>12 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
		px -= 1
	draw_string(font,origin()+Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,width,px,color)

func fighter(c, x: int, life: int, maximum: int, rival: bool) -> void:
	var at := origin()+Vector2(x,163)
	panel(Rect2(at,Vector2(402,143)),Color("#323b50"))
	draw_texture_rect(c.species.portrait,Rect2(at+Vector2(9,11),Vector2(116,116)),false)
	var typ: int = move_set(c)[0]
	words(TYPES[typ],x+138,195,17,Color(COLORS[typ]))
	words(c.species.short_name(c.species.display_name) if rival else c.card_name(),x+138,230,26,Color.WHITE,248)
	words("%d / %d leven" % [life,maximum],x+138,262,19)
	draw_rect(Rect2(at+Vector2(138,113),Vector2(235,7)),INK)
	draw_rect(Rect2(at+Vector2(138,113),Vector2(235.0*life/maximum,7)),Color(COLORS[typ]))
	if not rival and glow>0:
		var center := at+Vector2(64,64)
		var tint := GOLD if c.shiny else Color(COLORS[typ])
		tint.a = minf(glow,1)
		for j in (14 if c.shiny else 5):
			var a := j*TAU/(14 if c.shiny else 5)+glow
			var pos := center+Vector2.from_angle(a)*(54+8*sin(glow*5+j))
			draw_line(pos-Vector2.UP*4,pos+Vector2.UP*4,tint,2,true)
			draw_line(pos-Vector2.RIGHT*4,pos+Vector2.RIGHT*4,tint,2,true)

func _draw() -> void:
	var o := origin()
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.06,0.04,0.10,0.80))
	panel(Rect2(o,Vector2(920,560)),INK,22)
	words("EMBERFLAME   /   COLOSSEUM",36,42,17,GOLD)
	for j in 5:
		var done := j<trainer or phase==Phase.WON
		var tint := GOLD if done else Color("#485164")
		panel(Rect2(o+Vector2(643+48*j,17),Vector2(37,38)),tint,4)
		words(str(j+1),655+48*j,43,19,INK if done else Color.WHITE)
	var heading: String = "Trainer %d   ·   %s" % [trainer+1,TRAINERS[trainer]]
	if phase==Phase.WON:
		heading = "★   Colosseummedaille"
	elif phase==Phase.LOST:
		heading = "Einde van het toernooi"
	words(heading,36,99,36)
	words(report,36,140,20,GOLD)
	if phase==Phase.FIGHT:
		fighter(team[lead],36,hp[lead],capacity(team[lead]),false)
		fighter(foe(),482,enemy_hp[enemy],enemy_max(),true)
		words(matchup(team[lead],foe()),36,342,22)
		var tells := {"schild":"Houdt een schild omhoog. Aanvallen doen minder schade.","kracht":"Laadt een zware aanval op. Verdedig om je speciale aanval te laden.","snel":"Zet af voor een snelle aanval."}
		var cue: String = {"schild":"◆", "kracht":"ϟ", "snel":"»"}[intent()]
		draw_circle(o+Vector2(583,184),18,GOLD,true,-1,true)
		words(cue,574,193,24,INK,26)
		words(tells[intent()],36,396,23,GOLD)
		if burst>0:
			var color := Color(COLORS[move_set(team[lead])[0]])
			var tip := (o+Vector2(144,226)).lerp(o+Vector2(549,226),1.0-burst)
			for j in (3 if team[lead].shiny else 1):
				var wave := Vector2(-24*j,sin((1.0-burst)*TAU+j)*12*j)
				draw_line(tip+wave-Vector2(31,0),tip+wave,color,3,true)
				draw_circle(tip+wave,5 if j else 9,GOLD if j else color,true,-1,true)
	elif phase in [Phase.GATE,Phase.SWITCH,Phase.REST]:
		var target = foe() if phase==Phase.SWITCH else field[LINEUPS[trainer][0]]
		words("Tegenstander: %s  ·  %s" % [target.species.short_name(target.species.display_name),TYPES[move_set(target)[0]]],36,184,21)
		if team.is_empty():
			words("Neem eerst een vriend mee via je eilandkaart.",36,285,25)
		else:
			words(matchup(team[lead],target),36,430,18)
		words("Vuur → Natuur → Lucht → Energie → Water → Vuur",465,430,16,GOLD,420)
	else:
		words("Je vrienden zijn weer fit.",36,277,30)
	for i in buttons.size():
		var rect := button_rect(i)
		if i==cursor:
			panel(rect.grow(3),GOLD)
		panel(rect,Color("#375b56") if buttons[i][1] else Color("#343847"))
		var p := rect.position-o
		if phase in [Phase.GATE,Phase.SWITCH,Phase.REST] and i<team.size():
			var c = team[i]
			var typ: int = move_set(c)[0]
			draw_texture_rect(c.species.portrait,Rect2(rect.position+Vector2(44,5),Vector2(76,76)),false)
			words(c.card_name(),p.x+8,p.y+106,20,Color.WHITE,148)
			words("%s · Nv. %d" % [TYPES[typ],c.level],p.x+8,p.y+131,17,Color(COLORS[typ]),148)
			var target = foe() if phase==Phase.SWITCH else field[LINEUPS[trainer][0]]
			words("%d leven" % hp[i] if hp[i] else "Uitgeput",p.x+8,p.y+155,16)
			var hint := "Koploper" if i==lead else "Wissel mogelijk"
			if advantage(c,target):
				hint += " · +25%"
			elif advantage(target,c):
				hint += " · in nadeel"
			words(hint,p.x+8,p.y+180,15,GOLD,148)
		else:
			if phase==Phase.FIGHT and i==2:
				words(buttons[i][0],p.x+12,p.y+24,20,Color.WHITE,179)
				var status := "Klaar" if charged[lead] else "Laad met verdedigen"
				if cooling_follower==lead:
					status = "Herstelt · 1 beurt"
				words(status,p.x+12,p.y+46,15,GOLD,179)
			else:
				words(buttons[i][0],p.x+12,p.y+35,22,Color.WHITE if buttons[i][1] else Color("#b4b8c5"),179)
	words("Klik of kies met links/rechts en bevestig.   ·   Esc / menu: arena verlaten",36,539,16,Color("#c6cbd4"))

func navigate(dt: float) -> void:
	if glow>0 or burst>0:
		burst = maxf(0,burst-dt*1.8)
		glow = maxf(0,glow-dt)
		queue_redraw()
	if Input.is_action_just_pressed("journal") or Input.is_action_just_pressed("ui_cancel"):
		close()
		return
	var dir := 0
	if Input.is_action_just_pressed("west") or Input.is_action_just_pressed("ui_left"):
		dir = -1
	elif Input.is_action_just_pressed("east") or Input.is_action_just_pressed("ui_right"):
		dir = 1
	if dir:
		cursor = posmod(cursor+dir,buttons.size())
		while not buttons[cursor][1]:
			cursor = posmod(cursor+dir,buttons.size())
		queue_redraw()
	elif Input.is_action_just_pressed("offer") or Input.is_action_just_pressed("ui_accept"):
		select(cursor)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for i in buttons.size():
			if button_rect(i).has_point(event.position):
				select(i)
				accept_event()
				return
