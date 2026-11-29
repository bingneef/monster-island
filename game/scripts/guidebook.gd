extends Control

signal toggle_requested(creature: Node3D)
signal practice_requested(creature: Node3D)
signal scanner_action(dig: bool)
signal travel_requested
signal close_requested
const Arena = preload("res://scripts/colosseum.gd")
const Ember = preload("res://scripts/emberflame.gd")
const Moon = preload("res://scripts/moon.gd")
const CREAM := Color("#fff6df")
const TEAL := Color("#234d51")
const MUTED := Color("#526d67")
const GOLD := Color("#f4c769")
const TINTS := [Color("#f4c6a2"),Color("#ade1dc"),Color("#e4b4ac"),Color("#e0dfa0"),Color("#dbcae5")]
var map_open := false
var explorer := Vector3.ZERO
var stamps: Array = []
var arena_medal := false
var eruption_seen := false
var discoveries: Array = []
var bridge_lit := 0
var fossils: Moon.Fossils
var scanner_open := false
var on_surface := false
var island_id := 0
var treasures: Array = []
var species: Array
var residents: Array
var page := 0
var row := 0
var notice := ""
var pad := false
var solo := false
var font := ThemeDB.fallback_font
var bold := FontVariation.new()

func setup(kinds: Array, population: Array) -> void:
	species = kinds
	residents = population
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	bold.base_font = font
	bold.variation_embolden = 0.7
	hide()

func open(using_pad: bool, single: bool) -> void:
	pad = using_pad
	solo = single
	map_open = false
	scanner_open = false
	notice = ""
	show()
	queue_redraw()

func on_page() -> Array:
	return residents.filter(func(c): return c.species.habitat==species[page].habitat)

func navigate() -> void:
	if Input.is_action_just_pressed("hop"):
		scanner_open = false
		map_open = not map_open
		queue_redraw()
		return
	if map_open:
		if Input.is_action_just_pressed("offer"):
			map_action()
		elif scanner_open and fossils.readings.size()>=2 and Input.is_action_just_pressed("run"):
			scanner_action.emit(true)
		return
	if Input.is_action_just_pressed("run"):
		practice()
		return
	var horizontal := int(pressed("east","ui_right"))-int(pressed("west","ui_left"))
	var vertical := int(pressed("south","ui_down"))-int(pressed("north","ui_up"))
	if horizontal or vertical:
		page = posmod(page+horizontal,species.size())
		row = posmod(row+vertical,on_page().size())
		notice = ""
		queue_redraw()
	if Input.is_action_just_pressed("offer") or Input.is_key_pressed(KEY_ENTER) and Input.is_action_just_pressed("ui_accept"):
		choose()

func map_action() -> void:
	if island_id!=2:
		travel_requested.emit()
	elif on_surface and fossils.found.size()<3:
		if scanner_open:
			scanner_action.emit(false)
		else:
			scanner_open = true
			notice = ""
			queue_redraw()

func pressed(action: String, ui_action: String) -> bool:
	return Input.is_action_just_pressed(action) or Input.is_action_just_pressed(ui_action)

func choose() -> void:
	notice = ""
	var c: Node3D = on_page()[row]
	if c.friend:
		toggle_requested.emit(c)
	else:
		notice = "Leefgebied van "+c.nickname+" · "+c.species.habitat
	queue_redraw()

func practice() -> void:
	var chosen: Node3D = on_page()[row]
	if chosen.friend:
		practice_requested.emit(chosen)

func practice_rect() -> Rect2:
	return Rect2(origin()+Vector2(626,445),Vector2(200,38))

func origin() -> Vector2:
	return (size-Vector2(856,534))*0.5

func tab_box(i: int) -> Rect2:
	return Rect2(origin()+Vector2(30+i*56,99),Vector2(51,49))

func row_box(i: int) -> Rect2:
	return Rect2(origin()+Vector2(324,170+i*71),Vector2(502,61))

