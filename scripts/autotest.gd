extends Node
## Prova automatica: tre joystick simulati (Xbox, DualSense, uno generico sconosciuto) guidati da script.
## Usa gli stessi eventi di input di Godot dei joystick veri. Avvio: godot -- --autotest=<cartella>

var main: Node
var f := 0
var out := "user://autotest"
var script_q: Array = []   # [frame, Callable]
var bots := {}             # dev -> true se il bot gioca
var parry_hold := {}
var log_lines: Array = []

func _ready() -> void:
	process_priority = -100
	process_physics_priority = -100
	var a: String = OS.get_cmdline_user_args()[0]
	if a.contains("="):
		out = a.split("=")[1]
	DirAccess.make_dir_recursive_absolute(out)
	Pads.test_pads = {
		0: {"name": "Xbox Wireless Controller", "known": true},
		1: {"name": "DualSense Wireless Controller", "known": true},
		2: {"name": "USB Joystick generico", "known": false},
	}
	Pads.clear_custom(2)
	G.settings = {"shake": 1.0, "flash": true, "rumble": true, "deadzone": 0.18, "fullscreen": false}
	_plan()

func L(s: String) -> void:
	var line := "[%5.1fs] %s" % [f / 60.0, s]
	print(line)
	log_lines.append(line)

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
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	L("foto " + name)

func _plan() -> void:
	var t := 30
	# 1) joystick sconosciuto: entra e parte la configurazione guidata
	tap(t, 2, 4); at(t + 20, func(): L("stato " + main.state + " (atteso wizard)"); shot("01_wizard"))
	t += 40
	push_axis(t, 2, 0, 1.0); t += 20
	push_axis(t, 2, 1, 1.0); t += 20
	push_axis(t, 2, 3, 1.0); t += 20
	push_axis(t, 2, 4, 1.0); t += 20
	for b in [2, 7, 6, 1, 3, 9]:
		tap(t, 2, b); t += 20
	at(t + 10, func():
		L("dopo wizard: stato " + main.state + ", slot0 = " + str(main.slots[0]))
		L("mappa salvata: " + str(Pads.custom.get(Pads.guid(2), {}).keys())))
	t += 20
	# il generico si muove con la sua mappatura e poi esce (tasto 1 = scatto/indietro)
	at(t, func(): axis(2, 0, 1.0)); at(t + 30, func(): axis(2, 0, 0.0); L("generico x = %d (si è mosso)" % main.players[0].global_position.x)); t += 40
	tap(t, 2, 1); t += 30
	at(t, func(): L("generico uscito: slot0 = " + str(main.slots[0])))
	# 2) Xbox e DualSense entrano
	tap(t, 0, JOY_BUTTON_A); tap(t + 15, 1, JOY_BUTTON_A); t += 40
	push_axis(t, 1, JOY_AXIS_LEFT_X, 1.0, 4); t += 20       # P2 cambia forma
	push_axis(t, 0, JOY_AXIS_LEFT_Y, 1.0, 4); t += 30       # P1 cambia colore
	at(t, func(): shot("02_lobby"); L("slot " + str(main.slots)))
	t += 10
	tap(t, 0, JOY_BUTTON_START); t += 20
	at(t, func(): L("stato " + main.state + " modo " + main.mode); bots[0] = true; bots[1] = true)
	# 3) duello giocato dai bot
	for k in [90, 200, 400, 700, 1000, 1300]:
		at(t + k, func(): shot("03_duel_%04d" % (t + k)))
	at(t + 1100, func(): G.cam.focus(main.players[0].center(), 1.0))
	at(t + 1150, func(): shot("07_closeup"))
	t += 1500
	at(t, func(): bots.clear(); _release_all(); L("punteggio " + str(main.players.map(func(p): return p.score))))
	# 4) pausa con il DualSense, cambia le scosse, riprende
	tap(t + 10, 1, JOY_BUTTON_START)
	at(t + 30, func(): L("stato " + main.state + " (attesa pausa)"); shot("04_pause"))
	push_axis(t + 40, 1, JOY_AXIS_LEFT_Y, 1.0, 4)
	tap(t + 60, 1, JOY_BUTTON_A)
	at(t + 75, func(): L("scosse ora %.2f" % G.settings.shake))
	tap(t + 90, 1, JOY_BUTTON_START)
	at(t + 110, func(): L("stato " + main.state + " (atteso play)"))
	t += 130
	# 5) torna in lobby: P2 esce, P1 si allena
	tap(t, 0, JOY_BUTTON_START)
	for k in 7:
		push_axis(t + 20 + k * 12, 0, JOY_AXIS_LEFT_Y, 1.0, 4)
	tap(t + 120, 0, JOY_BUTTON_A)
	at(t + 140, func(): L("stato " + main.state + " (attesa lobby)"))
	tap(t + 160, 1, JOY_BUTTON_B)
	tap(t + 190, 0, JOY_BUTTON_START)
	at(t + 210, func(): L("stato " + main.state + " modo " + main.mode); bots[0] = true)
	for k in [100, 400, 700]:
		at(t + 210 + k, func(): shot("05_training_%d" % k))
	t += 1000
	at(t, func(): bots.clear(); _release_all(); L("bersagli abbattuti %d" % main.targets_hit))
	# 6) scollegamento del joystick durante il gioco
	at(t + 20, func(): Pads.test_pads.erase(0); Pads._on_joy(0, false))
	at(t + 40, func(): L("stato " + main.state + " (atteso lost)"); shot("06_lost"))
	at(t + 60, func(): Pads.test_pads[0] = {"name": "Xbox Wireless Controller", "known": true})
	at(t + 80, func(): L("stato " + main.state + " (atteso play)"))
	at(t + 100, func():
		var fa := FileAccess.open(out + "/log.txt", FileAccess.WRITE)
		fa.store_string("\n".join(log_lines))
		get_tree().quit())

