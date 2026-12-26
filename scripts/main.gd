extends Node2D
## Pandemonio — fase 1 (stanza grigia). Ingresso giocatori, allenamento o duello, pausa e configurazione comandi.

const PlayerS := preload("res://scripts/player.gd")
const COLORS := [Color(1.0, 0.27, 0.66), Color(0.2, 0.82, 1.0), Color(1.0, 0.8, 0.22), Color(0.4, 1.0, 0.5), Color(0.72, 0.47, 1.0), Color(1.0, 0.5, 0.18)]
const SHAPES := ["tri", "cube", "capsule", "hex"]
const SHAPE_NAMES := {"tri": "Triangolo", "cube": "Cubo", "capsule": "Capsula", "hex": "Esagono"}

var state := "lobby"
var mode := "training"
var slots: Array = [null, null]      # {"dev": int, "shape": int, "color": int}
var players: Array = []
var room: Node2D
var bullets: Node2D
var targets_node: Node2D
var players_node: Node2D
var cam: Camera2D
var hud: Control
var play_time := 0.0
var targets_hit := 0

# pausa
var pause_dev := -1
var menu_i := 0
# configurazione comandi
var wiz := {}
var wiz_return := "lobby"
# controller scollegato
var lost_player: Node = null
var toasts: Array = []

func _ready() -> void:
	randomize()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CANVAS
	e.glow_enabled = true
	e.glow_intensity = 0.9
	e.glow_strength = 1.0
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 0.75
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.set_glow_level(0, 0.0)
	e.set_glow_level(1, 1.0)
	e.set_glow_level(2, 0.8)
	e.set_glow_level(3, 0.5)
	env.environment = e
	add_child(env)

	room = preload("res://scripts/room.gd").new()
	add_child(room)
	targets_node = preload("res://scripts/targets.gd").new()
	add_child(targets_node)
	var fx := preload("res://scripts/fx.gd").new()
	fx.setup(false)
	add_child(fx)
	G.fx = fx
	players_node = Node2D.new()
	add_child(players_node)
	bullets = preload("res://scripts/bullets.gd").new()
	bullets.main = self
	add_child(bullets)
	var fxa := preload("res://scripts/fx.gd").new()
	fxa.setup(true)
	add_child(fxa)
	G.fx_add = fxa
	cam = preload("res://scripts/cam.gd").new()
	add_child(cam)
	cam.make_current()
	G.cam = cam
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	hud = preload("res://scripts/hud.gd").new()
	hud.main = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	G.hud = hud
	cam.snap_to(room.SIZE * 0.5, 1.2)
	Pads.device_connected.connect(_on_dev_connected)
	Pads.device_lost.connect(_on_dev_lost)
	if OS.get_cmdline_user_args().size() > 0 and OS.get_cmdline_user_args()[0].begins_with("--autotest"):
		var t := preload("res://scripts/autotest.gd").new()
		t.main = self
		add_child(t)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		G.settings.fullscreen = not G.settings.fullscreen
		G.apply_window()
		G.save_settings()

func toast(t: String) -> void:
	toasts.append({"t": t, "life": 3.0})

func _on_dev_connected(dev: int) -> void:
	toast("Joystick collegato: " + Pads.dev_name(dev))

func _on_dev_lost(dev: int) -> void:
	toast("Joystick scollegato")
	if state == "lobby":
		for i in 2:
			if slots[i] != null and slots[i].dev == dev:
				slots[i] = null
				_sync_lobby_players()
	elif state == "play" or state == "pause":
		for p in players:
			if p.dev == dev:
				lost_player = p
				state = "lost"
				return
	elif state == "wizard" and wiz.get("dev", -99) == dev:
		_wizard_end(false)

# =================================================================== ciclo

func _physics_process(delta: float) -> void:
	G.space = get_world_2d().direct_space_state
	Pads.poll()
	for t in toasts:
		t.life -= delta
	toasts = toasts.filter(func(t): return t.life > 0.0)
	var st0 := state
	match state:
		"lobby": _lobby()
		"pause": _pause_menu()
		"wizard": _wizard()
		"lost": _lost()
	var dt := 0.0
	if state == "play" or state == "lobby":
		dt = G.advance(delta)
	if state == "play" and st0 == "play":
		for p in players:
			if Pads.pressed(p.dev, "start"):
				_open_pause(p.dev)
				return
		play_time += dt
		if dt > 0.0:
			for p in players:
				p.step(dt)
			_separate()
			_respawns(dt)
			bullets.step(dt)
			targets_node.step(dt)
	elif state == "lobby" and dt > 0.0:
		for p in players:
			p.step(dt)
	G.fx.step(dt)
	G.fx_add.step(dt)
	var pts := []
	for p in players:
		if p.alive:
			pts.append(p.center())
	var view := get_viewport_rect().size
	cam.update_cam(delta, pts if state != "lobby" else [], room.SIZE, view)

