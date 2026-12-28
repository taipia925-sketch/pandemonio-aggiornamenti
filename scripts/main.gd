extends Node2D
## Pandemonio: titolo → menu → scelta personaggi → impostazioni partita → carte → round → riepilogo → rivincita.
## Duello locale da 2 a 4 giocatori (anche con la CPU), contro la CPU, allenamento con bersagli.

const PlayerS := preload("res://scripts/player.gd")
const Cards := preload("res://scripts/cards.gd")
const Maps := preload("res://scripts/maps.gd")
const AIS := preload("res://scripts/ai.gd")
const COLORS := [Color(1.0, 0.27, 0.66), Color(0.2, 0.82, 1.0), Color(1.0, 0.8, 0.22), Color(0.4, 1.0, 0.5), Color(0.72, 0.47, 1.0), Color(1.0, 0.5, 0.18)]
const SHAPES := ["oliva", "broccolo", "uovo", "pomodoro", "wurstel", "patata", "fusillo", "raviolo"]
const SHAPE_NAMES := {"oliva": "Oliva Ascolana", "broccolo": "Broccolo", "uovo": "Uovo al Tegamino", "pomodoro": "Pomodoro",
	"wurstel": "Wurstel", "patata": "Patata", "fusillo": "Fusillo", "raviolo": "Raviolo"}
const MAXP := 4

var state := "title"
var mode := "duel"                 # duel, cpu, training
var slots: Array = [null, null, null, null]   # {dev, shape, color, cpu, lvl}
var players: Array = []
var world: Node2D
var bg: Node2D
var bullets: Node2D
var gadgets: Node2D
var targets_node: Node2D
var players_node: Node2D
var cam: Camera2D
var hud: Control
var rng := RandomNumberGenerator.new()

var conf := {"world": -1, "arena": -1, "cpu": 1, "lvl": 1, "rounds": 5, "duels": 2, "end": false}
var end_enabled := true
var round_n := 0
var duel_n := 1              # duello in corso dentro il round
var round_won := false       # l'ultimo duello ha chiuso il round?
var play_time := 0.0
var targets_hit := 0
var timer := 0.0
var winner: Node = null
var match_winner: Node = null
var banners: Array = []
var point_fx: Dictionary = {}   # schermata del punto a fine duello/round (la disegna l'HUD)
var toasts: Array = []
var used_maps: Array = []
var cur_map: Dictionary = {}
var demo := false
var demo_t := 0.0
var demo_end := -1.0

# menu
var menu_i := 0
var menu_dev := Pads.KB
var options_return := "menu"
var setup_i := 0
# carte
var pick_queue: Array = []
var pick_p: Node = null
var offer: Array = []
var pick_sel := 0
var pick_t := 0.0
var pick_done := -1.0
var training_pick := false
# pausa
var pause_dev := -1
# configurazione comandi
var wiz := {}
var wiz_ms := 0          # orologio del wizard in tempo di gioco (uguale al reale mentre si gioca, coerente nelle prove)
var wiz_return := "lobby"
# controller scollegato
var lost_player: Node = null
var lost_return := "play"
var upd_wait := 0.0
var upd_touch := false
var state_t := 0.0
var _shape_q: PhysicsShapeQueryParameters2D

func _ready() -> void:
	rng.randomize()
	if OS.has_feature("android"):
		# su TV 4K / schermi del telefono si disegna a 1080p e si ingrandisce: fluido anche col bagliore attivo
		get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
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
	bg = preload("res://scripts/bg.gd").new()
	add_child(bg)
	world = preload("res://scripts/world.gd").new()
	world.main = self
	add_child(world)
	targets_node = preload("res://scripts/targets.gd").new()
	add_child(targets_node)
	var fx := preload("res://scripts/fx.gd").new()
	fx.setup(false)
	fx.z_index = 4
	add_child(fx)
	G.fx = fx
	players_node = Node2D.new()
	add_child(players_node)
	gadgets = preload("res://scripts/gadgets.gd").new()
	gadgets.main = self
	add_child(gadgets)
	bullets = preload("res://scripts/bullets.gd").new()
	bullets.main = self
	add_child(bullets)
	var fxa := preload("res://scripts/fx.gd").new()
	fxa.setup(true)
	fxa.z_index = 6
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
	cam.snap_to(Maps.SIZE * 0.5, 1.2)
	Pads.device_connected.connect(_on_dev_connected)
	Pads.device_lost.connect(_on_dev_lost)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and (args[0].begins_with("--autotest") or args[0].begins_with("--torture") or args[0].begins_with("--worlds") or args[0].begins_with("--quick") or args[0].begins_with("--beam") or args[0].begins_with("--mech") or args[0].begins_with("--fisica") or args[0].begins_with("--balance") or args[0].begins_with("--pace") or args[0].begins_with("--layouts") or args[0].begins_with("--arene") or args[0].begins_with("--ind") or args[0].begins_with("--pads") or args[0].begins_with("--show") or args[0].begins_with("--video") or args[0].begins_with("--phonetest") or args[0].begins_with("--carte") or args[0].begins_with("--vetrina")):
		var tt := preload("res://scripts/autotest.gd").new()
		tt.main = self
		add_child(tt)
	_start_demo()
	Music.play("menu")

## Android: il gesto / tasto "indietro" fa come Esc (pausa o indietro nei menu) invece di chiudere il gioco.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		for down in [true, false]:
			var k := InputEventKey.new()
			k.physical_keycode = KEY_ESCAPE
			k.keycode = KEY_ESCAPE
			k.pressed = down
			Input.parse_input_event(k)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		G.settings.fullscreen = not G.settings.fullscreen
		G.apply_window()
		G.save_settings()

func toast(t: String) -> void:
	toasts.append({"t": t, "life": 3.0})

func banner(t: String, c: Color, life := 1.6, sub := "") -> void:
	if demo:
		return
	banners.append({"t": t, "c": c, "life": life, "max": life, "sub": sub})

func _on_dev_connected(dev: int) -> void:
	if Pads.is_virtual(dev):
		toast("Telefono collegato: " + Pads.dev_name(dev))
	else:
		toast("Joystick collegato: " + Pads.dev_name(dev))

func _on_dev_lost(dev: int) -> void:
	toast(("Telefono scollegato: " + Pads.dev_name(dev)) if Pads.is_virtual(dev) else "Joystick scollegato")
	if state in ["lobby", "setup"]:
		for i in MAXP:
			if slots[i] != null and not slots[i].cpu and slots[i].dev == dev:
				slots[i] = null
				_sync_lobby_players()
		if state == "setup":
			if humans() == 0:
				state = "lobby"; state_t = 0.0
			elif menu_dev == dev:
				for i in MAXP:
					if slots[i] != null and not slots[i].cpu:
						menu_dev = slots[i].dev
						break
	elif state in ["play", "pause", "countdown", "cards", "round_end"]:
		for p in players:
			if p.ai == null and p.dev == dev:
				lost_player = p
				lost_return = "play" if state == "pause" else state
				state = "lost"
				return
	elif state == "wizard" and wiz.get("dev", -99) == dev:
		_wizard_end(false)

func devices() -> Array:
	var d: Array = Pads.connected()
	d.append(Pads.KB)
	return d

## Un tasto premuto da qualsiasi dispositivo (per i menu).
func any_pressed(act: String) -> int:
	for d in devices():
		if Pads.pressed(d, act):
			return d
	return -999

func ok_pressed(d: int) -> bool:
	return Pads.pressed(d, "ok") or (d == Pads.KB and Pads.pressed(d, "shoot"))

## Conferma nei menu: oltre al tasto OK valgono anche salto e grilletto (certi driver, per esempio
## un DualSense con Steam aperto, non danno a Croce il numero standard).
func menu_ok(d: int) -> bool:
	return ok_pressed(d) or Pads.pressed(d, "jump") or Pads.pressed(d, "shoot")

