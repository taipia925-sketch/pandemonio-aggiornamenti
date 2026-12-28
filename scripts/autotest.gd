extends Node
## Prove automatiche. Usano gli stessi eventi di input di Godot dei joystick veri.
##   godot -- --autotest=<cartella>   percorso completo: titolo, menu, joystick sconosciuto, scelta personaggi,
##                                    carte, partita intera fino al riepilogo, pausa, scollegamento
##   godot -- --torture=<cartella>    tutte le 40 mappe con 4 CPU e carte a caso: errori, incastri, carte usate (tutte le 81)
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
		"fisica": call_deferred("_fisica")
		"balance": call_deferred("_balance")
		"pace": call_deferred("_pace")
		"layouts": call_deferred("_layouts")
		"arene": call_deferred("_arene")
		"ind": call_deferred("_ind")
		"pads": call_deferred("_pads")
		"show": call_deferred("_show")
		"phonetest": pass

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
	for a in [0, 1, 3, 4]:
		push_axis(t, 2, a, 1.0, 12); t += 36      # tempi del wizard vero: la levetta deve tornare ferma
	for b in [2, 7, 6, 1, 3, 9]:
		tap(t, 2, b); t += 28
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
	btn(dev, JOY_BUTTON_Y, b.get("reload", false))      # Ricarica: Triangolo/Y (Quadrato/X ora spara)