func close_box() -> Rect2:
	return Rect2(origin()+Vector2(786,26),Vector2(40,40))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if close_box().has_point(event.position):
			close_requested.emit()
			return
		if map_button().has_point(event.position):
			scanner_open = false
			map_open = not map_open
			queue_redraw()
			return
		if map_open:
			if travel_box().has_point(event.position):
				map_action()
			elif scanner_open and fossils.readings.size()>=2 and dig_box().has_point(event.position):
				scanner_action.emit(true)
			return
		if practice_rect().has_point(event.position):
			practice()
			return
		for i in species.size():
			if tab_box(i).has_point(event.position):
				page = i
				row = 0
				notice = ""
				queue_redraw()
				return
		for i in on_page().size():
			if row_box(i).has_point(event.position):
				row = i
				choose()
				return

func panel(rect: Rect2, color: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)

func words(s: String, pos: Vector2, px: int, ink: Color, heavy := false, width := -1) -> void:
	var face: Font = bold if heavy else font
	while width>0 and px>13 and face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
		px -= 1
	draw_string(face,origin()+pos,s,HORIZONTAL_ALIGNMENT_LEFT,width,px,ink)

func _draw() -> void:
	if species.is_empty():
		return
	var o := origin()
	var group := on_page()
	var chosen: Node3D = group[row]
	var kind: Resource = chosen.species
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.035,0.12,0.14,0.59))
	panel(Rect2(o+Vector2(0,6),Vector2(856,534)),Color("#324a45"),28)
	panel(Rect2(o,Vector2(856,534)),CREAM,28)
	var world: String = "Maan" if island_id==2 else Ember.ISLAND_NAMES[island_id]
	words(world,Vector2(32,61),34,TEAL,true)
	var following := residents.filter(func(c): return c.following).size()
	words("%d / 5 mee" % following,Vector2(615,54),19,TEAL,true)
	panel(close_box(),Color("#e6e6cf"),20)
	words("×",Vector2(797,55),24,TEAL,true)
	panel(map_button(),Color("#d9e5cc"),14)
	var binding := ("Stickklik" if solo else "B") if pad else "Shift"
	words(binding+(" · Boek" if map_open else " · Kaart"),Vector2(444,55),15,TEAL,true)
	words("Kaart" if map_open else "Eilandboek",Vector2(34,85),16,MUTED)
	if map_open:
		draw_map()
		if island_id==2:
			return
		panel(travel_box(),TEAL,14)
		var travel_key := ("SR" if solo else "A") if pad else "Spatie"
		words(travel_key+" · Naar "+Ember.ISLAND_NAMES[1-island_id],Vector2(528,496),17,CREAM,true,280)
		return
	for i in species.size():
		var r := tab_box(i)
		panel(r,TEAL if i==page else Color("#ebe7d2"),17)
		draw_texture_rect(species[i].portrait,Rect2(r.get_center()-Vector2(21,21),Vector2(42,42)),false)
	panel(Rect2(o+Vector2(30,170),Vector2(274,274)),TINTS[page%TINTS.size()],20)
	draw_circle(o+Vector2(167,274),77,Color(1,1,1,0.36),true,-1,true)
	draw_texture_rect(kind.portrait,Rect2(o+Vector2(104,211),Vector2(126,126)),false)
	words("Arena-element · "+Arena.TYPES[Arena.MOVES[kind.display_name][0]],Vector2(49,359),16,TEAL,true,240)
	words(chosen.encounter_name(),Vector2(48,390),25,TEAL,true,240)
	words(kind.habitat,Vector2(49,419),17,TEAL)
	if kind.question_group.is_empty():
		words(("Gevonden: "+kind.relic) if kind.theme in treasures else kind.clue,Vector2(32,469),15,TEAL,true)

	if island_id==0:
		words("Schatten   %d / 5" % treasures.size(),Vector2(620,131),17,TEAL,true)
	elif island_id==1:
		words("Ontdekt   %d / 5" % (discoveries.size()+int(eruption_seen)),Vector2(620,131),17,TEAL,true)
	else:
		var local_friends := residents.filter(func(c): return c.friend and (c.home.y>Moon.CENTER.y-100)).size()
		words("Vrienden   %d / %d" % [local_friends,species.size()*4],Vector2(620,131),17,TEAL,true)
	for i in group.size():
		var c: Node3D = group[i]
		var selected := row==i
		var r := row_box(i)
		panel(r,TEAL if selected else Color("#eee9d5"),13)
		var ink := CREAM if selected else TEAL
		var badge := Color("#a7d2b0") if c.following else Color("#d6d6be")
		draw_circle(r.position+Vector2(30,30),15,badge,true,-1,true)
		if c.following:
			draw_polyline(PackedVector2Array([r.position+Vector2(22,30),r.position+Vector2(28,36),r.position+Vector2(38,23)]),TEAL,3,true)
		var title: String = c.card_name()
		words(title,Vector2(379,196+i*71),19,ink,true,305)
		words(("Niveau %d · %s" % [c.level,kind.theme]),Vector2(379,216+i*71),13,GOLD if selected else MUTED)
		var status := "Gaat mee" if c.following else ("Thuis" if c.friend else "Zoek mij")
		words(status,Vector2(700,207+i*71),15,ink,true)
	if group[row].friend:
		panel(practice_rect(),Color("#d9e5cc"),12)
		var key := ("SL" if solo else "L") if pad else "Ctrl"
		words(key+" · Oefen samen",Vector2(645,470),16,TEAL,true)
	var hint := "A/D  Gebied      W/S  Vriend      Spatie  Kies      Tab  Dicht"
	if pad:
		hint = "Stick  Blader       SR  Kies       −  Dicht" if solo else "Stick  Blader       A  Kies       Menu  Dicht"
	words(notice if notice!="" else hint,Vector2(33,500),17,TEAL,notice!="")

