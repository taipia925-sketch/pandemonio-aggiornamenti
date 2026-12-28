extends RefCounted
## Avversario CPU con 3 difficoltà. Decide gli stessi "tasti" di un giocatore vero: muoversi, saltare,
## mirare in anticipo (compensando la caduta del colpo), sparare, ricaricare, parare e schivare.

const LEVELS := {
	0: {"name": "Facile", "react": 0.34, "err": 0.2, "gap": 0.45, "parry": 0.12, "dodge": 0.05, "lead": 0.45, "turn": 6.0, "hop": 0.004, "sw": [0.7, 1.5], "sa": 300.0},
	1: {"name": "Normale", "react": 0.2, "err": 0.09, "gap": 0.18, "parry": 0.42, "dodge": 0.22, "lead": 0.8, "turn": 11.0, "hop": 0.002, "sw": [1.0, 2.2], "sa": 220.0},
	2: {"name": "Difficile", "react": 0.1, "err": 0.035, "gap": 0.22, "parry": 0.78, "dodge": 0.45, "lead": 1.0, "turn": 20.0, "hop": 0.002, "sw": [1.2, 2.6], "sa": 180.0},
}

var level := 1
var L: Dictionary
var main: Node
var prev := {}
var aimv := Vector2.RIGHT
var t := 0.0
var fire_hold := 0.0
var fire_wait := 0.0
var parry_at := -1.0
var react_q: Array = []      # [tempo, azione]
var stuck := 0.0
var strafe := 0.0
var strafe_t := 0.0
var jump_hold := 0.0
var down_t := 0.0
var noise_ph := 0.0
var want_dist := 420.0
var climb_t := 0.0          # sta scavalcando un ostacolo: doppio salto e salto dal muro
var jump_again := false
var back_t := 0.0
var moving_dir := 0.0
var nolos_t := 0.0
var keep_side := 1.0
var anchor_x := -1.0
var last_mvx := 0.0
var back_dir := 0.0
var jump_cd := 0.0          # pausa minima tra due salti: niente saltelli a raffica
var hunt_t := 0.0           # l'avversario si nasconde da un po': si va a stanarlo
var prog_pos := Vector2.ZERO
var prog_t := 0.0           # da quanto non fa progressi verso la meta
var wander_t := 0.0
var wander_x := -1.0
var calm_wait := 0.0

## C'è terreno sotto questo punto entro "depth"?
func _ground(from: Vector2, depth: float) -> bool:
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, depth), 1 | 4)
	return not G.space.intersect_ray(q).is_empty()

## Dall'altra parte del vuoto c'è un punto dove atterrare con salto e doppio salto?
func _landing(from: Vector2, dir: float) -> bool:
	for d in [90.0, 140.0, 190.0, 240.0, 290.0]:
		var p := from + Vector2(dir * d, -250.0)
		if _ground(p, 430.0):
			return true
	return false

## La x del terreno più vicino (per tornare indietro dal vuoto).
func _nearest_ground_x(from: Vector2) -> float:
	for d in [60.0, 120.0, 180.0, 240.0, 320.0, 400.0, 500.0, 620.0]:
		for sgn in [1.0, -1.0]:
			var p := from + Vector2(sgn * d, -40.0)
			if _ground(p, 700.0):
				return p.x
	return main.world.SIZE.x * 0.5

static var trace := OS.get_environment("AI_TRACE") != ""
static var jr := {}      # solo per le misure: perché la CPU salta
func _jr(k: String) -> void:
	jr[k] = jr.get(k, 0) + 1

func _init(m: Node, lvl: int) -> void:
	main = m
	level = lvl
	L = LEVELS[lvl]
	noise_ph = randf() * 100.0

