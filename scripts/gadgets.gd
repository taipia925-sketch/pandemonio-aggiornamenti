extends Node2D
const Cards := preload("res://scripts/cards.gd")
## Oggetti delle carte: esplosioni, mine, granate, torrette, buchi neri, satelliti, fulmini, raggi laser,
## pioggia dal cielo e onde d'urto.

var main: Node
var mines: Array = []
var grenades: Array = []
var turrets: Array = []
var wells: Array = []
var arcs: Array = []
var beams: Array = []
var rains: Array = []
var orbs := {}            # idx giocatore -> [{ang, cd}]
var gases: Array = []     # nubi tossiche (Bolla di Gas, Mietitore)
var flames: Array = []    # fiamme a terra
var nails: Array = []     # Chiodi di Garofano: chiodi piantati nel terreno
var burn_cd := {}
var t := 0.0

func clear() -> void:
	nails.clear()
	mines.clear(); grenades.clear(); turrets.clear(); wells.clear(); arcs.clear(); beams.clear(); rains.clear(); orbs.clear()
	gases.clear(); flames.clear(); burn_cd.clear()

func _ready() -> void:
	z_index = 2

# =================================================================== effetti istantanei

## carry = esplosione di una carta (mina, granata, salto bomba, supernova, fenice): porta gli effetti dei colpi del padrone.
var boom_frame := -1      # tetto alle esplosioni nello stesso fotogramma
var boom_n := 0
var boom_hit := {}        # chi ha già preso un'esplosione da questo tiratore in questo fotogramma

func explosion(pos: Vector2, r: float, dmg: float, owner: Node, col: Color, self_mul := 0.4, carry := false) -> void:
	var fr := Engine.get_physics_frames()
	if fr != boom_frame:
		boom_frame = fr; boom_n = 0; boom_hit.clear()
	boom_n += 1
	# oltre 12 esplosioni nello stesso istante si ferma tutto: è una reazione a catena impazzita
	if boom_n > 12:
		return
	if carry and is_instance_valid(owner):
		main.bullets.payload_at(owner, pos, r)
	G.dbg.boom = G.dbg.get("boom", 0) + 1
	for p in main.players:
		if not p.alive:
			continue
		var c: Vector2 = p.center()
		var d := c.distance_to(pos)
		if d < r + 22.0:
			var f := 1.0 - clampf(d / (r + 22.0), 0.0, 1.0) * 0.5
			var dmg_i := dmg * f * (self_mul if p == owner else 1.0)
			# più esplosioni dello stesso tiratore sullo stesso bersaglio nello stesso istante: dalla seconda metà danno
			var hk := "%d_%d" % [owner.get_instance_id() if is_instance_valid(owner) else 0, p.idx]
			if boom_hit.has(hk):
				dmg_i *= 0.5
			boom_hit[hk] = true
			var dir := (c - pos).normalized() if d > 1.0 else Vector2.UP
			if dmg_i > 0.5:
				p.hurt(dmg_i, dir, owner, col, "boom")
				if carry and p != owner and is_instance_valid(owner) and not p.untouchable(owner):
					if owner.S.poison > 0.0: p.add_poison(owner.S.poison, owner)
					if owner.S.slow > 0.0: p.slow_t = maxf(p.slow_t, owner.S.slow)
			# chi è intoccabile (scatto fantasma, appena rinato) non viene neanche spinto; il salto-bomba sì
			if p == owner or not p.untouchable(owner):
				p.velocity += dir * 470.0 * f * p.S.kb_resist
	main.world.damage_area(pos, r, dmg)
	# esplosione leggibile ma breve: lampo caldo, anello sottile del colore di chi l'ha causata, poche scintille.
	# Niente schegge nere (sembravano colpi) e niente anelli più grandi dell'esplosione vera.
	G.fx_add.flash(pos, r * 1.05, Color(1, 0.85, 0.5, 0.8), 0.11)
	G.fx_add.ring(pos, r * 0.3, r * 0.95, col.lightened(0.2), 0.22, 4.0, 0.5)
	G.fx_add.spark(pos, Vector2.UP, 14, Color(1, 0.7, 0.3), 800.0, PI)
	G.fx.smoke(pos, 4)
	if boom_n <= 3:
		for k in 3:
			G.fx.chunk(PackedVector2Array([Vector2(-3, -2), Vector2(4, -1), Vector2(0, 4)]), pos, Vector2.from_angle(randf() * TAU) * randf_range(250, 520), randf_range(-15, 15), col.lightened(0.2), 0.7)
	G.cam.kick(Vector2.ZERO, clampf(r / 260.0, 0.15, 0.5))
	Sfx.play("boom", -2.0 + clampf(r / 60.0, 0.0, 3.0), 1.2 - clampf(r / 400.0, 0.0, 0.5))