var last_mouse := Vector2(-1, -1)
## Mouse sugli elenchi: passandoci sopra si sceglie la voce, cliccando la si conferma.
## Ritorna [indice, cliccato].
func mouse_list(cur: int) -> Array:
	if G.hud == null:
		return [cur, false]
	var rs: Array = G.hud.hit_rects
	var mp: Vector2 = G.hud.get_local_mouse_position()
	var moved := last_mouse.x >= 0.0 and mp.distance_to(last_mouse) > 2.0
	last_mouse = mp
	var idx := -1
	for i in rs.size():
		if (rs[i] as Rect2).has_point(mp):
			idx = i
	var clicked := idx >= 0 and Pads.pressed(Pads.KB, "shoot")
	if idx >= 0 and (moved or clicked):
		if idx != cur and not clicked:
			Sfx.play("ui_move", -6.0)
		cur = idx
	return [cur, clicked]

# =================================================================== ciclo

func _physics_process(delta: float) -> void:
	wiz_ms += int(round(delta * 1000.0))
	G.space = get_world_2d().direct_space_state
	Pads.poll()
	for to in toasts:
		to.life -= delta
	toasts = toasts.filter(func(x): return x.life > 0.0)
	for b in banners:
		b.life -= delta
	banners = banners.filter(func(x): return x.life > 0.0)
	state_t += delta
	var st0 := state
	if state in ["title", "menu", "lobby", "options"] and Upd.ready_ver != "":
		upd_wait += delta
		if upd_wait > 2.5:
			upd_wait = -999.0
			Upd.apply()
	# Android: se si è chiusa la schermata di installazione, toccando l'avviso in basso si riapre
	if Upd.apk_path != "" and upd_wait < 0.0 and state in ["title", "menu", "lobby", "options"] and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if not upd_touch:
			var vs := get_viewport().get_visible_rect().size
			if get_viewport().get_mouse_position().y > vs.y * 0.82:
				Upd.retry_install()
		upd_touch = true
	else:
		upd_touch = false
	match state:
		"title": _title()
		"menu": _menu()
		"options": _options()
		"lobby": _lobby()
		"setup": _setup()
		"cards": _cards(delta)
		"pause": _pause_menu()
		"wizard": _wizard()
		"lost": _lost()
		"match_end": _match_end()
	var running := state in ["play", "countdown", "round_end", "lobby", "title", "menu", "options", "setup"]
	var dt := 0.0
	if running:
		dt = G.advance(delta)
	if state == "countdown":
		var before := timer
		timer -= delta
		for p in players:
			p.locked = true
		if timer <= 0.0:
			state = "play"
			for p in players:
				p.locked = false
			banner("VIA!", Color(1, 1, 1), 0.7)
			Sfx.play("go", 0.0)
		elif ceilf(before / 0.5) != ceilf(timer / 0.5) and timer < 1.5:
			Sfx.play("beep", -2.0)
	if state == "play" and st0 == "play":
		for p in players:
			if p.ai == null and Pads.pressed(p.dev, "start"):
				_open_pause(p.dev)
				return
		play_time += dt
	if running and dt > 0.0:
		_sim(dt)
	if state == "round_end":
		timer -= delta
		if timer <= 0.0:
			_after_round()
	if demo and state in ["title", "menu", "options"]:
		_demo_tick(delta)
	G.fx.step(dt if running else 0.0)
	G.fx_add.step(dt if running else 0.0)
	var pts := []
	for p in players:
		if p.alive:
			pts.append(p.center())
	var view := get_viewport_rect().size
	cam.update_cam(delta, pts if state in ["play", "countdown", "round_end", "pause"] else [], Maps.SIZE, view)
	bg.update_parallax(cam.position)

var sim_flip := false

func _sim(dt: float) -> void:
	# prima tutti leggono i comandi, poi tutti si muovono; e l'ordine si alterna a ogni fotogramma,
	# così il primo giocatore dell'elenco non ha né svantaggi né vantaggi
	for p in players:
		p.read_input(dt)
	sim_flip = not sim_flip
	if sim_flip:
		for i in range(players.size() - 1, -1, -1):
			players[i].step(dt)
	else:
		for p in players:
			p.step(dt)
	_separate()
	_unstick()
	if mode == "training" or state == "lobby":
		_respawns(dt)
	world.step(dt, state == "play" and not demo and mode != "training")
	bullets.step(dt)
	gadgets.step(dt)
	targets_node.step(dt)

func _separate() -> void:
	for i in players.size():
		for j in range(i + 1, players.size()):
			var a: Node = players[i]
			var b: Node = players[j]
			if not a.alive or not b.alive:
				continue
			var d: Vector2 = b.global_position - a.global_position
			if d.length() < 26.0 * PlayerS.K and absf(d.y) < 30.0 * PlayerS.K:
				var push := signf(d.x) if absf(d.x) > 0.5 else 1.0
				a.velocity.x -= push * 60.0
				b.velocity.x += push * 60.0

## Nessuno resta incastrato nel terreno: se un personaggio è dentro un solido lo si sposta nel punto libero più vicino.
func _unstick() -> void:
	if _shape_q == null:
		_shape_q = PhysicsShapeQueryParameters2D.new()
		var cap := CapsuleShape2D.new()
		cap.radius = 10.0 * PlayerS.K
		cap.height = 32.0 * PlayerS.K
		_shape_q.shape = cap
		_shape_q.collision_mask = 1
	for p in players:
		if not p.alive:
			continue
		# la forma di controllo ha la grandezza del personaggio (Tascabile, Trofeo, più vita)
		var cs: CapsuleShape2D = _shape_q.shape
		cs.radius = 10.0 * PlayerS.K * p.sz
		cs.height = 32.0 * PlayerS.K * p.sz
		_shape_q.transform = Transform2D(0, p.global_position)
		if G.space.intersect_shape(_shape_q, 1).is_empty():
			continue
		var found := false
		for r in [8, 16, 28, 44, 64, 90, 120, 160]:
			for k in 12:
				var off: Vector2 = Vector2.from_angle(-PI / 2 + k * TAU / 12.0) * r
				_shape_q.transform = Transform2D(0, p.global_position + off)
				if G.space.intersect_shape(_shape_q, 1).is_empty():
					p.global_position += off
					found = true
					break
			if found:
				break
		if not found:
			p.global_position = world.data.spawns[p.idx % world.data.spawns.size()]
		p.reset_physics_interpolation()
		G.dbg.unstuck += 1
		if OS.is_debug_build() or G.dbg.has("log_unstuck"):
			print("INCASTRO: %s · %s · %s · stato %s" % [cur_map.get("name", "?"), str(p.global_position.round()), p.shape, str(p.cards)])

func _respawns(dt: float) -> void:
	for p in players:
		if p.alive or p.revive_t > 0.0:
			continue
		p.respawn_t -= dt
		if p.respawn_t <= 0.0:
			var best: Vector2 = world.data.spawns[0]
			var bd := -1.0
			for s in world.data.spawns:
				var md := 99999.0
				for q in players:
					if q != p and q.alive:
						md = minf(md, s.distance_to(q.global_position))
				if md > bd:
					bd = md; best = s
			p.spawn_at(best)
			Sfx.play("spawn", -4.0)
			G.fx_add.ring(p.center(), 10.0, 90.0, p.col, 0.4, 5.0, 0.9)

func nearest_enemy(me: Node) -> Node:
	var best: Node = null
	var bd := INF
	for p in players:
		if p != me and p.alive:
			var d: float = me.center().distance_to(p.center())
			if d < bd:
				bd = d; best = p
	return best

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

func player_by_idx(i: int) -> Node:
	for p in players:
		if p.idx == i:
			return p
	return null

func on_hit(_from: Node, _victim: Node) -> void:
	pass