func travel_box() -> Rect2:
	return Rect2(origin()+Vector2(509,467),Vector2(317,44))

func map_button() -> Rect2:
	return Rect2(origin()+Vector2(430,25),Vector2(145,42))

func map_point(p: Vector3) -> Vector2:
	return origin()+Vector2(249+p.x*2.62,282+p.z*2.62)

func draw_map_portrait(at: Vector2, kind: Resource) -> void:
	draw_circle(at,14,CREAM,true,-1,true)
	draw_texture_rect(kind.portrait,Rect2(at-Vector2(13,13),Vector2(26,26)),false)

func draw_map() -> void:
	var o := origin()
	panel(Rect2(o+Vector2(25,98),Vector2(452,375)),Color("#9bdbd6"),25)
	if island_id==2:
		draw_moon_map()
		return
	if island_id==1:
		draw_ember_map()
		return
	var coast := PackedVector2Array()
	for j in 80:
		var a := TAU*j/80
		var shape := 1+0.025*sin(a*5)
		coast.append(map_point(Vector3(78*cos(a)*shape,0,64*sin(a)*shape)))
	draw_colored_polygon(coast,Color("#f6d597"))
	for j in coast.size():
		coast[j] = map_point(Vector3.ZERO).lerp(coast[j],0.94)
	draw_colored_polygon(coast,Color("#a8c876"))
	var hill := map_point(Vector3(47,0,32))
	draw_circle(hill,32,Color("#8bb76d"),true,-1,true)
	draw_circle(hill,5,GOLD,true,-1,true)
	draw_circle(map_point(Vector3(-37,0,-14)),11,Color("#6dbebf"),true,-1,true)
	for j in preload("res://scripts/wonders.gd").PLACES.size():
		var p := map_point(species[j].home)
		draw_circle(p,15,TEAL,true,-1,true)
		draw_texture_rect(species[j].portrait,Rect2(p-Vector2(14,14),Vector2(28,28)),false)
		var place := map_point(preload("res://scripts/wonders.gd").PLACES[j])
		draw_circle(place,6,TEAL,true,-1,true)
		draw_circle(place,4,GOLD if j in stamps else CREAM,true,-1,true)
	for kind: Resource in species.slice(5):
		draw_map_portrait(map_point(kind.home),kind)
	var beach := map_point(Vector3(-3,0,43))
	draw_circle(beach,6,Color("#faf3d4"),true,-1,true)
	words("Schildpadstrand",beach-origin()+Vector2(-50,18),12,TEAL,true)
	var pier := map_point(Vector3(83,0,0))
	draw_line(pier-Vector2(19,0),pier,TEAL,5)
	words("Veerboot",pier-origin()+Vector2(-48,19),12,TEAL,true)
	var me := map_point(explorer)
	me.x = minf(me.x,o.x+469)
	draw_circle(me,8,CREAM,true,-1,true)
	draw_circle(me,5,Color("#bf5041"),true,-1,true)
	words("Ontdekplekjes",Vector2(510,132),24,TEAL,true)
	for j in 5:
		draw_circle(o+Vector2(523,175+j*39),9,TEAL,true,-1,true)
		draw_circle(o+Vector2(523,175+j*39),6,GOLD if j in stamps else CREAM,true,-1,true)
		words(preload("res://scripts/wonders.gd").NAMES[j],Vector2(545,182+j*39),18,TEAL)
	words("Stempels   %d / 5" % stamps.size(),Vector2(510,382),21,TEAL,true)
	words("Alle vijf? Kijk dan bij je huisje!",Vector2(510,415),16,TEAL)
	words("Rood = jij     Goud op de heuvel = sterrenkijker",Vector2(31,501),17,TEAL)

