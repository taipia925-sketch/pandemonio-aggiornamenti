extends CharacterBody2D
## Personaggio: forma geometrica piena con schermo-faccia, occhi espressivi, manine e piedini staccati,
## sciarpa fisica e cannone. Le statistiche vengono dalle carte (vedi cards.gd).

const Cards := preload("res://scripts/cards.gd")
const Robot := preload("res://scripts/robot.gd")
# --- movimento (valori fissi del "feel"; quelli che cambiano con le carte sono in S)
# Taglia: tutto il corpo (disegno e colpibilità) è in proporzione a K. Con 0,75 il personaggio occupa
# rispetto all'arena circa quanto nei giochi del genere (misurato su una partita registrata).
const K := 0.75
const ACC_T := 0.11              # velocità piena in 0,11 s: reattivo ma con un po' di peso
const AIR := 0.85                # controllo in aria 85%
const GRAV := 2000.0             # salto morbido: in cima in circa 0,4 s (stessa altezza di prima)
const CUT := 0.45                # salto variabile
const MAXFALL := 820.0           # si cade a velocità leggibile
const COYOTE := 0.10
const BUFFER := 0.12
const WALL_SLIDE := 100.0         # aggrappato al muro scivoli piano
const WALLJ := Vector2(340, 740)
const WALL_LOCK := 0.10
const FEET := 19.0 * K           # i piedi stanno sotto il centro della capsula
const PERFECT := 0.08
const PD := 1.0 / 60.0
const RUN := 560.0
const SHIELD_R := 60.0

var main: Node
var idx := 0
var dev := -1
var col := Color(1, 0.3, 0.6)
var shape := "tri"
var pname := "P1"
var ai: RefCounted = null        # CPU: decide i tasti al posto del joystick
var locked := false              # conto alla rovescia: si mira ma non ci si muove

var S: Dictionary = Cards.BASE.duplicate()
var cards: Array = []
var combos: Array = []

var hp := 100.0
var max_hp := 100.0
var hp_shown := 100.0
var alive := true
var respawn_t := 0.0
var revive_t := 0.0
var revive_hp := 0.0
var revive_kind := ""
var invuln := 0.0
var score := 0
var duel_w := 0             # duelli vinti nel round in corso (al meglio di 3)

var ammo := 6
var fire_cd := 0.0
var reload_t := 0.0
var reload_total := 1.4
var auto_reload := 0.0
const AUTO_RELOAD_DELAY := 0.25   # pausa dopo l'ultimo colpo prima che parta la ricarica automatica
var parry_t := 0.0
var parry_cd := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector2.RIGHT
var dash_hit := {}
var coyote := 0.0
var jump_buf := 0.0
var air_jumps := 1
var jumping := false
var jump_hold := 0.0
var wall := 0
var wall_lock := 0.0
var sliding := false
var was_floor := false
var on_plat := false
var drop_t := 0.0
var aim := Vector2.RIGHT
var facing := 1.0
var burst_q := 0
var burst_t := 0.0
var shot_n := 0
var counter_shots := 0
var jet_fuel := 0.0
var jet_fx := 0.0
var sight_end := Vector2.ZERO

# --- stati
var poison_t := 0.0
var poison_dps := 0.0
var poison_src: Node = null
var poison_tick := 0.0
var slow_t := 0.0
var freeze_t := 0.0
var freeze_cd := 0.0
var adren_t := 0.0
var since_hurt := 99.0
var second_used := 0       # quante seconde vite usate in questo round (le carte si sommano)
var spike_cd := 0.0
var ghost_n := 0
var hurt_trig_cd := 0.0
var crust_n := 0          # Crosta di Pane: colpi che non fanno niente in questo duello
var crust_t := 0.0
var still_t := 0.0        # Camomilla: da quanto sei fermo
var stomp_cd := 0.0
var hit_trig_cd := {}
var t_alive := 0.0
var safe := false                 # round già vinto: nessuno ti può più toccare
var phoenix_used := 0
var env_cd := 0.0
var env_cd2 := 0.0
var breath := 3.0
var portal_cd := 0.0
var portal_log: Array = []      # quando ha usato i portali (protezione dai giri infiniti)
var in_water := false
var last_from: Node = null

# --- statistiche della partita
var st_dmg := 0.0
var st_kills := 0
var st_perfect := 0
var st_hits := 0
var st_shots := 0

# --- animazione
var sq := Vector2.ONE
var sqv := Vector2.ZERO
var lean := 0.0
var walk := 0.0
var blink := 0.0
var blink_next := 2.0
var hurt_t := 0.0
var recoil := 0.0
var mood := ""
var mood_t := 0.0
var scarf: Array[Vector2] = []
var scarf_prev: Array[Vector2] = []
var slide_fx := 0.0
var alt_t := 0.0                 # mostra la posa speciale del personaggio
var spin_t := 0.0                # fusillo: avvitamento nel doppio salto
var air_t := 0.0
var tumble := 0.0                # patata che rotola giù dai bordi / broccolo che cade di testa
var fell_off := false
var grip_was := false
var dance := 0.0

# --- carte della versione 7
var sz := 1.0                     # grandezza del personaggio (Tascabile, più vita = più grosso)
var trophy_k := 0.0               # Trofeo: vita in più fino a fine round
var streak_n := 0                 # Filotto: colpi a segno di fila
var eye_n := 0                    # Occhio per Occhio: colpi caricati
var echo_q: Array = []            # Déjà Vu: [tempo, posizione, danno]
var magnet_t := 0.0
var magnet_tgt: Node = null
var harpoon_cd := 0.0
var fridge_cd := 0.0
var heart_cd := 0.0
var pull_t := 0.0
var pull_v := Vector2.ZERO
var ram_t := 0.0
var ram_v := Vector2.ZERO
var ram_dmg := 0.0
var ram_hit := {}
var hot_t := 0.0
var hot_tick := 0.0
var heavy_t := 0.0                # Zavorra: non può saltare e cade più veloce
var slowed_t := 0.0               # Fermi Tutti!: al rallentatore
var reflex_cd := 0.0
var spikes_cd2 := 0.0
var air_top := 0.0                # Pestone: punto più alto del salto
var orbit_cd := {}
var orbit_ang := 0.0
var cap: CapsuleShape2D

func setup(m: Node, i: int, d: int, c: Color, sh: String) -> void:
	main = m; idx = i; dev = d; col = c; shape = sh
	pname = "P%d" % (i + 1)
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 10.0
	floor_max_angle = deg_to_rad(50)
	safe_margin = 0.5
	var cs := CollisionShape2D.new()
	cap = CapsuleShape2D.new()
	cap.radius = 13.0 * K
	cap.height = 38.0 * K
	cs.shape = cap
	add_child(cs)
	# alone del colore del giocatore (sui fondali scuri dei mondi il personaggio si vede sempre, e si capisce
	# subito chi è chi), poi dentro un contorno scuro sottile da cartone animato
	glow = Node2D.new()
	glow.show_behind_parent = true
	var gmat := ShaderMaterial.new()
	gmat.shader = OUTLINE_SHADER
	glow.material = gmat
	glow.draw.connect(_draw_glow)
	add_child(glow)
	outline = Node2D.new()
	outline.show_behind_parent = true
	var mat := ShaderMaterial.new()
	mat.shader = OUTLINE_SHADER
	outline.material = mat
	outline.draw.connect(_draw_outline)
	add_child(outline)
	apply_cards([])

func apply_cards(ids: Array) -> void:
	cards = ids.duplicate()
	S = Cards.compute(cards)
	combos = Cards.combos_of(cards)
	_update_max_hp()

## Vita massima (con il Trofeo) e grandezza: più vita = personaggio più grosso, Tascabile = più piccolo.
func _update_max_hp() -> void:
	max_hp = minf(500.0, S.max_hp * (1.0 + trophy_k))
	sz = maxf(0.4, S.size * clampf(pow(max_hp / 100.0, 0.3), 0.8, 1.6))
	BODY_R = BODY_R0 * sz
	if cap != null:
		cap.radius = 13.0 * K * sz
		cap.height = 38.0 * K * sz

## Nuovo round (non nuovo duello): il Trofeo si azzera.
func new_round() -> void:
	trophy_k = 0.0
	_update_max_hp()

func add_card(id: String) -> Array:
	var before := combos.duplicate()
	var ids := cards.duplicate()
	ids.append(id)
	apply_cards(ids)
	var fresh := []
	for c in combos:
		if not before.has(c):
			fresh.append(c)
	return fresh

func reset_round_state() -> void:
	safe = false
	second_used = 0
	phoenix_used = 0

func spawn_at(p: Vector2) -> void:
	global_position = p
	velocity = Vector2.ZERO
	_update_max_hp()
	streak_n = 0; eye_n = 0; echo_q.clear(); magnet_t = 0.0; magnet_tgt = null
	harpoon_cd = 0.0; fridge_cd = 0.0; heart_cd = 0.0; pull_t = 0.0; ram_t = 0.0; hot_t = 0.0
	slowed_t = 0.0; heavy_t = 0.0; reflex_cd = 0.0; spikes_cd2 = 0.0; air_top = p.y; orbit_cd = {}
	hp = max_hp; hp_shown = hp
	alive = true; visible = true
	revive_t = 0.0
	ammo = int(S.mag); reload_t = 0.0; fire_cd = 0.0; parry_t = 0.0; parry_cd = 0.0; dash_t = 0.0; dash_cd = 0.0
	poison_t = 0.0; slow_t = 0.0; freeze_t = 0.0; adren_t = 0.0; since_hurt = 99.0; breath = 3.0
	burst_q = 0; counter_shots = 0; jet_fuel = S.jetpack; drop_t = 0.0
	crust_n = int(S.crust); crust_t = 0.0; still_t = 0.0; stomp_cd = 0.0
	collision_mask = 1 | 4
	invuln = 1.0
	sq = Vector2(0.6, 1.5); sqv = Vector2.ZERO
	scarf.clear(); scarf_prev.clear()
	for k in 8:
		scarf.append(p + Vector2(-facing * 3.5 * k, -12))
		scarf_prev.append(scarf[k])
	reset_physics_interpolation()

func center() -> Vector2:
	return global_position + Vector2(0, -6.0 * K * sz)

## Distanza tra un segmento (un colpo che viaggia) e il corpo del robot disegnato: una linea dalla testa ai piedi.
const BODY_R0 := 13.0 * K
var BODY_R := BODY_R0
func body_dist(a: Vector2, b: Vector2) -> float:
	BODY_R = BODY_R0 * sz
	var top := global_position + Vector2(0, -26.0 * K * sz)
	var bot := global_position + Vector2(0, 10.0 * K * sz)
	var cp := Geometry2D.get_closest_points_between_segments(a, b, top, bot)
	return (cp[0] as Vector2).distance_to(cp[1])

func is_live() -> bool:
	return alive or revive_t > 0.0

# =============================================================== simulazione

const EMPTY_STATE := {"btn": {}, "press": {}, "move": Vector2.ZERO, "aim": Vector2.RIGHT, "aim_on": false}