func think(p: Node, dt: float) -> Dictionary:
	t += dt
	var btn := {}
	var mv := Vector2.ZERO
	var me: Vector2 = p.center()
	var on_floor: bool = p.is_on_floor()
	var tgt: Node = main.nearest_enemy(p)
	var W: Node = main.world
	var goal := me
	var los := false
	var dist := 9999.0
	if tgt != null:
		dist = me.distance_to(tgt.center())
		var q := PhysicsRayQueryParameters2D.create(p.muzzle(), tgt.center(), 1)
		los = G.space.intersect_ray(q).is_empty()
		if p.S.pierce_walls > 0.0 or p.S.laser > 0.0 and p.S.bounces > 0.0:
			los = los or dist < 700.0
	# distanza preferita secondo l'arma
	want_dist = 340.0
	if p.S.pellets > 2: want_dist = 260.0
	if p.S.dmg > 90.0 and p.S.mag <= 2: want_dist = 650.0
	if p.S.dash_blade > 0.0 and p.dash_cd <= 0.0: want_dist = 150.0
	if (p.S.hot > 0.0 or p.S.ram > 0.0 or p.S.stomp2 > 0.0 or p.S.orbit2 > 0.0) and p.parry_cd <= 0.0: want_dist = 170.0
	strafe_t -= dt
	var strafe_new := false
	if strafe_t <= 0.0:
		# si riposiziona spesso (come un giocatore vero, mai piantato), la Facile più di tutte: sbaglia la mira ma si muove
		strafe_t = randf_range(L.sw[0], L.sw[1])
		var sg := 1.0 if randf() < 0.5 else -1.0
		strafe = sg * randf_range(0.45, 1.0) * L.sa
		strafe_new = true
	# --- dove andare
	var danger: bool = W.danger_at(me + Vector2(0, 40)) or (W.end_on and W.world in [0, 4] and me.y > W.safe_point().y + 160)
	if danger or (W.end_on and W.world in [1, 2] and W.danger_at(me)):
		goal = W.safe_point()
	elif tgt != null:
		var tc: Vector2 = tgt.center()
		# la vista va e viene a ogni salto: si conta quanto a lungo l'avversario resta nascosto (non si azzera a ogni
		# sbirciata), e dopo un po' si va a stanarlo invece di aspettare a distanza
		nolos_t = maxf(0.0, nolos_t - dt * 1.5) if los else nolos_t + dt
		hunt_t -= dt
		if nolos_t > 1.2 and hunt_t <= 0.0:
			hunt_t = 2.5
		if hunt_t <= 0.0 and (los or nolos_t < 0.6):
			if absf(me.x - tc.x) > 70.0:
				keep_side = signf(me.x - tc.x)
			var side := keep_side
			# fascia di distanza: troppo vicina arretra, troppo lontana avanza, in mezzo resta dov'è
			# e ogni tanto si sposta con calma (non insegue ogni passo dell'avversario)
			var dxa := absf(me.x - tc.x)
			if dxa < want_dist * 0.55:
				anchor_x = tc.x + side * want_dist
			elif dxa > want_dist * 1.5:
				anchor_x = tc.x + side * want_dist
			elif anchor_x < 0.0 or strafe_new:
				anchor_x = me.x + strafe
			# mai schiacciarsi in un angolo: se la distanza giusta finisce contro il bordo, si cambia lato
			if anchor_x < 110.0 or anchor_x > W.SIZE.x - 110.0:
				keep_side = -side
				anchor_x = tc.x - side * want_dist * 0.7
			goal = Vector2(anchor_x, me.y)
			if tc.y < me.y - 200.0:
				goal.y = tc.y
		else:
			goal = tc
	goal = _route(p, me, goal, on_floor)
	# un pericolo sta per colpire qui (pressa, fuoco, stalattite): ci si sposta dal lato libero
	if W.hazard_at(me):
		for dd in [150.0, -150.0, 260.0, -260.0]:
			if not W.hazard_at(me + Vector2(dd, 0)) and _ground(p.global_position + Vector2(dd, -10), 200.0):
				goal = Vector2(me.x + dd, me.y)
				break
	# niente progressi per 3 s con la meta lontana: si prova un'altra strada
	if me.distance_to(prog_pos) > 50.0:
		prog_pos = me; prog_t = 0.0
	else:
		prog_t += dt
	if prog_t > 3.0 and me.distance_to(goal) > 160.0:
		prog_t = 0.0
		wander_t = 1.6
		wander_x = clampf(me.x + (1.0 if randf() < 0.5 else -1.0) * randf_range(180.0, 360.0), 80.0, W.SIZE.x - 80.0)
	wander_t -= dt
	if wander_t > 0.0:
		goal = Vector2(wander_x, me.y - 60.0)
	goal.x = clampf(goal.x, 60.0, W.SIZE.x - 60.0)
	var dx := goal.x - me.x
	# margine: arrivata si ferma, e riparte solo se il punto si allontana davvero (niente zig-zag sul posto)
	if moving_dir != 0.0:
		if absf(dx) < 20.0 or signf(dx) != moving_dir:
			moving_dir = 0.0 if absf(dx) < 90.0 else signf(dx)
			# arrivata: poco dopo sceglie un nuovo punto (un giocatore vero non resta piantato a sparare)
			if moving_dir == 0.0:
				strafe_t = minf(strafe_t, randf_range(0.2, 0.5))
	elif absf(dx) > 90.0:
		moving_dir = signf(dx)
	mv.x = moving_dir

	# --- bordi aperti: sotto c'è il vuoto. Non si cammina oltre il bordo se dall'altra parte non c'è dove atterrare,
	# e in aria senza terreno sotto si torna verso il terreno.
	var gap_jump := false
	if on_floor and mv.x != 0.0 and not _ground(p.global_position + Vector2(mv.x * 34.0, 0), 300.0):
		if _landing(p.global_position, mv.x) and (goal.y <= me.y + 60.0 or absf(dx) > 140.0):
			gap_jump = true
		elif not (goal.y > me.y + 100.0 and _ground(p.global_position + Vector2(mv.x * 60.0, 0), 520.0)):
			mv.x = 0.0
	if not on_floor and not _ground(p.global_position, 900.0):
		var land := _nearest_ground_x(p.global_position)
		# si torna verso il terreno senza correggere a destra e a sinistra
		if absf(land - me.x) > 120.0 or last_mvx == 0.0 or signf(land - me.x) == last_mvx:
			mv.x = signf(land - me.x) if absf(land - me.x) > 10.0 else 0.0
		else:
			mv.x = last_mvx
		if p.velocity.y > 40.0 and p.air_jumps > 0:
			climb_t = maxf(climb_t, 0.2)
	if trace and int(t * 60.0) % 90 == 0:
		print("AI%d me %s tgt %s los %s goal %s mv %s floor %s" % [p.idx, me.round(), tgt.center().round() if tgt else Vector2.ZERO, los, goal.round(), mv, on_floor])
	# sotto un tetto con un muro davanti il salto sbatte: si fa un passo indietro per prendere la rincorsa da fuori
	back_t -= dt
	if back_t > 0.0:
		mv.x = back_dir
	elif on_floor and mv.x != 0.0 and p.test_move(p.global_transform, Vector2(mv.x * 18.0, 0)):
		var up := PhysicsRayQueryParameters2D.create(me, me + Vector2(mv.x * 30.0, -150.0), 1)
		if not G.space.intersect_ray(up).is_empty():
			back_dir = -mv.x
			back_t = randf_range(0.45, 0.8)
			mv.x = back_dir
	if mv.x != 0.0 and on_floor and not W.hazard_at(me) and W.hazard_at(me + Vector2(mv.x * 70.0, 0)):
		mv.x = 0.0
	# Camomilla: fermarsi un attimo prima del colpo caricato
	calm_wait -= dt
	if p.S.calm > 0.0 and on_floor and los and dist > 260.0 and p.ammo > 0 and calm_wait <= 0.0 and randf() < 0.02:
		calm_wait = 0.7
	if calm_wait > 0.0 and calm_wait < 0.7 and not danger:
		mv.x = 0.0
	if mv.x != 0.0:
		last_mvx = mv.x
	# --- salti
	var want_jump := false
	if goal.y < me.y - 110.0:
		if on_floor and randf() < 0.06:
			want_jump = true; _jr("sale")
		elif not on_floor and p.velocity.y > -150.0 and p.air_jumps > 0 and randf() < 0.05:
			want_jump = true; _jr("sale_aria")
	if on_floor and mv.x != 0.0 and back_t <= 0.0 and p.test_move(p.global_transform, Vector2(mv.x * 18.0, 0)):
		want_jump = true; _jr("ostacolo")
		climb_t = 1.4
	# scavalcare: in aria contro il muro si salta dal muro, altrimenti doppio salto quando la spinta finisce
	climb_t -= dt
	if climb_t > 0.0 and not on_floor and mv.x != 0.0:
		if p.air_jumps > 0 and p.velocity.y > -80.0:
			want_jump = true; _jr("scavalca"); jump_cd = 0.0
		elif p.air_jumps == 0 and p.wall != 0 and p.velocity.y > 60.0:
			want_jump = true; _jr("muro"); jump_cd = 0.0     # doppio salto finito: riprova dal muro
	if gap_jump:
		want_jump = true; _jr("buco"); jump_cd = 0.0
		climb_t = 1.0
	# bloccato?
	if on_floor and mv.x != 0.0 and absf(p.velocity.x) < 30.0:      # solo da terra: in aria non sprecare il doppio salto
		stuck += dt
		if stuck > 0.4:
			want_jump = true; _jr("bloccato")
			stuck = 0.0
	else:
		stuck = 0.0
	if randf() < L.hop:
		want_jump = true; _jr("caso")
	# scendere da una piattaforma
	if goal.y > me.y + 160.0 and p.on_plat and on_floor and randf() < 0.05:
		mv.y = 1.0
		want_jump = true; _jr("scende")
	jump_cd -= dt
	if want_jump and jump_cd > 0.0 and not danger:
		want_jump = false
	if want_jump and prev.get("jump", false):
		# il tasto è ancora giù dal salto di prima: lo si lascia per un attimo, il salto parte al giro dopo
		jump_hold = 0.0
		jump_again = true
		want_jump = false
	elif jump_again:
		want_jump = true
		jump_again = false
	if want_jump:
		jump_cd = randf_range(0.55, 0.9)
		jump_hold = randf_range(0.12, 0.3)
	if jump_hold > 0.0:
		jump_hold -= dt
		btn.jump = true
	# jetpack e volo verso l'alto
	if p.S.jetpack > 0.0 and goal.y < me.y - 80.0 and not on_floor:
		btn.jump = true
	# in acqua: nuota se sotto
	if p.in_water and (goal.y < me.y or p.breath < 2.0) and randf() < 0.3:
		btn.jump = not prev.get("jump", false)
	# --- mira con anticipo e compensazione della caduta
	if tgt != null:
		var tc2: Vector2 = tgt.center()
		var sp: float = maxf(400.0, p.S.bullet_v)
		var tt := clampf(dist / sp, 0.0, 1.2)
		var pred: Vector2 = tc2 + tgt.velocity * tt * L.lead
		if not tgt.is_on_floor():
			# chi è in aria ricade: si mira dove sarà, non dove andrebbe in linea retta
			pred.y += 0.5 * 2000.0 * float(tgt.S.grav) * tt * tt * L.lead
			var fl := G.space.intersect_ray(PhysicsRayQueryParameters2D.create(tc2, tc2 + Vector2(0, 900), 1 | 4))
			if fl:
				pred.y = minf(pred.y, (fl.position as Vector2).y - 14.0)
		var drop := 0.0
		if p.S.bgrav > 0.0 and p.S.laser <= 0.0:
			drop = 0.5 * p.S.bgrav * tt * tt * W.grav_mul
			pred.y -= drop
		# un barile esplosivo accanto al nemico (e lontano da sé): si spara al barile
		for o in W.barrels:
			if o.alive and (o.rect as Rect2).get_center().distance_to(tc2) < 110.0 and (o.rect as Rect2).get_center().distance_to(me) > 170.0:
				var bcen: Vector2 = (o.rect as Rect2).get_center()
				var qb := PhysicsRayQueryParameters2D.create(p.muzzle(), bcen, 1)
				qb.exclude = [o.body.get_rid()]
				if G.space.intersect_ray(qb).is_empty():
					pred = bcen - Vector2(0, drop)
					los = true
				break
		var desired: Vector2 = (pred - p.muzzle()).normalized()
		var err: float = L.err * (sin(t * 1.7 + noise_ph) + 0.5 * sin(t * 4.3 + noise_ph * 2.0))
		desired = desired.rotated(err)
		var ang := wrapf(desired.angle() - aimv.angle(), -PI, PI)
		aimv = aimv.rotated(clampf(ang, -L.turn * dt, L.turn * dt))
		# --- sparo
		# spara solo con una mira decente e a una distanza sensata: niente pioggia di colpi a caso
		var aligned := absf(wrapf(desired.angle() - aimv.angle(), -PI, PI)) < 0.12
		fire_wait -= dt
		if los and aligned and dist < 1100.0 and p.ammo > 0 and fire_wait <= 0.0 and tgt.dash_t <= 0.0 and _arc_clear(p, aimv, sp, tt, drop):
			btn.shoot = true
			fire_hold += dt
			if L.gap > 0.0 and fire_hold > 0.12:
				fire_wait = L.gap * randf_range(0.6, 1.4)
				fire_hold = 0.0
	# --- ricarica
	if p.ammo == 0 or (not los and p.ammo < p.S.mag * 0.5 and randf() < 0.05):
		btn.reload = true
	# --- parata e schivata
	var threat_t := INF
	for b in main.bullets.list:
		if b.owner == p:
			continue
		var rel: Vector2 = me - (b.pos as Vector2)
		var v: Vector2 = b.vel
		var v2 := v.length_squared()
		if v2 < 1.0:
			continue
		var tc3 := rel.dot(v) / v2
		if tc3 < 0.0 or tc3 > 0.3:
			continue
		var closest := (rel - v * tc3).length()
		if closest < 24.0 + float(b.r):
			var key := "ai%d" % p.idx
			if not b.has(key):
				b[key] = randf()
			if b[key] < L.parry and p.parry_cd <= 0.0:
				threat_t = minf(threat_t, tc3)
			elif b[key] < L.parry + L.dodge and p.S.dash > 0.0 and p.dash_cd <= 0.0 and tc3 < 0.2:
				var perp := v.normalized().orthogonal()
				if perp.y > 0.0: perp = -perp
				react_q.append([t + L.react * 0.5, "dash", perp])
				b[key] = 9.0
	if threat_t < INF:
		var when := t + maxf(0.0, threat_t - (0.05 if level == 2 else 0.12))
		if parry_at < 0.0 or when < parry_at:
			parry_at = maxf(t + L.react * 0.4, when) if level < 2 else when
	# carte "Quando pari": la CPU para anche per attaccare quando il nemico è vicino
	var parry_fx: float = p.S.faro + p.S.ram + p.S.hot + p.S.guard + p.S.swap + p.S.freeze_all + p.S.tag
	if parry_fx > 0.0 and tgt != null and dist < 300.0 and p.parry_cd <= 0.0 and parry_at < 0.0 and randf() < 0.04:
		btn.parry = true
	var reload_fx: float = p.S.mines + p.S.grenade + p.S.heal_reload
	if reload_fx > 0.0 and p.ammo < p.S.mag and not los and randf() < 0.04:
		btn.reload = true
	# con Ricarica Curativa ricarica apposta quando è ferita
	if p.S.heal_reload > 0.0 and p.hp < p.max_hp * 0.6 and p.ammo < p.S.mag and p.reload_t <= 0.0 and randf() < 0.05:
		btn.reload = true
	# con Salto-bomba usa il salto in aria sopra il nemico
	if p.S.blast_jump > 0.0 and tgt != null and not on_floor and p.air_jumps > 0 and absf(tgt.center().x - me.x) < 90.0 and tgt.center().y > me.y + 40.0 and randf() < 0.2:
		btn.jump = not prev.get("jump", false)
	if parry_at > 0.0 and t >= parry_at:
		btn.parry = true
		parry_at = -1.0
	# azioni ritardate (tempo di reazione)
	var i := react_q.size() - 1
	while i >= 0:
		if t >= react_q[i][0]:
			if react_q[i][1] == "dash":
				btn.dash = true
				mv = react_q[i][2]
			react_q.remove_at(i)
		i -= 1
	# scatto per avvicinarsi con la lama, o per scappare dal pericolo
	if danger and p.S.dash > 0.0 and p.dash_cd <= 0.0 and randf() < 0.05:
		btn.dash = true
		mv = (goal - me).normalized()
	if p.S.dash_blade > 0.0 and tgt != null and dist < 300.0 and p.dash_cd <= 0.0 and randf() < 0.08:
		btn.dash = true
		mv = (tgt.center() - me).normalized()
	# Espresso Ricarica: a caricatore vuoto si scatta verso la meta (lo scatto ricarica)
	if p.S.dash_reload > 0.0 and p.ammo == 0 and p.dash_cd <= 0.0 and randf() < 0.3:
		btn.dash = true
		mv = Vector2(signf(goal.x - me.x) if absf(goal.x - me.x) > 10.0 else p.facing, -0.2).normalized()
	# Molle di Gelatina: se il nemico è sotto, ci si piazza sopra di lui per cadergli in testa
		# --- tasti appena premuti
	var press := {}
	for k in ["jump", "shoot", "parry", "dash", "reload"]:
		press[k] = btn.get(k, false) and not prev.get(k, false)
	prev = btn
	return {"btn": btn, "press": press, "move": mv, "aim": aimv, "aim_on": true}