func chain(pos: Vector2, owner: Node, dmg: float, exclude: Node, col: Color) -> void:
	for p in main.players:
		if p == owner or p == exclude or not p.alive:
			continue
		if p.center().distance_to(pos) < 250.0 and _clear_line(pos, p.center()):
			arcs.append({"a": pos, "b": p.center(), "t": 0.2, "c": col.lightened(0.5), "seed": randi()})
			p.hurt(dmg, (p.center() - pos).normalized(), owner, Color(0.7, 0.9, 1.0), "zap")
			Sfx.play("zap", -4.0)

func shockwave(p: Node) -> void:
	var c: Vector2 = p.center()
	G.fx_add.ring(c, 30.0, 280.0, Color(1, 0.9, 0.5), 0.45, 14.0, 1.0)
	G.fx_add.ring(c, 20.0, 220.0, p.col, 0.4, 8.0, 0.9)
	G.fx_add.flash(c, 260.0, Color(1, 0.9, 0.7, 0.8), 0.15)
	G.cam.kick(Vector2.ZERO, 0.5)
	Sfx.play("boom", 0.0, 0.7)
	main.bullets.payload_at(p, c, 270.0)
	for q in main.players:
		if q != p and q.alive and q.center().distance_to(c) < 320.0:
			var dir: Vector2 = (q.center() - c).normalized()
			if q.untouchable(p):
				continue
			q.hurt(70.0, dir, p, p.col, "boom")
			if p.S.poison > 0.0: q.add_poison(p.S.poison, p)
			if p.S.slow > 0.0: q.slow_t = maxf(q.slow_t, p.S.slow)
			q.velocity += dir * 800.0 * q.S.kb_resist
	for b in main.bullets.list:
		if b.owner != p and (b.pos as Vector2).distance_to(c) < 270.0:
			b.owner = p; b.col = p.col
			b.vel = ((b.pos as Vector2) - c).normalized() * maxf((b.vel as Vector2).length(), 1200.0)
			b.life = 2.0

func slash(a: Vector2, b: Vector2, col: Color) -> void:
	arcs.append({"a": a, "b": b, "t": 0.18, "c": col.lightened(0.6), "seed": 0, "straight": true})

# =================================================================== creazione

func add_mine(owner: Node, pos: Vector2, big: bool) -> void:
	var mine := {"pos": pos, "owner": owner, "arm": 0.6, "big": big, "t": 0.0}
	var mine_list := mines.filter(func(m): return m.owner == owner)
	# il limite cresce con le copie e con gli echi, così le mine sommate non si cancellano a vicenda
	var maxn: int = (5 if big else 3) * maxi(1, int(owner.S.mines))
	if mine_list.size() >= maxn:
		mines.erase(mine_list[0])
	# appoggia la mina sul terreno sotto
	var q := PhysicsRayQueryParameters2D.create(pos, pos + Vector2(0, 400), 1 | 4)
	var hit := G.space.intersect_ray(q)
	if hit:
		mine.pos = hit.position + Vector2(0, -6)
	mines.append(mine)
	Sfx.play("mine", -4.0)