var next_state := {}

## Legge i comandi (tasti o CPU) prima che qualcuno si muova: così nessuno decide vedendo l'altro già spostato.
func read_input(dt: float) -> void:
	if not alive:
		return
	next_state = ai.think(self, dt) if ai != null else Pads.get_state(dev)

func step(dt: float) -> void:
	if not alive:
		if revive_t > 0.0:
			revive_t -= dt
			if revive_t <= 0.0:
				_revive()
		return
	# Fermi Tutti!: tutto il personaggio va al 30%
	if slowed_t > 0.0:
		slowed_t -= dt
		dt *= 0.3
	if heavy_t > 0.0:
		heavy_t -= dt
	var s: Dictionary
	if not next_state.is_empty():
		s = next_state
		next_state = {}
	elif ai != null:
		s = ai.think(self, dt)
	else:
		s = Pads.get_state(dev)
	var raw_aim_state := s
	if locked or freeze_t > 0.0:
		s = EMPTY_STATE.duplicate()
		s.aim = raw_aim_state.get("aim", aim)
		s.aim_on = raw_aim_state.get("aim_on", false) and not freeze_t > 0.0
	var mv: Vector2 = s.move
	var on_floor := is_on_floor()
	_timers(dt)
	_statuses(dt)
	_v7_tick(dt)
	if not alive:
		return
	if freeze_t <= 0.0:
		_aim(raw_aim_state if locked else s, mv)
	var env: Dictionary = main.world.env_for(self, on_floor)
	in_water = env.water

	wall = 0
	if not on_floor:
		if test_move(global_transform, Vector2(-8, 0)): wall = -1
		elif test_move(global_transform, Vector2(8, 0)): wall = 1

	if on_floor or env.vine or wall != 0:
		if wall == 0 or on_floor:
			coyote = COYOTE
		air_jumps = int(S.air_jumps)    # toccare un muro ridà il doppio salto
		if on_floor:
			jet_fuel = minf(S.jetpack, jet_fuel + dt * 1.5)
	if s.press.get("jump", false):
		jump_buf = BUFFER
	if s.btn.get("jump", false):
		jump_hold += dt
	else:
		jump_hold = 0.0

	var run: float = S.run
	if slow_t > 0.0: run *= 0.6
	if adren_t > 0.0: run *= 1.3
	if in_water: run *= 0.72

	# --- attraversare le piattaforme verso il basso (giù + salto)
	if drop_t > 0.0:
		drop_t -= dt
		if drop_t <= 0.0:
			collision_mask = 1 | 4
	if on_floor and on_plat and mv.y > 0.6 and s.press.get("jump", false):
		drop_t = 0.22
		collision_mask = 1
		jump_buf = 0.0
		global_position.y += 2.0

	# --- scatto
	# come nel genere non c'è scatto di base: si sblocca con le carte. Senza, il tasto dello scatto para.
	if S.dash > 0.0 and s.press.get("dash", false) and dash_cd <= 0.0 and dash_t <= 0.0:
		_dash(mv)

	if ram_t > 0.0:
		# Ariete: scatto della parata che travolge
		ram_t -= dt
		velocity = ram_v
		ghost_n += 1
		if ghost_n % 2 == 0:
			G.fx.ghost(self)
		for q in main.players:
			if q != self and q.alive and not ram_hit.has(q.idx) and q.center().distance_to(center()) < (BODY_R + q.BODY_R + 14.0):
				ram_hit[q.idx] = true
				q.hurt(ram_dmg, ram_v.normalized(), self, col, "", 1.6)
				main.gadgets.slash(center() - ram_v.normalized() * 50.0, center() + ram_v.normalized() * 50.0, col)
		if ram_t <= 0.0:
			velocity *= 0.35
	elif dash_t > 0.0:
		dash_t -= dt
		velocity = dash_dir * S.dash_v
		ghost_n += 1
		if ghost_n % 3 == 0:
			G.fx.ghost(self)
		if S.dash_blade > 0.0:
			for q in main.players:
				if q != self and q.alive and not dash_hit.has(q.idx) and q.center().distance_to(center()) < 40.0 * K:
					dash_hit[q.idx] = true
					q.hurt(S.dash_blade, dash_dir, self, col)
					main.gadgets.slash(center() - dash_dir * 60.0, center() + dash_dir * 60.0, col)
		if dash_t <= 0.0:
			velocity *= 0.45
	else:
		var ctrl := 1.0 if on_floor else AIR
		if wall_lock > 0.0:
			ctrl *= 0.2
		if env.ice:
			ctrl *= 0.22
		var target := mv.x * run
		var a := run / ACC_T * ctrl
		if absf(velocity.x) > run and (signf(velocity.x) == signf(target) or (target == 0.0 and not on_floor)):
			a = 1500.0
		velocity.x = move_toward(velocity.x, target, a * dt)
		# verticale
		var g: float = GRAV * S.grav * env.grav * (1.6 if heavy_t > 0.0 else 1.0)
		if velocity.y > 0.0: g *= 1.15
		var maxf_ := MAXFALL
		if shape == "patata":
			g *= 1.08                                # la più pesante
		elif shape == "raviolo" and velocity.y > 0.0 and mv.y < 0.6:
			g *= 0.7; maxf_ = 950.0                  # plana piatto
		if mv.y > 0.6 and not on_floor:
			g *= 1.4; maxf_ = 1350.0
		if in_water:
			g *= 0.35; maxf_ = 320.0
		velocity.y = minf(velocity.y + g * dt, maxf_)
		if jumping and velocity.y < 0.0 and not s.btn.get("jump", false):
			velocity.y *= CUT
			jumping = false
		if velocity.y >= 0.0:
			jumping = false
		if env.vine and not on_floor:
			velocity.y = minf(velocity.y, 140.0)
		sliding = false
		# aggrapparsi: contro il muro si scivola piano (tenendo verso il muro quasi fermi)
		var grip := WALL_SLIDE if signf(mv.x) == float(wall) else WALL_SLIDE * 2.2
		if wall != 0 and velocity.y > grip and mv.y < 0.6:
			velocity.y = move_toward(velocity.y, grip, 12000.0 * dt)
			sliding = true
			if not grip_was:
				# presa sul muro: si sente e si vede
				Sfx.play("land", -12.0, 1.4)
				sq = Vector2(0.85, 1.12)
				G.fx.dust(global_position + Vector2(wall * 13, -4), 3, 0.0)
			slide_fx -= dt
			if slide_fx <= 0.0:
				slide_fx = 0.05
				G.fx.dust(global_position + Vector2(wall * 13, -6), 1, 0.0)
		grip_was = sliding
		velocity += env.push * dt
		if env.has("lift"):
			velocity.y = maxf(velocity.y, -570.0)
		# jetpack: tieni premuto salto in aria
		if S.jetpack > 0.0 and not on_floor and jump_hold > 0.16 and jet_fuel > 0.0 and air_jumps == 0:
			velocity.y = move_toward(velocity.y, -500.0, 5200.0 * dt)
			jet_fuel -= dt
			jet_fx -= dt
			if jet_fx <= 0.0:
				jet_fx = 0.04
				G.fx_add.spark(global_position + Vector2(-facing * 8, 16), Vector2.DOWN, 2, Color(1.0, 0.7, 0.3), 500.0, 0.3)
				G.fx.smoke(global_position + Vector2(0, 22), 1)
				if combos.has("razzo") and int(jet_fuel * 20) % 3 == 0:
					main.gadgets.explosion(global_position + Vector2(0, 30), 55.0, 10.0, self, col, 0.0)

	# --- salti (memoria del tasto + coyote time); in acqua si nuota
	if jump_buf > 0.0 and dash_t <= 0.0 and heavy_t <= 0.0:
		if in_water and not on_floor:
			velocity.y = -520.0
			jump_buf = 0.0; jumping = true
			sq = Vector2(0.8, 1.2)
			Sfx.play("swim", -6.0)
			G.fx.dust(global_position + Vector2(0, 12), 3, 0.0)
		elif on_floor or coyote > 0.0:
			velocity.y = -S.jump_v
			jumping = true; coyote = 0.0; jump_buf = 0.0
			sq = Vector2(0.7, 1.35)
			if shape == "wurstel": alt_t = 0.2
			Sfx.play("jump", -4.0)
			G.fx.dust(global_position + Vector2(0, FEET), 5, 0.0)
		elif wall != 0:
			velocity = Vector2(-wall * WALLJ.x, -WALLJ.y * S.jump_v / float(Cards.BASE.jump_v))
			wall_lock = WALL_LOCK
			facing = -wall
			jumping = true; jump_buf = 0.0
			sq = Vector2(0.75, 1.3)
			Sfx.play("walljump", -3.0)
			G.fx.dust(global_position + Vector2(wall * 13, 0), 6, -wall * 250.0)
		elif air_jumps > 0:
			air_jumps -= 1
			velocity.y = -S.djump_v
			jumping = true; jump_buf = 0.0
			sq = Vector2(0.75, 1.3)
			Sfx.play("jump2", -4.0)
			if shape == "fusillo": spin_t = 0.42
			G.fx_add.ring(global_position + Vector2(0, FEET), 6.0, 40.0, col, 0.3, 4.0, 0.5)
			trigger("jump")

	# --- parata
	var want_parry: bool = s.press.get("parry", false)
	if want_parry and parry_cd <= 0.0 and parry_t <= 0.0:
		parry_t = S.parry_t
		parry_cd = S.parry_cd
		Sfx.play("parry", -4.0)
		mood = "angry"; mood_t = 0.35
		sq = Vector2(1.15, 0.9)
		if S.parry_dash > 0.0:
			# Padella Volante: la parata ti lancia dove miri
			velocity = aim * (620.0 + 160.0 * (S.parry_dash - 1.0))
			jumping = false
			G.fx.dust(global_position + Vector2(0, FEET), 5, -aim.x * 200.0)
		trigger("parry")

	# --- ricarica e sparo
	var mag := int(S.mag)
	# niente ricarica a mano (come nel genere): appena smetti di sparare l'arma si ricarica da sola,
	# anche se hai sparato un colpo solo. Sparare di nuovo interrompe la ricarica (se hai ancora colpi).
	if reload_t > 0.0:
		reload_t -= dt
		if reload_t <= 0.0:
			ammo = mag
			Sfx.play("reload_in", -3.0)
			Pads.rumble(dev, 0.15, 0.0, 0.05)
			trigger("reload")       # «quando ricarichi»: a ricarica completa (non a ogni pausa fra un colpo e l'altro)
	elif ammo < mag:
		auto_reload -= dt
		if auto_reload <= 0.0:
			_start_reload()
	if burst_q > 0:
		burst_t -= dt
		if burst_t <= 0.0:
			burst_q -= 1
			burst_t = 0.055
			_shoot_once(true)
	if parry_t <= 0.0 and dash_t <= 0.0:
		if s.btn.get("shoot", false) and fire_cd <= 0.0 and (reload_t <= 0.0 or ammo > 0):
			if ammo > 0:
				reload_t = 0.0      # si spara coi colpi rimasti: la ricarica riparte quando ti fermi
				_fire()
			elif s.press.get("shoot", false):
				Sfx.play("empty", -6.0)
				fire_cd = 0.15

	# Arpione: chi è stato agganciato viene trascinato
	if pull_t > 0.0:
		pull_t -= dt
		velocity = pull_v
		if pull_t <= 0.0:
			velocity *= 0.3
	# --- integrazione (la velocità è scalata dal rallentatore; nastri e piattaforme mobili trasportano)
	var vy_before := velocity.y
	var k := dt / PD
	var carry: Vector2 = env.carry
	velocity += carry
	velocity *= k
	move_and_slide()
	velocity /= k
	velocity -= carry
	on_floor = is_on_floor()
	# si spingono le casse camminandoci contro
	for i in get_slide_collision_count():
		var cc := get_slide_collision(i)
		var co := cc.get_collider()
		if co is RigidBody2D and absf(cc.get_normal().x) > 0.6:
			(co as RigidBody2D).apply_central_impulse(-cc.get_normal() * 22.0)
	on_plat = false
	if on_floor:
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_normal().y < -0.5:
				var o := c.get_collider()
				if o is CollisionObject2D and (o as CollisionObject2D).collision_layer == 4:
					on_plat = true
	# Molle di Gelatina: cadere sulla testa di un nemico
	stomp_cd -= dt
	if S.stomp > 0.0 and vy_before > 150.0 and stomp_cd <= 0.0:
		var feet := global_position + Vector2(0, FEET)
		for q in main.players:
			if q == self or not q.alive or q.untouchable(self):
				continue
			var top: Vector2 = q.center() + Vector2(0, -16.0 * K)
			if absf(feet.x - top.x) < 22.0 and feet.y > top.y - 14.0 and feet.y < q.center().y + 4.0:
				q.hurt(S.stomp, Vector2.DOWN, self, col, "", 0.5)
				if combos.has("pogo"):
					main.gadgets.explosion(feet + Vector2(0, 10), 95.0, 35.0, self, col, 0.0, true)
				velocity.y = -S.jump_v * 0.85
				air_jumps = int(S.air_jumps)
				stomp_cd = 0.35
				sq = Vector2(1.4, 0.7)
				G.fx_add.ring(feet, 6.0, 50.0, col, 0.25, 5.0, 0.9)
				Sfx.play("boing", -2.0)
				break
	# Camomilla: fermo a terra = colpo caricato
	if on_floor and absf(velocity.x) < 25.0:
		still_t += dt
	else:
		still_t = 0.0
	# Castello di Panettone: la crosta si riforma
	if combos.has("fortezza") and crust_n < int(S.crust):
		crust_t += dt
		if crust_t >= 6.0:
			crust_t = 0.0
			crust_n += 1
			G.fx_add.ring(center(), 50.0, 20.0, Color(0.95, 0.75, 0.4), 0.3, 5.0, 0.8)
	# Pestone: atterrare dopo una caduta di almeno 1,5 personaggi
	if not on_floor:
		air_top = minf(air_top, global_position.y)
	else:
		if not was_floor and S.stomp2 > 0.0 and global_position.y - air_top >= 1.5 * Cards.CH:
			_stomp_wave()
		air_top = global_position.y
	if on_floor and not was_floor and vy_before > 250.0:
		var f := clampf(vy_before / 1500.0, 0.2, 1.0)
		sq = Vector2(1.0 + 0.45 * f, 1.0 - 0.38 * f)
		_land_quirk(vy_before)
		G.fx.dust(global_position + Vector2(0, FEET), int(3 + 6 * f), 0.0)
		Sfx.play("land", -10.0 + f * 6.0)
	was_floor = on_floor
	if S.sight > 0.0:
		var q := PhysicsRayQueryParameters2D.create(muzzle(), muzzle() + aim * 2000.0, 1)
		var hit := G.space.intersect_ray(q) if not combos.has("oltre") else {}
		sight_end = hit.position if hit else muzzle() + aim * 2000.0
	_animate(dt, on_floor, mv)