func ember_point(p: Vector3) -> Vector2:
	return origin()+Vector2(249,282)+Vector2(p.x,p.z)*3.9

func draw_ember_map() -> void:
	var coast := PackedVector2Array()
	for j in 48:
		var a := j*TAU/48
		var shore := Vector2(sin(a),cos(a))*Ember.RADII*(1+0.027*(sin(3*a+0.6)+0.5*cos(5*a-0.6)))
		coast.append(ember_point(Vector3(shore.x,0,shore.y)))
	draw_colored_polygon(coast,Color("#f0cf88"))
	for j in coast.size():
		coast[j] = ember_point(Vector3.ZERO).lerp(coast[j],0.95)
	draw_colored_polygon(coast,Color("#92b968"))
	var loop := PackedVector2Array([ember_point(Ember.HOMES[3]),ember_point(Vector3(-8,0,18)),ember_point(Ember.SITES[3]),ember_point(Ember.HOMES[4])])
	draw_polyline(loop,Color("#ede2bd"),1.5,true)
	words("Gebieden",Vector2(504,140),26,TEAL,true)
	for j in species.size():
		var p := ember_point(Ember.HOMES[j] if j<5 else species[j].home-Ember.CENTER)
		draw_line(p,ember_point(Vector3.ZERO),CREAM,3,true)
		draw_circle(p,17,Color(Ember.COLORS[j%5]),true,-1,true)
		draw_string(bold,p+Vector2(-5,6),str(j+1),HORIZONTAL_ALIGNMENT_LEFT,-1,17,TEAL)
		words("%d   %s" % [j+1,species[j].habitat],Vector2(510,158+j*20),16,TEAL,true)
	if eruption_seen:
		for peak in Ember.PEAKS:
			var marker := ember_point(peak)
			draw_circle(marker,6,TEAL,true,-1,true)
			draw_circle(marker,4,GOLD,true,-1,true)
		words("Ontdekt · Vulkaanuitbarsting",Vector2(510,319),19,TEAL,true)
	else:
		words("Een gerommel bij Fire Ridge…",Vector2(510,319),17,MUTED)
	for j in Ember.SITES.size():
		var found: bool = Ember.SITE_NAMES[j] in discoveries
		var mark := ember_point(Ember.SITES[j])
		draw_circle(mark,5,TEAL,true,-1,true)
		draw_circle(mark,3,GOLD if found else CREAM,true,-1,true)
		words(("★  " if found else "◇  ")+("Kristalgrot · Echokristallen" if j==1 else Ember.SITE_NAMES[j]),Vector2(510,348+j*24),16,TEAL,found)
	var arena := ember_point(Ember.ARENA)
	draw_circle(arena,5,GOLD if arena_medal else TEAL,true,-1,true)
	words("Colosseum",arena-origin()+Vector2(6,12),12,TEAL,true)
	words("★  Colosseummedaille" if arena_medal else "◇  Colosseum · versla vijf trainers",Vector2(510,447),16,TEAL,arena_medal)
	var launchpad := ember_point(Moon.PAD-Ember.CENTER)
	draw_circle(launchpad,5,TEAL,true,-1,true)
	words("Raket",launchpad-origin()+Vector2(-18,17),12,TEAL,true)
	var dock := ember_point(Ember.PORTS[1]-Ember.CENTER)
	draw_line(dock,dock+Vector2(20,0),TEAL,5)
	words("Veerboot",dock-origin()+Vector2(-9,20),12,TEAL,true)
	var me := ember_point(explorer-Ember.CENTER)
	draw_circle(me,7,CREAM,true,-1,true)
	draw_circle(me,4,Color("#bf5041"),true,-1,true)
	words("Rood = jij     Goud = ontdekt",Vector2(31,501),17,TEAL)