func on_death(victim: Node, from: Node) -> void:
	if from != null and from != victim:
		from.st_kills += 1
		from.mood = "happy"
		from.mood_t = 1.2
		if from.alive:
			from.trigger("kill", {"pos": victim.center()})
	if demo or mode == "training" or state != "play":
		return
	var live := players.filter(func(p): return p.is_live())
	if live.size() <= 1:
		winner = live[0] if live.size() == 1 else null
		for q in players:
			q.safe = true       # round deciso: niente morti "dopo il fischio" (veleno, colpi in volo)
		# come nel genere: un round si vince al meglio di 3 duelli, e solo allora si sceglie una carta
		round_won = false
		if winner != null:
			winner.duel_w += 1
			if winner.duel_w >= int(conf.get("duels", 1)):
				winner.score += 1
				round_won = true
			winner.mood = "happy"; winner.mood_t = 3.0
		state = "round_end"
		# tra un duello e l'altro si riparte in fretta; dopo il round c'è tempo per festeggiare
		timer = 2.6 if round_won or winner == null else 1.7
		Music.stop_for(1.6 if round_won else 0.8)
		var tw := create_tween()
		tw.tween_interval(0.9 if round_won else 0.5)
		tw.tween_callback(func():
			point_fx = {"t0": Time.get_ticks_msec(), "w": winner, "round": round_won, "dur": timer}
			if winner != null and round_won:
				Sfx.play("round_win", -2.0)
			elif winner != null:
				Sfx.play("round_win", -6.0, 1.15)
			else:
				banner("PAREGGIO!", Color(1, 1, 1), 1.6))

## Comandi salvati dalle versioni vecchie: il tasto che era «Ricarica» cambia ancora personaggio nel menu.
func _old_reload_pressed(dev: int, m: Dictionary) -> bool:
	var raw: Array = m.get("reload", [])
	if raw.is_empty():
		return false
	return Pads.pressed(dev, "reload")

func _best_other_duels(w: Node) -> int:
	var b := 0
	for q in players:
		if q != w: b = maxi(b, q.duel_w)
	return b

func pname_of(p: Node) -> String:
	if p.ai != null:
		return "CPU %d" % (p.idx + 1)
	# chi gioca col telefono ha scelto un nome
	if p.idx < slots.size() and slots[p.idx] != null and slots[p.idx].get("name", "") != "":
		return slots[p.idx].name
	return "P%d" % (p.idx + 1)

func hit_target(t: Dictionary, b: Dictionary) -> void:
	t.hp -= b.dmg
	t.flash = 1.0
	var dir: Vector2 = b.vel.normalized()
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
		# in allenamento anche i bersagli fanno partire «quando elimini» (Bottino, Mietitore), così si possono provare
		if is_instance_valid(b.owner) and b.owner.alive:
			b.owner.trigger("kill", {"pos": t.pos})
		for k in 6:
			var poly := PackedVector2Array()
			for a in 5:
				poly.append(Vector2.from_angle(k * TAU / 6.0 + a * TAU / 24.0) * (8.0 if a % 2 == 0 else 22.0))
			G.fx.chunk(poly, t.pos, Vector2.from_angle(k * TAU / 6.0) * 500.0 + dir * 300.0 + Vector2(0, -300), randf_range(-12, 12), Color(1, 0.85, 0.3) if k % 2 == 0 else Color(0.15, 0.15, 0.18), 2.5)
		G.fx_add.ring(t.pos, 10.0, 120.0, Color(1, 0.85, 0.3), 0.35, 6.0, 0.9)
		G.fx_add.flash(t.pos, 90.0, Color(1, 1, 1, 0.8), 0.1)
		Sfx.play("death", -8.0, 1.5)

func on_end_of_world() -> void:
	var W: Dictionary = world.world_def()
	banner(W.end, Color(1, 0.4, 0.3), 2.2, W.end_desc)
	Sfx.play("alarm", -2.0)
	Music.set_intensity(1.0)

# =================================================================== demo dietro al titolo

func _clear_players() -> void:
	for p in players:
		p.queue_free()
	players.clear()

func _start_demo() -> void:
	demo = true
	_clear_players()
	bullets.clear(); gadgets.clear()
	G.reset_time()
	_load_map(Maps.build(rng.randi() % 5, rng.randi() % Maps.N))
	var c0 := rng.randi() % 6
	var cols := [c0, (c0 + 1 + rng.randi() % 5) % 6]
	for i in 2:
		var p := PlayerS.new()
		p.setup(self, i, -10 - i, COLORS[cols[i]], SHAPES[rng.randi() % SHAPES.size()])
		p.ai = AIS.new(self, 2)
		var ids := []
		for k in 3:
			ids.append(Cards.offer(rng, ids, 1)[0])
		p.apply_cards(ids)
		players_node.add_child(p)
		players.append(p)
		p.spawn_at(world.data.spawns[i])
		p.invuln = 0.0
	demo_t = 0.0
	demo_end = -1.0

func _demo_tick(delta: float) -> void:
	demo_t += delta
	var live := players.filter(func(p): return p.is_live())
	if live.size() <= 1 and demo_end < 0.0:
		demo_end = demo_t
	if (demo_end >= 0.0 and demo_t - demo_end > 2.5) or demo_t > 45.0:
		_start_demo()

func _stop_demo() -> void:
	demo = false
	_clear_players()
	bullets.clear(); gadgets.clear()
	G.fx.clear(); G.fx_add.clear()
	G.reset_time()

func _load_map(m: Dictionary) -> void:
	cur_map = m
	world.build(m)
	bg.set_world(m.world, hash(m.name))
	targets_node.setup(m.get("targets", []))
	G.fx.clear(); G.fx_add.clear()

# =================================================================== titolo e menu

func _title() -> void:
	for d in devices():
		if Pads.any_raw_press(d) and state_t > 0.5:
			menu_dev = d
			state = "menu"; state_t = 0.0; menu_i = 0
			Sfx.play("ui_ok", -2.0)
			Pads.swallow[d] = true
			if d != Pads.KB and not Pads.is_ready(d):
				_wizard_begin(d, "menu")
			return

const MENU := [["duel", "Duello locale"], ["cpu", "Contro la CPU"], ["training", "Allenamento"], ["options", "Opzioni"], ["quit", "Esci"]]

func _nav(n: int, i: int) -> int:
	if any_pressed("up") != -999:
		i = (i - 1 + n) % n; Sfx.play("ui_move", -4.0)
	if any_pressed("down") != -999:
		i = (i + 1) % n; Sfx.play("ui_move", -4.0)
	return i

func _menu() -> void:
	menu_i = _nav(MENU.size(), menu_i)
	var mm := mouse_list(menu_i)
	menu_i = clampi(mm[0], 0, MENU.size() - 1)
	var d := -999
	for dv in devices():
		if dv == Pads.KB:
			if Pads.pressed(dv, "ok") or mm[1]:
				d = dv
		elif menu_ok(dv):
			d = dv
	if any_pressed("back") != -999 and state_t > 0.3:
		state = "title"; state_t = 0.0; Sfx.play("ui_back", -4.0); return
	if d == -999 or state_t < 0.25:
		return
	menu_dev = d
	Sfx.play("ui_ok", -2.0)
	match MENU[menu_i][0]:
		"duel", "cpu", "training":
			mode = MENU[menu_i][0]
			_stop_demo()
			slots = [null, null, null, null]
			_load_map(Maps.training(mode != "training"))
			state = "lobby"; state_t = 0.0
			Pads.swallow[d] = true
			if d != Pads.KB or Pads.kb_player:
				_join(d)
		"options":
			options_return = "menu"
			state = "options"; menu_i = 0; state_t = 0.0
		"quit":
			get_tree().quit()

# =================================================================== scelta personaggi