func _timers(dt: float) -> void:
	coyote -= dt; jump_buf -= dt; wall_lock -= dt
	fire_cd -= dt; dash_cd -= dt; parry_cd -= dt
	if parry_t > 0.0: parry_t -= dt
	invuln -= dt; hurt_t -= dt; mood_t -= dt
	portal_cd -= dt
	spike_cd -= dt; hurt_trig_cd -= dt; t_alive += dt
	recoil = maxf(0.0, recoil - dt * 7.0)
	_ind_tick(dt)

# ------------------------------------------------------------------ indicatori di colpi, ricarica e parata
# Leggono solo lo stato vero (ammo, reload_t, parry_cd, parry_t): non cambiano nessun tempo del gioco.
var ind_ammo_prev := -1
var ind_spent := []            # [indice del colpo, tempo] per il lampo del colpo appena sparato
var ind_full_t := 0.0          # lampo "caricatore pieno"
var ind_parry_was := true
var ind_parry_ready_t := 0.0   # onda "parata di nuovo pronta"
var ind_parry_used_t := 0.0    # anello che si spezza "parata usata"
var ind_parry_t_prev := 0.0

func _ind_tick(dt: float) -> void:
	var mag := int(S.mag)
	if ind_ammo_prev >= 0:
		if ammo < ind_ammo_prev:
			for i in range(ammo, mini(ind_ammo_prev, mag)):
				ind_spent.append([i, 0.0])
		elif ammo > ind_ammo_prev and ammo >= mag:
			ind_full_t = 0.35
	ind_ammo_prev = ammo
	for e in ind_spent:
		e[1] += dt
	ind_spent = ind_spent.filter(func(e): return e[1] < 0.3)
	ind_full_t = maxf(0.0, ind_full_t - dt)
	var ready := parry_ready()
	if ready and not ind_parry_was:
		ind_parry_ready_t = 0.45
	if parry_t > 0.0 and ind_parry_t_prev <= 0.0:
		ind_parry_used_t = 0.3
	ind_parry_was = ready
	ind_parry_t_prev = parry_t
	ind_parry_ready_t = maxf(0.0, ind_parry_ready_t - dt)
	ind_parry_used_t = maxf(0.0, ind_parry_used_t - dt)

func parry_ready() -> bool:
	return parry_cd <= 0.0 and parry_t <= 0.0

func _statuses(dt: float) -> void:
	since_hurt += dt
	slow_t -= dt
	adren_t -= dt
	freeze_cd -= dt
	if freeze_t > 0.0:
		freeze_t -= dt
		velocity.x = move_toward(velocity.x, 0.0, 3000.0 * dt)
	if poison_t > 0.0 and safe:
		poison_t = 0.0
	if poison_t > 0.0:
		poison_t -= dt
		poison_tick -= dt
		if poison_tick <= 0.0:
			poison_tick = 0.5
			if randf() < 0.7:
				G.fx.dust(center(), 1, 0.0)
			dot(poison_dps * 0.5, poison_src, Color(0.5, 1.0, 0.4))
			if not alive:
				return
	if S.regen > 0.0 and since_hurt > 2.0 and hp < max_hp:
		hp = minf(max_hp, hp + S.regen * dt)

func _aim(s: Dictionary, mv: Vector2) -> void:
	if dev == Pads.KB and ai == null:
		var d := get_global_mouse_position() - center()
		if d.length() > 4.0:
			aim = d.normalized()
	elif s.aim_on:
		aim = s.aim
	elif mv.length() > 0.5:
		aim = mv.normalized()
	if absf(aim.x) > 0.15:
		facing = signf(aim.x)

func _dash(mv: Vector2) -> void:
	dash_dir = mv.normalized() if mv.length() > 0.35 else Vector2(facing, 0)
	dash_cd = S.dash_cd
	jumping = false
	dash_hit = {}
	Pads.rumble(dev, 0.3, 0.0, 0.08)
	mood = "angry"; mood_t = 0.3
	if S.dash_reload > 0.0 and ammo < int(S.mag):
		ammo = int(S.mag); reload_t = 0.0
		Sfx.play("reload_in", -3.0)
		G.fx_add.ring(center(), 8.0, 36.0, col.lightened(0.4), 0.2, 3.0, 0.8)
	if S.blink > 0.0:
		_blink(dash_dir * S.blink)
		return
	dash_t = S.dash_t
	velocity = dash_dir * S.dash_v
	Sfx.play("dash", -2.0)
	G.fx.dust(global_position + Vector2(0, FEET), 6, -dash_dir.x * 200.0)
	sq = Vector2(1.35, 0.75)

## Teletrasporto: cerca un punto libero lungo la direzione, anche oltre i muri.
func _blink(off: Vector2) -> void:
	var from := global_position
	var best := from
	var shape_q := PhysicsShapeQueryParameters2D.new()
	shape_q.shape = (get_child(0) as CollisionShape2D).shape
	shape_q.collision_mask = 1
	for i in range(10, 0, -1):
		var p := from + off * (float(i) / 10.0)
		if not Rect2(60, 60, 1480, 800).has_point(p):
			continue
		shape_q.transform = Transform2D(0, p)
		if G.space.intersect_shape(shape_q, 1).is_empty():
			best = p
			break
	G.fx_add.ring(center(), 10.0, 70.0, col, 0.3, 4.0, 0.9)
	G.fx.ghost(self)
	if combos.has("quantica"):
		for q in main.players:
			if q != self and q.alive and main.bullets._seg_dist(from, best, q.center()) < 50.0 * K:
				q.hurt(60.0, (best - from).normalized(), self, col)
		main.gadgets.slash(from + Vector2(0, -4), best + Vector2(0, -4), col)
	global_position = best
	reset_physics_interpolation()
	velocity = off.normalized() * 300.0
	Sfx.play("portal", -2.0, 1.3)
	G.fx_add.ring(center(), 10.0, 70.0, col, 0.3, 4.0, 0.9)
	G.fx_add.flash(center(), 60.0, Color(col.r, col.g, col.b, 0.8), 0.08)

## Da dove parte il colpo: stessa distanza dal centro per tutti i personaggi (sono solo estetici:
## prima la bocca dell'arma dipendeva dalla larghezza del disegno, e i cibi larghi sparavano "più avanti").
func muzzle() -> Vector2:
	return center() + Vector2(0, 1) + aim * (23.0 * RS * sz + 3.0 + (19.0 - recoil * 5.0) * RS * sz)

func hand_pos() -> Vector2:
	# la mano sta appena fuori dal corpo del personaggio (che ha larghezze diverse)
	return center() + Vector2(0, 1) + aim * (Robot.width(shape) * 0.45 * RS * sz + 3.0)

func _start_reload() -> void:
	reload_t = S.reload
	reload_total = S.reload
	Sfx.play("reload_out", -4.0)

func cur_dmg() -> float:
	var d: float = S.dmg
	if S.rage > 0.0 and hp < max_hp * 0.5:
		d *= 1.0 + 0.35 * S.rage
	if counter_shots > 0:
		d *= 1.5
	# Filotto: +50% per ogni colpo a segno di fila (+100% con due copie), al massimo +200%
	if S.streak > 0.0 and streak_n > 0:
		d *= 1.0 + minf(2.0, 0.5 * S.streak * streak_n)
	return d

