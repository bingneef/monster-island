extends SceneTree

const Arena = preload("res://scripts/colosseum.gd")
const Ember = preload("res://scripts/emberflame.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game = preload("res://scenes/island.tscn").instantiate()
	game.checkpoint.path = OS.get_temp_dir().path_join("arena-%d.json" % Time.get_ticks_usec())
	root.add_child(game)
	game.disembark(1)
	game.player.position = Ember.ARENA_GATE
	check(game.land.accessible(Ember.ARENA_GATE),"The arena gate must be accessible")
	game._physics_process(0.016)
	check("Colosseum" in game.hud.wonder_action,"Gate interaction is reachable on Emberflame")
	var arena = game.arena
	await physics_frame
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await physics_frame
	await physics_frame
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	check(arena.visible and not game.hud.visible,"Gate opens tournament preview")
	check(arena.team.is_empty() and arena.buttons.size()==1,"Empty team can only leave")
	if not arena.visible:
		quit(1)
		return
	var water = arena.field["AquaPouch"]
	var fire = arena.field["Flamelingo"]
	var shiny
	for c in game.creatures:
		check(arena.MOVES.has(c.species.display_name),"Unknown element for "+c.species.display_name)
		if c.species==water.species and c.shiny:
			shiny = c
	check(arena.capacity(shiny)==130 and arena.capacity(water)==100,"Level bonus")
	check(arena.advantage(water,fire) and not arena.advantage(fire,water),"Water beats Fire")
	water.following = true
	water.friend = true
	arena.open(game.creatures)
	arena.select(1)
	arena.select(0)
	check(arena.enemy_hp[0]==arena.enemy_max()-18,"Level-one Water attack gets the 25% Fire bonus")
	arena.reset_run()
	arena.select(1)
	arena.select(1)
	arena.select(2)
	check(arena.phase==Arena.Phase.REST,"Signature can finish a duel")
	arena.select(1)
	var enemy_before: int = arena.enemy_hp[0]
	arena.select(2)
	check(arena.turn==0 and arena.enemy_hp[0]==enemy_before and not arena.buttons[2][1],"Cooldown survives rest and rejects repeat use without spending a turn")
	arena.select(0)
	check(arena.buttons[2][1],"One regular turn restores the signature without another guard")
	arena.reset_run()
	var duels := 0
	for n in 200:
		match arena.phase:
			Arena.Phase.GATE,Arena.Phase.REST:
				arena.select(arena.team.size())
				duels += 1
			Arena.Phase.FIGHT:
				if arena.intent()=="kracht" and not arena.charged[0]:
					arena.select(1)
				elif arena.charged[0] and arena.intent()!="schild":
					arena.select(2)
				else:
					arena.select(0)
			_:
				break
	check(duels==5 and arena.phase==Arena.Phase.WON,"Level-one follower can win five duels with strategic play")
	check(game.guidebook.arena_medal and game.checkpoint.read().outings.get("colosseum")==true,"Medal on island card and in save")
	arena.select(0)
	check(arena.hp==[100] and arena.trainer==0 and arena.field.size()==24,"Replay restores team and opponents")
	shiny.following = true
	arena.open(game.creatures)
	arena.select(1)
	arena.select(2)
	arena.select(0)
	check(arena.enemy_hp[0]==arena.enemy_max()-23,"Level-four Water attack combines level and element bonuses")
	arena.reset_run()
	arena.select(2)
	arena.select(3)
	arena.select(1)
	check(arena.lead==1 and arena.hp[1]<130 and arena.glow>0,"Shiny enters and switching costs a turn")
	arena.hp[1] = 1
	arena.select(0)
	check(arena.phase==Arena.Phase.SWITCH,"Exhausted follower must switch")
	arena.select(0)
	check(arena.lead==0 and arena.hp[0]==100,"Replacement has a free entrance")
	arena.hp[0] = 1
	arena.enemy_hp[arena.enemy] = arena.enemy_max()
	arena.select(1 if arena.intent()=="snel" else 0)
	check(arena.phase==Arena.Phase.LOST,"Exhausted team ends the run")
	arena.select(0)
	check(arena.hp==[100,130],"All followers recover on retry")
	game.guidebook.arena_medal = false
	game.restore_cottage()
	check(game.guidebook.arena_medal,"Medal survives reload")
	DirAccess.remove_absolute(game.checkpoint.path)
	print("Colosseum checks: %d failures" % failures)
	quit(int(failures!=0))