func moon_point(n: Vector3) -> Vector2:
	return origin()+Vector2(250+203*atan2(n.x,-n.z)/PI,282-156*asin(clampf(n.y,-1,1))/(PI/2))

func draw_moon_map() -> void:
	var o := origin()
	panel(Rect2(o+Vector2(25,98),Vector2(452,375)),Color("#373950"),22)
	for lat in [-60,-30,0,30,60]:
		var y: float = 282-lat*156.0/90
		draw_line(o+Vector2(46,y),o+Vector2(453,y),Color("#5d607a"),1)
	words("Noordpool · Raket",Vector2(38,121),15,CREAM,true)
	if scanner_open:
		draw_scanner()
		return
	words("Maangebieden",Vector2(504,140),26,TEAL,true)
	var surface_groups := species.filter(func(kind): return kind.habitat!=Moon.Cave.HABITAT)
	for i in surface_groups.size():
		var p := moon_point((surface_groups[i].home-Moon.CENTER).normalized())
		draw_circle(p,19,CREAM,true,-1,true)
		draw_texture_rect(surface_groups[i].portrait,Rect2(p-Vector2(16,16),Vector2(32,32)),false)
		words("%d   %s" % [i+1,surface_groups[i].habitat],Vector2(510,174+i*32),18,TEAL,true)
		draw_string(bold,p+Vector2(18,4),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,16,CREAM)
	var gate := moon_point(Moon.Cave.ENTRANCE.normalized())
	draw_circle(gate,8,GOLD,true,-1,true)
	draw_circle(o+Vector2(519,397),8,GOLD,true,-1,true)
	words("Prismagrot · Mastermind",Vector2(539,403),19,TEAL,true)
	for i in Moon.Fossils.SITES.size():
		if Moon.Fossils.NAMES[i] in fossils.found:
			draw_circle(moon_point(Moon.Fossils.SITES[i].normalized()),5,GOLD,true,-1,true)
	words("Lichtbrug · %d/3 kristallen" % bridge_lit,Vector2(510,425),16,MUTED)
	words("Fossielen   %d / 3" % fossils.found.size(),Vector2(510,453),18,TEAL,true)
	if on_surface and fossils.found.size()<3:
		panel(travel_box(),TEAL,12)
		words(("Actie" if pad else "Spatie")+" · Fossielscanner",Vector2(528,496),18,CREAM,true)
	else:
		words("Skelet in de Prismagrot" if fossils.found.size()==3 else "Meet op het maanoppervlak.",Vector2(510,490),16,MUTED)
	var me := moon_point((explorer-Moon.CENTER).normalized())
	draw_circle(me,7,CREAM,true,-1,true)
	draw_circle(me,4,Color("#bc5146"),true,-1,true)
	words("Rood = jij     De raket staat bij de noordpool",Vector2(31,501),17,TEAL)