## Ultima Spiaggia: sotto metà vita
func last_stand() -> bool:
	return S.last_stand > 0.0 and hp < max_hp * 0.5

func cur_fire_cd() -> float:
	var c: float = S.fire_cd
	if S.rage > 0.0 and hp < max_hp * 0.5:
		c *= pow(0.8, S.rage)
	if adren_t > 0.0:
		c *= 0.75
	if last_stand():
		c /= 2.0 if S.last_stand < 2.0 else 4.0
	return maxf(c, 1.0 / 18.0)

func _fire() -> void:
	if not last_stand():
		ammo -= 1
	fire_cd = cur_fire_cd()
	burst_q = int(S.burst)
	burst_t = 0.055
	var dmg_used := _shoot_once(false)
	# rinculo che spinge (più forte in aria)
	var push: float = (90.0 if is_on_floor() else 150.0) * S.recoil
	velocity -= aim * push
	if not is_on_floor() and aim.y > 0.5:
		velocity.y = minf(velocity.y, -200.0 * minf(2.0, S.recoil))
	# Calcio di Mulo: ogni sparo ti lancia dalla parte opposta (circa 4 personaggi, cresce col danno)
	if S.mule > 0.0:
		var kick: float = 750.0 * sqrt(maxf(dmg_used, 1.0) / (Cards.BASE.dmg * 1.35)) * S.mule
		velocity = velocity * 0.3 - aim * minf(kick, 2200.0)
		jumping = false
		G.fx.dust(global_position + Vector2(0, FEET * sz), 4, aim.x * 200.0)
	auto_reload = AUTO_RELOAD_DELAY
	if counter_shots > 0:
		counter_shots -= 1
	shot_n += 1
	# Déjà Vu: 1 s dopo (e 2 s con due copie) un fantasma spara di nuovo da qui
	for k in int(S.echo):
		echo_q.append({"t": 1.0 * (k + 1), "pos": muzzle(), "c": center()})
	# Usa e Getta: caricatore vuoto = lanci la pistola
	if S.toss > 0.0 and ammo <= 0:
		for k in int(S.toss):
			var dv := aim.rotated((k - (S.toss - 1.0) * 0.5) * 0.25)
			main.gadgets.add_toss(self, hand_pos(), dv * 900.0 + Vector2(0, -180) + velocity * 0.3)

## Uno sparo: tutti i proiettili (ventaglio, doppietta) o i raggi. Restituisce il danno di un proiettile.
func _shoot_once(extra: bool, from_pos = null, dir_override = null, dmg_k := 1.0, fired := true) -> float:
	var m: Vector2 = muzzle() if from_pos == null else from_pos
	var adir: Vector2 = aim if dir_override == null else dir_override
	var dmg := cur_dmg() * dmg_k
	var big := 1.0
	# Gran Finale: l'ultimo colpo (gli ultimi 2 con due copie) è gigante, danno +150%
	if S.finale > 0.0 and from_pos == null and not extra and ammo < int(S.finale) and not last_stand():
		dmg *= 2.5; big = 3.0
	# Occhio per Occhio: il colpo caricato fa danno +100%
	if eye_n > 0 and from_pos == null:
		eye_n -= 1
		dmg *= 2.0
		G.fx_add.ring(m, 4.0, 34.0, Color(1, 0.3, 0.25), 0.2, 3.0, 0.9)
	var n := int(S.pellets)
	st_shots += n
	var shot: int = main.bullets.new_shot(self)
	for i in n:
		var c := i - (n - 1) * 0.5
		var ang := 0.0
		var off := Vector2.ZERO
		if S.fan > 0.0:
			ang = deg_to_rad(7.0) * c                     # Ventaglio: 7° fra un proiettile e l'altro
		elif n > 1:
			off = adir.orthogonal() * 12.0 * c            # Doppietta: affiancati
		var dir := adir.rotated(ang)
		if S.ray > 0.0:
			var bd: Dictionary = main.bullets.make(self, m + off, dir * 100.0, dmg)
			bd.w = 6.0 * S.ray * (1.5 if big > 1.0 else 1.0)
			bd.fired = fired
			bd.shot = shot
			main.bullets.shot_add(shot)
			main.gadgets.aim_beam(self, m + off, dir, dmg, bd)
		else:
			var bv: float = S.bullet_v
			var b: Dictionary = main.bullets.fire(self, m + off, dir * bv * randf_range(0.98, 1.02) + velocity * 0.12, dmg, shot, fired)
			b.small = n > 2 or S.fire_cd < 0.12
			if big > 1.0:
				b.r *= big; b.r0 = b.r
	recoil = 1.0
	G.fx_add.muzzle(m, adir, col)
	if from_pos == null and (not extra or randf() < 0.5):
		G.fx.shell(hand_pos(), Vector2(-facing * randf_range(120, 220), randf_range(-420, -300)))
	if from_pos == null:
		G.cam.kick(-adir, 0.035)
		Pads.rumble(dev, 0.35, 0.05, 0.06)
	if S.ray > 0.0:
		Sfx.play("laser", -6.0, 1.3)
	else:
		Sfx.play("shot_big" if dmg > 80.0 else "shot", -3.0 if from_pos == null else -8.0, 1.0 if n == 1 else 0.85)
	return dmg

## Un proiettile arriva sullo scudo: lo rimanda sempre indietro, e diventa tuo.
func try_parry(b: Dictionary) -> bool:
	if parry_t <= 0.0:
		return false
	var perfect = (S.parry_t - parry_t) <= PERFECT
	var n: Vector2 = (b.pos - center()).normalized()
	main.bullets.reassign(b, self)
	b.reflected = true
	b.life = 2.5
	b.hits = {}
	b.pos = center() + n * (S.shield_r * sz + 4.0)
	b.prev = b.pos
	b.wbase = b.pos
	b.trail = [b.pos]
	b.returning = false; b.boom2 = 0; b.ghost = false; b.amb = 0; b.amb_t = 0.0
	var speed: float = maxf((b.vel as Vector2).length(), 500.0)
	var dir: Vector2 = -(b.vel as Vector2).normalized() if (b.vel as Vector2).length() > 1.0 else n
	if perfect:
		# parata perfetta: rimandato dritto al nemico più vicino, più veloce, danno ×1,5
		var tgt: Vector2 = main.nearest_enemy_pos(self, b.pos)
		if tgt != Vector2.INF:
			dir = (tgt - b.pos).normalized()
		speed *= 1.35
		b.dmg *= 1.5
		b.perfect = true
		st_perfect += 1
		G.fx_add.ring(center(), 24.0, 96.0, Color(1, 1, 1), 0.3, 6.0, 0.95)
		G.fx_add.ring(center(), 16.0, 70.0, col, 0.28, 4.0, 0.8)
		G.fx_add.flash(center(), 70.0, Color(1, 1, 1, 0.8), 0.1)
		Sfx.play("perfect", 0.0, 1.0, 0.02)
		Pads.rumble(dev, 0.6, 0.6, 0.2)
		mood = "happy"; mood_t = 0.6
	else:
		G.fx_add.ring(b.pos, 6.0, 46.0, col, 0.2, 4.0, 0.8)
		Sfx.play("reflect", -2.0)
		Pads.rumble(dev, 0.3, 0.3, 0.08)
	b.vel = dir * speed
	# Con gli Interessi: il proiettile parato torna triplicato (quintuplicato con due copie), una volta sola
	if S.interest > 0.0 and not b.get("tripled", false):
		b.tripled = true
		var extra := 2 if S.interest < 2.0 else 4
		for k in extra:
			var step_i := (k / 2 + 1) * (1 if k % 2 == 0 else -1)
			var cp: Dictionary = b.duplicate()
			cp.vel = dir.rotated(deg_to_rad(15.0) * step_i) * speed
			cp.trail = [b.pos]
			cp.hits = {}
			main.bullets.shot_add(cp.shot)
			main.bullets.push(cp)
	G.fx_add.spark(b.pos, n, 10, col, 600.0, 0.9)
	parry_success(b)
	return true

func parry_success(_b) -> void:
	pass

func heal(x: float) -> void:
	if not alive or x <= 0.0:
		return
	hp = minf(max_hp, hp + x)

func add_poison(total: float, src: Node) -> void:
	poison_dps = maxf(poison_dps if poison_t > 0.0 else 0.0, total / 3.0)
	poison_t = 3.0
	poison_src = src

func hurt(dmg: float, dir: Vector2, from: Node, bcol: Color, kind := "", knock := 1.0) -> void:
	if not alive or invuln > 0.0 or safe:
		return
	# Scatto Fantasma: durante lo scatto nessun attacco ti tocca (esplosioni, fulmini e lame comprese)
	if dash_t > 0.0 and S.dash_ghost > 0.0 and from != null:
		return
	# Crosta di Pane: il primo colpo (non il danno continuo) si rompe sulla crosta
	if crust_n > 0 and dmg >= 5.0:
		crust_n -= 1
		crust_t = 0.0
		G.fx_add.ring(center(), 18.0, 64.0, Color(0.95, 0.75, 0.4), 0.3, 7.0, 0.95)
		G.fx_add.spark(center(), dir, 12, Color(0.85, 0.6, 0.3), 600.0, 1.2)
		Sfx.play("reflect", -1.0, 0.7)
		velocity += dir * 160.0 * S.kb_resist
		sq = Vector2(1.15, 0.9)
		return
	dmg *= 1.0 - S.armor
	var real := minf(dmg, maxf(hp, 0.0))
	hp -= dmg
	hurt_t = 0.18
	since_hurt = 0.0
	mood = "hurt"; mood_t = 0.45
	if from != null and from != self:
		last_from = from
		from.st_dmg += real
		if from.S.lifesteal > 0.0:
			from.heal(real * from.S.lifesteal)
	# spinta: cresce col danno ma senza scaraventare fuori mappa con i colpi pesanti
	velocity += (dir * (150.0 + minf(dmg, 45.0) * 6.5) * knock + Vector2(0, -130)) * S.kb_resist
	sq = Vector2(1.3, 0.75)
	var pos := center()
	# niente fermo immagine: il gioco non si ferma mai (i tasti premuti in quell'istante andavano persi)
	G.cam.kick(dir, clampf(0.12 + dmg * 0.004, 0.12, 0.38))
	# colpo subito: lampo piccolo, scintille nella direzione del colpo, pochi pezzetti del colore del cibo colpito
	G.fx_add.flash(pos, 44.0, Color(1, 1, 1, 0.85), 0.07)
	G.fx_add.spark(pos, dir, 6, bcol, 800.0, 0.6)
	G.fx.splash(pos, dir, 7 + int(minf(dmg, 60.0) / 10.0), bcol)
	G.fx.shards(pos, dir, 3, Robot.TONE.get(Robot.norm(shape), col))
	G.fx.number(pos + Vector2(0, -50), int(round(dmg)), Color(1, 0.95, 0.35) if kind == "crit" else bcol, dmg > 25.0 or kind == "crit")
	Sfx.play("hit", 0.0)
	if kind == "crit":
		Sfx.play("crit", -3.0)
	Pads.rumble(dev, 0.5, 0.8, 0.18)
	if from and from.has_method("hurt"):
		Pads.rumble(from.dev, 0.2, 0.25, 0.08)
	if hp <= 0.0:
		die(dir, from)
	elif from != null and from != self and is_instance_valid(from):
		trigger("hurt", {"from": from})