func _slot_of(dev: int) -> int:
	for i in MAXP:
		if slots[i] != null and not slots[i].cpu and slots[i].dev == dev:
			return i
	return -1

func max_humans() -> int:
	return 1 if mode == "cpu" else 4

func humans() -> int:
	var n := 0
	for s in slots:
		if s != null and not s.cpu: n += 1
	return n

func _join(dev: int) -> void:
	if _slot_of(dev) >= 0 or humans() >= max_humans():
		return
	var free := slots.find(null)
	if free < 0:
		return
	if dev != Pads.KB and not Pads.is_ready(dev):
		_wizard_begin(dev, "lobby")
		return
	var used := []
	for s in slots:
		if s != null: used.append(s.color)
	var c := free
	while used.has(c): c = (c + 1) % COLORS.size()
	slots[free] = {"dev": dev, "shape": free % 4, "color": c, "cpu": false, "lvl": 1,
		"name": Pads.dev_name(dev) if Pads.is_virtual(dev) else ""}
	Sfx.play("join", -2.0)
	Pads.rumble(dev, 0.4, 0.2, 0.15)
	_sync_lobby_players()

func _lobby() -> void:
	for dev in devices():
		var si := _slot_of(dev)
		if si < 0:
			var wants := Pads.any_raw_press(dev) if dev != Pads.KB else (Pads.kb_player and (Pads.pressed(dev, "jump") or Pads.pressed(dev, "shoot") or Pads.pressed(dev, "ok")))
			# un telefono appena collegato entra da solo nel primo posto libero
			if Pads.is_virtual(dev) and Pads.virt[dev].get("join", false):
				if humans() < max_humans():
					Pads.virt[dev].join = false
					Pads.swallow[dev] = true
					wants = true
			if wants and state_t > 0.2:
				_join(dev)
				if state != "lobby":
					return
			continue
		var sl: Dictionary = slots[si]
		# testa con Ricarica e colore con Su: muovendosi nella stanza di prova non cambia più nulla per sbaglio
		# (i comandi salvati con le versioni vecchie non hanno «chr»: lì il personaggio resta su Ricarica)
		var old_m: Dictionary = Pads.map_of(dev)
		if Pads.pressed(dev, "chr") or (not old_m.has("chr") and _old_reload_pressed(dev, old_m)):
			sl.shape = (sl.shape + 1) % SHAPES.size()
			Sfx.play("ui_move", -4.0)
			_sync_lobby_players()
		# colore: Y (Tab); i joystick configurati a mano non hanno Y e usano Su
		if Pads.pressed(dev, "alt") or (Pads.pressed(dev, "up") and dev != Pads.KB and Pads.map_of(dev).get("alt", []).is_empty()):
			var d := 1
			var used := []
			for s in slots:
				if s != null and s != sl: used.append(s.color)
			sl.color = (sl.color + d + COLORS.size()) % COLORS.size()
			var g := 0
			while used.has(sl.color) and g < 6:
				sl.color = (sl.color + d + COLORS.size()) % COLORS.size(); g += 1
			Sfx.play("ui_move", -4.0)
			_sync_lobby_players()
		# per uscire si tiene premuto Indietro: sui joystick B è anche lo Scatto, e provando lo scatto si usciva
		if Pads.held(dev, "back"):
			sl.back_t = sl.get("back_t", 0.0) + get_physics_process_delta_time()
		else:
			sl.back_t = 0.0
		if sl.back_t > 0.6:
			slots[si] = null
			Sfx.play("ui_back", -3.0)
			_sync_lobby_players()
			if humans() == 0:
				_to_menu()
			return
		var all_ready := _phones_all_ready()
		if Pads.pressed(dev, "start" if dev != Pads.KB else "enter") or all_ready:
			menu_dev = dev
			if all_ready:
				Phones.clear_ready()
			if mode == "training":
				start_match()
			else:
				if mode == "cpu" or humans() == 1:
					conf.cpu = clampi(conf.cpu, 1, MAXP - humans())
				else:
					conf.cpu = clampi(conf.cpu, 0, MAXP - humans())
				state = "setup"; setup_i = 0; state_t = 0.0
				Sfx.play("ui_ok", -2.0)
			return

## Tutti i giocatori in lobby sono telefoni e hanno premuto "Pronto": si parte senza aspettare START.
func _phones_all_ready() -> bool:
	if humans() == 0:
		return false
	for sl in slots:
		if sl == null or sl.cpu:
			continue
		if not Pads.is_virtual(sl.dev) or not Phones.is_ready_dev(sl.dev):
			return false
	return true

func _to_menu() -> void:
	state = "menu"; state_t = 0.0; menu_i = 0
	slots = [null, null, null, null]
	_start_demo()
	Music.play("menu")

func _to_lobby() -> void:
	_stop_demo()
	for i in MAXP:
		if slots[i] != null and slots[i].cpu:
			slots[i] = null
	_load_map(Maps.training(mode != "training"))
	state = "lobby"; state_t = 0.0
	Phones.clear_ready()
	_sync_lobby_players()
	Music.play("menu")
	Music.set_intensity(0.0)

## In lobby i personaggi scelti stanno già nella stanza e si possono provare.
func _sync_lobby_players() -> void:
	# chi era già nella stanza resta dov'era (prima tornavano tutti al via a ogni cambio di testa o colore)
	var keep := {}
	for p in players:
		if p.alive:
			keep[p.idx] = [p.global_position, p.velocity, p.facing]
	_clear_players()
	for i in MAXP:
		if slots[i] == null or slots[i].cpu:
			continue
		var p := _make_player(i)
		p.spawn_at(world.data.spawns[i % world.data.spawns.size()])
		if keep.has(i):
			p.global_position = keep[i][0]
			p.velocity = keep[i][1]
			p.facing = keep[i][2]
			p.reset_physics_interpolation()

func _make_player(i: int) -> Node:
	var sl: Dictionary = slots[i]
	var p := PlayerS.new()
	p.setup(self, i, sl.dev if not sl.cpu else -10 - i, COLORS[sl.color], SHAPES[sl.shape])
	if sl.cpu:
		p.ai = AIS.new(self, sl.lvl)
	p.facing = 1.0 if i % 2 == 0 else -1.0
	p.aim = Vector2(p.facing, 0)
	players_node.add_child(p)
	players.append(p)
	return p

# =================================================================== impostazioni della partita

func setup_items() -> Array:
	var wn: String = "Casuale (tutti i mondi)" if conf.world < 0 else Maps.WORLDS[conf.world].name
	var items := [["world", "Mondo: " + wn]]
	if conf.world >= 0:
		var ai: int = int(conf.get("arena", -1))
		items.append(["arena", "Arena: " + ("tutte le %d a rotazione" % Maps.N if ai < 0 else "%d. %s" % [ai + 1, Maps.ARENE[conf.world][ai][0]])])
	if MAXP - humans() > 0:
		items.append(["cpu", "Avversari CPU: %d" % conf.cpu])
		if conf.cpu > 0:
			items.append(["lvl", "Difficoltà CPU: " + AIS.LEVELS[conf.lvl].name])
	items.append(["rounds", "Round per vincere: %d" % conf.rounds])
	items.append(["duels", "Ogni round: " + ("al meglio di 3 duelli" if int(conf.get("duels", 1)) >= 2 else "un duello solo")])
	items.append(["go", "INIZIA LA PARTITA"])
	return items