func add_grenade(owner: Node, pos: Vector2, vel: Vector2) -> void:
	grenades.append({"pos": pos, "prev": pos, "vel": vel, "owner": owner, "fuse": 0.9, "rot": 0.0})
	Sfx.play("throw", -4.0)

func add_turret(owner: Node, k := 0) -> void:
	# fino a 6 torrette per giocatore: le copie e gli echi le sommano
	var mine_t := turrets.filter(func(x): return x.owner == owner)
	if mine_t.size() >= 6:
		turrets.erase(mine_t[0])
	var off := Vector2(((k % 3) - 1) * 56.0, -64.0 - (k / 3) * 46.0) if k > 0 else Vector2(0, -64)
	var pos: Vector2 = owner.center() + off
	turrets.append({"pos": pos, "owner": owner, "t": 5.0, "cd": 0.4 + k * 0.11, "aim": Vector2(owner.facing, 0)})
	Sfx.play("turret", -3.0)
	G.fx_add.ring(pos, 8.0, 50.0, owner.col, 0.3, 3.0, 0.9)

## Nube tossica (carta Bolla di Gas). k = grandezza. Una per punto: colpi vicini non la duplicano.
func add_gas(owner: Node, pos: Vector2, k := 1.0) -> void:
	var own := 0
	for g in gases:
		if g.owner == owner:
			own += 1
			if (g.pos as Vector2).distance_to(pos) < 55.0 * k:
				g.t = g.max            # rinfresca quella che c'è
				return
	if own >= 8:
		for g in gases:
			if g.owner == owner:
				gases.erase(g)
				break
	var r: float = 95.0 * k * (1.0 + 0.25 * (owner.S.gas - 1.0))
	gases.append({"pos": pos, "owner": owner, "t": 3.0, "max": 3.0, "r": r, "tick": 0.0, "seed": randf() * 10.0})
	Sfx.play("well", -10.0, 1.4)
	G.fx_add.ring(pos, 10.0, r, Color(0.5, 1.0, 0.3), 0.3, 4.0, 0.6)

## Fuoco a terra (carta Colpi Incendiari): le fiamme cadono sul pavimento sotto l'impatto.
func add_fire(owner: Node, pos: Vector2, k := 1.0) -> void:
	var q := PhysicsRayQueryParameters2D.create(pos + Vector2(0, -6), pos + Vector2(0, 260), 1 | 4)
	var hit := G.space.intersect_ray(q)
	var ground: Vector2 = hit.position if hit else pos
	var n := int(round((3.0 + 2.0 * owner.S.fire) * k))
	for i in n:
		flames.append({"pos": ground + Vector2((i - (n - 1) * 0.5) * 16.0 + randf_range(-4, 4), -2), "owner": owner, "t": 2.0, "tick": 0.0})

func add_well(owner: Node, pos: Vector2) -> void:
	var own := []
	for w in wells:
		if w.owner == owner:
			if (w.pos as Vector2).distance_to(pos) < 90.0:
				return                 # ce n'è già uno lì
			own.append(w)
	if own.size() >= 3:
		wells.erase(own[0])
	wells.append({"pos": pos, "owner": owner, "t": 1.2, "max": 1.2})
	Sfx.play("well", -4.0)

func add_rain(owner: Node, dmg: float) -> void:
	var tgt: Node = main.nearest_enemy(owner)
	if tgt == null:
		return
	var x: float = tgt.global_position.x + tgt.velocity.x * 0.35
	rains.append({"x": clampf(x, 60, 1540), "owner": owner, "t": 0.45, "dmg": dmg})