## Vero se in questo momento un attacco di «from» non ti tocca.
func untouchable(from: Node) -> bool:
	return not alive or invuln > 0.0 or (dash_t > 0.0 and S.dash_ghost > 0.0 and from != null)

## Danno continuo (veleno, gas, fiamme, scosse): niente spinta né lampi, ma conta come danno vero.
func dot(d: float, src: Node, c: Color) -> void:
	if not alive or safe or invuln > 0.0:
		return
	if dash_t > 0.0 and S.dash_ghost > 0.0 and src != null:
		return
	d *= 1.0 - S.armor
	var real := minf(d, maxf(hp, 0.0))
	hp -= d
	since_hurt = 0.0
	hurt_t = maxf(hurt_t, 0.06)
	G.fx.number(center() + Vector2(0, -60.0 * K), int(round(d)), c, false)
	if is_instance_valid(src) and src != self:
		src.st_dmg += real
		last_from = src
	if hp <= 0.0:
		die(Vector2.UP, src)

# =============================================================== effetti "QUANDO..."

## Un evento (pari, ricarichi, salti in aria, ti colpiscono, elimini): partono gli effetti delle carte legate.
## Più copie della stessa carta = effetto più grande o più oggetti. Niente ripetizioni artificiali.
func trigger(ev: String, ctx: Dictionary = {}) -> void:
	if not alive:
		return
	var G2: Node = main.gadgets
	match ev:
		"parry":
			# Scambio di Persona (prima di tutto: se scatti nella stessa parata, scatti verso di lui)
			var swapped: Node = null
			if S.swap > 0.0:
				swapped = main.nearest_enemy(self)
				if swapped != null:
					var a0 := global_position
					var b0: Vector2 = swapped.global_position
					G.fx_add.ring(center(), 10.0, 70.0, col, 0.3, 4.0, 0.9)
					G.fx_add.ring(swapped.center(), 10.0, 70.0, swapped.col, 0.3, 4.0, 0.9)
					main.gadgets.slash(center(), swapped.center(), col)
					global_position = b0
					swapped.global_position = a0
					reset_physics_interpolation(); swapped.reset_physics_interpolation()
					var vv := velocity; velocity = swapped.velocity; swapped.velocity = vv
					air_top = global_position.y; swapped.air_top = swapped.global_position.y
					Sfx.play("portal", -2.0, 1.2)
					if S.swap >= 2.0:
						swapped.hurt(30.0, Vector2.UP, self, col)
			# Ariete: 5 personaggi in 0,18 s (+2 personaggi e +25 danni con due copies)
			if S.ram > 0.0:
				var rd := aim
				if swapped != null and swapped.alive:
					rd = (swapped.center() - center()).normalized()
				var dist: float = (5.0 + 2.0 * (S.ram - 1.0)) * Cards.CH
				ram_t = 0.18
				ram_v = rd * dist / 0.18
				ram_dmg = 55.0 + 25.0 * (S.ram - 1.0)
				ram_hit = {}
				jumping = false
				Sfx.play("dash", -1.0)
				G.fx.dust(global_position + Vector2(0, FEET * sz), 6, -rd.x * 200.0)
			if S.faro > 0.0:
				G2.add_faro(self, 2 * int(S.faro))
			if S.hot > 0.0:
				hot_t = 2.0 + (S.hot - 1.0)
				hot_tick = 0.0
				Sfx.play("sizzle", -4.0)
			if S.guard > 0.0:
				G2.add_guard(self, 3 * int(S.guard))
			if S.mutiny > 0.0:
				G2.mutiny(self, S.mutiny >= 2.0)
			if S.freeze_all > 0.0:
				var dur: float = 1.5 + 0.5 * (S.freeze_all - 1.0)
				for q in main.players:
					if q != self and q.alive:
						q.slowed_t = maxf(q.slowed_t, dur)
				# l'attesa della parata parte alla fine del rallentatore
				parry_cd = S.parry_cd + dur
				G.fx_add.ring(center(), 20.0, 600.0, Color(0.6, 0.85, 1.0), 0.5, 6.0, 0.7)
				Sfx.play("freeze", -2.0)
			if S.tag > 0.0:
				var tg: Node = main.nearest_enemy(self)
				if tg != null:
					G2.add_tag(self, tg, 60.0 + 30.0 * (S.tag - 1.0))
		"jump":
			# Attenti Sotto!: ogni salto in aria sgancia una bomba (2 con due copie)
			var nb := int(S.bombs)
			for i in nb:
				G2.add_drop(self, global_position + Vector2((i - (nb - 1) * 0.5) * 24.0, 20.0 * sz))
		"kill":
			# Trofeo: vita piena e +50% di vita (+100% con due copie) fino a fine round
			if S.trophy > 0.0:
				trophy_k += 0.5 * S.trophy
				_update_max_hp()
				hp = max_hp
				G.fx_add.ring(center(), 10.0, 90.0, Color(1, 0.85, 0.3), 0.4, 5.0, 0.9)
				Sfx.play("perfect", -3.0, 0.8)

## Un tuo proiettile sparato ha colpito «q» (Colpo a segno). first = primo colpo a segno di questo sparo.
func on_shot_hit(q: Node, pos: Vector2, first: bool) -> void:
	if not alive or q == null or not is_instance_valid(q):
		return
	if S.magnet > 0.0:
		magnet_tgt = q
		magnet_t = 3.0 + 2.0 * (S.magnet - 1.0)
	if S.harpoon > 0.0 and harpoon_cd <= 0.0 and q.alive:
		harpoon_cd = 1.0
		var d: Vector2 = center() - q.center()
		var dist := minf((4.0 + 3.0 * (S.harpoon - 1.0)) * Cards.CH, maxf(0.0, d.length() - 40.0))
		if dist > 4.0:
			q.pull_t = 0.2
			q.pull_v = d.normalized() * dist / 0.2
			q.jumping = false
			main.gadgets.rope(self, q)
	if S.fridge > 0.0 and fridge_cd <= 0.0:
		fridge_cd = 2.0
		main.gadgets.add_fridge(self, pos, int(S.fridge))
	if S.weight > 0.0 and q.alive:
		# Zavorra: 2 s (3 s con due copie) senza salti, e cade più veloce
		q.heavy_t = maxf(q.heavy_t, 2.0 + (S.weight - 1.0))
		if q.velocity.y < 0.0:
			q.velocity.y = 0.0
		G.fx_add.ring(q.center(), 8.0, 40.0, Color(0.5, 0.5, 0.55), 0.25, 4.0, 0.9)
	if first:
		if S.thief > 0.0 and q.alive:
			var n := mini(int(S.thief), q.ammo)
			if n > 0:
				q.ammo -= n
				ammo = mini(int(S.mag), ammo + n)
				G.fx_add.ring(center(), 6.0, 30.0, col.lightened(0.4), 0.2, 3.0, 0.8)
		if S.streak > 0.0:
			streak_n += 1
		if S.boom2 > 0.0 and S.ray <= 0.0:
			ammo = mini(int(S.mag), ammo + 1)

## Uno sparo è finito senza colpire nessuno (Filotto si azzera).
func on_shot_miss() -> void:
	streak_n = 0

## Riflesso Condizionato: un proiettile sparato sta per colpirti e la carta è pronta: lo pari da solo.
func reflex_parry(b: Dictionary) -> bool:
	# usa la tua parata: solo se è pronta, e poi riparte l'attesa normale
	if S.reflex <= 0.0 or parry_cd > 0.0 or parry_t > 0.0 or not b.get("fired", false):
		return false
	parry_cd = S.parry_cd
	parry_t = S.parry_t - 0.1   # parata normale, non perfetta
	G.fx_add.ring(center(), 10.0, 60.0, Color(1, 1, 1), 0.25, 4.0, 0.9)
	trigger("parry")
	return try_parry(b)

## Ti ha colpito un proiettile sparato da «from» (Colpo subito).
func on_shot_taken(from: Node) -> void:
	if not alive:
		return
	if S.spikes2 > 0.0 and spikes_cd2 <= 0.0:
		spikes_cd2 = 0.5
		var nn := 8 * int(S.spikes2)
		for i in nn:
			var d := Vector2.from_angle(i * TAU / nn + 0.2)
			main.bullets.fire_simple(self, center() + d * 26.0 * sz, d * 900.0, 20.0)
		Sfx.play("shot", -5.0, 1.3)
	if S.eye > 0.0:
		eye_n = int(S.eye)          # la carica non si accumula

## Pestone: onda a terra, 2,5 personaggi per lato.
func _stomp_wave() -> void:
	var feet := global_position + Vector2(0, FEET * sz)
	var dmg: float = 30.0 + 15.0 * (S.stomp2 - 1.0)
	var reach := 2.5 * Cards.CH
	for q in main.players:
		if q == self or not q.alive:
			continue
		var c: Vector2 = q.center()
		if absf(c.x - feet.x) <= reach + q.BODY_R and c.y > feet.y - 70.0 and c.y < feet.y + 30.0:
			q.hurt(dmg, Vector2(signf(c.x - feet.x), -0.6).normalized(), self, col)
	main.gadgets.add_wave(feet, reach, col)
	G.cam.kick(Vector2.DOWN, 0.2)
	Sfx.play("boom", -6.0, 1.4)

## Effetti delle carte che durano nel tempo.
func _v7_tick(dt: float) -> void:
	magnet_t -= dt; harpoon_cd -= dt; fridge_cd -= dt; heart_cd -= dt; reflex_cd -= dt; spikes_cd2 -= dt
	# Déjà Vu
	var i := echo_q.size() - 1
	while i >= 0:
		var e: Dictionary = echo_q[i]
		e.t -= dt
		if e.t <= 0.0:
			echo_q.remove_at(i)
			var tgt: Vector2 = main.nearest_enemy_pos(self, e.pos)
			if tgt != Vector2.INF:
				G.fx_add.ring(e.c, 8.0, 40.0, Color(col.r, col.g, col.b, 0.8), 0.25, 3.0, 0.7)
				_shoot_once(true, e.pos, (tgt - (e.pos as Vector2)).normalized(), 0.5)
		i -= 1
	# Rovente: 20 danni ogni 0,5 s entro 2,5 personaggi
	if hot_t > 0.0:
		hot_t -= dt
		hot_tick -= dt
		if hot_tick <= 0.0:
			hot_tick = 0.5
			for q in main.players:
				if q != self and q.alive and q.center().distance_to(center()) < 2.5 * Cards.CH + q.BODY_R:
					q.hurt(20.0, (q.center() - center()).normalized(), self, Color(1, 0.5, 0.15), "", 0.4)
	# Girotondo: le munizioni ti girano intorno
	if S.orbit2 > 0.0:
		orbit_ang += dt * 3.2
		var n := mini(8, ammo)
		var dmg: float = 30.0 + 15.0 * (S.orbit2 - 1.0)
		for k in orbit_cd.keys():
			orbit_cd[k] -= dt
		for j in n:
			var op := center() + Vector2.from_angle(orbit_ang + j * TAU / n) * 1.5 * Cards.CH
			for q in main.players:
				if q == self or not q.alive or orbit_cd.get(q.idx, 0.0) > 0.0:
					continue
				if q.body_dist(op, op) < q.BODY_R + 6.0:
					orbit_cd[q.idx] = 0.25
					q.hurt(dmg, (q.center() - center()).normalized(), self, col, "", 0.6)
					ammo -= 1
					G.fx_add.spark(op, Vector2.UP, 6, col, 400.0, PI)
					break
			if ammo < n:
				break