func _setup() -> void:
	# comanda chiunque sia in partita, non solo chi ha premuto START (se quel joystick si scollega non si resta bloccati)
	for dv in devices():
		if _slot_of(dv) >= 0 and dv != menu_dev:
			for act in ["up", "down", "left", "right", "ok", "back", "start", "enter"]:
				if Pads.pressed(dv, act):
					menu_dev = dv
					break
	var d := menu_dev
	var items := setup_items()
	if Pads.pressed(d, "up"):
		setup_i = (setup_i - 1 + items.size()) % items.size(); Sfx.play("ui_move", -4.0)
	if Pads.pressed(d, "down"):
		setup_i = (setup_i + 1) % items.size(); Sfx.play("ui_move", -4.0)
	setup_i = clampi(setup_i, 0, items.size() - 1)
	var dir := 0
	if Pads.pressed(d, "left"): dir = -1
	if Pads.pressed(d, "right"): dir = 1
	var mm := mouse_list(setup_i)
	setup_i = clampi(mm[0], 0, items.size() - 1)
	var ok: bool = (menu_ok(d) if d != Pads.KB else Pads.pressed(d, "ok")) or mm[1]
	if Pads.pressed(d, "back") and state_t > 0.2:
		state = "lobby"; state_t = 0.0; Sfx.play("ui_back", -4.0); return
	if Pads.pressed(d, "start" if d != Pads.KB else "enter") and state_t > 0.2:
		start_match(); return
	var id: String = items[setup_i][0]
	var stp := dir if dir != 0 else (1 if ok else 0)
	if stp == 0 or state_t < 0.15:
		return
	var min_cpu := 1 if (mode == "cpu" or humans() == 1) else 0
	var max_cpu := MAXP - humans()
	match id:
		"world":
			conf.world = posmod(conf.world + 1 + stp, 6) - 1
			conf.arena = -1
		"arena": conf.arena = posmod(int(conf.get("arena", -1)) + 1 + stp, Maps.N + 1) - 1
		"cpu":
			conf.cpu += stp
			if conf.cpu > max_cpu: conf.cpu = min_cpu
			if conf.cpu < min_cpu: conf.cpu = max_cpu
		"lvl": conf.lvl = posmod(conf.lvl + stp, 3)
		"rounds": conf.rounds = [3, 5, 7][posmod([3, 5, 7].find(conf.rounds) + stp, 3)]
		"end": conf.end = not conf.end
		"duels": conf.duels = 1 if int(conf.get("duels", 1)) >= 2 else 2
		"go":
			if ok:
				start_match()
			return
	Sfx.play("ui_move", -4.0)

# =================================================================== partita

func start_match() -> void:
	Sfx.play("ui_ok", -2.0)
	for i in MAXP:
		if slots[i] != null and slots[i].cpu:
			slots[i] = null
	if mode != "training":
		var need: int = conf.cpu
		for i in MAXP:
			if need <= 0:
				break
			if slots[i] == null:
				var used := []
				for s in slots:
					if s != null: used.append(s.color)
				var c := (i * 2 + 1) % COLORS.size()
				while used.has(c): c = (c + 1) % COLORS.size()
				slots[i] = {"dev": -10 - i, "shape": rng.randi() % SHAPES.size(), "color": c, "cpu": true, "lvl": conf.lvl}
				need -= 1
	_clear_players()
	for i in MAXP:
		if slots[i] != null:
			_make_player(i)
	for p in players:
		p.score = 0
		p.duel_w = 0
		p.apply_cards([])
		p.st_dmg = 0.0; p.st_kills = 0; p.st_perfect = 0; p.st_hits = 0; p.st_shots = 0
	end_enabled = false     # niente "fine del mondo": arena pulita come nel genere
	round_n = 0
	duel_n = 1
	round_won = true
	used_maps.clear()
	match_winner = null
	winner = null
	bullets.clear(); gadgets.clear()
	G.reset_time()
	if mode == "training":
		_load_map(Maps.training())
		for i in players.size():
			players[i].spawn_at(world.data.spawns[i % 4])
		targets_hit = 0
		play_time = 0.0
		state = "play"
		Music.play("menu")
		Music.set_intensity(0.0)
		return
	# all'inizio tutti scelgono una carta
	pick_queue = players.duplicate()
	_next_pick()

func _pick_map() -> Dictionary:
	var w: int = conf.world if conf.world >= 0 else rng.randi() % 5
	if conf.world >= 0 and int(conf.get("arena", -1)) >= 0:
		return Maps.build(w, int(conf.arena))
	var cands := []
	for i in Maps.N:
		if not used_maps.has(w * 100 + i):
			cands.append(i)
	if cands.is_empty():
		for i in Maps.N:
			used_maps.erase(w * 100 + i)
			cands.append(i)
	var idx: int = cands[rng.randi() % cands.size()]
	used_maps.append(w * 100 + idx)
	return Maps.build(w, idx)

func next_round(force_map: Dictionary = {}) -> void:
	# i titoli del round precedente non devono sovrapporsi a quello nuovo (restano solo le ricette scoperte)
	banners = banners.filter(func(b): return b.get("combo", false))
	if round_won:
		round_n += 1
		duel_n = 1
		round_won = false
		for p in players:
			p.duel_w = 0
			p.new_round()
	else:
		duel_n += 1
	bullets.clear(); gadgets.clear()
	G.reset_time()
	_load_map(force_map if not force_map.is_empty() else _pick_map())
	var sp: Array = world.data.spawns.duplicate()
	var order := range(players.size())
	if players.size() == 2 and rng.randf() < 0.5:
		order = [1, 0]
	for i in players.size():
		var p: Node = players[order[i]]
		p.reset_round_state()
		p.spawn_at(sp[i % sp.size()])
		p.facing = 1.0 if p.global_position.x < Maps.SIZE.x * 0.5 else -1.0
		p.aim = Vector2(p.facing, 0)
		p.invuln = 0.0
		p.locked = true
	play_time = 0.0
	state = "countdown"
	timer = 2.0 if duel_n <= 1 else 1.3
	var title := "ROUND %d" % round_n
	if int(conf.get("duels", 1)) >= 2:
		title += "  ·  DUELLO %d" % duel_n
	banner(title, Color(1, 1, 1), 1.4, "%s · %s" % [Maps.WORLDS[cur_map.world].name, cur_map.name])
	Music.play(Maps.WORLDS[cur_map.world].id)
	Music.set_intensity(0.0)
	for p in players:
		G.fx_add.ring(p.center(), 10.0, 90.0, p.col, 0.4, 5.0, 0.9)

func _after_round() -> void:
	point_fx = {}
	if winner != null and winner.score >= conf.rounds:
		match_winner = winner
		state = "match_end"; state_t = 0.0; menu_i = 0
		Music.play("menu")
		Music.set_intensity(1.0)
		Sfx.play("match_win", 0.0)
		bullets.clear(); gadgets.clear()
		return
	if not round_won:
		next_round()           # duello deciso ma round ancora aperto: si riparte subito, niente carte
		return
	pick_queue = []
	for p in players:
		if p != winner:
			pick_queue.append(p)
	_next_pick()

func _next_pick() -> void:
	if pick_queue.is_empty():
		if training_pick:
			training_pick = false
			state = "play"
			return
		next_round()
		return
	pick_p = pick_queue.pop_front()
	var lead := 0
	for p in players: lead = maxi(lead, p.score)
	var comeback := clampf(float(lead - pick_p.score) / maxf(1.0, conf.rounds), 0.0, 1.0)
	offer = Cards.offer(rng, pick_p.cards, 5, comeback, lead - pick_p.score)
	pick_sel = 2
	pick_t = 0.0
	pick_done = -1.0
	state = "cards"
	Sfx.play("card_flip", -3.0)