func beam(owner: Node, from: Vector2, dir: Vector2, dmg: float, bounces: int, bd: Dictionary, depth := 0) -> void:
	var pts := [from]
	var p := from
	var d := dir
	var hit_any := false
	for seg in bounces + 1:
		var to := p + d * 2600.0
		var q := PhysicsRayQueryParameters2D.create(p, to, 1)
		var hit := G.space.intersect_ray(q)
		var end: Vector2 = hit.position if hit else to
		# personaggi lungo il segmento
		var best_t := INF
		var best: Node = null
		for pl in main.players:
			if pl == owner or not pl.alive:
				continue
			var c: Vector2 = pl.center()
			if pl.body_dist(p, end) < pl.BODY_R + 4.0:
				var tt := (c - p).dot(d)
				if tt > 0.0 and tt < best_t:
					best_t = tt; best = pl
		if best != null:
			var hp_: Vector2 = p + d * best_t
			# parata: normale = blocca il raggio; perfetta o con Specchio = lo rimanda (max 3 rimbalzi tra due parate)
			var perfect_p: bool = best.parry_t > 0.0 and (best.S.parry_t - best.parry_t) <= best.PERFECT
			if best.parry_t > 0.0 and not perfect_p and best.S.mirror <= 0.0:
				pts.append(hp_)
				G.fx_add.ring(hp_, 6.0, 46.0, best.col, 0.2, 4.0, 0.8)
				Sfx.play("reflect", -2.0, 0.8)
				best.parry_success(null)
				beams.append({"pts": pts, "t": 0.14, "c": bd.col, "w": bd.w})
				return
			if best.parry_t > 0.0 and depth < 3:
				pts.append(hp_)
				G.fx_add.ring(hp_, 10.0, 60.0, best.col, 0.25, 4.0, 0.9)
				Sfx.play("reflect", -2.0)
				best.parry_success(null)
				beams.append({"pts": pts, "t": 0.14, "c": bd.col, "w": bd.w})
				var rb: Dictionary = main.bullets.make(best, hp_, -d * 2000.0, dmg * 1.2)
				rb.w = bd.w
				rb.shard = true
				beam(best, hp_, -d, dmg * 1.2, 0, rb, depth + 1)
				return
			pts.append(hp_)
			main.bullets.impact_player(bd, best, hp_, d)
			hit_any = true
			break
		pts.append(end)
		if hit:
			main.bullets.impact_wall(bd, end, hit.normal, hit.collider)
			if seg < bounces:
				d = d.bounce(hit.normal)
				p = end + hit.normal * 2.0
				continue
		break
	beams.append({"pts": pts, "t": 0.14, "c": bd.col, "w": bd.w})
	G.fx_add.flash(from, 40.0, Color(bd.col.r, bd.col.g, bd.col.b, 0.8), 0.06)

# =================================================================== simulazione

func step(dt: float) -> void:
	if dt <= 0.0:
		return
	t += dt
	_step_mines(dt)
	_step_grenades(dt)
	_step_turrets(dt)
	_step_wells(dt)
	_step_orbs(dt)
	_step_rains(dt)
	_step_gas(dt)
	_step_fire(dt)
	_step_nails(dt)
	for a in arcs: a.t -= dt
	arcs = arcs.filter(func(a): return a.t > 0.0)
	for b in beams: b.t -= dt
	beams = beams.filter(func(b): return b.t > 0.0)

func _step_mines(dt: float) -> void:
	var i := mines.size() - 1
	while i >= 0:
		var m: Dictionary = mines[i]
		m.t += dt
		m.arm -= dt
		var boom := false
		if m.arm <= 0.0:
			for p in main.players:
				if p != m.owner and p.alive and p.center().distance_to(m.pos) < (90.0 if m.big else 70.0):
					boom = true
		if boom:
			mines.remove_at(i)
			explosion(m.pos, 170.0 if m.big else 110.0, 80.0 if m.big else 60.0, m.owner, m.owner.col, 0.5, true)
		i -= 1