func orbit_points() -> Array:
	var out := []
	if S.orbit2 <= 0.0 or not alive:
		return out
	var n := mini(8, ammo)
	for j in n:
		out.append(center() + Vector2.from_angle(orbit_ang + j * TAU / n) * 1.5 * Cards.CH)
	return out

## Colpi tutt'intorno (Corona, Spine): portano tutti gli effetti dei tuoi proiettili.
func ring_shots(n: int, off: float, k := 0.5) -> void:
	for i in n:
		var d := Vector2.from_angle(off + i * TAU / n)
		var b: Dictionary = main.bullets.fire(self, center() + d * 44.0 * K, d * S.bullet_v * 0.85, cur_dmg() * k)
		b.counted = true          # non conta nella mira
	Sfx.play("shot", -5.0, 1.3)

func die(dir: Vector2, from: Node) -> void:
	if not alive:
		return
	if from == null:
		from = last_from
	alive = false
	visible = false
	hp = 0.0
	respawn_t = 2.0
	# Ultimo Regalo: esplodi (80 danni, 120 con due copie), raggio 3 personaggi
	if S.gift > 0.0:
		main.gadgets.explosion(center(), 3.0 * Cards.CH, 80.0 + 40.0 * (S.gift - 1.0), self, col, 0.0, false, true)
		G.fx_add.ring(center(), 20.0, 3.0 * Cards.CH, col.lightened(0.3), 0.35, 8.0, 0.9)
	explode(dir)
	# eliminazione: grande schizzo del suo colore tutt'intorno e un anello che si allarga
	G.fx.splash(center(), dir, 26, col, 900.0, PI)
	G.fx.splash(center(), dir, 14, col.lightened(0.3), 1200.0, 0.5)
	G.fx_add.ring(center(), 14.0, 170.0, col, 0.4, 7.0, 0.9)
	Sfx.play("death", 2.0, 1.0, 0.02)
	Pads.rumble(dev, 1.0, 1.0, 0.45)
	# Fenice e Seconda vita: si torna in campo
	if phoenix_used < int(S.phoenix):
		phoenix_used += 1
		revive_t = 1.0; revive_hp = max_hp * 0.3; revive_kind = "phoenix"
		main.gadgets.explosion(center(), 220.0, 60.0, self, Color(1.0, 0.6, 0.2), 0.0, true)
		main.banner("FENICE!", Color(1, 0.6, 0.2), 1.0)
		return
	if second_used < int(S.second_life):
		second_used += 1
		revive_t = 0.8; revive_hp = max_hp * 0.25; revive_kind = "second"
		main.banner("SECONDA VITA", col, 1.0)
		return
	# rallentatore solo sull'eliminazione che chiude il round (con 3-4 giocatori gli altri stanno ancora combattendo)
	var left: int = main.players.filter(func(q): return q.alive or q.revive_t > 0.0).size()
	if left <= 1:
		G.slowmo(0.35, 0.5)
		G.cam.focus(center(), 0.7)
	G.cam.kick(dir, 0.7)
	if G.flash_on():
		G.hud.screen_flash(0.35)
	main.on_death(self, from)

func _revive() -> void:
	alive = true
	visible = true
	hp = revive_hp
	hp_shown = hp
	invuln = 1.5
	velocity = Vector2(0, -600)
	poison_t = 0.0; freeze_t = 0.0; slow_t = 0.0
	sq = Vector2(0.6, 1.5)
	G.fx_add.ring(center(), 10.0, 140.0, Color(1, 0.7, 0.3) if revive_kind == "phoenix" else col, 0.5, 8.0, 1.0)
	G.fx_add.flash(center(), 160.0, Color(1, 1, 1, 0.9), 0.15)
	Sfx.play("spawn", 0.0)
	reset_physics_interpolation()

## Il personaggio esplode nei suoi pezzi: testa, busto, gambe, braccio, cannone, bulloni.
func explode(dir: Vector2) -> void:
	var c := center()
	var up := Vector2(0, -1)
	# il cibo vola via girando, nella sua posa buffa, e lascia briciole del suo colore
	var alt_tx := Robot.tex(shape, true)
	var w_alt: float = Robot.width(shape) * RS * (alt_tx.get_width() / float(Robot.tex(shape).get_width()))
	G.fx.part(alt_tx, c, dir * randf_range(350, 600) + up * randf_range(650, 900), randf_range(-14, 14), w_alt, Color.WHITE, 3.5)
	G.fx.shards(c, dir, 14, Robot.tone(shape))
	G.fx.shards(c, dir, 10, Color(0.75, 0.76, 0.8))
	G.fx_add.flash(c, 200.0, Color(1, 1, 1, 1), 0.18)
	G.fx_add.ring(c, 20.0, 260.0, col, 0.5, 10.0, 1.0)
	G.fx_add.spark(c, dir, 40, col, 1300.0, 3.14)
	G.fx.smoke(c, 8)

# =============================================================== animazione

func _land_quirk(vy: float) -> void:
	match shape:
		"oliva":       # rimbalzo storto
			velocity.x += randf_range(-1.0, 1.0) * 170.0
			if vy > 600.0:
				velocity.y = -vy * 0.22
				Sfx.play("boing", -10.0, 1.3)
			alt_t = 0.22
		"broccolo":    # atterra di testa
			if air_t > 0.45 or tumble > 1.0:
				alt_t = 0.3
		"uovo":        # si spalma
			if vy > 850.0:
				alt_t = 0.45
				Sfx.play("land", -2.0, 0.55)
				sq = Vector2(1.25, 0.8)
		"pomodoro":    # si schiaccia, gommoso
			sq = Vector2(1.6, 0.5)
			if vy > 700.0:
				alt_t = 0.25
				Sfx.play("boing", -8.0, 0.7)
		"wurstel":
			alt_t = 0.2
		"patata":      # rimbalzo goffo
			if vy > 650.0:
				velocity.y = -210.0
				alt_t = 0.25
				Sfx.play("land", -2.0, 0.7)
	tumble = 0.0

func _animate(dt: float, on_floor: bool, mv: Vector2) -> void:
	alt_t -= dt
	spin_t -= dt
	if on_floor:
		air_t = 0.0
		fell_off = false
		tumble = lerpf(tumble, 0.0, minf(1.0, dt * 20.0))
	else:
		if air_t == 0.0 and not jumping and velocity.y >= 0.0:
			fell_off = true          # caduto da un bordo senza saltare
		air_t += dt
		if shape == "patata" and fell_off:
			tumble += velocity.x * dt * 0.012 * facing + dt * 3.0
		elif shape == "broccolo" and air_t > 0.3 and velocity.y > 250.0:
			tumble = move_toward(tumble, PI, dt * 6.0)
		elif shape == "raviolo" and velocity.y > 200.0:
			tumble = sin(G.sim_time * 7.0) * 0.25
	# molla per schiacciamento/allungamento
	var f := (Vector2.ONE - sq) * 260.0 - sqv * 18.0
	sqv += f * dt
	sq += sqv * dt
	var tl := clampf(velocity.x / RUN, -1.5, 1.5) * 0.16
	if not on_floor:
		tl *= 0.6
	lean = lerpf(lean, tl, minf(1.0, dt * 14.0))
	if on_floor and absf(velocity.x) > 30.0:
		walk += dt * absf(velocity.x) * 0.032
	else:
		walk = lerpf(walk, roundf(walk / PI) * PI, minf(1.0, dt * 10.0))
	blink_next -= dt
	if blink_next <= 0.0:
		blink = 0.12
		blink_next = randf_range(1.8, 4.5)
	blink -= dt
	hp_shown = move_toward(hp_shown, hp, dt * 60.0) if hp_shown > hp else hp
	# sciarpa: catena verlet
	var anchor := global_position + xf(Vector2(-4.0 * facing, -9.0))
	if scarf.is_empty():
		return
	scarf[0] = anchor
	scarf_prev[0] = anchor
	var wind := Vector2(-velocity.x * 0.25, -absf(velocity.x) * 0.05)
	var tt := G.sim_time
	for i in range(1, scarf.size()):
		var p := scarf[i]
		var v := (p - scarf_prev[i]) * 0.93
		scarf_prev[i] = p
		var flutter := Vector2(0, sin(tt * 18.0 + i * 0.9) * 40.0 * clampf(absf(velocity.x) / RUN, 0.2, 1.0))
		scarf[i] = p + v + (Vector2(0, 700) + wind + flutter) * dt * dt
	for _it in 3:
		for i in range(1, scarf.size()):
			var a := scarf[i - 1]
			var b := scarf[i]
			var d := b - a
			var l := d.length()
			var seg := 7.5
			if l > 0.001:
				scarf[i] = a + d / l * seg

# =============================================================== disegno