func _cards(delta: float) -> void:
	pick_t += delta
	if pick_done >= 0.0:
		pick_done += delta
		if pick_done > 0.75:
			_next_pick()
		return
	if pick_t < 0.45:
		return
	if pick_p.ai != null:
		if pick_t > 1.2:
			var want: int = pick_p.get_meta("want", -1)
			if want < 0:
				want = AIS.pick(offer, Cards, pick_p.cards)
				pick_p.set_meta("want", want)
			if pick_sel != want and fmod(pick_t, 0.18) < delta:
				pick_sel += signi(want - pick_sel)
				Sfx.play("ui_move", -6.0)
			elif pick_sel == want and pick_t > 2.0:
				pick_p.remove_meta("want")
				_choose()
		return
	var d: int = pick_p.dev
	if Pads.pressed(d, "left"):
		pick_sel = (pick_sel - 1 + offer.size()) % offer.size(); Sfx.play("ui_move", -4.0)
	if Pads.pressed(d, "right"):
		pick_sel = (pick_sel + 1) % offer.size(); Sfx.play("ui_move", -4.0)
	if ok_pressed(d) or Pads.pressed(d, "jump"):
		_choose()

func _choose() -> void:
	var id: String = offer[pick_sel]
	var fresh: Array = pick_p.add_card(id)
	pick_done = 0.0
	G.dbg.cards_taken[id] = G.dbg.cards_taken.get(id, 0) + 1
	Sfx.play("card_pick", -1.0)
	Pads.rumble(pick_p.dev, 0.4, 0.3, 0.12)
	if Cards.by_id(id)[2] == 3:
		Sfx.play("perfect", -4.0)
	for cb in fresh:
		var info: Array = Cards.combo_info(cb)
		# il ricettario ricorda le combo già scoperte: la prima volta in assoluto è una festa
		var book: Array = String(G.settings.get("ricettario", "")).split(",", false)
		var first: bool = not book.has(cb)
		if first:
			book.append(cb)
			G.settings.ricettario = ",".join(book)
			G.save_settings()
		var head := ("NUOVA RICETTA SEGRETA! " if first else "COMBO SEGRETA: ") + String(info[1]).to_upper()
		banner(head, Color(1, 0.85, 0.3), 3.2 if first else 2.4, "%s + %s  →  %s   (%d/%d)" % [Cards._name(info[2]), Cards._name(info[3]), info[4], book.size(), Cards.COMBOS.size()])
		Sfx.play("combo", 0.0)
		if first:
			Sfx.play("perfect", -2.0)
		if not banners.is_empty():
			banners[-1].combo = true
			banners[-1].first = first
		G.dbg.combos_seen[cb] = true

func _match_end() -> void:
	if state_t < 1.2:
		return
	menu_i = _nav(3, menu_i)
	if any_pressed("left") != -999:
		menu_i = (menu_i + 2) % 3; Sfx.play("ui_move", -4.0)
	if any_pressed("right") != -999:
		menu_i = (menu_i + 1) % 3; Sfx.play("ui_move", -4.0)
	var d := -999
	for dv in devices():
		if ok_pressed(dv):
			d = dv
	if d == -999:
		return
	Sfx.play("ui_ok", -2.0)
	match menu_i:
		0: start_match()          # rivincita: stessi giocatori, carte azzerate
		1: _to_lobby()
		2: _to_menu()

# =================================================================== opzioni e pausa

func option_items(in_game: bool) -> Array:
	var s := G.settings
	var items := []
	if in_game:
		items.append(["resume", "Riprendi"])
		if mode == "training":
			var me: Node = _player_of_dev(pause_dev)
			items.append(["card", "Prendi una carta (ne hai %d)" % (me.cards.size() if me != null else 0)])
			items.append(["nocards", "Togli tutte le carte"])
	items += [
		["vol_master", "Volume generale: %d%%" % int(round(s.vol_master * 100))],
		["vol_music", "Musica: %d%%" % int(round(s.vol_music * 100))],
		["vol_sfx", "Effetti: %d%%" % int(round(s.vol_sfx * 100))],
		["shake", "Scosse dello schermo: %d%%" % int(round(s.shake * 100))],
		["flash", "Lampi: " + ("sì" if s.flash else "ridotti")],
		["rumble", "Vibrazione: " + ("sì" if s.rumble else "no")],
		["deadzone", "Zona morta levette: %.2f" % s.deadzone],
		["fullscreen", "Schermo intero: " + ("sì" if s.fullscreen else "no")],
		["numbers", "Numeri dei danni: " + ("sì" if s.get("numbers", false) else "no")],
	]
	if OS.has_feature("android"):
		items = items.filter(func(it): return it[0] != "fullscreen")   # su Android il gioco è sempre a schermo intero
	if not in_game:
		items.append(["phones", "Telefoni come controller: " + ("sì" if Phones.enabled else "no")])
		if Phones.enabled:
			items.append(["phone_code", "Nuovo codice per i telefoni (ora %s)" % Phones.code])
	var d := pause_dev if in_game else menu_dev
	if d != Pads.KB and d >= 0 and not Pads.is_virtual(d):
		items.append(["remap", "Configura i tasti di questo joystick"])
		if Pads.custom.has(Pads.guid(d)):
			items.append(["reset", "Ripristina i tasti predefiniti"])
	items.append(["lobby", "Abbandona la partita"] if in_game else ["back", "Indietro"])
	return items

func menu_items() -> Array:
	return option_items(state == "pause")

func _player_of_dev(d: int) -> Node:
	for q in players:
		if q.ai == null and q.dev == d:
			return q
	return players[0] if players.size() > 0 else null

func _open_pause(dev: int) -> void:
	state = "pause"
	pause_dev = dev
	menu_i = 0
	Sfx.play("ui_ok", -4.0)

func _options() -> void:
	_settings_menu(menu_dev, false)

func _pause_menu() -> void:
	_settings_menu(pause_dev, true)

func _settings_menu(d: int, in_game: bool) -> void:
	var items := option_items(in_game)
	if not in_game:
		for dv in devices():
			if Pads.pressed(dv, "up") or Pads.pressed(dv, "down") or ok_pressed(dv) or Pads.pressed(dv, "left") or Pads.pressed(dv, "right"):
				d = dv; menu_dev = dv
	if Pads.pressed(d, "up"):
		menu_i = (menu_i - 1 + items.size()) % items.size(); Sfx.play("ui_move", -4.0)
	if Pads.pressed(d, "down"):
		menu_i = (menu_i + 1) % items.size(); Sfx.play("ui_move", -4.0)
	menu_i = clampi(menu_i, 0, items.size() - 1)
	var id: String = items[menu_i][0]
	var dir := 0
	if Pads.pressed(d, "left"): dir = -1
	if Pads.pressed(d, "right"): dir = 1
	var mm := mouse_list(menu_i)
	menu_i = clampi(mm[0], 0, items.size() - 1)
	id = items[menu_i][0]
	var ok: bool = (menu_ok(d) if d != Pads.KB else Pads.pressed(d, "ok")) or mm[1]
	# la pausa si chiude solo con START (o "Riprendi"): un Cerchio/B letto al posto della Croce
	# la faceva richiudere a ogni pressione
	if in_game and Pads.pressed(d, "start"):
		state = "play"; Pads.swallow[d] = true; Sfx.play("ui_back", -4.0); return
	if not in_game and any_pressed("back") != -999 and state_t > 0.2:
		state = options_return; state_t = 0.0; menu_i = 0; Sfx.play("ui_back", -4.0); return
	var s := G.settings
	var changed := false
	var stp := dir if dir != 0 else 1
	match id:
		"vol_master", "vol_music", "vol_sfx":
			if dir != 0 or ok:
				var v: float = s[id] + 0.1 * stp
				if v > 1.001: v = 0.0
				if v < -0.001: v = 1.0
				s[id] = snappedf(v, 0.1); changed = true
				G.apply_audio()
		"shake":
			if dir != 0 or ok:
				var opts := [0.0, 0.25, 0.5, 0.75, 1.0]
				var k := opts.find(snappedf(s.shake, 0.25))
				s.shake = opts[posmod(k + stp, opts.size())]
				changed = true
		"flash":
			if dir != 0 or ok: s.flash = not s.flash; changed = true
		"rumble":
			if dir != 0 or ok:
				s.rumble = not s.rumble; changed = true
				Pads.rumble(d, 0.5, 0.5, 0.2)
		"deadzone":
			if dir != 0 or ok:
				var v2: float = s.deadzone + 0.02 * stp
				if v2 > 0.36: v2 = 0.06
				if v2 < 0.06: v2 = 0.36
				s.deadzone = snappedf(v2, 0.01); changed = true
		"numbers":
			if dir != 0 or ok: s.numbers = not s.get("numbers", false); changed = true
		"phones":
			if dir != 0 or ok:
				s.phones = not Phones.enabled; changed = true
				Phones.set_enabled(s.phones)
				if s.phones and not Phones.running:
					toast(Phones.last_error)
		"phone_code":
			if ok:
				Phones.new_code(); toast("Nuovo codice: " + Phones.code); Sfx.play("ui_ok", -4.0)
		"fullscreen":
			if dir != 0 or ok:
				s.fullscreen = not s.fullscreen; changed = true
				G.apply_window()
		"resume":
			if ok: state = "play"; Pads.swallow[d] = true; Sfx.play("ui_ok", -4.0)
		"card":
			if ok:
				pick_queue = [_player_of_dev(d)]
				training_pick = true
				Pads.swallow[d] = true
				_next_pick()
		"nocards":
			if ok:
				for q in players:
					q.apply_cards([]); q.hp = q.max_hp; q.ammo = int(q.S.mag)
				gadgets.clear()       # via anche torrette, mine, nubi e sfere rimaste in campo
				toast("Carte tolte"); Sfx.play("ui_back", -4.0)
		"remap":
			if ok: _wizard_begin(d, "pause" if in_game else "options")
		"reset":
			if ok:
				var was_raw: bool = bool((Pads.custom.get(Pads.guid(d), {}) as Dictionary).get("raw", false))
				Pads.clear_custom(d)
				toast("Tasti predefiniti ripristinati" + (": riavvia il gioco" if was_raw else ""))
				Sfx.play("ui_ok", -4.0)
		"lobby":
			if ok:
				Sfx.play("ui_back", -4.0); Pads.swallow[d] = true
				_to_lobby()
		"back":
			if ok:
				state = options_return; state_t = 0.0; menu_i = 0; Sfx.play("ui_back", -4.0)
	if changed:
		Sfx.play("ui_move", -4.0)
		G.save_settings()