func dig_box() -> Rect2:
	return Rect2(origin()+Vector2(509,407),Vector2(317,44))

func draw_scanner() -> void:
	var colors := [Color("#6bdad1"),Color("#ffca72"),Color("#deaafa")]
	var count := fossils.readings.size()
	for i in Moon.HOMES.size():
		var mark := moon_point(Moon.HOMES[i].normalized())
		draw_circle(mark,3,Color("#8086a2"),true,-1,true)
		draw_string(font,mark+Vector2(5,3),Moon.REGIONS[i],HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#b8b9ce"))
	words("Fossielscanner",Vector2(508,146),29,TEAL,true)
	var title: String = "Zoek een signaal" if fossils.target<0 else Moon.Fossils.NAMES[fossils.target]
	words(title,Vector2(510,182),22,TEAL,true)
	for i in count:
		var axis: Vector3 = fossils.readings[i]
		var angle := axis.angle_to(Moon.Fossils.SITES[fossils.target].normalized())
		# A geodesic circle on the globe becomes a curve on the flat map.
		var u := axis.cross(Vector3.UP if absf(axis.y)<0.9 else Vector3.RIGHT).normalized()
		var v := axis.cross(u)
		var prev := Vector2.ZERO
		for j in 145:
			var t := TAU*j/144
			var n := axis*cos(angle)+(u*cos(t)+v*sin(t))*sin(angle)
			var at := moon_point(n)
			if j>0 and absf(at.x-prev.x)<203:
				draw_line(prev,at,colors[i],2.5,true)
			prev = at
		var pos := moon_point(axis)
		draw_circle(pos,8,colors[i],true,-1,true)
		draw_string(bold,pos+Vector2(-3,4),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,11,TEAL)
		draw_circle(origin()+Vector2(519,208+i*29),7,colors[i],true,-1,true)
		words("Meting %d   ·   %d m" % [i+1,roundi(angle*Moon.RADIUS)],Vector2(538,214+i*29),18,TEAL)
	var hint := ["Meet hier en loop naar een andere plek.","Neem je tweede meting verderop.","Graaf waar de ringen elkaar kruisen.","Zoek waar alle drie de ringen samenkomen."]
	words(hint[count],Vector2(510,319),17,TEAL,true,317)
	if count==2:
		words("Twijfel? Loop opzij en meet opnieuw.",Vector2(510,344),16,MUTED)
	elif count==3:
		words("Een nieuwe meting vervangt de oudste.",Vector2(510,344),16,MUTED)
	var me := moon_point((explorer-Moon.CENTER).normalized())
	draw_circle(me,6,CREAM,true,-1,true)
	draw_circle(me,4,Color("#bc5146"),true,-1,true)
	words("Rood = jij   ·   Sluit de kaart om te lopen",Vector2(31,498),17,TEAL)
	if count>=2:
		panel(dig_box(),TEAL,12)
		words(("Schouderknop" if pad else "Ctrl")+" · Graaf hier",Vector2(528,436),18,CREAM,true)
	panel(travel_box(),TEAL,12)
	words(("Actie" if pad else "Spatie")+" · Meet hier",Vector2(528,496),18,CREAM,true)
	words(notice,Vector2(510,381),16,TEAL,true,317)