static func base_shape(sh: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	sh = "robot"
	match sh:
		"tri":
			pts = PackedVector2Array([Vector2(0, -30), Vector2(24, 16), Vector2(-24, 16)])
		"cube":
			pts = PackedVector2Array([Vector2(-20, -20), Vector2(20, -20), Vector2(20, 18), Vector2(-20, 18)])
		"hex":
			for i in 6:
				pts.append(Vector2.from_angle(i * TAU / 6.0 + PI / 6.0) * 24.0 + Vector2(0, -1))
		"robot":
			pts = PackedVector2Array([Vector2(-20, -44), Vector2(22, -44), Vector2(22, -12), Vector2(15, -8), Vector2(14, 30), Vector2(-14, 30), Vector2(-15, -8), Vector2(-20, -12)])
			return pts
		_: # capsula
			for i in 10:
				pts.append(Vector2(0, -12) + Vector2.from_angle(PI + i * PI / 9.0) * 18.0)
			for i in 10:
				pts.append(Vector2(0, 12) + Vector2.from_angle(i * PI / 9.0) * 18.0)
	var r := Geometry2D.offset_polygon(pts, 7.0, Geometry2D.JOIN_ROUND)
	return r[0] if r.size() > 0 else pts

var _shape_cache := {}

func local_body() -> PackedVector2Array:
	if not _shape_cache.has(shape):
		_shape_cache[shape] = base_shape(shape)
	return _shape_cache[shape]

## Trasforma un punto del corpo con schiacciamento e inclinazione (perno ai piedi).
func xf(p: Vector2) -> Vector2:
	var pivot := Vector2(0, 26)
	var q := (p - pivot) * sq
	return pivot + q.rotated(lean)

func body_poly() -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in local_body():
		out.append(xf(p) + Vector2(0, -4))
	return out

func body_world_poly() -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in body_poly():
		out.append(p + global_position)
	return out

func _process(_d: float) -> void:
	queue_redraw()
	if outline:
		outline.queue_redraw()
	if glow:
		glow.queue_redraw()

const RS := 0.96 * K                                 # il robot è disegnato un po' più grande della capsula
const R_AT := Vector2(0, FEET - 32.0 * RS)       # i piedi restano a terra
const OUTLINE_W := 2.6
const OUTLINE_SHADER := preload("res://scripts/outline.gdshader")
var outline: Node2D
var glow: Node2D
var robot_opts := {}
const GLOW_W := 6.2

func _draw_glow() -> void:
	if not alive or robot_opts.is_empty():
		return
	var mat := glow.material as ShaderMaterial
	var oa: float = robot_opts.get("a", 1.0)
	mat.set_shader_parameter("col", Color(col.r, col.g, col.b, oa).lightened(0.2))
	for k in 12:
		var d := Vector2.from_angle(k * TAU / 12.0) * GLOW_W
		Robot.draw(glow, R_AT * sz + d, RS * sz, robot_opts)
	glow.draw_set_transform(Vector2.ZERO)

func _draw_outline() -> void:
	if not alive or robot_opts.is_empty():
		return
	var mat := outline.material as ShaderMaterial
	var oa: float = robot_opts.get("a", 1.0)
	mat.set_shader_parameter("col", Color(1, 1, 1, oa) if hurt_t > 0.0 else Color(0.06, 0.04, 0.05, 0.9 * oa))
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0) * OUTLINE_W
		Robot.draw(outline, R_AT * sz + d, RS * sz, robot_opts)
	outline.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if not alive:
		return
	var a := 1.0
	if invuln > 0.0 and int(invuln * 16.0) % 2 == 0:
		a = 0.45
	var gp := global_position
	# sciarpa (dietro il corpo): segmenti che si assottigliano
	if false and scarf.size() > 1:
		var sc := col.lightened(0.4); sc.a = a
		var n := scarf.size()
		for pass_ in 2:
			for i in range(n - 1):
				var w := lerpf(7.0, 2.5, float(i) / (n - 2)) + (3.0 if pass_ == 0 else 0.0)
				var cc := Color(0.05, 0.05, 0.07, a) if pass_ == 0 else sc
				draw_line(scarf[i] - gp, scarf[i + 1] - gp, cc, w)
				draw_circle(scarf[i + 1] - gp, w * 0.5, cc)
	var flash := hurt_t > 0.0
	var m := mood if mood_t > 0.0 else ""
	if hurt_t > 0.0: m = "hurt"
	robot_opts = {"shape": shape, "col": col, "facing": facing, "walk": walk, "lean": lean,
		"sq": sq, "aim": aim, "recoil": recoil, "on_floor": is_on_floor(), "vx": velocity.x, "vy": velocity.y,
		"mood": m, "blink": blink > 0.0, "a": a, "flash": flash, "t": G.sim_time, "look": aim,
		"hand": (hand_pos() - global_position - R_AT * sz) / (RS * sz), "alt": _alt_pose(), "rot": _rot_pose()}
	Robot.draw(self, R_AT * sz, RS * sz, robot_opts)
	# scudo di parata
	if parry_t > 0.0:
		var SHIELD_R: float = S.shield_r * sz
		var perfect = (S.parry_t - parry_t) <= PERFECT
		var c := center() - gp
		var k = parry_t / S.parry_t
		var fill := col; fill.a = 0.08 + (0.12 if perfect else 0.0)
		draw_circle(c, SHIELD_R, fill)
		var hexp := PackedVector2Array()
		for i in 7:
			hexp.append(c + Vector2.from_angle(i * TAU / 6.0 + G.sim_time * 3.0) * SHIELD_R * 0.62)
		var lc := col.lightened(0.6); lc.a = 0.35
		draw_polyline(hexp, lc, 2.0, true)
		for i in 6:
			draw_line(hexp[i], c + Vector2.from_angle(i * TAU / 6.0 + G.sim_time * 3.0) * SHIELD_R, lc, 1.5, true)
		var oc := Color(1, 1, 1, 0.95) if perfect else col.lightened(0.5)
		draw_arc(c, SHIELD_R, 0, TAU, 48, oc, 4.0 if perfect else 3.0, true)
		draw_arc(c, SHIELD_R + 6.0, -PI / 2, -PI / 2 + TAU * k, 32, Color(oc.r, oc.g, oc.b, 0.5), 2.0, true)
	_status_fx(a)
	if ai == null and main != null and not main.demo and main.state in ["play", "countdown"]:
		_reticle(a)
	if not (main and main.demo):
		_hud(a)

## Mirino dei giocatori umani: un rombo vuoto nel loro colore a distanza fissa lungo la mira, con due tacche.
## Si capisce dove punti anche col joystick e con quattro personaggi uno sull'altro.
func _reticle(a: float) -> void:
	var c := center() - global_position
	var p := c + aim * 78.0
	var r := 7.0
	var cc := Color(col.r, col.g, col.b, 0.85 * a)
	var d := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0), p + Vector2(0, -r)])
	var sh := PackedVector2Array()
	for q in d:
		sh.append(q + Vector2(1.5, 1.5))
	draw_polyline(sh, Color(0, 0, 0, 0.6 * a), 3.0, true)
	draw_polyline(d, cc, 2.0, true)
	draw_circle(p, 1.6, Color(1, 1, 1, 0.9 * a))
	var n := aim.orthogonal()
	draw_line(c + aim * 56.0 + n * 3.0, c + aim * 62.0, Color(cc.r, cc.g, cc.b, 0.5 * a), 2.0, true)
	draw_line(c + aim * 56.0 - n * 3.0, c + aim * 62.0, Color(cc.r, cc.g, cc.b, 0.5 * a), 2.0, true)

func _alt_pose() -> bool:
	if alt_t > 0.0:
		return true
	if not is_on_floor():
		if shape == "raviolo" and velocity.y > 200.0: return true
		if shape == "patata" and fell_off: return true
		if shape == "wurstel" and absf(velocity.y) > 650.0: return true
	return false

func _rot_pose() -> float:
	if spin_t > 0.0:
		return (1.0 - spin_t / 0.42) * TAU * 2.0
	if shape == "broccolo" and alt_t > 0.0:
		return 0.0
	return tumble

func _status_fx(a: float) -> void:
	var c := center() - global_position
	# Rovente: alone che brucia
	if hot_t > 0.0:
		var hr := 2.5 * Cards.CH
		draw_circle(c, hr, Color(1.0, 0.45, 0.1, 0.10 * a))
		draw_arc(c, hr - 2.0 + sin(G.sim_time * 20.0) * 2.0, 0, TAU, 40, Color(1.0, 0.55, 0.15, 0.7 * a), 3.0, true)
	# Fermi Tutti!: al rallentatore
	if heavy_t > 0.0:
		# Zavorra: un peso appeso ai piedi
		var fp := Vector2(0, (FEET + 6.0) * sz)
		draw_line(Vector2(0, FEET * sz * 0.5), fp, Color(0.25, 0.25, 0.3, a), 2.0)
		draw_rect(Rect2(fp + Vector2(-9, 0), Vector2(18, 12)), Color(0.3, 0.3, 0.35, a))
		draw_rect(Rect2(fp + Vector2(-9, 0), Vector2(18, 12)), Color(0.1, 0.1, 0.12, a), false, 2.0)
	if slowed_t > 0.0:
		draw_arc(c, 30.0 * sz, 0, TAU, 28, Color(0.6, 0.85, 1.0, 0.8 * a), 3.0, true)
		draw_arc(c, 36.0 * sz, G.sim_time, G.sim_time + 2.0, 12, Color(0.8, 0.95, 1.0, 0.8 * a), 2.0, true)
	# Occhio per Occhio: colpo caricato
	if eye_n > 0:
		draw_circle(muzzle() - global_position, 5.0, Color(1, 0.25, 0.2, 0.9 * a))
	# Girotondo: le munizioni in orbita
	for op in orbit_points():
		var lp: Vector2 = op - global_position
		draw_circle(lp, 7.0, Color(0, 0, 0, 0.55 * a))
		draw_circle(lp, 5.5, Color(col.r, col.g, col.b, a))
		draw_circle(lp, 2.5, Color(1, 1, 1, a))
	# Déjà Vu: il fantasma che sta per sparare
	for e in echo_q:
		var gp2: Vector2 = (e.c as Vector2) - global_position
		draw_circle(gp2, 14.0, Color(col.r, col.g, col.b, 0.18 * a))
		draw_arc(gp2, 14.0, -PI / 2, -PI / 2 + TAU * (1.0 - fmod(e.t, 1.0)), 20, Color(1, 1, 1, 0.5 * a), 2.0, true)
	if freeze_t > 0.0:
		var ir := Rect2(c - Vector2(25, 38), Vector2(50, 66))
		draw_rect(ir, Color(0.7, 0.92, 1.0, 0.55))
		draw_rect(ir, Color(1, 1, 1, 0.9), false, 3.0)
		draw_line(ir.position + Vector2(8, 10), ir.position + Vector2(26, 10), Color(1, 1, 1, 0.9), 3.0)
	if poison_t > 0.0:
		for k in 3:
			var ph := fmod(G.sim_time * 1.5 + k * 0.33, 1.0)
			draw_circle(c + Vector2(-11 + k * 11, -22 - ph * 26), 4.0 * (1.0 - ph), Color(0.5, 1.0, 0.3, 0.8 * a))
	if slow_t > 0.0 and freeze_t <= 0.0:
		draw_arc(c, 36.0, 0, TAU, 24, Color(0.6, 0.9, 1.0, 0.5 * a), 3.0, true)
	if S.rage > 0.0 and hp < max_hp * 0.5:
		draw_arc(c, 39.0 + sin(G.sim_time * 12.0) * 2.0, 0, TAU, 28, Color(1, 0.2, 0.15, 0.6 * a), 4.0, true)
	if adren_t > 0.0:
		draw_arc(c, 34.0, 0, TAU, 24, Color(1, 0.9, 0.3, 0.4 * a), 2.0, true)
	if S.sight > 0.0 and sight_end != Vector2.ZERO:
		var m := muzzle() - global_position
		draw_line(m, sight_end - global_position, Color(col.r, col.g, col.b, 0.35 * a), 1.5, true)
	if S.jetpack > 0.0:
		var k2 := jet_fuel / maxf(0.01, S.jetpack)
		draw_rect(Rect2(c + Vector2(-facing * 24 - 3, -10), Vector2(6, 24)), Color(0, 0, 0, 0.6 * a))
		draw_rect(Rect2(c + Vector2(-facing * 24 - 3, 14 - 24 * k2), Vector2(6, 24 * k2)), Color(1, 0.6, 0.2, a))