func _lost() -> void:
	if lost_player == null:
		state = lost_return; return
	if Pads.is_connected_dev(lost_player.dev):
		state = lost_return; lost_player = null
		_check_lost()
		return
	for dev in Pads.connected():
		var used := false
		for p in players:
			if p.dev == dev: used = true
		if not used and Pads.any_raw_press(dev):
			if Pads.is_ready(dev):
				_take_over(dev)
			else:
				_wizard_begin(dev, "lost")     # joystick mai visto: prima si configurano i tasti
			return
	# anche la tastiera può prendere il posto del joystick perso
	var kb_used := false
	for p in players:
		if p.dev == Pads.KB: kb_used = true
	if not kb_used and Pads.kb_player and (Pads.pressed(Pads.KB, "jump") or Pads.pressed(Pads.KB, "enter") or Pads.pressed(Pads.KB, "shoot")):
		_take_over(Pads.KB)

func _take_over(dev: int) -> void:
	lost_player.dev = dev
	slots[lost_player.idx].dev = dev
	Pads.swallow[dev] = true
	toast("%s ora usa: %s" % [pname_of(lost_player), Pads.dev_name(dev)])
	lost_player = null
	state = lost_return
	_check_lost()

## Se un altro giocatore ha perso il joystick nel frattempo, tocca a lui.
func _check_lost() -> void:
	for p in players:
		if p.ai == null and not Pads.is_connected_dev(p.dev):
			lost_player = p
			state = "lost"
			return

# =================================================================== configurazione comandi

## La configurazione non chiede "cosa vuoi fare con questo tasto": le azioni sono fisse.
## Chiede solo di premere un tasto alla volta per capire quale tasto fisico è quale.
## [tipo, chiave, testo, nome del tasto]
const WIZ_STEPS := [
	["stick", "move_x", "Muovi la LEVETTA SINISTRA verso DESTRA", "Levetta sinistra"],
	["stick", "move_y", "Muovi la LEVETTA SINISTRA verso il BASSO", "Levetta sinistra"],
	["stick", "aim_x", "Muovi la LEVETTA DESTRA verso DESTRA", "Levetta destra"],
	["stick", "aim_y", "Muovi la LEVETTA DESTRA verso il BASSO", "Levetta destra"],
	["btn", "d_left", "Premi la FRECCIA SINISTRA", "Freccia sinistra"],
	["btn", "d_right", "Premi la FRECCIA DESTRA", "Freccia destra"],
	["btn", "d_up", "Premi la FRECCIA SU", "Freccia su"],
	["btn", "d_down", "Premi la FRECCIA GIÙ", "Freccia giù"],
	["btn", "cross", "Premi CROCE  (salto)", "Croce"],
	["btn", "square", "Premi QUADRATO  (sparo)", "Quadrato"],
	["btn", "r2", "Premi R2  (sparo)", "R2"],
	["btn", "circle", "Premi CERCHIO  (parata)", "Cerchio"],
	["btn", "l2", "Premi L2  (parata)", "L2"],
	["btn", "r1", "Premi R1  (salto)", "R1"],
	["btn", "l1", "Premi L1  (salto)", "L1"],
	["btn", "triangle", "Premi TRIANGOLO  (colore, nei menu)", "Triangolo"],
	["btn", "l3", "PREMI la LEVETTA SINISTRA  (scatto, solo con le sue carte)", "L3"],
	["btn", "start", "Premi START  (pausa)", "Start"],
]
## Che cosa fa ogni tasto riconosciuto (sempre gli stessi, per tutti i joystick)
const WIZ_ACTS := {"jump": ["cross", "r1", "l1"], "shoot": ["square", "r2"], "parry": ["circle", "l2"], "dash": ["l3"],
	"start": ["start"], "ok": ["cross"], "back": ["circle"], "alt": ["triangle"], "chr": ["square"]}
const WIZ_MORE_MS := 2500     # dopo un tasto: tempo per aggiungerne un altro alla stessa azione
const WIZ_MAX := 4            # tasti al massimo per azione

## Chiave di un'assegnazione: lo stesso tasto (o lo stesso verso di un asse) non può servire a due azioni.
func _bkey(b: Array) -> String:
	return ("b%d" % b[1]) if b[0] == "b" else ("a%d%s" % [b[1], "+" if float(b[2]) > 0.0 else "-"])

## Vero se il tasto/asse dell'assegnazione è premuto adesso (lettura grezza del wizard).
func _wiz_on(b: Array) -> bool:
	if b[0] == "b":
		return (wiz.get("btns", []) as Array).has(b[1])
	var cur: Array = wiz.get("cur", [])
	return cur.size() > int(b[1]) and (float(cur[b[1]]) - float(b[3])) * float(b[2]) > 0.5

func _wizard_begin(dev: int, ret: String) -> void:
	if Pads.is_virtual(dev):
		return    # il telefono ha già i tasti standard: si personalizza dal telefono stesso
	wiz_return = ret
	# si legge il joystick grezzo: anche i tasti che la mappatura automatica (sbagliata) nascondeva
	Pads.raw_mode(dev)
	var rest := []
	for i in JOY_AXIS_MAX:
		rest.append(Input.get_joy_axis(dev, i))
	# per un attimo si osservano gli assi a riposo: quelli che si muovono da soli (sensori, assi ballerini) si ignorano
	wiz = {"dev": dev, "step": 0, "rest": rest, "map": {}, "used_axes": [], "need_release": true, "prev": {},
		"settle_until": wiz_ms + 450, "lo": rest.duplicate(), "hi": rest.duplicate(), "noisy": [],
		"cur_binds": [], "more_until": -1, "used": {}, "warn": "", "warn_until": 0, "summary": false}
	Pads.capture_dev = dev
	state = "wizard"
	Sfx.play("ui_ok", -4.0)

