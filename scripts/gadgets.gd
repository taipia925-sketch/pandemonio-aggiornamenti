extends Node2D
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
var t := 0.0

func clear() -> void:
	mines.clear(); grenades.clear(); turrets.clear(); wells.clear(); arcs.clear(); beams.clear(); rains.clear(); orbs.clear()

func _ready() -> void:
	z_index = 2

# =================================================================== effetti istantanei

func explosion(pos: Vector2, r: float, dmg: float, owner: Node, col: Color, self_mul := 0.4) -> void:
	for p in main.players:
		if not p.alive:
			continue
		var c: Vector2 = p.center()
		var d := c.distance_to(pos)
		if d < r + 22.0:
			var f := 1.0 - clampf(d / (r + 22.0), 0.0, 1.0) * 0.5
			var dmg_i := dmg * f * (self_mul if p == owner else 1.0)
			var dir := (c - pos).normalized() if d > 1.0 else Vector2.UP
			if dmg_i > 0.5:
				p.hurt(dmg_i, dir, owner, col, "boom")
			p.velocity += dir * 650.0 * f * p.S.kb_resist
	main.world.damage_area(pos, r, dmg)
	G.fx_add.flash(pos, r * 1.3, Color(1, 0.9, 0.6, 0.9), 0.14)
	G.fx_add.ring(pos, r * 0.3, r * 1.05, col.lightened(0.3), 0.3, 6.0, 0.55)
	G.fx_add.spark(pos, Vector2.UP, 22, Color(1, 0.7, 0.3), 1000.0, PI)
	G.fx.smoke(pos, 7)
	for k in 5:
		G.fx.chunk(PackedVector2Array([Vector2(-4, -3), Vector2(5, -2), Vector2(0, 5)]), pos, Vector2.from_angle(randf() * TAU) * randf_range(300, 700), randf_range(-15, 15), Color(0.15, 0.12, 0.12), 1.2)
	G.cam.kick(Vector2.ZERO, clampf(r / 200.0, 0.2, 0.7))
	Sfx.play("boom", -2.0 + clampf(r / 60.0, 0.0, 3.0), 1.2 - clampf(r / 400.0, 0.0, 0.5))

func chain(pos: Vector2, owner: Node, dmg: float, exclude: Node, col: Color) -> void:
	for p in main.players:
		if p == owner or p == exclude or not p.alive:
			continue
		if p.center().distance_to(pos) < 250.0:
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
	for q in main.players:
		if q != p and q.alive and q.center().distance_to(c) < 270.0:
			var dir: Vector2 = (q.center() - c).normalized()
			q.hurt(50.0, dir, p, p.col, "boom")
			q.velocity += dir * 1100.0 * q.S.kb_resist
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
	var maxn := 5 if big else 3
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

func add_turret(owner: Node) -> void:
	turrets = turrets.filter(func(x): return x.owner != owner)
	turrets.append({"pos": owner.center() + Vector2(0, -50), "owner": owner, "t": 5.0, "cd": 0.4, "aim": Vector2(owner.facing, 0)})
	Sfx.play("turret", -3.0)
	G.fx_add.ring(owner.center() + Vector2(0, -50), 8.0, 50.0, owner.col, 0.3, 3.0, 0.9)

func add_well(owner: Node, pos: Vector2) -> void:
	if wells.size() > 6:
		wells.pop_front()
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
			explosion(m.pos, 170.0 if m.big else 110.0, 80.0 if m.big else 60.0, m.owner, m.owner.col, 0.5)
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
			explosion(np, 130.0, 75.0, g.owner, g.owner.col, 0.5)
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
					tu.cd = 0.33
					main.bullets.fire_simple(tu.owner, tu.pos + tu.aim * 26.0, tu.aim * 1500.0, 18.0)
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
			o.pos = p.center() + Vector2.from_angle(t * 3.2 + k * TAU / n) * 72.0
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

func _step_rains(dt: float) -> void:
	var i := rains.size() - 1
	while i >= 0:
		var r: Dictionary = rains[i]
		r.t -= dt
		if r.t <= 0.0:
			if is_instance_valid(r.owner):
				main.bullets.fire_simple(r.owner, Vector2(r.x, 50), Vector2(0, 1900), r.dmg)
			rains.remove_at(i)
		i -= 1

# =================================================================== disegno

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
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