func _separate() -> void:
	if players.size() < 2:
		return
	var a: Node = players[0]
	var b: Node = players[1]
	if not a.alive or not b.alive:
		return
	var d: Vector2 = b.global_position - a.global_position
	if d.length() < 44.0 and absf(d.y) < 50.0:
		var push := signf(d.x) if absf(d.x) > 0.5 else 1.0
		a.velocity.x -= push * 60.0
		b.velocity.x += push * 60.0

func _respawns(dt: float) -> void:
	for p in players:
		if p.alive:
			continue
		p.respawn_t -= dt
		if p.respawn_t <= 0.0:
			var best: Vector2 = room.spawns[0]
			var bd := -1.0
			for s in room.spawns:
				var md := 99999.0
				for q in players:
					if q != p and q.alive:
						md = minf(md, s.distance_to(q.global_position))
				if md > bd:
					bd = md; best = s
			p.spawn_at(best)
			Sfx.play("spawn", -4.0)
			G.fx_add.ring(p.center(), 10.0, 90.0, p.col, 0.4, 5.0, 0.9)

func nearest_enemy_pos(me: Node, from: Vector2) -> Vector2:
	var best := Vector2.INF
	var bd := INF
	for p in players:
		if p != me and p.alive:
			var d := from.distance_to(p.center())
			if d < bd:
				bd = d; best = p.center()
	if best == Vector2.INF:
		for t in targets_node.list:
			if t.dead <= 0.0:
				var d2 := from.distance_to(t.pos)
				if d2 < bd:
					bd = d2; best = t.pos
	return best

func on_hit(_from: Node, _victim: Node) -> void:
	pass

func on_death(victim: Node, from: Node) -> void:
	if from != null and from != victim:
		from.score += 1
		from.mood = "happy"
		from.mood_t = 1.2

func hit_target(t: Dictionary, b: Dictionary) -> void:
	t.hp -= b.dmg
	t.flash = 1.0
	var dir: Vector2 = b.vel.normalized()
	G.freeze(0.05)
	G.cam.kick(dir, 0.2)
	G.fx_add.spark(t.pos, -dir, 10, Color(1, 0.85, 0.3), 700.0, 0.8)
	G.fx.number(t.pos + Vector2(0, -50), int(round(b.dmg)), b.col, b.dmg > 25.0)
	Sfx.play("target", -6.0)
	Sfx.play("hit", -8.0, 1.3)
	if b.owner:
		Pads.rumble(b.owner.dev, 0.25, 0.3, 0.08)
	if t.hp <= 0.0:
		t.dead = 2.0
		targets_hit += 1
		for k in 6:
			var poly := PackedVector2Array()
			for a in 5:
				poly.append(Vector2.from_angle(k * TAU / 6.0 + a * TAU / 24.0) * (8.0 if a % 2 == 0 else 22.0))
			G.fx.chunk(poly, t.pos, Vector2.from_angle(k * TAU / 6.0) * 500.0 + dir * 300.0 + Vector2(0, -300), randf_range(-12, 12), Color(1, 0.85, 0.3) if k % 2 == 0 else Color(0.15, 0.15, 0.18), 2.5)
		G.fx_add.ring(t.pos, 10.0, 120.0, Color(1, 0.85, 0.3), 0.35, 6.0, 0.9)
		G.fx_add.flash(t.pos, 90.0, Color(1, 1, 1, 0.8), 0.1)
		Sfx.play("death", -8.0, 1.5)

# =================================================================== lobby

func _slot_of(dev: int) -> int:
	for i in 2:
		if slots[i] != null and slots[i].dev == dev:
			return i
	return -1

var upd_wait := 0.0

