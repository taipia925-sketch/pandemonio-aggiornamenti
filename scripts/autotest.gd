extends Node
## Prove automatiche. Usano gli stessi eventi di input di Godot dei joystick veri.
##   godot -- --autotest=<cartella>   percorso completo: titolo, menu, joystick sconosciuto, scelta personaggi,
##                                    carte, partita intera fino al riepilogo, pausa, scollegamento
##   godot -- --torture=<cartella>    tutte le 70 mappe con 4 CPU e carte a caso: errori, incastri, carte usate (tutte le 81)
##   godot -- --worlds=<cartella>     una foto per mondo e per carta speciale (per il video e il controllo a occhio)

const AIS := preload("res://scripts/ai.gd")
const Cards := preload("res://scripts/cards.gd")
const Maps := preload("res://scripts/maps.gd")

var main: Node
var f := 0
var out := "user://autotest"
var mode := "flow"
var script_q: Array = []   # [frame, Callable]
var bots := {}             # dev -> cervello CPU che preme i tasti del joystick finto
var log_lines: Array = []
var t0 := 0
var video := false

func _ready() -> void:
	process_priority = -100
	process_physics_priority = -100
	var a: String = OS.get_cmdline_user_args()[0]
	mode = a.substr(2).split("=")[0]
	if mode == "autotest":
		mode = "flow"
	video = mode == "video"
	if video:
		mode = "flow"
	if a.contains("="):
		out = a.split("=")[1]
	DirAccess.make_dir_recursive_absolute(out)
	Pads.test_pads = {
		0: {"name": "Xbox Wireless Controller", "known": true},
		1: {"name": "DualSense Wireless Controller", "known": true},
		2: {"name": "USB Joystick generico", "known": false},
	}
	Pads.clear_custom(2)
	G.settings.shake = 1.0
	t0 = Time.get_ticks_msec()
	match mode:
		"flow": _plan_flow()
		"torture": call_deferred("_torture")
		"video": pass
		"worlds": call_deferred("_worlds")
		"quick": call_deferred("_quick")
		"beam": call_deferred("_beam")
		"mech": call_deferred("_mech")

func L(s: String) -> void:
	var line := "[%6.1fs] %s" % [f / 60.0, s]
	print(line)
	log_lines.append(line)

func save_log() -> void:
	var fa := FileAccess.open(out + "/log.txt", FileAccess.WRITE)
	fa.store_string("\n".join(log_lines))