## Il colpo ad arco arriva davvero? Si segue la parabola a pezzi: se sbatte su una piattaforma, non si spara.
## Come arrivare alla meta: se è molto più in alto si usa un trampolino o una colonna di bolle vicini,
## se è lontana e un portale ci porta più vicino si passa dal portale.
func _route(p: Node, me: Vector2, goal: Vector2, on_floor: bool) -> Vector2:
	var W: Node = main.world
	var feet: Vector2 = p.global_position + Vector2(0, 14)
	if p.S.stomp > 0.0:
		var tg: Node = main.nearest_enemy(p)
		if tg != null and (tg.center() as Vector2).y > me.y + 60.0 and absf((tg.center() as Vector2).x - me.x) < 200.0:
			return Vector2(tg.center().x, goal.y)
	if goal.y < me.y - 140.0 and on_floor:
		var best := Vector2.INF
		var bd := 340.0
		for f in W.feats:
			var at := Vector2.INF
			if f.k == "pad" and absf((f.pos as Vector2).y - feet.y) < 40.0:
				at = f.pos
			elif f.k == "bubbles" and absf((f.rect as Rect2).end.y - feet.y) < 60.0:
				at = Vector2((f.rect as Rect2).get_center().x, feet.y)
			if at != Vector2.INF and absf(at.x - me.x) < bd:
				bd = absf(at.x - me.x); best = at
		if best != Vector2.INF:
			return Vector2(best.x, me.y)
	var dg := me.distance_to(goal)
	if dg > 300.0:
		for f in W.feats:
			if f.k != "portal":
				continue
			var mouths := [[f.a, f.b]]
			if not f.one:
				mouths.append([f.b, f.a])
			for mm in mouths:
				var mi: Vector2 = mm[0]; var mo: Vector2 = mm[1]
				if me.distance_to(mi) < 320.0 and absf(mi.y - me.y) < 90.0 and mo.distance_to(goal) + me.distance_to(mi) * 0.5 < dg - 120.0:
					return mi
	return goal

func _arc_clear(p: Node, dir: Vector2, sp: float, tt: float, drop: float) -> bool:
	if drop < 6.0:
		return true
	var a: Vector2 = p.muzzle()
	var g := 2.0 * drop / maxf(0.0001, tt * tt)
	var v := dir * sp
	var n := 5
	for i in range(1, n + 1):
		var k := tt * i / n
		var b := (p.muzzle() as Vector2) + v * k + Vector2(0, 0.5 * g * k * k)
		if not G.space.intersect_ray(PhysicsRayQueryParameters2D.create(a, b, 1)).is_empty():
			return false
		a = b
	return true

## La CPU sceglie una carta: un po' a gusto, ma cerca le combo e le carte che si legano a quelle che ha.
static func pick(offer: Array, Cards, owned: Array = []) -> int:
	var best := 0
	var bs := -1.0
	for i in offer.size():
		var c: Array = Cards.by_id(offer[i])
		var sc: float = randf() * 10.0
		# le combinazioni con le carte che ha già valgono quanto una rarità in più
		for sline in Cards.synergies(offer[i], owned):
			sc += 14.0 if String(sline).begins_with("COMBO") else 8.0
		if sc > bs:
			bs = sc; best = i
	return best