func _lobby() -> void:
	# aggiornamento pronto: si installa solo qui, mai durante una partita
	if Upd.ready_ver != "":
		upd_wait += 1.0 / 60.0
		if upd_wait > 2.5:
			upd_wait = -999.0
			Upd.apply()
	var devs: Array = Pads.connected()
	devs.append(Pads.KB)
	for dev in devs:
		var si := _slot_of(dev)
		if si < 0:
			var wants := Pads.any_raw_press(dev) if dev != Pads.KB else (Pads.pressed(dev, "jump") or Pads.pressed(dev, "shoot") or Pads.pressed(dev, "ok"))
			if wants:
				var free := slots.find(null)
				if free < 0:
					continue
				if not Pads.is_ready(dev):
					_wizard_begin(dev, "lobby")
					return
				var used := []
				for s in slots:
					if s != null: used.append(s.color)
				var c := free
				while used.has(c): c = (c + 1) % COLORS.size()
				slots[free] = {"dev": dev, "shape": free, "color": c}
				Sfx.play("join", -2.0)
				Pads.rumble(dev, 0.4, 0.2, 0.15)
				_sync_lobby_players()
			continue
		var sl: Dictionary = slots[si]
		if Pads.pressed(dev, "left") or Pads.pressed(dev, "right"):
			sl.shape = (sl.shape + (1 if Pads.pressed(dev, "right") else -1) + SHAPES.size()) % SHAPES.size()
			Sfx.play("ui_move", -4.0)
			_sync_lobby_players()
		if Pads.pressed(dev, "up") or Pads.pressed(dev, "down"):
			var other := -1
			for s in slots:
				if s != null and s != sl: other = s.color
			var d := 1 if Pads.pressed(dev, "down") else -1
			sl.color = (sl.color + d + COLORS.size()) % COLORS.size()
			if sl.color == other:
				sl.color = (sl.color + d + COLORS.size()) % COLORS.size()
			Sfx.play("ui_move", -4.0)
			_sync_lobby_players()
		if Pads.pressed(dev, "alt") and dev != Pads.KB:
			_wizard_begin(dev, "lobby")
			return
		if Pads.pressed(dev, "back"):
			slots[si] = null
			Sfx.play("ui_back", -3.0)
			_sync_lobby_players()
			continue
		if Pads.pressed(dev, "start" if dev != Pads.KB else "enter"):
			start_match()
			return

## In lobby i personaggi scelti stanno già nella stanza e si possono provare.
func _sync_lobby_players() -> void:
	for p in players:
		p.queue_free()
	players.clear()
	for i in 2:
		if slots[i] == null:
			continue
		var p := _make_player(i)
		p.spawn_at(room.spawns[i])

func _make_player(i: int) -> Node:
	var sl: Dictionary = slots[i]
	var p := PlayerS.new()
	p.setup(self, i, sl.dev, COLORS[sl.color], SHAPES[sl.shape])
	p.facing = 1.0 if i == 0 else -1.0
	p.aim = Vector2(p.facing, 0)
	players_node.add_child(p)
	players.append(p)
	return p

func start_match() -> void:
	var n := 0
	for s in slots:
		if s != null: n += 1
	if n == 0:
		return
	mode = "duel" if n == 2 else "training"
	_sync_lobby_players()
	for p in players:
		p.score = 0
	bullets.clear()
	G.fx.clear(); G.fx_add.clear()
	G.reset_time()
	targets_node.setup(room.target_spots if mode == "training" else [])
	targets_hit = 0
	play_time = 0.0
	state = "play"
	Sfx.play("ui_ok", -2.0)
	for p in players:
		G.fx_add.ring(p.center(), 10.0, 90.0, p.col, 0.4, 5.0, 0.9)

func to_lobby() -> void:
	state = "lobby"
	bullets.clear()
	targets_node.setup([])
	G.fx.clear(); G.fx_add.clear()
	G.reset_time()
	_sync_lobby_players()

# =================================================================== pausa

func menu_items() -> Array:
	var s := G.settings
	var items := [
		["resume", "Riprendi"],
		["shake", "Scosse dello schermo: %d%%" % int(round(s.shake * 100))],
		["flash", "Lampi: " + ("sì" if s.flash else "ridotti")],
		["rumble", "Vibrazione: " + ("sì" if s.rumble else "no")],
		["deadzone", "Zona morta levette: %.2f" % s.deadzone],
		["fullscreen", "Schermo intero: " + ("sì" if s.fullscreen else "no")],
	]
	if pause_dev != Pads.KB:
		items.append(["remap", "Configura i tasti di questo joystick"])
		if Pads.custom.has(Pads.guid(pause_dev)) and Pads.is_known(pause_dev):
			items.append(["reset", "Ripristina i tasti predefiniti"])
	items.append(["lobby", "Torna alla scelta giocatori"])
	return items