func _step_grenades(dt: float) -> void:
	var i := grenades.size() - 1
	while i >= 0:
		var g: Dictionary = grenades[i]
		g.prev = g.pos
		g.fuse -= dt
		g.vel.y += 1800.0 * dt
		g.rot += dt * 10.0
		var np: Vector2 = g.pos + g.vel * dt
		var q := PhysicsRayQueryParameters2D.create(g.pos, np, 1 | 4)
		var hit := G.space.intersect_ray(q)
		if hit:
			g.vel = (g.vel as Vector2).bounce(hit.normal) * 0.55
			np = hit.position + hit.normal * 3.0
			Sfx.play("shell", -8.0, 0.6)
		g.pos = np
		var near := false
		for p in main.players:
			if p != g.owner and p.alive and p.center().distance_to(np) < 40.0:
				near = true
		if g.fuse <= 0.0 or near:
			grenades.remove_at(i)
			explosion(np, 130.0, 75.0, g.owner, g.owner.col, 0.5, true)
		i -= 1

func _step_turrets(dt: float) -> void:
	var i := turrets.size() - 1
	while i >= 0:
		var tu: Dictionary = turrets[i]
		tu.t -= dt
		tu.cd -= dt
		var tgt: Node = main.nearest_enemy(tu.owner)
		if tgt != null:
			var d: Vector2 = tgt.center() - tu.pos
			tu.aim = (tu.aim as Vector2).lerp(d.normalized(), minf(1.0, dt * 8.0)).normalized()
			if tu.cd <= 0.0 and d.length() < 1300.0:
				var q := PhysicsRayQueryParameters2D.create(tu.pos, tgt.center(), 1)
				if not G.space.intersect_ray(q):
					# spara i colpi del padrone, con tutti i suoi effetti, ma più deboli e più lenti
					tu.cd = 0.55
					var o: Node = tu.owner
					var tb: Dictionary = main.bullets.fire(o, tu.pos + tu.aim * 26.0, tu.aim * maxf(1100.0, o.S.bullet_v), o.S.dmg * 0.35)
					tb.counted = true
					Sfx.play("shot", -10.0, 1.6)
					G.fx_add.muzzle(tu.pos + tu.aim * 26.0, tu.aim, tu.owner.col)
		if tu.t <= 0.0 or not is_instance_valid(tu.owner):
			G.fx_add.ring(tu.pos, 8.0, 40.0, Color(1, 1, 1), 0.25, 3.0, 0.6)
			G.fx.smoke(tu.pos, 3)
			turrets.remove_at(i)
		i -= 1

func _step_wells(dt: float) -> void:
	var i := wells.size() - 1
	while i >= 0:
		var w: Dictionary = wells[i]
		w.t -= dt
		var c: Vector2 = w.pos
		for p in main.players:
			if p == w.owner or not p.alive:
				continue
			var d: Vector2 = c - p.center()
			var l := d.length()
			if l < 240.0 and l > 6.0:
				p.velocity += d / l * 3400.0 * (1.0 - l / 240.0) * dt
		for b in main.bullets.list:
			if b.owner == w.owner:
				continue
			var d2: Vector2 = c - (b.pos as Vector2)
			var l2 := d2.length()
			if l2 < 240.0 and l2 > 4.0:
				b.vel += d2 / l2 * 5000.0 * dt
		if randf() < 0.6:
			var a := randf() * TAU
			G.fx_add.spark(c + Vector2.from_angle(a) * 120.0, -Vector2.from_angle(a), 1, Color(0.7, 0.4, 1.0), 400.0, 0.1)
		if w.t <= 0.0:
			wells.remove_at(i)
		i -= 1