func _physics_process(_d: float) -> void:
	f += 1
	for e in script_q:
		if e[0] == f:
			e[1].call()
	if mode == "phonetest":
		_phonetest_tick()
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
	# TORTURE_N=2 o 3 per provare anche con meno giocatori (punti di partenza, fine del mondo, CPU)
	var tn := clampi(int(OS.get_environment("TORTURE_N")) if OS.get_environment("TORTURE_N") != "" else 4, 2, 4)
	L("giocatori: %d" % tn)
	for i in tn:
		main.slots.append({"dev": -10 - i, "shape": randi() % 8, "color": i, "cpu": true,
			"lvl": int(OS.get_environment("TORTURE_LVL")) if OS.get_environment("TORTURE_LVL") != "" else 2})
	main._clear_players()
	for i in tn:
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
	var mob_d := 0.0          # mobilità delle CPU: strada fatta e fotogrammi passati ferme (vive, in gioco)
	var mob_f := 0
	var mob_still := 0
	var mob_prev := {}
	for w in 5:
		for idx in Maps.N:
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
			var tick0 := Time.get_ticks_usec()
			while frames < 60 * 70:
				await get_tree().physics_frame
				# tempo vero fra un passo e l'altro (gioco + disegno). Il contatore di Godot qui non serve:
				# si aggiorna di rado e ripete per secondi un valore vecchio (quello del caricamento).
				var tick1 := Time.get_ticks_usec()
				var ms: float = (tick1 - tick0) / 1000.0
				tick0 = tick1
				if frames > 130:
					max_frame_ms = maxf(max_frame_ms, ms)
					if ms > 25.0:
						L("   fotogramma lento %.1f ms  arena %s  fotogramma %d  colpi %d  esplosioni %d  carte %s" % [ms, m.name, frames, main.bullets.list.size(), main.gadgets.boom_n, str(main.players.map(func(p): return p.cards.size()))])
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
					if main.state == "play" and mob_prev.has(key):
						var dd: float = pos.distance_to(mob_prev[key])
						if dd < 60.0:
							mob_d += dd
							mob_f += 1
							if dd < 0.5:
								mob_still += 1
					mob_prev[key] = pos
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
	L("MOBILITA CPU (livello %s): %.0f px/s di media, ferme il %.1f%% del tempo" % [OS.get_environment("TORTURE_LVL"), mob_d / maxf(1.0, mob_f / 60.0), 100.0 * mob_still / maxf(1.0, mob_f)])
	# fine del mondo: nessuno può farsi male per 34 s, poi il mondo deve chiudere il round da solo
	for w in 5:
		for idx in [0, Maps.N - 1]:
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
	L("mappe provate: %d · fotogrammi simulati: %d · incastri risolti in automatico: %d" % [Maps.count(), total_frames, stuck_total])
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
		main.slots.append({"dev": -10 - i, "shape": i * 2, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 4:
		main._make_player(i)
	var idxs := [2, 1, 4, 3, 0]
	var builds := [["scia_fuoco", "gomma", "esplosivo"], ["pallettoni", "veleno", "spine"], ["gelo", "elastico", "cercatore"], ["corona", "granate", "fulmine", "frammenti"]]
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
	main.pick_p.apply_cards(["scia_fuoco", "granate", "pallettoni"])
	main.offer = ["esplosivo", "scia_fuoco", "elastico", "corona", "veleno"]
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
		main.slots.append({"dev": -10 - i, "shape": i * 2 + 1, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 4:
		main._make_player(i)
	var sets := [["esplosivo", "gomma"], ["laser", "specchio"], ["fulmine", "pallettoni"], ["buco_nero", "cercatore"],
		["mitragliatrice", "veleno"], ["granate", "corona"], ["orbite", "spine"], ["supernova", "jetpack"]]
	if montage:
		# nel video: le abilità che si sommano (copie, Eco, Risonanza)
		sets = [["esplosivo", "gomma"], ["scia_fuoco", "pallettoni"], ["corona", "veleno", "frammenti"], ["corona", "cercatore", "esplosivo"],
			["scia_fuoco", "elastico"], ["specchio", "esplosivo", "veleno"], ["granate", "fulmine", "frammenti"], ["mine", "gelo", "buco_nero"]]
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


# =================================================================== joystick: tutti i casi
func _press(d: int, b: int) -> void:
	btn(d, b, true)
	await _fly(4)
	btn(d, b, false)
	await _fly(3)

func _key_tap(k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k; e.keycode = k; e.pressed = true
	Input.parse_input_event(e)
	await _fly(4)
	var e2 := InputEventKey.new()
	e2.physical_keycode = k; e2.keycode = k; e2.pressed = false
	Input.parse_input_event(e2)
	await _fly(3)

var wiz_seen_two := 0
var wiz_seen_warn := ""
var wiz_summary := false

## Joystick finto sconosciuto: frecce 13 14 11 12, Croce 2, Quadrato 7, R2 8, Cerchio 1, L2 6, R1 16, L1 17, Triangolo 3, L3 18, Start 9
const WIZ_PRESS := [13, 14, 11, 12, 2, 7, 8, 1, 6, 16, 17, 3, 18, 9]
var wiz_steps_seen := 0

func _do_wizard(d: int) -> void:
	await _fly(20)
	for a in [0, 1, 3, 4]:
		axis(d, a, 1.0); await _fly(12)
		axis(d, a, 0.0)
		if a == 0:
			axis(d, 5, -1.0)      # come certi joystick veri: un grilletto "si sveglia" a -1 dopo il primo movimento
		await _fly(24)
	wiz_steps_seen = 0
	for i in WIZ_PRESS.size():
		var b: int = WIZ_PRESS[i]
		if b == 7:
			# un tasto già indicato (2 = Croce) non viene preso: avviso e nient'altro
			await _press(d, 2); await _fly(24)
			wiz_seen_warn = str(main.wiz.get("warn", ""))
			shot("wiz_%d_avviso" % d)
		var st0: int = int(main.wiz.get("step", -1))
		await _press(d, b); await _fly(24)
		if int(main.wiz.get("step", -1)) == st0 + 1:
			wiz_steps_seen += 1           # UN tasto basta: si passa subito al prossimo
		if i == 0:
			shot("wiz_%d_freccia" % d)
	await _fly(20)
	wiz_summary = bool(main.wiz.get("summary", false))
	shot("wiz_%d_riepilogo" % d)
	await _press(d, 2); await _fly(20)           # riepilogo: CROCE salva
	axis(d, 5, 0.0)

func _pads() -> void:
	await _fly(60)
	# filtro del telefono: i pezzi interni di Android non contano come giocatori
	var interni := ["gpio-keys", "uinput-fpc", "sec_touchscreen", "qpnp_pon", "Volume Keys", "goodix_fp", "virtual-search", "mtk-kpd"]
	var veri := ["Xbox Wireless Controller", "DualSense Wireless Controller", "8BitDo SN30 Pro", "USB Gamepad", "Generic   USB  Joystick"]
	ck("telefono: scarta tasti, impronta e schermo", interni.all(func(n): return not Pads.name_ok(n, false)), str(interni.filter(func(n): return Pads.name_ok(n, false))))
	ck("telefono: accetta i joystick veri", veri.all(func(n): return Pads.name_ok(n, false)), str(veri.filter(func(n): return not Pads.name_ok(n, false))))
	await _press(0, JOY_BUTTON_A); await _fly(30)
	ck("titolo -> menu col joystick Xbox", main.state == "menu", main.state)
	main.menu_i = 0
	await _press(0, JOY_BUTTON_A); await _fly(40)
	ck("menu -> scelta personaggi", main.state == "lobby", main.state)
	ck("l'Xbox è P1", main.humans() == 1 and main.slots[0].dev == 0, str(main.slots[0]))
	await _press(1, JOY_BUTTON_A); await _fly(20)
	ck("entra il DualSense", main.humans() == 2, "giocatori %d" % main.humans())
	await _press(1, JOY_BUTTON_B); await _fly(10)
	ck("Cerchio premuto un attimo (parata) non fa uscire", main.humans() == 2, "giocatori %d" % main.humans())
	var c0: int = main.slots[1].color
	var s0: int = main.slots[1].shape
	await _press(1, JOY_BUTTON_Y); await _press(1, JOY_BUTTON_X); await _fly(10)
	ck("Y cambia colore, X cambia testa", main.slots[1].color != c0 and main.slots[1].shape != s0, str(main.slots[1]))
	c0 = main.slots[1].color; s0 = main.slots[1].shape
	axis(1, 0, 1.0); await _fly(40); axis(1, 0, 0.0)
	axis(1, 1, -1.0); await _fly(20); axis(1, 1, 0.0); await _fly(10)
	ck("muoversi con la levetta non cambia testa o colore", main.slots[1].color == c0 and main.slots[1].shape == s0, str(main.slots[1]))
	ck("colori tutti diversi", main.slots[0].color != main.slots[1].color, "%d %d" % [main.slots[0].color, main.slots[1].color])
	await _press(2, 4); await _fly(15)
	ck("joystick sconosciuto: parte la configurazione", main.state == "wizard", main.state)
	await _do_wizard(2)
	ck("dopo la configurazione il generico è in partita", main.state == "lobby" and main.humans() == 3, "%s %d" % [main.state, main.humans()])
	var c2: int = main.slots[2].color
	await _press(2, 3); await _fly(10)
	ck("generico: Triangolo (riconosciuto) cambia colore", main.slots[2].color != c2, "%d -> %d" % [c2, main.slots[2].color])
	btn(2, 1, true); await _fly(50); btn(2, 1, false); await _fly(5)
	ck("tenendo premuto Indietro si esce", main.humans() == 2, "giocatori %d" % main.humans())
	await _press(0, JOY_BUTTON_START); await _fly(25)
	ck("START -> impostazioni", main.state == "setup", main.state)
	main.conf.cpu = 0
	await _press(1, JOY_BUTTON_START); await _fly(30)
	ck("anche P2 può avviare dalle impostazioni", main.state != "setup", main.state)
	for k in 2000:
		await get_tree().physics_frame
		if main.state == "cards" and main.pick_p != null and main.pick_p.ai == null and main.pick_t > 1.0 and main.pick_done < 0.0:
			await _press(main.pick_p.dev, JOY_BUTTON_A)
		if main.state == "play":
			break
	ck("partita iniziata (carte scelte col joystick)", main.state == "play", main.state)
	# P1 si muove e spara col suo joystick
	var x0: float = main.players[0].global_position.x
	axis(0, 0, 1.0); await _fly(30); axis(0, 0, 0.0)
	ck("P1 si muove con la levetta", absf(main.players[0].global_position.x - x0) > 40.0, "dx %.0f" % (main.players[0].global_position.x - x0))
	var a0: int = main.players[0].ammo
	axis(0, JOY_AXIS_TRIGGER_RIGHT, 1.0); await _fly(4); axis(0, JOY_AXIS_TRIGGER_RIGHT, 0.0); await _fly(4)
	ck("P1 spara col grilletto", main.players[0].ammo < a0, "colpi %d -> %d" % [a0, main.players[0].ammo])
	# i tasti scelti: Quadrato e R2 sparano, Cerchio e L2 parano, Croce R1 e L1 saltano
	var P1: Node = main.players[0]
	P1.ammo = int(P1.S.mag); P1.reload_t = 0.0; P1.fire_cd = 0.0; await _fly(30)
	var am0: int = P1.ammo
	await _press(0, JOY_BUTTON_X); await _fly(6)
	ck("tasti predefiniti: Quadrato spara", P1.ammo < am0, "colpi %d -> %d" % [am0, P1.ammo])
	await _fly(40)
	P1.ammo = int(P1.S.mag); P1.fire_cd = 0.0; await _fly(5)
	am0 = P1.ammo
	await _press(0, JOY_BUTTON_RIGHT_SHOULDER); await _fly(6)
	ck("tasti predefiniti: R1 NON spara", P1.ammo == am0, "colpi %d -> %d" % [am0, P1.ammo])
	for jb in [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER]:
		var vy := 0.0
		for attempt in 3:                # se un colpo o una piattaforma disturbano, si riprova
			for k in 200:
				if P1.is_on_floor(): break
				await _fly(1)
			await _fly(10)
			btn(0, jb, true); await _fly(3)
			vy = P1.velocity.y
			btn(0, jb, false); await _fly(2)
			if vy < -150.0: break
		ck("tasti predefiniti: %s salta" % {JOY_BUTTON_A: "Croce", JOY_BUTTON_RIGHT_SHOULDER: "R1", JOY_BUTTON_LEFT_SHOULDER: "L1"}[jb], vy < -150.0, "vy %.0f" % vy)
	await _fly(60)
	var had_dash: float = P1.S.dash
	for pb in [["Cerchio", "b"], ["L2", "a"]]:
		for dd in [0.0, 1.0]:
			P1.S.dash = dd               # Cerchio e L2 parano anche con le carte dello scatto
			P1.parry_cd = 0.0; P1.parry_t = 0.0; await _fly(40)
			if pb[1] == "b":
				await _press(0, JOY_BUTTON_B); await _fly(2)
			else:
				axis(0, JOY_AXIS_TRIGGER_LEFT, 1.0); await _fly(3); axis(0, JOY_AXIS_TRIGGER_LEFT, 0.0)
			ck("tasti predefiniti: %s para%s" % [pb[0], " (anche con la carta dello scatto)" if dd > 0.0 else ""], P1.parry_t > 0.0 or P1.parry_cd > 0.0, "parata %.2f attesa %.2f" % [P1.parry_t, P1.parry_cd])
	P1.S.dash = 1.0; P1.dash_cd = 0.0; P1.parry_t = 0.0; await _fly(40)
	axis(0, 0, 1.0); await _fly(2)
	await _press(0, JOY_BUTTON_LEFT_STICK); await _fly(2)
	ck("con la carta dello scatto: L3 scatta", P1.dash_t > 0.0 or P1.dash_cd > 0.0, "scatto %.2f attesa %.2f" % [P1.dash_t, P1.dash_cd])
	axis(0, 0, 0.0)
	P1.S.dash = had_dash
	await _fly(40)
	# niente tasto di ricarica: dopo UN colpo, fermandosi, il caricatore torna pieno da solo
	await _fly(30)            # finisce la parata di prima (mentre pari non si spara)
	P1.ammo = int(P1.S.mag); P1.reload_t = 0.0; P1.fire_cd = 0.0; await _fly(5)
	await _press(0, JOY_BUTTON_X); await _fly(2)
	var after_one: int = P1.ammo
	await _fly(int((P1.S.reload + 0.25) * 60.0) + 20)
	ck("ricarica automatica anche dopo un colpo solo", after_one == int(P1.S.mag) - 1 and P1.ammo == int(P1.S.mag), "dopo il colpo %d, poi %d / %d" % [after_one, P1.ammo, int(P1.S.mag)])
	# durante la ricarica si spara coi colpi rimasti
	P1.fire_cd = 0.0
	await _press(0, JOY_BUTTON_X); await _fly(30)
	var during: bool = P1.reload_t > 0.0
	var am1: int = P1.ammo
	P1.fire_cd = 0.0
	await _press(0, JOY_BUTTON_X); await _fly(3)
	ck("mentre ricarica si può ancora sparare", during and P1.ammo == am1 - 1, "ricaricava %s, colpi %d -> %d" % [str(during), am1, P1.ammo])
	await _fly(int(P1.S.reload * 60.0) + 40)
	P1.ammo = int(P1.S.mag); P1.reload_t = 0.0; await _fly(5)
	var am2: int = P1.ammo
	await _press(0, JOY_BUTTON_Y); await _fly(3)
	ck("Triangolo/Y non fa niente in partita (nessuna ricarica a mano)", P1.reload_t <= 0.0 and P1.ammo == am2, "ricarica %.2f colpi %d" % [P1.reload_t, P1.ammo])
	# pausa dal DualSense: si scende fino a "Configura i tasti" e lo si apre con Croce
	await _press(1, JOY_BUTTON_START); await _fly(10)
	ck("pausa dal DualSense", main.state == "pause" and main.pause_dev == 1, main.state)
	var guard := 0
	while main.menu_items()[main.menu_i][0] != "remap" and guard < 20:
		await _press(1, JOY_BUTTON_DPAD_DOWN); guard += 1
	await _press(1, JOY_BUTTON_A); await _fly(10)
	ck("Croce apre 'Configura i tasti' dalla pausa", main.state == "wizard", "%s (voce %s)" % [main.state, main.menu_items()[main.menu_i][0]])
	if main.state == "wizard":
		await _key_tap(KEY_ESCAPE); await _fly(10)
	ck("uscendo dalla configurazione si torna alla pausa", main.state == "pause", main.state)
	await _press(1, JOY_BUTTON_DPAD_DOWN); await _press(1, JOY_BUTTON_A); await _fly(10)
	ck("Croce su 'Abbandona' riporta alla scelta personaggi", main.state == "lobby", main.state)
	if main.state == "lobby":
		await _press(0, JOY_BUTTON_START); await _fly(25)
		await _press(0, JOY_BUTTON_START); await _fly(30)
		for k in 2000:
			await get_tree().physics_frame
			if main.state == "cards" and main.pick_p != null and main.pick_p.ai == null and main.pick_t > 1.0 and main.pick_done < 0.0:
				await _press(main.pick_p.dev, JOY_BUTTON_A)
			if main.state == "play":
				break
	ck("si rientra in partita", main.state == "play", main.state)
	# P2 perde il joystick: la tastiera prende il suo posto
	Pads.test_pads.erase(1); Pads._on_joy(1, false); await _fly(5)
	ck("joystick di P2 staccato: gioco fermo", main.state == "lost" and main.lost_player == main.players[1], main.state)
	await _key_tap(KEY_SPACE); await _fly(5)
	ck("Spazio: P2 continua con la tastiera", main.state in ["play", "countdown"] and main.players[1].dev == Pads.KB, "%s dev %d" % [main.state, main.players[1].dev])
	# P1 perde il joystick e ne collega uno mai visto: lo configura e continua
	Pads.test_pads.erase(0); Pads._on_joy(0, false); await _fly(5)
	ck("joystick di P1 staccato: gioco fermo", main.state == "lost" and main.lost_player == main.players[0], main.state)
	Pads.test_pads[3] = {"name": "Gamepad USB senza nome", "known": false}
	Pads.clear_custom(3)
	Pads._on_joy(3, true)
	await _press(3, 4); await _fly(15)
	ck("joystick nuovo sconosciuto: configurazione", main.state == "wizard", main.state)
	await _do_wizard(3)
	ck("P1 continua col joystick nuovo", main.state in ["play", "countdown"] and main.players[0].dev == 3, "%s dev %d" % [main.state, main.players[0].dev])
	ck("configurazione: un tasto per passo, si va avanti subito", wiz_steps_seen == WIZ_PRESS.size(), "%d / %d" % [wiz_steps_seen, WIZ_PRESS.size()])
	ck("configurazione: un tasto già indicato viene rifiutato", wiz_seen_warn.contains("Croce"), wiz_seen_warn)
	ck("configurazione: alla fine c'è il riepilogo", wiz_summary, str(wiz_summary))
	var m3: Dictionary = Pads.map_of(3)
	var bset := func(a: String) -> Array: return (m3.get(a, []) as Array).map(func(x): return int(x[1]))
	ck("configurazione: salto = Croce, R1, L1", bset.call("jump") == [2, 16, 17], str(m3.get("jump")))
	ck("configurazione: sparo = Quadrato, R2", bset.call("shoot") == [7, 8], str(m3.get("shoot")))
	ck("configurazione: parata = Cerchio, L2", bset.call("parry") == [1, 6], str(m3.get("parry")))
	ck("configurazione: scatto = L3, pausa = Start", bset.call("dash") == [18] and bset.call("start") == [9], "%s %s" % [m3.get("dash"), m3.get("start")])
	ck("configurazione: frecce riconosciute", (m3.get("dpad", []) as Array).size() == 4 and m3.dpad[0] is Array, str(m3.get("dpad")))
	for sb in [7, 8]:
		while main.state != "play":
			await _fly(5)
		main.players[0].ammo = int(main.players[0].S.mag); main.players[0].reload_t = 0.0; main.players[0].fire_cd = 0.0
		await _fly(40)
		var am: int = main.players[0].ammo
		await _press(3, sb); await _fly(6)
		ck("spara anche col tasto %d" % sb, main.players[0].ammo < am, "colpi %d -> %d" % [am, main.players[0].ammo])
	var Pn: Node = main.players[0]
	Pn.parry_cd = 0.0; Pn.parry_t = 0.0; await _fly(40)
	await _press(3, 6); await _fly(2)
	ck("joystick nuovo: L2 para", Pn.parry_t > 0.0 or Pn.parry_cd > 0.0, "parata %.2f" % Pn.parry_t)
	await _fly(60)
	for k in 200:
		if Pn.is_on_floor(): break
		await _fly(1)
	await _fly(10)
	btn(3, 17, true); await _fly(3)
	var vyn: float = Pn.velocity.y
	btn(3, 17, false); await _fly(30)
	ck("joystick nuovo: L1 salta", vyn < -150.0, "vy %.0f" % vyn)
	for k in 200:
		if Pn.is_on_floor(): break
		await _fly(1)
	btn(3, 13, true); await _fly(12)
	var mvx: float = Pads.get_state(3).move.x
	var vxn: float = Pn.velocity.x
	btn(3, 13, false)
	ck("joystick nuovo: la freccia sinistra muove", mvx < -0.5 and vxn < -50.0, "levetta %.2f velocità %.0f" % [mvx, vxn])
	await _fly(20)
	await _press(3, 9); await _fly(10)
	ck("pausa col tasto configurato", main.state == "pause", main.state)
	await _press(3, 9); await _fly(10)
	ck("si riprende", main.state == "play", main.state)
	x0 = main.players[0].global_position.x
	axis(3, 0, -1.0); await _fly(30); axis(3, 0, 0.0)
	ck("P1 si muove col joystick nuovo", absf(main.players[0].global_position.x - x0) > 40.0, "dx %.0f" % (main.players[0].global_position.x - x0))
	# il vecchio joystick ritorna: nessun problema
	Pads.test_pads[0] = {"name": "Xbox Wireless Controller", "known": true}
	Pads._on_joy(0, true); await _fly(10)
	ck("ricollegare un joystick in partita non blocca", main.state == "play", main.state)
	# come sul telefono: il tocco (che fa da mouse) e la tastiera non diventano giocatori
	Pads.kb_player = false
	main.players[1].dev = 0
	Pads.test_pads.erase(3); Pads._on_joy(3, false); await _fly(5)
	await _key_tap(KEY_SPACE); await _fly(5)
	ck("telefono: il tocco non prende il posto di chi ha staccato", main.state == "lost", main.state)
	await _press(0, JOY_BUTTON_A); await _fly(10)
	main._stop_demo(); main.mode = "duel"; main.slots = [null, null, null, null]
	main._load_map(Maps.training(true)); main.state = "lobby"; main.state_t = 0.0
	await _fly(10)
	await _key_tap(KEY_SPACE); await _fly(5); await _key_tap(KEY_ENTER); await _fly(5)
	ck("telefono: il tocco non entra come giocatore", main.humans() == 0, "giocatori %d" % main.humans())
	await _press(1 if Pads.test_pads.has(1) else 0, JOY_BUTTON_A); await _fly(10)
	ck("telefono: il joystick esterno entra", main.humans() == 1, "giocatori %d" % main.humans())
	Pads.kb_player = true
	L("FINE PROVE JOYSTICK: errori %d" % fails)
	print("PADS ", "OK" if fails == 0 else "FALLITO")
	save_log()
	get_tree().quit()

# =================================================================== equilibrio delle carte
## Tanti duelli CPU contro CPU (difficili), ognuno con 3 carte a caso: per ogni carta quante volte vince chi ce l'ha.
func _balance() -> void:
	main._stop_demo()
	main.mode = "cpu"
	main.conf.rounds = 999
	main.end_enabled = true
	main.slots = []
	for i in 2:
		main.slots.append({"dev": -10 - i, "shape": randi() % 8, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 2:
		main._make_player(i)
	var all_ids := []
	for c in Cards.LIST:
		all_ids.append(c[0])
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var games := {}
	var wins := {}
	var nr := int(OS.get_environment("BAL_N")) if OS.get_environment("BAL_N") != "" else 600
	var draws := 0
	for r in nr:
		var hands := []
		for p in main.players:
			p.shape = main.SHAPES[rng.randi() % main.SHAPES.size()]
			var ids := []
			while ids.size() < 3:
				var id: String = all_ids[rng.randi() % all_ids.size()]
				if not ids.has(id):
					ids.append(id)
			p.apply_cards(ids)
			p.score = 0
			hands.append(ids)
		main.round_n = 0
		main.next_round(Maps.build(rng.randi() % 5, rng.randi() % Maps.N))
		var fr := 0
		while fr < 60 * 80:
			await get_tree().physics_frame
			fr += 1
			if main.state in ["round_end", "cards", "match_end"]:
				break
		var w = main.winner if main.state != "play" else null
		for k in 2:
			for id in hands[k]:
				games[id] = games.get(id, 0) + 1
				if w != null and w == main.players[k]:
					wins[id] = wins.get(id, 0) + 1
			var sid: String = "@" + main.players[k].shape
			games[sid] = games.get(sid, 0) + 1
			if w != null and w == main.players[k]:
				wins[sid] = wins.get(sid, 0) + 1
		if w == null:
			draws += 1
		main.state = "play"
		if r % 50 == 49:
			L("round %d/%d" % [r + 1, nr])
	var rows := []
	for id in all_ids:
		var g: int = games.get(id, 0)
		rows.append([id, float(wins.get(id, 0)) / maxf(1, g), g])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	L("EQUILIBRIO: %d duelli, pareggi %d" % [nr, draws])
	for rw in rows:
		var c := Cards.by_id(rw[0])
		L("  %-16s %-12s vince %3d%%  (%d partite)" % [rw[0], Cards.RARITY_NAMES[c[2]], int(round(rw[1] * 100)), rw[2]])
	for sh in main.SHAPES:
		var g2: int = games.get("@" + sh, 0)
		L("  personaggio %-10s vince %3d%%  (%d partite)" % [sh, int(round(100.0 * wins.get("@" + sh, 0) / maxf(1, g2))), g2])
	save_log()
	get_tree().quit()

## Misura il ritmo: duelli 1 contro 1 tra CPU, senza carte (come l'inizio di una partita).
## Salti, scatti, colpi al secondo, velocità media, tempo in aria, durata dei duelli, scosse della camera.
## Una foto per ognuno degli schemi di mappa, con due CPU che giocano.
func _four_idle() -> void:
	main._stop_demo()
	main.mode = "cpu"
	main.conf.rounds = 999
	main.end_enabled = false
	main.slots = []
	for i in 4:
		main.slots.append({"dev": -10 - i, "shape": i * 2, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 4:
		main._make_player(i)

## Le 60 arene: si caricano tutte, 4 giocatori fermi atterrano sui loro punti di partenza
## (a terra, non dentro il terreno, non fuori), i punti sono distanti, l'arena è sceglibile dal menu.
func _arene() -> void:
	_four_idle()
	var errs := 0
	var nmaps := 0
	for w in 5:
		for idx in Maps.N:
			var m: Dictionary = Maps.build(w, idx)
			nmaps += 1
			for p in main.players:
				p.apply_cards([])
				p.score = 0
			main.round_n = 0
			main.next_round(m)
			for p in main.players:
				p.ai = Idle.new()
			var oob0: int = G.dbg.get("oob", 0)
			var ok_all := true
			var notes := []
			for fr in 150:
				await get_tree().physics_frame
				for p in main.players:
					p.invuln = 1.0
			if main.world.data.name != m.name:
				ok_all = false; notes.append("arena non caricata")
			for p in main.players:
				var sp: Vector2 = m.spawns[p.idx]
				var on: bool = p.is_on_floor()
				var inside: bool = p.test_move(p.global_transform, Vector2.ZERO)
				var far: bool = p.global_position.distance_to(sp) > 40.0
				if not on or inside or far or not p.alive:
					ok_all = false
					notes.append("G%d partenza %s ora %s a terra %s dentro %s" % [p.idx + 1, str(sp.round()), str(p.global_position.round()), str(on), str(inside)])
			for i in 4:
				for j in range(i + 1, 4):
					if (m.spawns[i] as Vector2).distance_to(m.spawns[j]) < 150.0:
						ok_all = false; notes.append("partenze %d e %d vicine" % [i + 1, j + 1])
			if G.dbg.get("oob", 0) != oob0:
				ok_all = false; notes.append("qualcuno è caduto fuori")
			# il menu: mondo w, arena idx -> si carica proprio questa
			main.conf.world = w; main.conf.arena = idx
			var pm: Dictionary = main._pick_map()
			if pm.name != m.name:
				ok_all = false; notes.append("il menu sceglie %s" % pm.name)
			main.conf.world = -1; main.conf.arena = -1
			var nf := {}
			for f in m.feats:
				nf[f.k] = nf.get(f.k, 0) + 1
			L("%s %d.%-2d %-18s solidi %2d rompibili %d barili %d casse %d elementi %s %s" % ["OK  " if ok_all else "ERR ", w, idx, m.name, m.solids.size(), m.blocks.size(), m.barrels.size(), m.boxes.size(), str(nf), " | ".join(notes)])
			if not ok_all:
				errs += 1
			main.state = "play"
	L("ARENE caricate %d · con errori %d" % [nmaps, errs])
	print("ARENE OK" if errs == 0 else "ARENE FALLITO")
	save_log()
	get_tree().quit()

## Foto ravvicinate degli indicatori di colpi, ricarica e parata, nei loro stati.
func _ind() -> void:
	_four_idle()
	main.round_n = 0
	main.next_round(Maps.build(0, 0))
	for p in main.players:
		p.ai = Idle.new()
	await _fly(200)
	var P: Array = main.players
	# disposizione: quattro in fila sul pavimento
	var xs := [150.0, 380.0, 740.0, 970.0]
	for i in 4:
		P[i].global_position = Vector2(xs[i], 12 * 40.0 - 15.0)
		P[i].velocity = Vector2.ZERO
		P[i].reset_physics_interpolation()
	var mags := [3, 5, 8, 3]
	var cards := [[], ["caricatore"], ["mitragliatrice"], []]
	for i in 4:
		P[i].apply_cards(cards[i])
		P[i].ammo = int(P[i].S.mag)
	L("caricatori: %s" % str(P.map(func(p): return int(p.S.mag))))
	await _fly(30)
	for p in P:
		p.invuln = 0.0
		p.reload_t = 0.0; p.parry_cd = 0.0; p.parry_t = 0.0; p.ammo = int(p.S.mag); p.auto_reload = 99.0
	await _fly(30)
	# stato 1: G1 pronto, G2 ha sparato 2 colpi, G3 in ricarica a metà, G4 vuoto con la parata usata
	P[1].ammo -= 2
	P[2].ammo = 0; P[2]._start_reload(); P[2].reload_t = P[2].reload_total * 0.5
	P[3].ammo = 0; P[3].auto_reload = 99.0
	P[3].parry_cd = P[3].S.parry_cd * 0.6
	await _fly(24)
	shot("ind_1")
	L("stato 1: colpi %s ricarica %s parata pronta %s" % [str(P.map(func(p): return p.ammo)), str(P.map(func(p): return snappedf(p.reload_t, 0.01))), str(P.map(func(p): return p.parry_ready()))])
	# stato 2: G1 para (scudo), G2 spara (lampo del colpo), G3 ricarica finita (lampo), G4 la parata torna pronta (onda)
	P[0].parry_t = P[0].S.parry_t; P[0].parry_cd = P[0].S.parry_cd
	P[1]._fire()
	P[2].reload_t = 0.02
	P[3].parry_cd = 0.02
	await _fly(4)
	shot("ind_2")
	L("stato 2: colpi %s ricarica %s parata pronta %s" % [str(P.map(func(p): return p.ammo)), str(P.map(func(p): return snappedf(p.reload_t, 0.01))), str(P.map(func(p): return p.parry_ready()))])
	# stato 3: subito dopo la parata di G1 (anello che si rompe, scudo vuoto che si riempie)
	await _fly(30)
	shot("ind_3")
	# coerenza con lo stato vero lungo una ricarica: gli indicatori leggono ammo e reload_t ogni fotogramma
	var a: Node = P[1]
	a.ammo = 0; a._start_reload()
	var steps := []
	var tot: float = a.reload_total
	var fr := 0
	while a.reload_t > 0.0 and fr < 600:
		await get_tree().physics_frame
		fr += 1
	steps.append(fr)
	await get_tree().physics_frame
	ck("ricarica: dura quanto il tempo vero (%.2f s)" % tot, absf(fr / 60.0 - tot) < 0.05, "%d fotogrammi" % fr)
	ck("ricarica: alla fine il caricatore è pieno e il lampo parte", a.ammo == int(a.S.mag) and a.ind_full_t > 0.0, "colpi %d lampo %.2f" % [a.ammo, a.ind_full_t])
	if OS.get_environment("IND_SHOTS") != "":
		# colpi in volo nell'aria libera: uno per giocatore, a velocità diverse, più uno a pallonetto
		for i in 4:
			var src: Node = P[i]
			var spd: float = [850.0, 1100.0, 1400.0, 650.0][i]
			var v := Vector2(1, -0.05 * i).normalized() * spd
			main.bullets.fire(src, Vector2(150 + i * 40, 150 + i * 55), v, 10.0)
		await _fly(16)
		shot("colpi_1")
		await _fly(10)
		shot("colpi_2")
	if OS.get_environment("IND_DEMO") != "":
		# dimostrazione per il video: ognuno spara a raffiche, ricarica coi tempi veri e para ogni tanto
		var empty_t := [0.0, 0.0, 0.0, 0.0]
		for f in 60 * 18:
			await get_tree().physics_frame
			for i in 4:
				var q: Node = P[i]
				q.hp = q.max_hp
				var ph := (f + i * 37) % 240
				if ph < 120 and ph % 22 == 0 and q.ammo > 0 and q.reload_t <= 0.0:
					q._fire()
				if q.ammo <= 0 and q.reload_t <= 0.0:
					empty_t[i] += 1.0 / 60.0
					if empty_t[i] >= 0.3:
						q._start_reload(); empty_t[i] = 0.0
				if (f + i * 70) % 330 == 200 and q.parry_ready():
					q.parry_t = q.S.parry_t; q.parry_cd = q.S.parry_cd
	save_log()
	get_tree().quit()

func _layouts() -> void:
	main._stop_demo()
	main.mode = "cpu"
	main.conf.rounds = 999
	main.end_enabled = false
	main.slots = []
	var ln := clampi(int(OS.get_environment("LAYOUT_N")) if OS.get_environment("LAYOUT_N") != "" else 2, 2, 4)
	for i in ln:
		main.slots.append({"dev": -10 - i, "shape": (int(OS.get_environment("PACE_SWAP")) - i if OS.get_environment("PACE_SWAP") != "" else i) * 3 % 8, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in ln:
		main._make_player(i)
	var only := int(OS.get_environment("LAYOUT_SECS")) if OS.get_environment("LAYOUT_SECS") != "" else 4
	var from_li := int(OS.get_environment("LAYOUT_FROM")) if OS.get_environment("LAYOUT_FROM") != "" else 0
	var lst: Array = range(from_li, Maps.count())
	if OS.get_environment("LAYOUT_LIST") != "":
		lst = Array(OS.get_environment("LAYOUT_LIST").split(",")).map(func(x): return int(x))
	for li: int in lst:
		var w := li / Maps.N
		var idx := li % Maps.N
		var m: Dictionary = Maps.build(w, idx)
		for p in main.players:
			p.apply_cards([])
			p.score = 0
		main.round_n = li
		main.round_won = true
		main.next_round(m)
		var oob := 0
		for fr in 60 * (2 + only):
			await get_tree().physics_frame
			if OS.get_environment("LAYOUT_TRACE") != "" and fr % 30 == 0:
				print("  fr ", fr, " ms ", Time.get_ticks_msec(), " ", main.state, " ", main.players.map(func(q): return q.global_position.round()), " casse ", main.world.boxes.map(func(bx): return [bx.global_position.round(), snappedf(bx.rotation, 0.01), bx.freeze]))
			for p in main.players:
				p.hp = p.max_hp
			if main.state == "round_end":
				break
		L("schema %2d %-14s mondo %d · spawn %s" % [li, m.arch, w, str(m.spawns)])
		shot("lay_%02d" % li)
		main.state = "play"
	save_log()
	get_tree().quit()

func _pace() -> void:
	main._stop_demo()
	main.mode = "cpu"
	main.conf.rounds = 999
	main.end_enabled = false
	main.slots = []
	for i in 2:
		main.slots.append({"dev": -10 - i, "shape": (int(OS.get_environment("PACE_SWAP")) - i if OS.get_environment("PACE_SWAP") != "" else i) * 3, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 2:
		main._make_player(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var nr := int(OS.get_environment("PACE_N")) if OS.get_environment("PACE_N") != "" else 30
	# PACE_SEQ=1: un duello su ognuna delle mappe, in ordine (per scovare mappe dove non si riesce a chiudere)
	var seq := OS.get_environment("PACE_SEQ") != ""
	var seq_list := []
	if seq:
		for k in OS.get_environment("PACE_SEQ").split(","):
			if k.is_valid_int() and OS.get_environment("PACE_SEQ") != "1":
				seq_list.append(int(k))
		if seq_list.is_empty():
			seq_list = range(Maps.count())
		nr = seq_list.size()
	var t_tot := 0.0; var jumps := 0; var dashes := 0; var shots := 0; var hits := 0
	var spd := 0.0; var air := 0.0; var samples := 0; var trauma := 0.0; var parries := 0
	var durs := []
	var flips := 0; var turns := 0
	var vx_prev := {}; var face_prev := {}
	var wins := {}
	for r in nr:
		for p in main.players:
			p.apply_cards([])
			p.score = 0
		main.round_n = r
		main.round_won = true
		var pm: Dictionary = Maps.build(rng.randi() % 5, rng.randi() % Maps.N)
		if seq:
			pm = Maps.build(seq_list[r] / Maps.N, seq_list[r] % Maps.N)
		main.next_round(pm)
		var vy_prev := {}
		var dash_prev := {}
		var par_prev := {}
		var use0 := G.dbg.duplicate()
		var sh0 := 0; var hi0 := 0
		for p in main.players:
			sh0 += p.st_shots; hi0 += p.st_hits
		var fr := 0
		var t_play := 0.0
		while fr < 60 * 60:
			await get_tree().physics_frame
			fr += 1
			if main.state != "play":
				if main.state in ["round_end", "cards", "match_end"]:
					break
				continue
			t_play += 1.0 / 60.0
			trauma += G.cam.trauma
			for p in main.players:
				if not p.alive:
					continue
				samples += 1
				spd += absf(p.velocity.x)
				if not p.is_on_floor():
					air += 1.0
				var sx := signf(p.velocity.x) if absf(p.velocity.x) > 60.0 else 0.0
				var px0: float = vx_prev.get(p.idx, 0.0)
				if sx != 0.0 and px0 != 0.0 and sx != px0:
					flips += 1
				if sx != 0.0:
					vx_prev[p.idx] = sx
				if p.facing != face_prev.get(p.idx, p.facing):
					turns += 1
				face_prev[p.idx] = p.facing
				var vp: float = vy_prev.get(p.idx, 0.0)
				if p.velocity.y < -500.0 and vp > -300.0:
					jumps += 1
				vy_prev[p.idx] = p.velocity.y
				if p.dash_t > 0.0 and not dash_prev.get(p.idx, false):
					dashes += 1
				dash_prev[p.idx] = p.dash_t > 0.0
				if p.parry_t > 0.0 and not par_prev.get(p.idx, false):
					parries += 1
				par_prev[p.idx] = p.parry_t > 0.0
		var win := -1
		for p in main.players:
			if p.alive: win = p.idx
		# come nel gioco: la pausa dopo il duello col cartello del vincitore
		for k in 150:
			if main.state != "round_end":
				break
			await get_tree().physics_frame
		for p in main.players:
			shots += p.st_shots; hits += p.st_hits
		shots -= sh0; hits -= hi0
		t_tot += t_play
		durs.append(t_play)
		wins[win] = wins.get(win, 0) + 1
		if seq:
			var use := ""
			for k in ["use_pad", "use_portal", "use_barrel", "use_crush", "use_vent"]:
				var dv: int = int(G.dbg.get(k, 0)) - int(use0.get(k, 0))
				if dv > 0: use += " %s=%d" % [k.substr(4), dv]
			L("  mappa %2d %-18s duello %5.1f s  vince P%d%s%s" % [r, pm.name, t_play, win + 1, use, "   <-- STALLO" if t_play > 59.0 else ""])
		main.state = "play"
	durs.sort()
	var pt := t_tot * 2.0      # tempo-giocatore
	L("RITMO: %d duelli 1v1 senza carte" % nr)
	L("  durata duello: media %.1f s, mediana %.1f s" % [t_tot / nr, durs[durs.size() / 2]])
	L("  salti al secondo (per giocatore): %.2f" % (jumps / pt))
	L("  scatti al minuto (per giocatore): %.1f" % (dashes / pt * 60.0))
	L("  parate al minuto (per giocatore): %.1f" % (parries / pt * 60.0))
	L("  colpi sparati al secondo (per giocatore): %.2f" % (shots / pt))
	L("  colpi a segno: %d su %d (%d%%)" % [hits, shots, int(100.0 * hits / maxf(1, shots))])
	L("  velocità orizzontale media: %.0f px/s" % (spd / maxf(1, samples)))
	L("  tempo in aria: %d%%" % int(100.0 * air / maxf(1, samples)))
	L("  cambi di direzione al secondo (per giocatore): %.2f" % (flips / pt))
	L("  giri del corpo al secondo (per giocatore): %.2f" % (turns / pt))
	L("  scossa camera media: %.3f" % (trauma / maxf(1.0, t_tot * 60.0)))
	L("  perché le CPU saltano: " + str(AIS.jr))
	L("  che fine fanno i colpi: " + str(main.bullets.fate))
	L("  uscite dai bordi (rimbalzo con danno): %d" % G.dbg.get("oob", 0))
	L("  vittorie per punto di partenza: " + str(wins))
	L("  elementi dell'arena usati: trampolini %d, portali %d, barili esplosi %d, presse a segno %d, fuochi a segno %d" % [G.dbg.get("use_pad", 0), G.dbg.get("use_portal", 0), G.dbg.get("use_barrel", 0), G.dbg.get("use_crush", 0), G.dbg.get("use_vent", 0)])
	save_log()
	get_tree().quit()

# =================================================================== prova delle meccaniche una per una

class Idle:
	func think(_p, _dt) -> Dictionary:
		return {"btn": {}, "press": {}, "move": Vector2.ZERO, "aim": Vector2.RIGHT, "aim_on": false}

## Tasti finti per le prove di movimento: move e salto impostati dalla prova.
class Pilot:
	var move := Vector2.ZERO
	var jump := false
	var jump_prev := false
	func think(_p, _dt) -> Dictionary:
		var st := {"btn": {"jump": jump}, "press": {"jump": jump and not jump_prev}, "move": move, "aim": Vector2.RIGHT, "aim_on": false}
		jump_prev = jump
		return st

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
		p.dash_t = 0.0; p.poison_t = 0.0; p.velocity = Vector2.ZERO; p.revive_t = 0.0
	a.apply_cards(ca); b.apply_cards(cb)
	a.hp = a.max_hp; b.hp = b.max_hp
	a.global_position = Vector2(600, 486); b.global_position = Vector2(890, 486)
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
	var head_y: float = ab[1].global_position.y - 24.0
	await _fly(10)
	head_y = ab[1].global_position.y - 24.0
	var bb: Dictionary = main.bullets.fire(ab[0], Vector2(740, head_y), Vector2(1800, 0), 20.0)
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
	main.bullets.fire(ab[0], Vector2(790, ab[1].center().y), Vector2(1200, 0), 55.0).grav = 0.0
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
	ck("caricatore + frullatore si sommano", int(S1.mag) == 9, "caricatore %d" % int(S1.mag))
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
	main.timer = 99.0      # la prova resta nel poligono: niente passaggio al duello dopo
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
		var off: Array = Cards.offer(rng, ["spettro", "laser", "volanti"], 5, 0.5)
		for id in off:
			if id in ["spettro", "laser", "volanti"]: bad += 1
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
	# 13) le carte si concatenano da sole
	var me
	var en
	# a) Esplosivo + Gomma: esplode all'impatto e a ogni rimbalzo
	for cs in [[["esplosivo"], 1], [["esplosivo", "gomma"], 3]]:
		ab = _mech_setup(cs[0], []); me = ab[0]; en = ab[1]
		en.global_position = Vector2(1040, 486)
		await _fly(5)
		main.bullets.clear(); main.gadgets.clear(); G.dbg.boom = 0
		var b0: Dictionary = main.bullets.fire(me, Vector2(480, 300), Vector2(-500, 1300), me.S.dmg)
		b0.life = 6.0
		for fr in 180:
			await _fly(1)
			if OS.get_environment("BTRACE") != "" and main.bullets.list.size() > 0 and fr % 3 == 0:
				var bq: Dictionary = main.bullets.list[0]
				print("  fr %d pos %s vel %s rimb %d boom %d" % [fr, str(bq.pos.round()), str(bq.vel.round()), bq.bounces, G.dbg.boom])
		ck("concatena: %s -> esplosioni" % ", ".join(cs[0]), G.dbg.boom >= cs[1], "%d (attese almeno %d)" % [G.dbg.boom, cs[1]])
	# b) Salsa Piccante + Pallettoni: un fuoco per chicco
	ab = _mech_setup(["scia_fuoco", "pallettoni", "pallettoni"], []); me = ab[0]
	await _fly(5)
	main.bullets.clear(); main.gadgets.clear()
	me.global_position = Vector2(640, 300); me.velocity = Vector2.ZERO; me.reset_physics_interpolation()
	me.aim = Vector2(-1, 0.6).normalized()
	me._shoot_once(false)
	await _fly(90)
	ck("concatena: salsa piccante + pallettoni -> più fuochi", main.gadgets.flames.size() >= 2, "%d fiamme" % main.gadgets.flames.size())
	# c) Corona + Veleno: i colpi della corona avvelenano
	ab = _mech_setup(["corona", "veleno"], []); me = ab[0]; en = ab[1]
	await _fly(5)
	main.bullets.clear(); main.gadgets.clear()
	en.global_position = me.global_position + Vector2(120, 0); en.reset_physics_interpolation()
	await _fly(3)
	me.trigger("parry")
	var got := false
	for k in 90:
		await get_tree().physics_frame
		if en.poison_t > 0.0:
			got = true
			break
	ck("concatena: corona + veleno -> la corona avvelena", got, "veleno %.1f" % en.poison_t)
	# e) Specchio + Esplosivo: il colpo rimandato esplode
	ab = _mech_setup(["specchio", "esplosivo"], []); me = ab[0]; en = ab[1]
	await _fly(5)
	main.bullets.clear()
	var eb: Dictionary = main.bullets.fire(en, me.center() + Vector2(80, 0), Vector2(-1300, 0), 50.0)
	me.parry_t = me.S.parry_t - 0.2
	me.try_parry(eb)
	ck("concatena: specchio + esplosivo -> rimandi bombe", eb.explode > 0.0 and eb.owner == me, "explode %.0f" % eb.explode)
	# f) Corona + Cercatore: i 6 colpi della corona inseguono
	ab = _mech_setup(["corona", "cercatore"], []); me = ab[0]
	await _fly(5)
	main.bullets.clear()
	me.trigger("parry")
	var hom := 0
	for b2 in main.bullets.list:
		if b2.homing > 0.0: hom += 1
	# a terra, il colpo della corona sparato verso il basso tocca subito il pavimento (non lo attraversa più)
	ck("concatena: corona + cercatore -> colpi a ricerca", hom >= 7, "%d" % hom)
	# g) Salto bomba + Fulmine: l'esplosione fulmina
	ab = _mech_setup(["salto_bomba", "fulmine"], []); me = ab[0]; en = ab[1]
	en.global_position = me.global_position + Vector2(200, 0)
	await _fly(5)
	main.gadgets.clear()
	en.hp = en.max_hp
	me.trigger("jump")
	ck("concatena: salto bomba + fulmine -> fulmina", main.gadgets.arcs.size() > 0 and en.hp < en.max_hp, "archi %d vita %d" % [main.gadgets.arcs.size(), int(en.hp)])
	# 16) fuoco: tante fiamme ma danno limitato (4 ogni 0,25 s)
	ab = _mech_setup(["scia_fuoco"], [])
	await _fly(5)
	for k in 60:
		main.gadgets.flames.append({"pos": ab[1].center() + Vector2(randf_range(-10, 10), 0), "owner": ab[0], "t": 1.8, "tick": 0.0})
	await _fly(60)
	ck("fuoco: danno limitato con tante fiamme", ab[1].hp > 75.0 and ab[1].hp < 95.0, "vita %d" % int(ab[1].hp))
	# 17) pallettoni su Spine: una raffica sola, non una per pallino
	ab = _mech_setup(["spine"], [])
	await _fly(5)
	ab[0].global_position = Vector2(1000, 120); ab[0].velocity = Vector2.ZERO
	main.bullets.clear()
	for k in 5:
		ab[0].hurt(3.0, Vector2.RIGHT, ab[1], Color.RED)
	await _fly(10)
	ck("pallettoni: spine una volta sola", main.bullets.list.size() == 5, "%d colpi" % main.bullets.list.size())
	# 18) movimento: doppio salto, aggrapparsi al muro, arrampicarsi saltando sul muro
	ab = _mech_setup([], [])
	var pl = ab[0]
	var pil := Pilot.new()
	var old_ai = pl.ai
	pl.ai = pil
	ab[1].global_position = Vector2(200, 486)
	pl.global_position = Vector2(1000, 486); pl.reset_physics_interpolation()     # niente piattaforme sopra la testa
	await _fly(20)
	var y0: float = pl.global_position.y
	pil.jump = true; await _fly(16); pil.jump = false; await _fly(1)
	var y1: float = pl.global_position.y
	pil.jump = true; await _fly(16); pil.jump = false; await _fly(1)
	var y2: float = pl.global_position.y
	ck("doppio salto: il secondo salto va più in alto", y2 < y1 - 60.0 and y1 < y0 - 120.0, "y %d -> %d -> %d" % [y0, y1, y2])
	await _fly(60)
	# un muro di prova alto in mezzo alla stanza
	var wb := StaticBody2D.new()
	wb.collision_layer = 1
	var wcs := CollisionShape2D.new()
	var wr := RectangleShape2D.new(); wr.size = Vector2(40, 700)
	wcs.shape = wr; wb.add_child(wcs)
	wb.position = Vector2(520, 160)
	main.add_child(wb)
	await _fly(2)
	pl.global_position = Vector2(460, 380); pl.velocity = Vector2.ZERO
	pl.reset_physics_interpolation()
	pil.move = Vector2(1, 0)
	for fr in 14:
		await _fly(1)
	var wx: float = pl.global_position.x
	await _fly(12)
	ck("aggrappato al muro: scivola piano", pl.wall == 1 and pl.velocity.y <= 125.0 and not pl.is_on_floor(), "muro %d vy %d x %d" % [pl.wall, pl.velocity.y, wx])
	ck("toccare il muro ridà il doppio salto", pl.air_jumps == int(pl.S.air_jumps), "salti %d" % pl.air_jumps)
	var yw: float = pl.global_position.y
	for r in 4:
		pil.jump = true; await _fly(12); pil.jump = false; await _fly(10)
	ck("si sale saltando sul muro", pl.global_position.y < yw - 120.0, "y %d -> %d" % [yw, pl.global_position.y])
	pil.move = Vector2.ZERO
	pl.ai = old_ai
	wb.queue_free()
	# ===== 19) carte e combo della 4.0
	var idle := Idle.new()
	# Crosta di Pane: il primo colpo non fa niente, il secondo sì
	ab = _mech_setup([], ["corazza"]); me = ab[0]; en = ab[1]
	en.ai = idle; me.ai = idle
	en.spawn_at(Vector2(890, 486)); en.invuln = 0.0
	var h0: float = en.hp
	en.hurt(55.0, Vector2.RIGHT, me, Color.RED)
	var h1: float = en.hp
	en.hurt(55.0, Vector2.RIGHT, me, Color.RED)
	ck("crosta di pane: primo colpo annullato, secondo no", h1 == h0 and en.hp < h1, "%d -> %d -> %d" % [h0, h1, en.hp])
	# Oliva in Fronte: colpo alto = doppio
	ab = _mech_setup(["testa"], []); me = ab[0]; en = ab[1]
	en.ai = idle; me.ai = idle
	var hb: Dictionary = main.bullets.make(me, en.center(), Vector2(900, 0), 30.0)
	en.hp = en.max_hp
	main.bullets.impact_player(hb, en, en.center() + Vector2(0, 12), Vector2.RIGHT)
	var d_low: float = en.max_hp - en.hp
	en.hp = en.max_hp
	hb = main.bullets.make(me, en.center(), Vector2(900, 0), 30.0)
	main.bullets.impact_player(hb, en, en.center() + Vector2(0, -14), Vector2.RIGHT)
	var d_high: float = en.max_hp - en.hp
	ck("oliva in fronte: in testa danno doppio", d_high >= d_low * 1.9 and d_low > 0.0, "corpo %d testa %d" % [d_low, d_high])
	# Chiodi: il colpo sul muro lascia un chiodo che punge
	ab = _mech_setup(["chiodi"], []); me = ab[0]; en = ab[1]
	en.ai = idle; me.ai = idle
	var nb: Dictionary = main.bullets.make(me, Vector2(700, 500), Vector2(0, 900), 50.0)
	var gy: float = en.global_position.y + 19.0 * 0.75
	main.bullets.impact_wall(nb, Vector2(en.global_position.x, gy), Vector2.UP, null)
	var nn: int = main.gadgets.nails.size()
	en.hp = en.max_hp
	await _fly(3)
	ck("chiodi: resta un chiodo e punge chi lo tocca", nn == 1 and en.hp < en.max_hp and main.gadgets.nails.is_empty(), "chiodi %d vita %d" % [nn, en.hp])
	# Doppia Fetta: un colpo avanti e uno indietro
	ab = _mech_setup(["doppia_fetta"], []); me = ab[0]
	me.ai = idle; ab[1].ai = idle
	main.bullets.clear()
	me.aim = Vector2.RIGHT
	me._shoot_once(false)
	var nfw := 0; var nbk := 0
	for bq in main.bullets.list:
		if bq.vel.x > 0: nfw += 1
		else: nbk += 1
	ck("doppia fetta: un colpo per parte", nfw == 1 and nbk == 1, "avanti %d dietro %d" % [nfw, nbk])
	# Pasta Lievitata: il colpo cresce volando
	ab = _mech_setup(["lievito"], []); me = ab[0]
	me.ai = idle; ab[1].ai = idle
	main.bullets.clear()
	var gb: Dictionary = main.bullets.fire(me, Vector2(560, 240), Vector2(0, -200), 50.0)
	gb.grav = 0.0
	var gr0: float = gb.r
	var grm := 0.0; var gdm := 0.0
	for k in 60:
		await get_tree().physics_frame
		if gb.life > 0.0:
			grm = maxf(grm, gb.r); gdm = maxf(gdm, gb.dmg)
	ck("pasta lievitata: il colpo cresce", grm > gr0 * 1.5 and gdm > 50.0 * 1.4, "raggio %.1f -> %.1f danno %.0f età %.2f" % [gr0, grm, gdm, gb.age])
	# Espresso Ricarica: scattare ricarica
	ab = _mech_setup(["espresso"], []); me = ab[0]
	me.ai = idle; ab[1].ai = idle
	me.ammo = 0; me.reload_t = 1.0
	me._dash(Vector2.RIGHT)
	ck("espresso: lo scatto ricarica", me.ammo == int(me.S.mag) and me.reload_t <= 0.0, "colpi %d" % me.ammo)
	# Molle di Gelatina + Salto Fagiolo = combo Pogo: cadere in testa fa danno ed esplode
	ab = _mech_setup(["molle", "salto_bomba"], []); me = ab[0]; en = ab[1]
	me.ai = idle; en.ai = idle
	ck("combo pogo riconosciuta", me.combos.has("pogo"), str(me.combos))
	en.global_position = Vector2(700, 486); en.reset_physics_interpolation()
	me.global_position = Vector2(700, 380); me.velocity = Vector2(0, 600); me.reset_physics_interpolation()
	var b0: int = G.dbg.get("boom", 0)
	for k in 30:
		await get_tree().physics_frame
		if en.hp < en.max_hp:
			break
	ck("molle: atterrare in testa fa danno e rimbalza", en.hp < en.max_hp and me.velocity.y < 0.0, "vita %d vy %d" % [en.hp, me.velocity.y])
	ck("pogo: l'atterraggio esplode", int(G.dbg.get("boom", 0)) > b0, "esplosioni %d" % (int(G.dbg.get("boom", 0)) - b0))
	# Castello di Panettone: la crosta torna
	ab = _mech_setup(["cuore", "corazza"], []); me = ab[0]
	me.ai = idle; ab[1].ai = idle
	me.spawn_at(Vector2(600, 486)); me.invuln = 0.0
	me.hurt(30.0, Vector2.RIGHT, ab[1], Color.RED)
	var c_after: int = me.crust_n
	await _fly(370)
	ck("castello di panettone: la crosta si riforma", c_after == 0 and me.crust_n == 1, "crosta %d -> %d" % [c_after, me.crust_n])
	# Camomilla: fermo = colpo caricato
	ab = _mech_setup(["cerotto"], []); me = ab[0]
	me.ai = idle; ab[1].ai = idle
	await _fly(45)
	main.bullets.clear()
	me.aim = Vector2.RIGHT
	me._shoot_once(false)
	var cdm: float = main.bullets.list[0].dmg if main.bullets.list.size() > 0 else 0.0
	ck("camomilla: fermo, il colpo fa +60%", cdm > 55.0 * 1.5, "danno %.0f" % cdm)
	# rimonta: chi è indietro di 2 trova una carta che chiude una combo
	var okc := 0
	for k in 100:
		var off2: Array = Cards.offer(rng, ["gomma"], 5, 1.0, 2)
		if off2.has("esplosivo") or off2.has("fulmine"): okc += 1
	ck("rimonta: la carta che chiude la combo c'è sempre", okc == 100, "%d/100" % okc)
	var fam_bad := 0
	for k in 300:
		var fs := {}
		for id in Cards.offer(rng, [], 5):
			fs[Cards.by_id(id)[2]] = true
		if fs.size() < 3: fam_bad += 1
	ck("offerte con almeno 3 famiglie", fam_bad == 0, "%d su 300 no" % fam_bad)
	# tetto alle esplosioni nello stesso istante
	ab = _mech_setup([], []); me = ab[0]
	var bb0: int = G.dbg.get("boom", 0)
	for k in 40:
		main.gadgets.explosion(Vector2(300, 200), 40.0, 1.0, me, Color.RED)
	ck("massimo 12 esplosioni per fotogramma", int(G.dbg.get("boom", 0)) - bb0 == 12, "%d" % (int(G.dbg.get("boom", 0)) - bb0))
	L("FINE PROVE MECCANICHE: errori %d" % fails)
	print("MECH ", "OK" if fails == 0 else "FALLITO")
	get_tree().quit()

# ===================================================================== telefoni (guidato da tools/phones_test.py)
## Il programma di prova in Python fa la parte dei telefoni; qui si scrive lo stato del gioco in state.json
## e si eseguono i comandi di cmd.txt (foto, riavvio del server, joystick fisico simulato).

var _cmd_seen := 0

func _phonetest_tick() -> void:
	if true:
		var st := {"f": f, "state": main.state, "mode": main.mode, "slots": [], "players": [], "virt": {}, "sessions": [],
			"running": Phones.running, "port": Phones.port, "code": Phones.code, "url": Phones.url()}
		for sl in main.slots:
			st.slots.append(null if sl == null else {"dev": sl.dev, "name": sl.get("name", ""), "cpu": sl.cpu, "shape": sl.shape, "color": sl.color})
		for p in main.players:
			st.players.append({"idx": p.idx, "dev": p.dev, "x": p.global_position.x, "y": p.global_position.y,
				"vx": p.velocity.x, "vy": p.velocity.y, "alive": p.alive, "name": main.pname_of(p)})
		for d in Pads.virt.keys():
			var v: Dictionary = Pads.virt[d]
			st.virt[str(d)] = {"on": v.on, "b": v.b.keys(), "ax": v.ax.values(), "name": v.name,
				"held_jump": Pads.held(d, "jump"), "move": [Pads.get_state(d).move.x, Pads.get_state(d).move.y]}
		for s2 in Phones.sessions.values():
			st.sessions.append({"id": s2.id, "dev": s2.dev, "online": s2.online, "ready": s2.ready, "name": s2.name})
		var fa := FileAccess.open(out + "/state.tmp", FileAccess.WRITE)
		fa.store_string(JSON.stringify(st))
		fa.close()
		DirAccess.rename_absolute(out + "/state.tmp", out + "/state.json")
	if f % 6 == 0 and FileAccess.file_exists(out + "/cmd.txt"):
		var lines := FileAccess.get_file_as_string(out + "/cmd.txt").split("\n", false)
		for i in range(_cmd_seen, lines.size()):
			var c := lines[i].strip_edges().split(" ")
			L("comando: " + lines[i])
			match c[0]:
				"shot": shot(c[1])
				"restart": Phones.stop(); Phones.start()
				"stop": Phones.stop()
				"start": Phones.start()
				"padbtn": btn(int(c[1]), int(c[2]), c[3] == "1")
				"padaxis": axis(int(c[1]), int(c[2]), float(c[3]))
				"quit": save_log(); get_tree().quit()
		_cmd_seen = lines.size()


## Partita vera tra due CPU dal flusso normale (carte comprese), per il video di prova.
func _show() -> void:
	main._stop_demo()
	if OS.get_environment("SHOW_ALL") != "":
		await _show_all()
		return
	main.mode = "duel"
	main.slots = [null, null, null, null]
	main.conf.cpu = 2
	main.conf.lvl = 2
	main.conf.rounds = int(OS.get_environment("SHOW_ROUNDS")) if OS.get_environment("SHOW_ROUNDS") != "" else 3
	main.conf.world = -1
	main.start_match()
	var last := ""
	while f < 60 * 600:
		await get_tree().physics_frame
		if main.state != last:
			last = main.state
			L("stato " + last)
		if f == 100 or f == 700 or f == 1500:
			shot("show_%d" % f)
		if OS.get_environment("SHOW_QUICK") != "" and f > 1600:
			break
		if main.state == "match_end":
			await _fly(240)
			break
	L("FINE SHOW")
	save_log()
	get_tree().quit()


## Video: 4 CPU, un round su ogni arena, con qualche carta a testa per vedere le abilità.
func _show_all() -> void:
	main.mode = "cpu"
	main.conf.rounds = 999
	main.end_enabled = false
	main.slots = []
	for i in 4:
		main.slots.append({"dev": -10 - i, "shape": [0, 3, 5, 6][i], "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 4:
		main._make_player(i)
	var builds := [["gomma", "esplosivo"], ["lievito", "gelo", "doppia_fetta"], ["molle", "salto_bomba", "chiodi"], ["cecchino", "testa", "cuore", "corazza"]]
	var show_lst: Array = range(Maps.count())
	if OS.get_environment("SHOW_LIST") != "":
		show_lst = Array(OS.get_environment("SHOW_LIST").split(",")).map(func(x): return int(x))
	for r: int in show_lst:
		for i in 4:
			main.players[i].apply_cards(builds[(i + r) % 4] if r >= 1 else [])
			main.players[i].score = 0
		main.round_n = r
		main.round_won = true
		main.next_round(Maps.build(r / Maps.N, r % Maps.N))
		var fr := 0
		var cap := int(OS.get_environment("SHOW_CAP")) if OS.get_environment("SHOW_CAP") != "" else 20
		while fr < 60 * cap:
			await get_tree().physics_frame
			fr += 1
			if main.state in ["round_end", "cards", "match_end"]:
				break
		L("arena %d %s: %.1f s" % [r, main.cur_map.get("name", "?"), fr / 60.0])
		for k in 120:
			if main.state != "round_end":
				break
			await get_tree().physics_frame
		main.state = "play"
	L("FINE SHOW")
	save_log()
	get_tree().quit()


# =================================================================== fisica e collisioni
func _wall(r: Rect2, layer := 1) -> StaticBody2D:
	var wb := StaticBody2D.new()
	wb.collision_layer = layer
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new(); sh.size = r.size
	cs.shape = sh; cs.position = r.size / 2.0
	if layer == 4:
		cs.one_way_collision = true
	wb.add_child(cs); wb.position = r.position
	main.add_child(wb)
	return wb

func _fisica() -> void:
	main._stop_demo()
	main.mode = "cpu"
	main.slots = []
	for i in 2:
		main.slots.append({"dev": -10 - i, "shape": i, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 2:
		main._make_player(i)
	main.round_n = 0
	main.conf.rounds = 99
	main.next_round(Maps.training())
	for p in main.players:
		p.ai = Idle.new()
	await _fly(150)
	main.targets_node.list.clear()
	var ab := _mech_setup([], [])
	var a = ab[0]; var b = ab[1]
	# 1) sparare attaccati a un muro: il colpo non deve passare dall'altra parte
	var w1 := _wall(Rect2(500, 100, 40, 500))
	await _fly(2)
	var leaks := 0
	for k in 8:
		ab = _mech_setup([], [])
		a.global_position = Vector2(500 - 14 - k * 3, 486); a.reset_physics_interpolation()
		b.global_position = Vector2(700, 486); b.reset_physics_interpolation()
		await _fly(8)
		a.aim = Vector2(1, -0.05 * k).normalized()
		var bl: Dictionary = main.bullets.fire(a, a.muzzle(), a.aim * 1800.0, 20.0)
		bl.grav = 0.0
		await _fly(30)
		if b.hp < b.max_hp:
			leaks += 1
	w1.queue_free()
	w1 = _wall(Rect2(500, 100, 12, 500))
	await _fly(2)
	var leaks2 := 0
	var mz := Vector2.ZERO
	for k in 8:
		ab = _mech_setup([], [])
		a.global_position = Vector2(500 - 14 - k * 2, 486); a.reset_physics_interpolation()
		b.global_position = Vector2(560, 486); b.reset_physics_interpolation()
		await _fly(8)
		a.aim = Vector2(1, -0.05 * k).normalized()
		mz = a.muzzle()
		main.bullets.fire(a, a.muzzle(), a.aim * 1800.0, 20.0).grav = 0.0
		await _fly(30)
		if b.hp < b.max_hp:
			leaks2 += 1
	ck("muro sottile, l'arma sporge oltre: il colpo non passa", leaks2 == 0, "%d su 8 (bocca %s, muro 500-512)" % [leaks2, str(mz.round())])
	ck("sparare attaccati al muro: il colpo non passa", leaks == 0, "%d colpi su 8 passati attraverso il muro (bocca dell'arma %s, muro da x 500)" % [leaks, str(a.muzzle().round())])
	w1.queue_free()
	# 2) colpo velocissimo contro un muro sottile
	var w2 := _wall(Rect2(740, 100, 14, 500))
	await _fly(2)
	ab = _mech_setup([], [])
	a.global_position = Vector2(500, 486); b.global_position = Vector2(900, 486)
	a.reset_physics_interpolation(); b.reset_physics_interpolation()
	await _fly(8)
	for k in 5:
		main.bullets.fire(a, a.center() + Vector2(40, 0), Vector2(5000, 0), 10.0).grav = 0.0
		await _fly(6)
	await _fly(20)
	ck("colpo velocissimo contro muro sottile: si ferma", b.hp == b.max_hp, "vita %d" % int(b.hp))
	w2.queue_free()
	# 3) ripiano sottile delle arene (come lo costruisce il mondo): il colpo si ferma, come per gli omini
	var w3: StaticBody2D = main.world._plat_body(Rect2(740, 100, 14, 500))
	await _fly(2)
	ab = _mech_setup([], [])
	a.global_position = Vector2(500, 486); b.global_position = Vector2(900, 486)
	a.reset_physics_interpolation(); b.reset_physics_interpolation()
	await _fly(8)
	for k in 4:
		main.bullets.fire(a, a.center() + Vector2(40, 0), Vector2(1200 + k * 900, 0), 10.0).grav = 0.0
		await _fly(8)
	await _fly(30)
	ck("ripiano sottile: i colpi si fermano (si vede pieno, è pieno)", b.hp == b.max_hp, "vita %d" % int(b.hp))
	w3.queue_free()
	# 4) caduta velocissima su un pavimento sottile
	var w4 := _wall(Rect2(960, 300, 150, 14))
	await _fly(2)
	ab = _mech_setup([], [])
	var landed := 0
	for k in 6:
		a.global_position = Vector2(1035, -60 + k * 20); a.velocity = Vector2(0, 1500 + k * 400); a.reset_physics_interpolation()
		await _fly(50)
		if a.global_position.y < 310.0 and a.is_on_floor():
			landed += 1
		L("   caduta %d: y %.1f pavimento %s vel %s" % [k, a.global_position.y, str(a.is_on_floor()), str(a.velocity.round())])
	ck("caduta velocissima su pavimento sottile: si atterra", landed == 6, "%d su 6, ultima y %d" % [landed, a.global_position.y])
	w4.queue_free()
	await _fly(2)
	# 5) portali di tutte le arene: chi ci finisce dentro da ogni direzione non deve restare in un giro
	var nport := 0
	for w in 5:
		for idx in Maps.N:
			var pm: Dictionary = Maps.build(w, idx)
			var ports: Array = pm.feats.filter(func(f): return f.k == "portal")
			if ports.is_empty():
				continue
			main.round_n = 0
			main.next_round(pm)
			await _fly(100)
			for p in main.players:
				p.ai = Idle.new()
			for f in ports:
				var mouths := [f.a] if f.get("one", false) else [f.a, f.b]
				for mo in mouths:
					for v in [Vector2(0, 600), Vector2(500, 0), Vector2(-500, 0), Vector2(0, -700)]:
						# se nel frattempo un round è finito e il gioco ha caricato un'altra arena, si ricarica quella giusta
						if main.world.data.name != pm.name or main.state != "play":
							main.round_n = 0
							main.next_round(pm)
							await _fly(100)
							for p in main.players:
								p.ai = Idle.new()
						for p in main.players:
							p.hp = p.max_hp
						a.revive_t = 0.0; a.alive = true; a.hp = a.max_hp
						a.portal_cd = 0.0; a.portal_log.clear()
						a.global_position = (mo as Vector2) - (v as Vector2).normalized() * 34.0 - (a.center() - a.global_position)
						a.velocity = v
						a.reset_physics_interpolation()
						var tele := 0
						var last: Vector2 = a.global_position
						var oob0: int = G.dbg.get("oob", 0)
						var p_land := false
						for fr in 240:
							await get_tree().physics_frame
							if a.global_position.distance_to(last) > 120.0:
								tele += 1
							last = a.global_position
							if tele >= 1 and a.is_on_floor():
								p_land = true
							if not a.alive:
								break
						var fell: bool = G.dbg.get("oob", 0) != oob0
						nport += 1
						if main.world.data.name != pm.name:
							L("   attenzione: durante la prova l'arena è cambiata")
						ck("portale %s bocca %s entrando con %s: un passaggio, si atterra, non si cade (passaggi %d)" % [pm.name, str((mo as Vector2).round()), str(v), tele], tele == 1 and p_land and not fell, "posizione finale %s a terra %s caduto %s" % [str(a.global_position.round()), str(p_land), str(fell)])
	L("INFO  prove sui portali: %d" % nport)
	# un colpo dentro un portale esce dall'altra parte nella direzione della bocca
	var tp: Dictionary = Maps.build(3, 3)
	main.next_round(tp)
	await _fly(100)
	for p in main.players:
		p.ai = Idle.new()
	var pf: Dictionary = tp.feats.filter(func(f): return f.k == "portal")[0]
	var bl2: Dictionary = main.bullets.fire(b, (pf.a as Vector2) + Vector2(60, 0), Vector2(-900, 0), 5.0)
	bl2.grav = 0.0
	await _fly(4)
	ck("colpo nel portale: esce dalla bocca d'arrivo nella sua direzione", bl2.pos.distance_to(pf.b) < 150.0 and signf(bl2.vel.x) == signf(pf.db.x), "pos %s vel %s" % [str(bl2.pos.round()), str(bl2.vel.round())])
	# 6) fluidità: 4 CPU che combattono, tempo di ogni passo di fisica
	main.slots = []
	for i in 4:
		main.slots.append({"dev": -10 - i, "shape": i * 2, "color": i, "cpu": true, "lvl": 2})
	main._clear_players()
	for i in 4:
		main._make_player(i)
	var times: Array = []
	var worst := {}
	for r in 6:
		main.round_n = r
		main.next_round(Maps.build(r % Maps.WORLDS.size(), (r * 3) % Maps.N))
		var t_prev := Time.get_ticks_usec()
		for fr in 60 * 15:
			await get_tree().physics_frame
			var now := Time.get_ticks_usec()
			var ms := (now - t_prev) / 1000.0
			t_prev = now
			if main.state == "play":
				times.append(ms)
				if ms > worst.get("ms", 0.0):
					worst = {"ms": ms, "fr": fr, "map": main.world.map_name if "map_name" in main.world else str(r), "bullets": main.bullets.list.size()}
			if main.state == "round_end" and fr > 60:
				break
	times.sort()
	var n := times.size()
	var avg := 0.0
	for x in times: avg += x
	avg /= maxf(1, n)
	var over := times.filter(func(x): return x > 16.7).size()
	L("INFO  passi di gioco misurati %d · medio %.2f ms · 99%% sotto %.2f ms · massimo %.2f ms · sopra 16,7 ms: %d" % [n, avg, times[int(n * 0.99)] if n > 0 else 0.0, times[n - 1] if n > 0 else 0.0, over])
	L("INFO  passo più lento: %s" % str(worst))
	L("FINE PROVE FISICA: errori %d" % fails)
	print("FISICA ", "OK" if fails == 0 else "FALLITO")
	save_log()
	get_tree().quit()