func _open_pause(dev: int) -> void:
	state = "pause"
	pause_dev = dev
	menu_i = 0
	Sfx.play("ui_ok", -4.0)

func _pause_menu() -> void:
	var d := pause_dev
	var items := menu_items()
	if Pads.pressed(d, "up"):
		menu_i = (menu_i - 1 + items.size()) % items.size(); Sfx.play("ui_move", -4.0)
	if Pads.pressed(d, "down"):
		menu_i = (menu_i + 1) % items.size(); Sfx.play("ui_move", -4.0)
	menu_i = clampi(menu_i, 0, items.size() - 1)
	var id: String = items[menu_i][0]
	var dir := 0
	if Pads.pressed(d, "left"): dir = -1
	if Pads.pressed(d, "right"): dir = 1
	var ok := Pads.pressed(d, "ok") or (d == Pads.KB and Pads.pressed(d, "shoot"))
	if Pads.pressed(d, "start") or (Pads.pressed(d, "back") and d != Pads.KB):
		state = "play"; Sfx.play("ui_back", -4.0); return
	var s := G.settings
	var changed := false
	match id:
		"shake":
			if dir != 0 or ok:
				var opts := [0.0, 0.25, 0.5, 0.75, 1.0]
				var k := opts.find(snappedf(s.shake, 0.25))
				s.shake = opts[(k + (dir if dir != 0 else 1) + opts.size()) % opts.size()]
				changed = true
		"flash":
			if dir != 0 or ok: s.flash = not s.flash; changed = true
		"rumble":
			if dir != 0 or ok:
				s.rumble = not s.rumble; changed = true
				Pads.rumble(d, 0.5, 0.5, 0.2)
		"deadzone":
			if dir != 0 or ok:
				var v: float = s.deadzone + 0.02 * (dir if dir != 0 else 1)
				if v > 0.36: v = 0.06
				if v < 0.06: v = 0.36
				s.deadzone = snappedf(v, 0.01); changed = true
		"fullscreen":
			if dir != 0 or ok:
				s.fullscreen = not s.fullscreen; changed = true
				G.apply_window()
		"resume":
			if ok: state = "play"; Pads.swallow[d] = true; Sfx.play("ui_ok", -4.0)
		"remap":
			if ok: _wizard_begin(d, "pause")
		"reset":
			if ok:
				Pads.clear_custom(d); toast("Tasti predefiniti ripristinati"); Sfx.play("ui_ok", -4.0)
		"lobby":
			if ok: Sfx.play("ui_back", -4.0); Pads.swallow[d] = true; to_lobby()
	if changed:
		Sfx.play("ui_move", -4.0)
		G.save_settings()

func _lost() -> void:
	if lost_player == null:
		state = "play"; return
	if Pads.is_connected_dev(lost_player.dev):
		state = "play"; lost_player = null; return
	for dev in Pads.connected():
		var used := false
		for p in players:
			if p.dev == dev: used = true
		if not used and Pads.any_raw_press(dev) and Pads.is_ready(dev):
			lost_player.dev = dev
			slots[lost_player.idx].dev = dev
			toast("P%d ora usa: %s" % [lost_player.idx + 1, Pads.dev_name(dev)])
			lost_player = null
			state = "play"
			return

# =================================================================== configurazione comandi

const WIZ_STEPS := [
	["stick", "move_x", "Muovi la LEVETTA SINISTRA verso DESTRA"],
	["stick", "move_y", "Muovi la LEVETTA SINISTRA verso il BASSO"],
	["stick", "aim_x", "Muovi la LEVETTA DESTRA verso DESTRA"],
	["stick", "aim_y", "Muovi la LEVETTA DESTRA verso il BASSO"],
	["btn", "jump", "Premi il tasto per SALTARE"],
	["btn", "shoot", "Premi il tasto per SPARARE (grilletto destro)"],
	["btn", "parry", "Premi il tasto per PARARE (grilletto sinistro)"],
	["btn", "dash", "Premi il tasto per lo SCATTO"],
	["btn", "reload", "Premi il tasto per RICARICARE"],
	["btn", "start", "Premi il tasto di PAUSA (Start)"],
]