func _step_orbs(dt: float) -> void:
	for p in main.players:
		var n := int(p.S.orbs) if p.alive else 0
		if n <= 0:
			orbs.erase(p.idx)
			continue
		if not orbs.has(p.idx) or orbs[p.idx].size() != n:
			var arr := []
			for k in n:
				arr.append({"cd": 0.0})
			orbs[p.idx] = arr
		var list: Array = orbs[p.idx]
		for k in list.size():
			var o: Dictionary = list[k]
			o.cd -= dt
			o.pos = p.center() + Vector2.from_angle(t * 3.2 + k * TAU / n) * 50.0
			if o.cd > 0.0:
				continue
			for b in main.bullets.list:
				if b.owner != p and (b.pos as Vector2).distance_to(o.pos) < 14.0 + float(b.r):
					b.life = 0.0
					o.cd = 3.5
					G.fx_add.ring(o.pos, 6.0, 40.0, p.col, 0.25, 3.0, 0.9)
					Sfx.play("reflect", -6.0, 1.4)
					break
			if o.cd > 0.0:
				continue
			for q in main.players:
				if q != p and q.alive and q.center().distance_to(o.pos) < 36.0:
					q.hurt(20.0, (q.center() - p.center()).normalized(), p, p.col)
					o.cd = 1.2

func _step_gas(dt: float) -> void:
	var i := gases.size() - 1
	while i >= 0:
		var g: Dictionary = gases[i]
		g.t -= dt
		g.tick -= dt
		g.pos += Vector2(0, -12.0) * dt
		if g.tick <= 0.0:
			g.tick = 0.3
			for p in main.players:
				if p != g.owner and p.alive and p.center().distance_to(g.pos) < g.r:
					p.dot(6.0, g.owner if is_instance_valid(g.owner) else null, Color(0.55, 1.0, 0.35))
		if g.t <= 0.0:
			gases.remove_at(i)
		i -= 1

func _step_fire(dt: float) -> void:
	var i: int
	if flames.size() > 260:
		flames = flames.slice(flames.size() - 260)
	i = flames.size() - 1
	for k in burn_cd.keys():
		burn_cd[k] -= dt
	while i >= 0:
		var f: Dictionary = flames[i]
		f.t -= dt
		# chi sta nel fuoco brucia 4 ogni quarto di secondo, quante che siano le fiamme
		# (prima ogni fiammella aveva il suo tempo e si bruciava quasi a ogni fotogramma)
		for p in main.players:
			if p != f.owner and p.alive and burn_cd.get(p.idx, 0.0) <= 0.0 and p.body_dist(f.pos, f.pos) < 40.0:
				burn_cd[p.idx] = 0.25
				p.dot(4.0, f.owner if is_instance_valid(f.owner) else null, Color(1.0, 0.6, 0.2))
		if f.t <= 0.0:
			flames.remove_at(i)
		i -= 1

## Chiodi di Garofano: il chiodo resta dove il colpo ha toccato il terreno (al massimo 6 a testa).
func add_nail(owner: Node, pos: Vector2, n: Vector2, dmg: float) -> void:
	var mine := nails.filter(func(x): return x.owner == owner)
	if mine.size() >= 6:
		nails.erase(mine[0])
	nails.append({"pos": pos, "n": n, "owner": owner, "t": 4.0, "dmg": dmg, "col": owner.col})

func _step_nails(dt: float) -> void:
	var i := nails.size() - 1
	while i >= 0:
		var f: Dictionary = nails[i]
		f.t -= dt
		var gone: bool = f.t <= 0.0
		if not gone:
			for p in main.players:
				if p != f.owner and p.alive and not p.untouchable(f.owner) and p.body_dist(f.pos, f.pos) < 18.0:
					p.hurt(f.dmg, ((p.center() - f.pos) as Vector2).normalized(), f.owner if is_instance_valid(f.owner) else null, f.col, "", 0.6)
					G.fx_add.spark(f.pos, f.n, 8, f.col, 500.0, 0.8)
					gone = true
					break
		if gone:
			nails.remove_at(i)
		i -= 1