func _release_all() -> void:
	for d in [0, 1]:
		for a in 6:
			axis(d, a, 0.0)
		for b in 16:
			btn(d, b, false)

func _physics_process(_d: float) -> void:
	f += 1
	for e in script_q:
		if e[0] == f:
			e[1].call()
	for dev in bots.keys():
		_bot(dev)

func _bot(dev: int) -> void:
	var me: Node = null
	for p in main.players:
		if p.dev == dev: me = p
	if me == null or not me.alive or main.state != "play":
		return
	var tgt := Vector2.INF
	var en: Node = null
	for p in main.players:
		if p != me and p.alive:
			en = p; tgt = p.center()
	if en == null:
		var bd := INF
		for t in main.targets_node.list:
			if t.dead <= 0.0 and me.center().distance_to(t.pos) < bd:
				bd = me.center().distance_to(t.pos); tgt = t.pos
	var mx := 0.0
	if tgt != Vector2.INF:
		var dx: float = tgt.x - me.global_position.x
		var want := 420.0 + sin(f * 0.013 + dev * 2.0) * 220.0
		if absf(dx) > want + 80.0: mx = signf(dx)
		elif absf(dx) < want - 80.0: mx = -signf(dx)
		if randf() < 0.02: mx = -mx
		var d: Vector2 = tgt - me.center()
		var aim: Vector2 = d.normalized()
		aim.y -= d.length() * 0.00014 * absf(aim.x)   # compensa la caduta del colpo
		aim = aim.normalized()
		axis(dev, JOY_AXIS_RIGHT_X, aim.x); axis(dev, JOY_AXIS_RIGHT_Y, aim.y)
		axis(dev, JOY_AXIS_TRIGGER_RIGHT, 1.0 if randf() < 0.55 and me.ammo > 0 else 0.0)
		if tgt.y < me.center().y - 120.0 and randf() < 0.04 or randf() < 0.012:
			btn(dev, JOY_BUTTON_A, true)
		elif randf() < 0.3:
			btn(dev, JOY_BUTTON_A, false)
	axis(dev, JOY_AXIS_LEFT_X, mx)
	if randf() < 0.006:
		btn(dev, JOY_BUTTON_B, true)
	else:
		btn(dev, JOY_BUTTON_B, false)
	# parata: se un colpo nemico sta arrivando
	var threat := false
	for b in main.bullets.list:
		if b.owner != me and (b.pos as Vector2).distance_to(me.center()) < 150.0 and (b.vel as Vector2).dot(me.center() - b.pos) > 0.0:
			threat = true
	if threat and randf() < 0.6:
		parry_hold[dev] = 4
	if parry_hold.get(dev, 0) > 0:
		parry_hold[dev] -= 1
		axis(dev, JOY_AXIS_TRIGGER_LEFT, 1.0)
	else:
		axis(dev, JOY_AXIS_TRIGGER_LEFT, 0.0)