func _wizard_begin(dev: int, ret: String) -> void:
	wiz_return = ret
	var rest := []
	for i in JOY_AXIS_MAX:
		rest.append(Input.get_joy_axis(dev, i))
	wiz = {"dev": dev, "step": 0, "rest": rest, "map": {}, "used_axes": [], "need_release": true, "prev": {}}
	Pads.capture_dev = dev
	state = "wizard"
	Sfx.play("ui_ok", -4.0)

func _raw_buttons(dev: int) -> Array:
	var out := []
	for i in 22:
		if Input.is_joy_button_pressed(dev, i):
			out.append(i)
	return out

func _wizard() -> void:
	var dev: int = wiz.dev
	if Input.is_physical_key_pressed(KEY_ESCAPE):
		_wizard_end(false); return
	var btns := _raw_buttons(dev)
	var axes_moved := []
	for i in JOY_AXIS_MAX:
		var v := Input.get_joy_axis(dev, i) - float(wiz.rest[i])
		if absf(v) > 0.6:
			axes_moved.append([i, signf(v)])
	if wiz.need_release:
		if btns.is_empty() and axes_moved.is_empty():
			wiz.need_release = false
		return
	var stp: Array = WIZ_STEPS[wiz.step]
	var skip: bool = Input.is_physical_key_pressed(KEY_TAB) and not wiz.get("tab", false)
	wiz.tab = Input.is_physical_key_pressed(KEY_TAB)
	var done := false
	if stp[0] == "stick":
		if not axes_moved.is_empty():
			var ax: Array = axes_moved[0]
			if not wiz.used_axes.has(ax[0]):
				wiz.map[stp[1]] = [ax[0], ax[1]]
				wiz.used_axes.append(ax[0])
				done = true
		elif not btns.is_empty() or skip:
			done = true    # niente levetta: si salta (resta la croce direzionale)
	else:
		if not btns.is_empty():
			wiz.map[stp[1]] = [["b", btns[0]]]
			done = true
		else:
			for ax in axes_moved:
				if not wiz.used_axes.has(ax[0]):
					wiz.map[stp[1]] = [["a", ax[0], ax[1], wiz.rest[ax[0]]]]
					done = true
					break
		if skip:
			done = true
	if done:
		Sfx.play("ui_move", -2.0)
		Pads.rumble(dev, 0.3, 0.0, 0.06)
		wiz.step += 1
		wiz.need_release = true
		if wiz.step >= WIZ_STEPS.size():
			_wizard_end(true)

func _wizard_end(ok: bool) -> void:
	var dev: int = wiz.get("dev", -1)
	Pads.capture_dev = -999
	Pads.swallow[dev] = true
	if ok:
		var m: Dictionary = wiz.map
		var out := {}
		out.move = [m.get("move_x", [JOY_AXIS_LEFT_X, 1])[0], m.get("move_x", [0, 1])[1], m.get("move_y", [JOY_AXIS_LEFT_Y, 1])[0], m.get("move_y", [1, 1])[1]]
		if m.has("aim_x") and m.has("aim_y"):
			out.aim = [m.aim_x[0], m.aim_x[1], m.aim_y[0], m.aim_y[1]]
		else:
			out.aim = [JOY_AXIS_MAX - 1, 0, JOY_AXIS_MAX - 1, 0]   # nessuna levetta destra: si mira con la sinistra
		for a in ["jump", "shoot", "parry", "dash", "reload", "start"]:
			out[a] = m.get(a, [])
		out.ok = out.jump.duplicate()
		out.back = out.dash.duplicate()
		out.alt = []
		out.dpad = [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]
		Pads.set_custom(dev, out)
		toast("Comandi salvati per " + Pads.dev_name(dev))
		Sfx.play("ui_ok", -2.0)
	else:
		Sfx.play("ui_back", -2.0)
	wiz = {}
	if wiz_return == "pause":
		state = "pause"
	else:
		state = "lobby"
		if ok and _slot_of(dev) < 0 and slots.find(null) >= 0:
			var free := slots.find(null)
			var c := free
			for s in slots:
				if s != null and s.color == c: c = (c + 1) % COLORS.size()
			slots[free] = {"dev": dev, "shape": free, "color": c}
			Sfx.play("join", -2.0)
			_sync_lobby_players()