func _raw_buttons(dev: int) -> Array:
	var out := []
	for i in 128:
		if Input.is_joy_button_pressed(dev, i):
			out.append(i)
	return out

func _wizard() -> void:
	var dev: int = wiz.dev
	if Input.is_physical_key_pressed(KEY_ESCAPE):
		_wizard_end(false); return
	if wiz_ms < int(wiz.settle_until):
		for i in JOY_AXIS_MAX:
			var v0 := Input.get_joy_axis(dev, i)
			wiz.lo[i] = minf(wiz.lo[i], v0); wiz.hi[i] = maxf(wiz.hi[i], v0)
			wiz.rest[i] = v0
		return
	if not wiz.has("noisy_done"):
		wiz.noisy_done = true
		for i in JOY_AXIS_MAX:
			if float(wiz.hi[i]) - float(wiz.lo[i]) > 0.25:
				wiz.noisy.append(i)
	var btns := _raw_buttons(dev)
	var now := wiz_ms
	var cur := []
	for i in JOY_AXIS_MAX:
		cur.append(Input.get_joy_axis(dev, i))
	wiz.cur = cur
	wiz.btns = btns
	if wiz.need_release:
		# "mollato" = nessun tasto e assi fermi per un attimo. Il riposo di ogni asse si prende ADESSO:
		# alcuni joystick hanno assi che a riposo non stanno a zero (grilletti a -1) e il gioco lo scopre solo dopo il primo movimento.
		var prev_v: Array = wiz.get("last", cur)
		var still := btns.is_empty()
		for i in JOY_AXIS_MAX:
			if absf(cur[i] - float(prev_v[i])) > 0.06:
				still = false
		for ax_i in wiz.used_axes:
			if absf(cur[ax_i]) > 0.4:
				still = false             # la levetta appena usata deve tornare al centro
		wiz.last = cur
		if not still:
			wiz.still_since = now
		elif now - int(wiz.get("still_since", now)) > 150:
			if not wiz.summary:
				wiz.rest = cur.duplicate()
			wiz.need_release = false
			if not (wiz.cur_binds as Array).is_empty():
				wiz.more_until = now + WIZ_MORE_MS
		return
	# riepilogo finale: Croce salva, Cerchio ricomincia
	if wiz.summary:
		var save := Input.is_physical_key_pressed(KEY_ENTER)
		var redo := false
		for b in wiz.map.get("cross", []):
			if _wiz_on(b): save = true
		for b in wiz.map.get("circle", []):
			if _wiz_on(b): redo = true
		if save:
			_wizard_end(true)
		elif redo:
			Sfx.play("ui_back", -4.0)
			var ret := wiz_return
			_wizard_begin(dev, ret)
		return
	var axes_moved := []
	var best := 0.0
	for i in JOY_AXIS_MAX:
		if wiz.noisy.has(i):
			continue
		var v := float(cur[i]) - float(wiz.rest[i])
		if absf(v) > 0.5:
			# prima l'asse che si è mosso di più
			if absf(v) > best:
				axes_moved.push_front([i, signf(v)]); best = absf(v)
			else:
				axes_moved.append([i, signf(v)])
	var stp: Array = WIZ_STEPS[wiz.step]
	var skip: bool = Input.is_physical_key_pressed(KEY_TAB) and not wiz.get("tab", false)
	wiz.tab = Input.is_physical_key_pressed(KEY_TAB)
	var done := false
	if stp[0] == "stick":
		var free_ax := []
		for ax in axes_moved:
			if not wiz.used_axes.has(ax[0]):
				free_ax.append(ax)
		if not free_ax.is_empty():
			var ax: Array = free_ax[0]
			wiz.map[stp[1]] = [ax[0], ax[1]]
			wiz.used_axes.append(ax[0])
			done = true
		elif not btns.is_empty() or skip:
			done = true
	else:
		var cb: Array = wiz.cur_binds
		var skip_ax := false
		for ax in axes_moved:
			if wiz.used_axes.has(ax[0]) and ax[0] in [wiz.map.get("move_x", [-1])[0], wiz.map.get("move_y", [-1])[0]]:
				skip_ax = true      # levetta sinistra: salta questo passo (tasto rotto o mancante) o lo chiude
		var cand: Array = []
		if not btns.is_empty():
			cand = ["b", btns[0]]
		else:
			for ax in axes_moved:
				if not wiz.used_axes.has(ax[0]):
					cand = ["a", ax[0], ax[1], wiz.rest[ax[0]]]
					break
		if skip_ax:
			done = true                     # tasto che manca: si salta
		elif not cand.is_empty():
			var key := _bkey(cand)
			if wiz.used.has(key):
				wiz.warn = "Questo tasto l'hai già indicato come: %s" % str(wiz.used[key])
				wiz.warn_until = now + 1800
				wiz.need_release = true
				Sfx.play("ui_back", -6.0)
			else:
				cb.append(cand)             # un tasto per passo: riconosciuto, si va avanti
				wiz.warn = ""
				done = true
		if skip:
			done = true
		if done:
			wiz.map[stp[1]] = cb.duplicate()
			for b in cb:
				wiz.used[_bkey(b)] = stp[3]
			wiz.cur_binds = []
			wiz.more_until = -1
	if done:
		Sfx.play("ui_move", -2.0)
		Pads.rumble(dev, 0.3, 0.0, 0.06)
		wiz.step += 1
		wiz.need_release = true
		wiz.still_since = wiz_ms
		if wiz.step >= WIZ_STEPS.size():
			wiz.summary = true          # prima di salvare si mostra il riepilogo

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
			out.aim = [JOY_AXIS_MAX - 1, 0, JOY_AXIS_MAX - 1, 0]
		for a in WIZ_ACTS:
			out[a] = []
			for k2 in WIZ_ACTS[a]:
				out[a] += (m.get(k2, []) as Array).duplicate()
		out.reload = []
		if (out.ok as Array).is_empty():
			out.ok = out.jump.duplicate()
		# frecce: quelle indicate; se mancano, i numeri soliti delle frecce (11-14) se nessun tasto vero li usa
		if m.has("d_left") and m.has("d_right") and m.has("d_up") and m.has("d_down") and not (m.d_left as Array).is_empty() \
				and not (m.d_right as Array).is_empty() and not (m.d_up as Array).is_empty() and not (m.d_down as Array).is_empty():
			out.dpad = [m.d_left[0], m.d_right[0], m.d_up[0], m.d_down[0]]
		else:
			var used_b := []
			for a in WIZ_ACTS:
				for bd in out[a]:
					if bd[0] == "b": used_b.append(bd[1])
			out.dpad = [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]
			for b2 in out.dpad:
				if used_b.has(b2):
					out.dpad = []
					break
		out.raw = true
		Pads.set_custom(dev, out)
		toast("Comandi salvati per " + Pads.dev_name(dev))
		Sfx.play("ui_ok", -2.0)
	else:
		Sfx.play("ui_back", -2.0)
		if dev >= 0 and not bool((Pads.custom.get(Pads.guid(dev), {}) as Dictionary).get("raw", false)) and not Pads.test_pads.has(dev):
			toast("Configurazione annullata: riavvia il gioco per tornare ai tasti di prima")
	wiz = {}
	match wiz_return:
		"lost":
			state = "lost"
			if ok and lost_player != null:
				_take_over(dev)
		"pause": state = "pause"
		"options": state = "options"
		"menu": state = "menu"; state_t = 0.0
		_:
			state = "lobby"
			if ok and _slot_of(dev) < 0:
				_join(dev)