func _eyes(r: Rect2, a: float) -> void:
	var ec := col.lightened(0.55); ec.a = a
	var look := aim * 2.5
	var c := r.get_center() + look
	var gap := r.size.x * 0.22
	var m := mood if mood_t > 0.0 else ""
	if hurt_t > 0.0: m = "hurt"
	for sgn in [-1.0, 1.0]:
		var e := c + Vector2(sgn * gap, 0)
		match m:
			"hurt":
				draw_line(e + Vector2(-3, -3), e + Vector2(3, 3), ec, 2.2, true)
				draw_line(e + Vector2(-3, 3), e + Vector2(3, -3), ec, 2.2, true)
			"happy":
				draw_polyline(PackedVector2Array([e + Vector2(-3.5, 2), e + Vector2(0, -2.5), e + Vector2(3.5, 2)]), ec, 2.2, true)
			"angry":
				_round_rect(Rect2(e - Vector2(3, 2), Vector2(6, 5)), 1.5, ec)
				draw_line(e + Vector2(-4, -5 + sgn * -1.5), e + Vector2(4, -5 + sgn * 1.5), ec, 2.0, true)
			_:
				if blink > 0.0:
					draw_line(e + Vector2(-3, 0), e + Vector2(3, 0), ec, 2.0, true)
				else:
					_round_rect(Rect2(e - Vector2(3, 4.5), Vector2(6, 9)), 2.5, ec)

func _hud(a: float) -> void:
	# sopra la testa: [scudo della parata] [barra della vita] [scatto]; sotto, i colpi uno per uno
	var base := Vector2(0, -56.0 * K * sz - 16.0)
	var w := 44.0 * clampf(max_hp / 100.0, 1.0, 1.8)
	var lc := col.lightened(0.35)
	draw_rect(Rect2(base + Vector2(-w / 2 - 2, -2), Vector2(w + 4, 10)), Color(0, 0, 0, 0.75 * a))
	draw_rect(Rect2(base + Vector2(-w / 2, 0), Vector2(w * hp_shown / max_hp, 6)), Color(1, 1, 1, 0.9 * a))
	draw_rect(Rect2(base + Vector2(-w / 2, 0), Vector2(w * maxf(hp, 0.0) / max_hp, 6)), Color(lc.r, lc.g, lc.b, a))
	var show_name: bool = main != null and (main.state in ["countdown", "lobby", "setup"] or main.play_time < 2.5 or main.mode == "training")
	if show_name:
		var f: Font = G.font_title
		var nm: String = main.pname_of(self) if main.has_method("pname_of") else pname
		var nw := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string_outline(f, base + Vector2(-nw / 2, -24), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.85 * a))
		draw_string(f, base + Vector2(-nw / 2, -24), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(col.r, col.g, col.b, a))
	_ind_ammo(base + Vector2(0, 12.0), a)
	_ind_parry_badge(base + Vector2(-w / 2 - 13.0, 3.0), a)
	# scatto: puntino a destra della vita
	if S.dash > 0.0:
		var dk := 1.0 - clampf(dash_cd / maxf(0.01, S.dash_cd), 0.0, 1.0)
		var dc := base + Vector2(w / 2 + 9, 2.5)
		draw_circle(dc, 4.5, Color(0, 0, 0, 0.7 * a))
		draw_circle(dc, 3.0 * dk, Color(1, 1, 1, (1.0 if dk >= 1.0 else 0.45) * a))

## I colpi del caricatore: un proiettile per colpo. Pieno = pronto, vuoto = sparato.
## In ricarica si riempiono uno dopo l'altro (arancio) con il tempo vero della ricarica.
func _ind_ammo(at: Vector2, a: float) -> void:
	var mag := int(S.mag)
	if mag <= 0:
		return
	var per_row := mini(mag, 8)
	var rows := int(ceil(float(mag) / per_row))
	var bw := 7.0 if per_row <= 5 else (6.0 if per_row <= 6 else 5.0)
	var bh := 13.0 if rows == 1 else 10.0
	var gap := 3.0 if per_row <= 6 else 2.0
	var reloading := reload_t > 0.0
	var k := 1.0 - reload_t / maxf(0.01, reload_total) if reloading else 0.0
	var empty := ammo <= 0 and not reloading
	var blink := empty and fmod(G.sim_time, 0.24) < 0.12
	var load_col := Color(1.0, 0.6, 0.12)
	var tip_col := col.lightened(0.3)
	for i in mag:
		var row := i / per_row
		var in_row := mini(per_row, mag - row * per_row)
		var col_i := i % per_row
		var tw := in_row * bw + (in_row - 1) * gap
		var p := at + Vector2(-tw / 2.0 + col_i * (bw + gap), row * (bh + 4.0))
		var body := Rect2(p + Vector2(0, bw * 0.5), Vector2(bw, bh - bw * 0.5))
		var tip := p + Vector2(bw * 0.5, bw * 0.5)
		# contorno nero del proiettile (corpo + punta tonda)
		draw_rect(body.grow(1.5), Color(0, 0, 0, 0.85 * a))
		draw_circle(tip, bw * 0.5 + 1.5, Color(0, 0, 0, 0.85 * a))
		var full := i < ammo          # i colpi che hai restano pieni anche mentre ricarica (puoi spararli)
		if full:
			draw_rect(body, Color(1.0, 0.97, 0.88, a))
			draw_circle(tip, bw * 0.5, Color(tip_col.r, tip_col.g, tip_col.b, a))
			draw_rect(Rect2(body.position + Vector2(0, body.size.y - 2.5), Vector2(bw, 2.5)), Color(0.75, 0.6, 0.35, a))
		elif reloading:
			var fill := clampf(k * (mag - ammo) - (i - ammo), 0.0, 1.0)   # si riempiono, in fila, solo quelli mancanti
			draw_rect(body, Color(0.2, 0.14, 0.1, 0.9 * a))
			draw_circle(tip, bw * 0.5, Color(0.2, 0.14, 0.1, 0.9 * a))
			if fill > 0.0:
				var fh := (bh - bw * 0.5) * fill
				draw_rect(Rect2(body.position + Vector2(0, body.size.y - fh), Vector2(bw, fh)), Color(load_col.r, load_col.g, load_col.b, a))
				if fill >= 1.0:
					draw_circle(tip, bw * 0.5, Color(load_col.r, load_col.g, load_col.b, a))
		else:
			# sparato: sagoma vuota (lampeggia di rosso a caricatore vuoto)
			var ec := Color(0.9, 0.15, 0.1, 0.95 * a) if blink else Color(0.1, 0.09, 0.09, 0.55 * a)
			draw_rect(body, ec)
			draw_circle(tip, bw * 0.5, ec)
		# lampo del colpo appena sparato
		for e in ind_spent:
			if e[0] == i:
				var q: float = 1.0 - e[1] / 0.3
				draw_rect(body.grow(3.0 * q), Color(1, 1, 1, 0.85 * q * a))
	# caricatore di nuovo pieno: lampo bianco attorno alla fila
	if ind_full_t > 0.0:
		var q2 := ind_full_t / 0.35
		var tw2 := per_row * bw + (per_row - 1) * gap
		draw_rect(Rect2(at + Vector2(-tw2 / 2.0 - 4, -4), Vector2(tw2 + 8, rows * (bh + 4.0) + 4)), Color(1, 1, 1, 0.8 * q2 * a), false, 2.5)

## La parata: scudo accanto alla vita (pieno = pronta, si riempie come un orologio mentre ricarica)
## e un anello tratteggiato attorno al personaggio finché è pronta.
func _ind_parry_badge(c: Vector2, a: float) -> void:
	var ready := parry_ready()
	var k := 1.0 - clampf(parry_cd / maxf(0.01, S.parry_cd), 0.0, 1.0)
	var pop := 1.0 + 0.6 * (ind_parry_ready_t / 0.45)
	var sh := _shield_pts(c, 8.5 * pop)
	draw_colored_polygon(_shield_pts(c, 8.5 * pop + 2.0), Color(0, 0, 0, 0.85 * a))
	if ready:
		draw_colored_polygon(sh, Color(1, 1, 1, a))
		draw_colored_polygon(_shield_pts(c + Vector2(0, 0.5), 5.2 * pop), Color(col.r, col.g, col.b, a))
	else:
		draw_colored_polygon(sh, Color(0.16, 0.16, 0.2, 0.9 * a))
		if parry_t <= 0.0:
			# spicchio che si riempie in senso orario
			var pts := PackedVector2Array([c])
			for i in 17:
				pts.append(c + Vector2.from_angle(-PI / 2 + TAU * k * i / 16.0) * 8.0)
			if k > 0.02:
				var clip := Geometry2D.intersect_polygons(pts, sh)
				for poly in clip:
					draw_colored_polygon(poly, Color(1, 1, 1, 0.5 * a))
	# anello attorno al personaggio
	var cc := center() - global_position
	if ready and alive:
		var rr := 27.0
		var segs := 6
		for i in segs:
			var a0 := G.sim_time * 0.8 + i * TAU / segs
			draw_arc(cc, rr, a0, a0 + TAU / segs * 0.62, 8, Color(0, 0, 0, 0.45 * a), 4.5, true)
			draw_arc(cc, rr, a0, a0 + TAU / segs * 0.62, 8, Color(1, 1, 1, 0.8 * a), 2.0, true)
	if ind_parry_ready_t > 0.0:
		var q := 1.0 - ind_parry_ready_t / 0.45
		draw_arc(cc, 27.0 + 26.0 * q, 0, TAU, 32, Color(1, 1, 1, 0.9 * (1.0 - q) * a), 3.0, true)
	if ind_parry_used_t > 0.0:
		var q3 := 1.0 - ind_parry_used_t / 0.3
		for i in 6:
			var a1 := i * TAU / 6.0
			var d := Vector2.from_angle(a1 + 0.5) * 14.0 * q3
			draw_arc(cc + d, 27.0, a1, a1 + 0.6, 6, Color(1, 1, 1, 0.8 * (1.0 - q3) * a), 2.0, true)

func _shield_pts(c: Vector2, s: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-s, -s * 0.9), c + Vector2(s, -s * 0.9), c + Vector2(s, s * 0.1),
		c + Vector2(0, s * 1.05), c + Vector2(-s, s * 0.1)])

func _c(c: Color, a: float, flash: bool) -> Color:
	if flash:
		return Color(1, 1, 1, a)
	return Color(c.r, c.g, c.b, a)

func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var q := p.duplicate()
	q.append(p[0])
	return q

func _ellipse(c: Vector2, r: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 14:
		pts.append(c + Vector2(cos(i * TAU / 14.0) * r.x, sin(i * TAU / 14.0) * r.y))
	draw_colored_polygon(pts, color)

func _round_rect(r: Rect2, rad: float, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(rad))
	sb.anti_aliasing = true
	draw_style_box(sb, r)