func btn(dev: int, i: int, on: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = dev; e.button_index = i; e.pressed = on; e.pressure = 1.0 if on else 0.0
	Input.parse_input_event(e)

func axis(dev: int, a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = dev; e.axis = a; e.axis_value = v
	Input.parse_input_event(e)

func at(frame: int, c: Callable) -> void:
	script_q.append([frame, c])

func tap(frame: int, dev: int, b: int) -> void:
	at(frame, func(): btn(dev, b, true))
	at(frame + 4, func(): btn(dev, b, false))

func push_axis(frame: int, dev: int, a: int, v: float, dur := 6) -> void:
	at(frame, func(): axis(dev, a, v))
	at(frame + dur, func(): axis(dev, a, 0.0))

func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	L("foto " + name)

# ===================================================================== percorso completo

var watch_state := ""
var shots_by_state := {}

func _plan_flow() -> void:
	var t := 60
	at(t, func(): L("stato " + main.state + " (atteso title)"); shot("00_title"))
	tap(t + 20, 0, JOY_BUTTON_A)
	at(t + 50, func(): L("stato " + main.state + " (atteso menu)"); shot("01_menu"))
	t += 70
	# Duello locale
	tap(t, 0, JOY_BUTTON_A)
	at(t + 30, func(): L("stato " + main.state + " modo " + main.mode + " slot0=" + str(main.slots[0])))
	t += 50
	# un joystick sconosciuto entra: configurazione guidata
	tap(t, 2, 4); at(t + 20, func(): L("stato " + main.state + " (atteso wizard)"); shot("02_wizard"))
	t += 40
	push_axis(t, 2, 0, 1.0); t += 20
	push_axis(t, 2, 1, 1.0); t += 20
	push_axis(t, 2, 3, 1.0); t += 20
	push_axis(t, 2, 4, 1.0); t += 20
	for b in [2, 7, 6, 1, 3, 9]:
		tap(t, 2, b); t += 20
	at(t + 10, func():
		L("dopo wizard: stato " + main.state + ", giocatori in lobby " + str(main.humans()))
		L("mappa salvata: " + str(Pads.custom.get(Pads.guid(2), {}).keys())))
	t += 20
	at(t, func(): axis(2, 0, 1.0)); at(t + 30, func(): axis(2, 0, 0.0); L("il generico si muove in lobby: x = %d" % main.players[main.players.size() - 1].global_position.x)); t += 40
	# B premuto di colpo (è anche lo scatto) non fa più uscire: bisogna tenerlo
	tap(t, 2, 1); t += 20
	at(t, func(): L("B premuto un attimo: giocatori %d (atteso ancora dentro)" % main.humans()))
	at(t, func(): btn(2, 1, true)); at(t + 50, func(): btn(2, 1, false)); t += 60
	at(t, func(): L("generico uscito: giocatori " + str(main.humans())))
	tap(t, 1, JOY_BUTTON_A); t += 30
	tap(t, 1, JOY_BUTTON_X); t += 20                     # testa
	tap(t, 0, JOY_BUTTON_Y); t += 30                     # colore
	at(t, func(): shot("03_lobby"); L("slot " + str(main.slots)))
	t += 10
	tap(t, 0, JOY_BUTTON_START); t += 30
	at(t, func(): L("stato " + main.state + " (atteso setup)"))
	if video:
		# impostazioni: duello 1 contro 1 senza CPU, 3 round per vincere
		push_axis(t + 5, 0, JOY_AXIS_LEFT_Y, 1.0, 4)          # cpu
		push_axis(t + 25, 0, JOY_AXIS_LEFT_X, -1.0, 4)        # 0 cpu
		push_axis(t + 45, 0, JOY_AXIS_LEFT_Y, 1.0, 4)         # round
		push_axis(t + 65, 0, JOY_AXIS_LEFT_X, -1.0, 4)        # 3
	else:
		# impostazioni: 2 CPU difficili, 3 round per vincere
		push_axis(t + 5, 0, JOY_AXIS_LEFT_Y, 1.0, 4)          # cpu
		push_axis(t + 20, 0, JOY_AXIS_LEFT_X, 1.0, 4)         # 2 cpu
		push_axis(t + 35, 0, JOY_AXIS_LEFT_Y, 1.0, 4)         # livello
		push_axis(t + 50, 0, JOY_AXIS_LEFT_X, 1.0, 4)         # difficile
		push_axis(t + 65, 0, JOY_AXIS_LEFT_Y, 1.0, 4)         # round
		push_axis(t + 80, 0, JOY_AXIS_LEFT_X, -1.0, 4)        # 3
	at(t + 100, func(): shot("04_setup"); L("conf " + str(main.conf)))
	tap(t + 110, 0, JOY_BUTTON_START)
	at(t + 130, func():
		L("stato " + main.state + " giocatori " + str(main.players.size()))
		watch_state = "on")

func _flow_tick() -> void:
	if watch_state != "on":
		return
	var st: String = main.state
	# i giocatori umani sono guidati da cervelli CPU che premono i tasti dei joystick finti
	if st == "cards" and main.pick_p != null and main.pick_p.ai == null:
		var d: int = main.pick_p.dev
		if main.pick_t > 0.9 and main.pick_done < 0.0 and f % 50 == 0:
			if randf() < 0.5:
				push_axis(f + 1, d, JOY_AXIS_LEFT_X, 1.0 if randf() < 0.5 else -1.0, 4)
			else:
				tap(f + 1, d, JOY_BUTTON_A)
	var key := st + str(main.round_n)
	if not shots_by_state.has(key) and st in ["cards", "countdown", "match_end"]:
		shots_by_state[key] = f
		at(f + 45, func(): shot("10_%s_r%d" % [st, main.round_n]))
	if st == "play":
		for p in main.players:
			if p.ai == null and not bots.has(p.dev):
				bots[p.dev] = AIS.new(main, 1)
		if main.play_time > 4.0 and not shots_by_state.has("play" + str(main.round_n)):
			shots_by_state["play" + str(main.round_n)] = f
			shot("11_play_r%d" % main.round_n)
		if main.round_n == 1 and main.play_time > 37.0 and not shots_by_state.has("end1"):
			shots_by_state["end1"] = f
			shot("12_end_of_world")
	else:
		if not bots.is_empty():
			bots.clear()
			_release_all()
	if st == "play" and main.round_n == 2 and main.play_time > 3.0 and not shots_by_state.has("pause"):
		shots_by_state["pause"] = f
		_release_all()
		bots.clear()
		watch_state = "pause"
		var d: int = main.players[0].dev
		tap(f + 2, d, JOY_BUTTON_START)
		at(f + 25, func(): L("stato " + main.state + " (attesa pausa)"); shot("13_pause"))
		push_axis(f + 35, d, JOY_AXIS_LEFT_Y, 1.0, 4)
		push_axis(f + 50, d, JOY_AXIS_LEFT_X, -1.0, 4)
		at(f + 65, func(): L("volume generale ora %.1f" % G.settings.vol_master))
		push_axis(f + 75, d, JOY_AXIS_LEFT_X, 1.0, 4)
		tap(f + 90, d, JOY_BUTTON_START)
		at(f + 110, func(): L("stato " + main.state + " (atteso play)"); watch_state = "on")
	if st == "play" and main.round_n == 3 and main.play_time > 3.0 and not shots_by_state.has("lost"):
		shots_by_state["lost"] = f
		watch_state = "lost"
		bots.clear(); _release_all()
		at(f + 2, func(): Pads.test_pads.erase(1); Pads._on_joy(1, false))
		at(f + 25, func(): L("stato " + main.state + " (atteso lost)"); shot("14_lost"))
		at(f + 45, func(): Pads.test_pads[1] = {"name": "DualSense Wireless Controller", "known": true})
		at(f + 65, func(): L("stato " + main.state + " (atteso play)"); watch_state = "on")
	if st == "round_end" and not shots_by_state.has("re" + str(main.round_n)):
		shots_by_state["re" + str(main.round_n)] = f
		var w = main.winner
		L("round %d vinto da %s · punteggi %s" % [main.round_n, main.pname_of(w) if w else "nessuno", str(main.players.map(func(p): return p.score))])
		at(f + 20, func(): shot("15_round_end_r%d" % main.round_n))
	if st == "match_end" and not shots_by_state.has("done"):
		shots_by_state["done"] = f
		L("PARTITA FINITA: vince " + main.pname_of(main.match_winner))
		for p in main.players:
			L("  %s carte %s combo %s danni %d uccisioni %d" % [main.pname_of(p), str(p.cards), str(p.combos), int(p.st_dmg), p.st_kills])
		at(f + 120, func(): shot("16_match_end"))
		tap(f + 140, 0, JOY_BUTTON_A)   # rivincita
		at(f + 180, func(): L("rivincita: stato " + main.state + " punteggi " + str(main.players.map(func(p): return p.score))))
		at(f + 200, func():
			L("errori di unstuck: %d" % G.dbg.unstuck)
			save_log()
			if video:
				watch_state = "montage"
				_worlds(true)
			else:
				get_tree().quit())
	if f > 60 * 60 * 12:
		L("TIMEOUT stato " + st)
		save_log()
		get_tree().quit()

func _release_all() -> void:
	for d in [0, 1, 2]:
		for a in 6:
			axis(d, a, 0.0)
		for b in 16:
			btn(d, b, false)

## Il cervello CPU decide, l'autotest lo traduce in levette e tasti del joystick finto.
func _bot(dev: int, brain) -> void:
	var me: Node = null
	for p in main.players:
		if p.dev == dev and p.ai == null: me = p
	if me == null or not me.alive:
		return
	var s: Dictionary = brain.think(me, 1.0 / 60.0)
	var mv: Vector2 = s.move
	axis(dev, JOY_AXIS_LEFT_X, mv.x)
	axis(dev, JOY_AXIS_LEFT_Y, mv.y)
	var aim: Vector2 = s.aim
	axis(dev, JOY_AXIS_RIGHT_X, aim.x)
	axis(dev, JOY_AXIS_RIGHT_Y, aim.y)
	var b: Dictionary = s.btn
	axis(dev, JOY_AXIS_TRIGGER_RIGHT, 1.0 if b.get("shoot", false) else 0.0)
	axis(dev, JOY_AXIS_TRIGGER_LEFT, 1.0 if b.get("parry", false) else 0.0)
	btn(dev, JOY_BUTTON_A, b.get("jump", false))
	btn(dev, JOY_BUTTON_B, b.get("dash", false))
	btn(dev, JOY_BUTTON_X, b.get("reload", false))

func _physics_process(_d: float) -> void:
	f += 1
	for e in script_q:
		if e[0] == f:
			e[1].call()
	if mode == "flow":
		_flow_tick()
		for dev in bots.keys():
			_bot(dev, bots[dev])

# ===================================================================== tortura: tutte le mappe

func _torture() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	main._stop_demo()
	main.mode = "cpu"
	main.conf.rounds = 99
	main.slots = []
	for i in 4:
		main.slots.append({"dev": -10 - i, "shape": i % 4, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 4:
		main._make_player(i)
	var all_ids := []
	for c in Cards.LIST:
		all_ids.append(c[0])
	var deck := all_ids.duplicate()
	var total_frames := 0
	var stuck_total := 0
	var report := []
	var min_fps_sim := 999.0
	var max_frame_ms := 0.0
	for w in 5:
		for idx in 14:
			var m: Dictionary = Maps.build(w, idx)
			# carte a rotazione così tutte vengono usate più volte, più qualche combo forzata
			for p in main.players:
				var ids := []
				var n := rng.randi_range(4, 9)
				for k in n:
					if deck.is_empty():
						deck = all_ids.duplicate()
						deck.shuffle()
					ids.append(deck.pop_back())
				if rng.randf() < 0.35:
					var cb: Array = Cards.COMBOS[rng.randi() % Cards.COMBOS.size()]
					ids.append(cb[2]); ids.append(cb[3])
				p.apply_cards(ids)
				for id in ids:
					G.dbg.cards_taken[id] = G.dbg.cards_taken.get(id, 0) + 1
				for cb2 in p.combos:
					G.dbg.combos_seen[cb2] = true
				p.score = 0
			main.round_n = 0
			main.next_round(m)
			var u0: int = G.dbg.unstuck
			var frames := 0
			var still := {}
			var long_still := 0
			var oob := 0
			var deaths_env := 0
			var t_start := Time.get_ticks_usec()
			while frames < 60 * 70:
				await get_tree().physics_frame
				var ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
				if frames > 130:
					max_frame_ms = maxf(max_frame_ms, ms)
				frames += 1
				for p in main.players:
					if not p.alive:
						continue
					var key: int = p.idx
					var pos: Vector2 = p.global_position
					var last: Array = still.get(key, [pos, 0])
					if pos.distance_to(last[0]) < 2.0:
						last[1] += 1
					else:
						last = [pos, 0]
					still[key] = last
					if last[1] == 60 * 8:
						long_still += 1
					if pos.x < -200 or pos.x > 1800 or pos.y < -600 or pos.y > 1300:
						oob += 1
				if main.state == "round_end" or main.state == "cards" or main.state == "match_end":
					break
			var dt_ms := (Time.get_ticks_usec() - t_start) / 1000.0
			var avg_ms := dt_ms / maxf(1, frames)
			total_frames += frames
			var stuck: int = G.dbg.unstuck - u0
			stuck_total += stuck
			var line := "%-11s %2d %-22s %-8s %5.1fs fine=%s incastri_risolti=%d fermi8s=%d fuori=%d media=%.2fms" % [
				Maps.WORLDS[w].id, idx, m.name, m.arch, frames / 60.0, main.state, stuck, long_still, oob, avg_ms]
			L(line)
			report.append(line)
			main.state = "play"
	# fine del mondo: nessuno può farsi male per 34 s, poi il mondo deve chiudere il round da solo
	for w in 5:
		for idx in [0, 7]:
			var m2: Dictionary = Maps.build(w, idx)
			for p in main.players:
				p.apply_cards([])
			main.round_n = 0
			main.next_round(m2)
			var fr := 0
			var started := -1.0
			while fr < 60 * 100:
				await get_tree().physics_frame
				fr += 1
				if main.state == "countdown":
					continue
				if main.state == "play" and fr < 60 * 36:
					for p in main.players:
						p.invuln = 0.5
				if main.world.end_on and started < 0.0:
					started = main.world.t
				if main.state != "play":
					break
			var line2 := "FINE DEL MONDO %-10s %-20s iniziata a %.1fs, round chiuso a %.1fs (%s)" % [Maps.WORLDS[w].id, m2.name, started, main.world.t, main.state]
			L(line2)
			main.state = "play"
	var missing := []
	for id in all_ids:
		if not G.dbg.cards_taken.has(id):
			missing.append(id)
	L("mappe provate: 70 · fotogrammi simulati: %d · incastri risolti in automatico: %d" % [total_frames, stuck_total])
	L("carte usate: %d/%d · mancanti: %s" % [all_ids.size() - missing.size(), all_ids.size(), str(missing)])
	L("combo viste: %d/12 %s" % [G.dbg.combos_seen.size(), str(G.dbg.combos_seen.keys())])
	L("fotogramma più lento della simulazione: %.1f ms" % max_frame_ms)
	L("durata prova: %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	save_log()
	get_tree().quit()

# ===================================================================== foto dei mondi

## Caso limite: raggio laser tra due personaggi che parano nello stesso istante (prima andava in ricorsione infinita).
func _beam() -> void:
	main._stop_demo()
	main.mode = "cpu"
	main.slots = []
	for i in 2:
		main.slots.append({"dev": -10 - i, "shape": i, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 2:
		main._make_player(i)
	main.round_n = 0
	main.next_round(Maps.build(3, 0))
	for fr in 200:
		await get_tree().physics_frame
	var a = main.players[0]
	var b = main.players[1]
	a.global_position = Vector2(500, 400); b.global_position = Vector2(900, 400)
	await get_tree().physics_frame
	for p in [a, b]:
		p.invuln = 0.0; p.parry_t = 0.3; p.hp = p.max_hp
	var bd: Dictionary = main.bullets.make(a, a.center(), Vector2(2000, 0), 20.0)
	main.gadgets.beam(a, a.center() + Vector2(30, 0), Vector2.RIGHT, 20.0, 0, bd)
	L("raggio tra due parate: completato, vita %d / %d" % [int(a.hp), int(b.hp)])
	print("BEAM OK")
	get_tree().quit()

## Foto veloci per il controllo a occhio: titolo, un'arena per mondo in pieno combattimento, scelta carte.
func _quick() -> void:
	for fr in 50:
		await get_tree().process_frame
	shot("q_title")
	main._stop_demo()
	main.mode = "cpu"
	main.conf.rounds = 99
	main.slots = []
	for i in 4:
		main.slots.append({"dev": -10 - i, "shape": i % 4, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 4:
		main._make_player(i)
	var idxs := [2, 1, 4, 3, 0]
	var builds := [["gas", "eco_parata", "gomma", "esplosivo"], ["pallettoni", "veleno", "spine"], ["scia_fuoco", "eco_scatto", "cercatore"], ["sfera_tesla", "granate", "mitragliatrice", "fulmine"]]
	for i in 4:
		main.players[i].apply_cards(builds[i])
	for w in 5:
		var m: Dictionary = Maps.build(w, idxs[w])
		main.round_n = 0
		main.next_round(m)
		for fr in 170:
			await get_tree().physics_frame
			for p in main.players:
				p.invuln = 0.1 if p.hp > 30.0 else 0.5
		shot("q_w%d" % w)
	main.pick_p = main.players[0]
	main.pick_p.apply_cards(["gas", "granate", "pallettoni"])
	main.offer = ["eco_parata", "gas", "risonanza", "corona", "veleno"]
	main.pick_sel = 1
	main.pick_t = 2.0
	main.pick_done = -1.0
	main.pick_queue = []
	main.state = "cards"
	main.pick_p.ai = null
	for fr in 20:
		await get_tree().process_frame
	shot("q_cards")
	main.state = "match_end"
	main.match_winner = main.players[1]
	main.state_t = 2.0
	for fr in 20:
		await get_tree().process_frame
	shot("q_end")
	main.state = "pause"
	main.pause_dev = main.players[0].dev
	main.players[0].cards = ["esplosivo", "supernova", "gomma", "laser", "veleno"]
	for fr in 10:
		await get_tree().process_frame
	shot("q_pause")
	get_tree().quit()

func _worlds(montage := false) -> void:
	main._stop_demo()
	main.mode = "cpu"
	main.conf.rounds = 99
	main.slots = []
	for i in 4:
		main.slots.append({"dev": -10 - i, "shape": i % 4, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 4:
		main._make_player(i)
	var sets := [["esplosivo", "gomma"], ["laser", "specchio"], ["fulmine", "pallettoni"], ["buco_nero", "cercatore"],
		["mitragliatrice", "veleno"], ["granate", "torretta"], ["orbite", "pioggia"], ["supernova", "jetpack"]]
	if montage:
		# nel video: le abilità che si sommano (copie, Eco, Risonanza)
		sets = [["gas", "gas", "eco_parata", "gomma"], ["corona", "risonanza", "esplosivo"], ["sfera_tesla", "eco_ricarica", "mitragliatrice"],
			["spine", "eco_danno", "pallettoni"], ["torretta", "eco_parata", "risonanza"], ["scia_fuoco", "eco_scatto", "veleno"],
			["granate", "granate", "eco_ricarica"], ["mine", "eco_ricarica", "scarica"]]
	var k := 0
	if montage:
		main.slots.resize(2)
		main._clear_players()
		for i in 2:
			main._make_player(i)
		main.banners.clear()
	for w in 5:
		for idx in ([3] if montage else [0, 5, 9]):
			var m: Dictionary = Maps.build(w, idx)
			for p in main.players:
				p.apply_cards(sets[(k + p.idx) % sets.size()])
				k += 1
			main.round_n = 0
			main.next_round(m)
			for fr in 60 * (5 if montage else 9):
				await get_tree().physics_frame
				if fr < 60 * 7:
					for p in main.players:
						p.invuln = 0.1 if p.hp > 30.0 else 0.5
				if main.state != "play" and main.state != "countdown":
					break
			shot("w%d_%02d_%s" % [w, idx, Maps.WORLDS[w].id])
			if idx == 0 or montage:
				main.world.t = 34.0
				for fr in 60 * (6 if montage else 8):
					await get_tree().physics_frame
					for p in main.players:
						p.invuln = 0.1
						p.hp = maxf(p.hp, 40.0)
					if main.state != "play":
						break
				shot("w%d_%02d_%s_fine" % [w, idx, Maps.WORLDS[w].id])
			main.state = "play"
	save_log()
	get_tree().quit()


# =================================================================== prova delle meccaniche una per una

class Idle:
	func think(_p, _dt) -> Dictionary:
		return {"btn": {}, "press": {}, "move": Vector2.ZERO, "aim": Vector2.RIGHT, "aim_on": false}

var fails := 0
func ck(name: String, ok: bool, info := "") -> void:
	L(("OK    " if ok else "ERRORE ") + name + ("  (" + info + ")" if info != "" else ""))
	if not ok:
		fails += 1

func _mech_setup(ca: Array, cb: Array) -> Array:
	main.bullets.clear(); main.gadgets.clear()
	main.state = "play"
	var a = main.players[0]; var b = main.players[1]
	for p in [a, b]:
		p.alive = true; p.visible = true; p.safe = false; p.invuln = 0.0; p.parry_t = 0.0; p.parry_cd = 0.0
		p.dash_t = 0.0; p.poison_t = 0.0; p.velocity = Vector2.ZERO; p.revive_t = 0.0; p.echo_q.clear()
	a.apply_cards(ca); b.apply_cards(cb)
	a.hp = a.max_hp; b.hp = b.max_hp
	a.global_position = Vector2(1110, 808); b.global_position = Vector2(1400, 808)
	a.reset_physics_interpolation(); b.reset_physics_interpolation()
	return [a, b]

func _fly(n := 40) -> void:
	for fr in n:
		await get_tree().physics_frame

func _mech() -> void:
	main._stop_demo()
	main.mode = "cpu"
	main.slots = []
	for i in 2:
		main.slots.append({"dev": -10 - i, "shape": i, "color": i, "cpu": true, "lvl": 1})
	main._clear_players()
	for i in 2:
		main._make_player(i)
	main.round_n = 0
	main.conf.rounds = 99
	main.next_round(Maps.training())
	for p in main.players:
		p.ai = Idle.new()
	await _fly(150)
	main.state = "play"
	main.targets_node.list.clear()
	var ab: Array
	# 1) due colpi uccidono
	ab = _mech_setup([], [])
	await _fly(10)
	main.bullets.fire(ab[0], ab[0].center() + Vector2(40, 0), Vector2(1800, 0), ab[0].S.dmg).grav = 0.0
	await _fly(30)
	ck("un colpo toglie 55", absf(ab[1].hp - 45.0) < 1.0, "vita %d" % int(ab[1].hp))
	# 2) colpo in testa (sopra la vecchia capsula)
	ab = _mech_setup([], [])
	var head_y: float = ab[1].global_position.y - 52.0
	await _fly(10)
	head_y = ab[1].global_position.y - 52.0
	var bb: Dictionary = main.bullets.fire(ab[0], Vector2(1250, head_y), Vector2(1800, 0), 20.0)
	bb.grav = 0.0
	await _fly(30)
	ck("il colpo in testa conta", ab[1].hp < ab[1].max_hp, "vita %d" % int(ab[1].hp))
	# 3) parata normale: blocca, nessun danno a nessuno
	ab = _mech_setup([], [])
	ab[1].parry_t = ab[1].S.parry_t - 0.15
	main.bullets.fire(ab[0], ab[0].center() + Vector2(40, 0), Vector2(1800, 0), 55.0)
	await _fly(5)
	ab[1].parry_t = ab[1].S.parry_t - 0.15
	await _fly(40)
	ck("parata normale blocca", ab[1].hp == ab[1].max_hp and ab[0].hp == ab[0].max_hp and main.bullets.list.is_empty(), "vite %d / %d, colpi %d" % [int(ab[0].hp), int(ab[1].hp), main.bullets.list.size()])
	# 4) parata perfetta: rimanda e colpisce chi ha sparato
	ab = _mech_setup([], [])
	await _fly(10)
	main.bullets.fire(ab[0], Vector2(1250, ab[1].center().y), Vector2(1200, 0), 55.0).grav = 0.0
	ab[1].parry_t = ab[1].S.parry_t
	await _fly(60)
	ck("parata perfetta rimanda", ab[0].hp < ab[0].max_hp and ab[1].hp == ab[1].max_hp, "vite %d / %d" % [int(ab[0].hp), int(ab[1].hp)])
	# 5) Scatto Fantasma: l'esplosione non tocca
	ab = _mech_setup([], ["fantasma"])
	ab[1].dash_t = 0.2
	main.gadgets.explosion(ab[1].center(), 120.0, 50.0, ab[0], Color.RED)
	ck("fantasma schiva le esplosioni", ab[1].hp == ab[1].max_hp, "vita %d" % int(ab[1].hp))
	# 6) ordine delle carte
	var S1: Dictionary = Cards.compute(["caricatore", "mitragliatrice"])
	ck("caricatore + mitragliatrice", int(S1.mag) == 27, "caricatore %d" % int(S1.mag))
	# 7) schegge dal muro: danno vero
	ab = _mech_setup(["schegge"], [])
	var b7: Dictionary = main.bullets.make(ab[0], Vector2(800, 400), Vector2(1000, 0), 55.0)
	main.bullets.impact_wall(b7, Vector2(800, 400), Vector2.LEFT, null)
	var sd := 0.0
	for x in main.bullets.list: sd = maxf(sd, x.dmg)
	ck("schegge con danno serio", sd >= 15.0, "danno %.1f" % sd)
	# 8) nessuna morte dopo la fine del round
	ab = _mech_setup([], [])
	ab[1].add_poison(200.0, ab[0])
	ab[0].hp = 1.0
	ab[0].hurt(50.0, Vector2.RIGHT, ab[1], Color.RED)
	await _fly(5)
	ck("round chiuso", main.state == "round_end", main.state)
	await _fly(120)
	ck("il vincitore non muore di veleno dopo il round", ab[1].alive, "vita %d" % int(ab[1].hp))
	main.state = "play"
	for p in main.players: p.safe = false
	# 9) laser contro parata normale: bloccato
	ab = _mech_setup(["laser"], [])
	ab[1].parry_t = ab[1].S.parry_t - 0.15
	var bd: Dictionary = main.bullets.make(ab[0], ab[0].center(), Vector2(2000, 0), 44.0)
	bd.w = 7.0
	main.gadgets.beam(ab[0], ab[0].center() + Vector2(30, 0), Vector2.RIGHT, 44.0, 0, bd)
	ck("raggio bloccato dalla parata normale", ab[0].hp == ab[0].max_hp and ab[1].hp == ab[1].max_hp, "vite %d / %d" % [int(ab[0].hp), int(ab[1].hp)])
	# 10) offerte: niente doppioni che non si sommano
	var rng := RandomNumberGenerator.new()
	var bad := 0
	for k in 300:
		var off: Array = Cards.offer(rng, ["specchio", "laser", "fenice"], 5, 0.5)
		for id in off:
			if id in ["specchio", "laser", "fenice"]: bad += 1
	ck("niente doppioni inutili offerti", bad == 0, "%d" % bad)
	# 11) mira mai oltre il 100%
	ab = _mech_setup(["pallettoni", "esplosivo"], [])
	ab[0].st_shots = 0; ab[0].st_hits = 0
	await _fly(10)
	ab[0].aim = Vector2.RIGHT
	ab[0]._fire()
	await _fly(30)
	ck("mira conteggiata per proiettile", ab[0].st_hits <= ab[0].st_shots, "%d colpi a segno su %d" % [ab[0].st_hits, ab[0].st_shots])
	# 12) spinta dei colpi pesanti
	ab = _mech_setup([], [])
	ab[1].hurt(55.0, Vector2.RIGHT, ab[0], Color.RED)
	ck("spinta contenuta", ab[1].velocity.x < 700.0, "%.0f" % ab[1].velocity.x)
	# 13) abilità che si sommano: copie x Eco x Risonanza
	var cases := [
		[["gas"], "parry", "gases", 1],
		[["gas", "gas"], "parry", "gases", 2],
		[["gas", "eco_parata"], "parry", "gases", 2],
		[["gas", "gas", "eco_parata"], "parry", "gases", 4],
		[["gas", "eco_parata", "risonanza"], "parry", "gases", 3],
		[["torretta", "eco_parata"], "parry", "turrets", 2],
		[["granate", "granate", "eco_ricarica"], "reload", "grenades", 4],
		[["mine", "risonanza"], "reload", "mines", 2],
		[["mine", "mine", "eco_ricarica", "risonanza"], "reload", "mines", 6],
		[["torretta", "torretta", "eco_parata"], "parry", "turrets", 4],
		[["sfera_tesla", "eco_ricarica"], "reload", "teslas", 2],
		[["scia_fuoco", "eco_scatto"], "dash", "walkers", 2],
		[["corona", "eco_parata"], "parry", "bullets", 12],
		[["spine", "eco_danno"], "hurt", "bullets", 10],
	]
	for cs in cases:
		ab = _mech_setup(cs[0], [])
		ab[1].global_position = Vector2(1500, 808)
		await _fly(5)
		if cs[2] in ["bullets", "walkers"]:
			ab[0].global_position = Vector2(800, 380)
			ab[0].velocity = Vector2.ZERO
		main.bullets.clear(); main.gadgets.clear()
		var me = ab[0]
		match cs[1]:
			"parry":
				me.parry_cd = 0.0
				me.trigger("parry")
			"reload":
				me.ammo = 0
				me._start_reload()
			"dash":
				me.trigger("dash")
			"hurt":
				me.hurt(5.0, Vector2.RIGHT, ab[1], Color.RED)
		await _fly(16 if cs[2] in ["bullets", "walkers", "grenades"] else 40)
		var cnt := 0
		if cs[2] == "bullets":
			cnt = main.bullets.list.size()
		else:
			cnt = (main.gadgets.get(cs[2]) as Array).size()
		ck("si sommano: %s -> %s" % [", ".join(cs[0]), cs[2]], cnt == cs[3], "%d (attesi %d) vite %d/%d stato %s pos %s" % [cnt, cs[3], int(me.hp), int(ab[1].hp), main.state, str(ab[1].global_position)])
	# 14) nube tossica: fa danno davvero
	ab = _mech_setup(["gas"], [])
	await _fly(5)
	main.gadgets.add_gas(ab[0], ab[1].center(), 1.0)
	await _fly(100)
	ck("la nube tossica fa danno", ab[1].hp < ab[1].max_hp - 20.0, "vita %d" % int(ab[1].hp))
	# 15) eliminazione: Bottino cura
	ab = _mech_setup(["bottino"], [])
	ab[0].hp = 20.0
	ab[0].trigger("kill", {"pos": ab[1].center()})
	ck("bottino cura", ab[0].hp >= 69.0, "vita %d" % int(ab[0].hp))
	# 16) scia di fuoco: tante fiamme ma danno limitato (4 ogni 0,25 s)
	ab = _mech_setup(["scia_fuoco"], [])
	await _fly(5)
	for k in 60:
		main.gadgets.flames.append({"pos": ab[1].center() + Vector2(randf_range(-10, 10), 0), "owner": ab[0], "t": 1.8, "tick": randf() * 0.25})
	await _fly(60)
	ck("fuoco: danno limitato con tante fiamme", ab[1].hp > 75.0 and ab[1].hp < 95.0, "vita %d" % int(ab[1].hp))
	# 17) pallettoni su Spine: una raffica sola, non una per pallino
	ab = _mech_setup(["spine", "eco_danno"], [])
	await _fly(5)
	ab[0].global_position = Vector2(800, 380); ab[0].velocity = Vector2.ZERO
	main.bullets.clear()
	for k in 5:
		ab[0].hurt(3.0, Vector2.RIGHT, ab[1], Color.RED)
	await _fly(16)
	ck("pallettoni: spine una volta (+eco)", main.bullets.list.size() == 10, "%d colpi" % main.bullets.list.size())
	L("FINE PROVE MECCANICHE: errori %d" % fails)
	print("MECH ", "OK" if fails == 0 else "FALLITO")
	get_tree().quit()