## Niente scosse attraverso i muri.
func _clear_line(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	return G.space.intersect_ray(q).is_empty()

func _step_rains(dt: float) -> void:
	var i := rains.size() - 1
	while i >= 0:
		var r: Dictionary = rains[i]
		r.t -= dt
		if r.t <= 0.0:
			if is_instance_valid(r.owner):
				var rb: Dictionary = main.bullets.fire(r.owner, Vector2(r.x, 50), Vector2(0, 1900), r.dmg)
				rb.counted = true; rb.homing = 0.0; rb.boomer = 0
			rains.remove_at(i)
		i -= 1

# =================================================================== disegno

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	# nubi tossiche
	for g in gases:
		var a: float = clampf(g.t / 0.5, 0.0, 1.0) * clampf((g.max - g.t) / 0.25, 0.0, 1.0)
		for k in 7:
			var ang: float = g.seed + k * 0.9 + t * (0.6 + k * 0.1)
			var o: Vector2 = Vector2.from_angle(ang) * g.r * 0.45
			draw_circle(g.pos + o, g.r * (0.42 + 0.08 * sin(t * 3.0 + k)), Color(0.35, 0.85, 0.2, 0.16 * a))
		draw_circle(g.pos, g.r * 0.55, Color(0.55, 1.0, 0.3, 0.12 * a))
		draw_arc(g.pos, g.r, 0, TAU, 40, Color(0.6, 1.0, 0.35, 0.35 * a), 2.0, true)
	# fiamme
	for f in flames:
		var k2: float = clampf(f.t / 1.8, 0.0, 1.0)
		var fl: float = sin(t * 30.0 + f.pos.x) * 3.0
		var h: float = (14.0 + fl) * (0.5 + k2 * 0.6)
		# fiammella tonda (le punte sembravano spuntoni dell'arena)
		draw_circle(f.pos + Vector2(0, -h * 0.45), h * 0.55, Color(1.0, 0.42, 0.1, 0.7 * k2))
		draw_circle(f.pos + Vector2(fl * 0.3, -h * 0.95), h * 0.35, Color(1.0, 0.6, 0.15, 0.65 * k2))
		draw_circle(f.pos + Vector2(0, -h * 0.4), h * 0.3, Color(1.0, 0.92, 0.45, 0.9 * k2))
	# chiodi piantati: punta grigia col cappello del colore di chi li ha sparati
	for nl in nails:
		var na: float = clampf(nl.t / 0.4, 0.0, 1.0)
		var nd: Vector2 = nl.n
		var tip: Vector2 = nl.pos + nd * 16.0
		draw_colored_polygon(PackedVector2Array([nl.pos + nd.orthogonal() * 4.0, tip, nl.pos - nd.orthogonal() * 4.0]), Color(0.85, 0.87, 0.9, na))
		draw_circle(nl.pos + nd * 2.0, 5.0, Color(nl.col.r, nl.col.g, nl.col.b, na))
	for m in mines:
		var c: Color = m.owner.col if is_instance_valid(m.owner) else Color.WHITE
		var p: Vector2 = m.pos
		var s := 1.4 if m.big else 1.0
		draw_rect(Rect2(p + Vector2(-14, -8) * s, Vector2(28, 10) * s), Color(0.12, 0.12, 0.14))
		draw_rect(Rect2(p + Vector2(-14, -8) * s, Vector2(28, 10) * s), Color(0.04, 0.04, 0.05), false, 2.0)
		var on: bool = m.arm <= 0.0 and fmod(m.t, 0.6) < 0.3
		draw_circle(p + Vector2(0, -11) * s, 4.0 * s, c if on or m.arm > 0.0 else c.darkened(0.6))
	for g in grenades:
		var c2: Color = g.owner.col if is_instance_valid(g.owner) else Color.WHITE
		draw_set_transform(g.pos, g.rot)
		draw_circle(Vector2.ZERO, 10.0, Color(0.15, 0.2, 0.15))
		draw_rect(Rect2(-3, -14, 6, 6), Color(0.3, 0.3, 0.3))
		draw_set_transform(Vector2.ZERO)
		if fmod(g.fuse, 0.2) < 0.1:
			draw_circle(g.pos, 4.0, c2.lightened(0.5))
	for tu in turrets:
		var c3: Color = tu.owner.col
		var p3: Vector2 = tu.pos + Vector2(0, sin(t * 5.0) * 4.0)
		draw_circle(p3, 18.0, Color(0.06, 0.06, 0.08))
		draw_circle(p3, 14.0, c3.darkened(0.3))
		draw_line(p3, p3 + tu.aim * 26.0, Color(0.2, 0.2, 0.24), 8.0)
		draw_circle(p3 + Vector2(-20, -4), 6.0, Color(0.2, 0.2, 0.24))
		draw_circle(p3 + Vector2(20, -4), 6.0, Color(0.2, 0.2, 0.24))
		draw_arc(p3, 22.0, -PI / 2, -PI / 2 + TAU * tu.t / 5.0, 24, c3.lightened(0.4), 2.0, true)
	for w in wells:
		var k: float = w.t / w.max
		var rr := 70.0 * minf(1.0, (1.0 - k) * 6.0) * minf(1.0, k * 5.0)
		draw_circle(w.pos, rr * 1.6, Color(0.4, 0.15, 0.7, 0.18))
		draw_circle(w.pos, rr, Color(0.02, 0.0, 0.05, 0.95))
		for j in 3:
			draw_arc(w.pos, rr + 8 + j * 12, t * (6 + j * 2), t * (6 + j * 2) + 2.5, 16, Color(0.75, 0.45, 1.0, 0.7 - j * 0.2), 3.0, true)
	for idx in orbs.keys():
		var p4: Node = main.player_by_idx(idx)
		if p4 == null:
			continue
		for o in orbs[idx]:
			if not o.has("pos"):
				continue
			var a := 1.0 if o.cd <= 0.0 else 0.25
			draw_circle(o.pos, 12.0, Color(p4.col.r, p4.col.g, p4.col.b, 0.3 * a))
			draw_circle(o.pos, 7.0, Color(p4.col.lightened(0.5).r, p4.col.lightened(0.5).g, p4.col.lightened(0.5).b, a))
	for r in rains:
		var a2 := 0.5 + 0.5 * sin(t * 30.0)
		draw_line(Vector2(r.x, 44), Vector2(r.x, 880), Color(1, 1, 1, 0.08 * a2), 18.0)
		draw_colored_polygon(PackedVector2Array([Vector2(r.x - 12, 46), Vector2(r.x + 12, 46), Vector2(r.x, 66)]), Color(1, 0.9, 0.4, a2))
	for b in beams:
		var a3: float = b.t / 0.14
		var pts: Array = b.pts
		for i in range(1, pts.size()):
			draw_line(pts[i - 1], pts[i], Color(b.c.r, b.c.g, b.c.b, 0.35 * a3), b.w * 3.0)
			draw_line(pts[i - 1], pts[i], Color(b.c.r, b.c.g, b.c.b, 0.9 * a3), b.w)
			draw_line(pts[i - 1], pts[i], Color(1, 1, 1, a3), maxf(1.5, b.w * 0.35))
	for ar in arcs:
		var a4: float = ar.t / 0.2
		if ar.get("straight", false):
			draw_line(ar.a, ar.b, Color(ar.c.r, ar.c.g, ar.c.b, a4), 10.0 * a4)
			draw_line(ar.a, ar.b, Color(1, 1, 1, a4), 3.0)
			continue
		var r2 := RandomNumberGenerator.new()
		r2.seed = ar.seed + int(t * 30.0)
		var pts2 := PackedVector2Array()
		var n := 8
		var d: Vector2 = ar.b - ar.a
		var nrm := d.orthogonal().normalized()
		for i in n + 1:
			var f := float(i) / n
			var off := 0.0 if i == 0 or i == n else r2.randf_range(-22, 22)
			pts2.append(ar.a + d * f + nrm * off)
		draw_polyline(pts2, Color(ar.c.r, ar.c.g, ar.c.b, 0.5 * a4), 8.0, true)
		draw_polyline(pts2, Color(1, 1, 1, a4), 2.5, true)
