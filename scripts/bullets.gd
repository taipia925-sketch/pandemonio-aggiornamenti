extends Node2D
## Proiettili con tutti i comportamenti delle carte: rimbalzi, ricerca, boomerang, onda, turbo, schegge,
## frammenti, esplosioni, veleno, gelo, fulmini, buchi neri, colpi che passano i muri, portali.

const MAX := 420
var list: Array[Dictionary] = []
var main: Node

static var fate := {}      # solo per le misure: che fine fanno i colpi

func _ready() -> void:
	z_index = 3
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

func clear() -> void:
	list.clear()

## Crea i dati di un colpo con gli effetti delle carte del tiratore.
func make(owner_: Node, pos: Vector2, vel: Vector2, dmg: float) -> Dictionary:
	var S: Dictionary = owner_.S
	var cb: Array = owner_.combos
	var b := {"pos": pos, "prev": pos, "vel": vel, "owner": owner_, "dmg": dmg, "col": owner_.col, "r": S.br,
		"life": S.life, "trail": [pos], "reflected": false, "perfect": false, "age": 0.0, "rev_age": 0.0,
		"grav": S.bgrav, "bounces": int(S.bounces), "homing": S.homing, "explode": S.explode, "poison": S.poison,
		"slow": S.slow, "wall_split": int(S.wall_split), "frag": int(S.frag), "chain": S.chain,
		"ghost": S.pierce_walls > 0.0, "boomer": int(S.boomerang) + (2 if cb.has("yoyo") else 0) if S.boomerang > 0.0 else 0,
		"accel": S.accel > 0.0, "wave": S.wave > 0.0, "elastic": S.elastic > 0.0, "smart": S.smart_bounce > 0.0,
		"accel_k": S.accel, "wave_a": 30.0 * S.wave, "elastic_k": 1.0 + 0.2 * S.elastic,
		"well": S.well > 0.0, "knock": S.knock, "crit": false, "shard": false, "hits": {}, "portal_cd": 0.0,
		"pierce": cb.has("poltergeist"), "flipper": cb.has("flipper"), "storm": cb.has("tempesta"), "w": 6.0,
		"speed": vel.length(), "wbase": pos, "in_water": false, "returning": false, "gas": S.gas, "fire": S.fire,
		"head": S.head, "grow": S.grow, "nails": S.nails, "r0": S.br, "dmg0": dmg, "gen": 0}
	if b.accel:
		b.vel = vel * 0.4
	if b.boomer > 0 or b.wave:
		b.grav = 0.0
	return b

func push(b: Dictionary) -> void:
	# troppi colpi: si spegne il più vecchio al passo dopo. Toglierlo subito spostava gli indici mentre
	# lo specchio aggiungeva copie durante il passo, e veniva cancellato il colpo sbagliato
	if list.size() >= MAX:
		for k in mini(list.size(), 8):
			if list[k].life > 0.0:
				list[k].life = 0.0
				break
		if list.size() >= MAX + 80:
			return
	list.append(b)

func fire(owner_: Node, pos: Vector2, vel: Vector2, dmg: float) -> Dictionary:
	var b := make(owner_, pos, vel, dmg)
	# l'arma può sporgere dentro (o oltre) un muro: si controlla il tratto dal centro del personaggio
	# alla bocca dell'arma, così attaccati a un muro il colpo lo prende invece di passarci attraverso
	if owner_.has_method("center") and not b.ghost and (owner_.center() as Vector2).distance_to(pos) < 70.0:
		var c: Vector2 = owner_.center()
		var hit := sweep(c, pos, b.r)
		if not hit.is_empty():
			var n: Vector2 = hit.normal
			if b.bounces > 0:
				b.bounces -= 1
				b.vel = (b.vel as Vector2).bounce(n)
				b.pos = hit.position + n * 2.0
				b.prev = b.pos; b.wbase = b.pos; b.trail = [b.pos]
			else:
				impact_wall(b, hit.position, n, hit.collider)
				return b
	push(b)
	return b

var _circle := CircleShape2D.new()
var _sq := PhysicsShapeQueryParameters2D.new()

## Il colpo (un cerchio, non un punto) va da a a b: dove tocca il terreno? {} se non tocca niente.
## Se parte già dentro un muro, lo tocca subito.
func sweep(a: Vector2, b: Vector2, r: float) -> Dictionary:
	var space := G.space
	_circle.radius = clampf(r * 0.5, 2.0, 8.0)
	_sq.shape = _circle
	_sq.collision_mask = 1
	_sq.transform = Transform2D(0.0, a)
	_sq.motion = b - a
	var res := space.cast_motion(_sq)
	if res.is_empty() or res[1] >= 1.0:
		return {}
	var p: Vector2 = a + (b - a) * res[1]
	_sq.transform = Transform2D(0.0, p)
	_sq.motion = Vector2.ZERO
	var info := space.get_rest_info(_sq)
	var n := -(b - a).normalized() if b != a else Vector2.UP
	var col: Object = null
	if not info.is_empty():
		if (info.normal as Vector2).length() > 0.5:
			n = info.normal
		col = instance_from_id(info.collider_id)
	return {"position": a + (b - a) * res[0], "normal": n, "collider": col}

## Colpo semplice (torretta, pioggia): niente effetti delle carte.
func fire_simple(owner_: Node, pos: Vector2, vel: Vector2, dmg: float) -> void:
	var b := make(owner_, pos, vel, dmg)
	b.r = 6.0; b.life = 1.5; b.grav = 0.0; b.bounces = 0; b.homing = 0.0; b.explode = 0.0; b.poison = 0.0
	b.slow = 0.0; b.wall_split = 0; b.frag = 0; b.chain = 0.0; b.ghost = false; b.boomer = 0; b.accel = false
	b.wave = false; b.elastic = false; b.smart = false; b.well = false; b.knock = 0.6; b.shard = true
	b.pierce = false; b.flipper = false; b.storm = false; b.vel = vel; b.simple = true; b.gas = 0.0; b.fire = 0.0
	push(b)

func shard(src: Dictionary, pos: Vector2, vel: Vector2, dmg: float) -> void:
	var b := src.duplicate()
	b.pos = pos; b.prev = pos; b.vel = vel; b.dmg = dmg; b.r = maxf(3.0, src.r * 0.55); b.life = 0.5
	b.trail = [pos]; b.bounces = mini(int(src.bounces), 1); b.frag = 0; b.wall_split = 0; b.well = false
	b.explode = src.explode * 0.5; b.chain = src.chain * 0.5; b.homing = src.homing * 0.5
	# generazione: un frammento di un frammento non fa più niente di speciale (niente catene infinite)
	b.gen = int(src.get("gen", 0)) + 1
	if b.gen >= 2:
		b.explode = 0.0; b.chain = 0.0; b.nails = 0.0; b.fire = 0.0; b.gas = 0.0
	b.grow = 0.0
	b.small = true
	b.shard = true; b.boomer = 0; b.wave = false; b.accel = false; b.hits = {}; b.grav = 300.0
	b.speed = vel.length(); b.wbase = pos; b.returning = false; b.ghost = false
	push(b)

func step(dt: float) -> void:
	var space := G.space
	var W: Node = main.world
	var i := list.size() - 1
	while i >= 0:
		var b: Dictionary = list[i]
		b.prev = b.pos
		b.age += dt
		b.rev_age += dt
		b.life -= dt
		b.portal_cd -= dt
		var o: Node = b.owner
		# Pasta Lievitata: parte piccolo (70%) e cresce fino a +90% per carta in 0,8 s
		if b.get("grow", 0.0) > 0.0 and not b.shard:
			var gk: float = 0.7 + minf(b.age / 0.8, 1.0) * (0.3 + 0.6 * b.grow)
			b.r = b.r0 * gk
			b.dmg = b.dmg0 * gk
		# --- comportamenti
		if b.accel and b.vel.length() < b.speed * (1.4 + 0.4 * b.accel_k):
			b.vel *= 1.0 + 4.0 * b.accel_k * dt
		if b.homing > 0.0:
			var tgt: Vector2 = main.nearest_enemy_pos(o, b.pos)
			if tgt != Vector2.INF:
				var want: float = (tgt - b.pos).angle()
				var cur: float = b.vel.angle()
				var diff := wrapf(want - cur, -PI, PI)
				var turn: float = clampf(diff, -b.homing * dt, b.homing * dt)
				b.vel = b.vel.rotated(turn)
		if b.boomer > 0 and b.rev_age > 0.42 and is_instance_valid(o) and o.alive:
			b.vel = (o.center() - b.pos).normalized() * maxf(b.vel.length(), 900.0)
			b.rev_age = -0.2 if b.boomer > 1 else -999.0
			b.boomer -= 1
			b.hits = {}
			b.returning = true
			b.life = maxf(b.life, 1.2)
		if b.returning and b.boomer == 0 and is_instance_valid(o) and (b.pos as Vector2).distance_to(o.center()) < 40.0:
			list.remove_at(i)
			i -= 1
			continue
		b.vel.y += b.grav * W.bullet_grav(b.pos) * dt
		b.vel += W.bullet_force(b.pos) * dt
		# acqua: i colpi rallentano
		var wet: bool = W.in_water(b.pos)
		if wet and not b.in_water:
			b.vel *= 0.55
			G.fx.dust(b.pos, 2, 0.0)
		if wet:
			b.vel *= 1.0 - 1.2 * dt
		b.in_water = wet
		# repulsore dei nemici
		for p in main.players:
			if p != o and p.alive and p.S.repel > 0.0:
				var d: Vector2 = (b.pos as Vector2) - p.center()
				var l := d.length()
				if l < 150.0 and l > 1.0:
					b.vel += d / l * 4200.0 * (1.0 - l / 150.0) * dt
		var from: Vector2 = b.pos
		var to: Vector2
		if b.wave:
			b.wbase += b.vel * dt
			var perp: Vector2 = (b.vel as Vector2).normalized().orthogonal()
			to = b.wbase + perp * sin(b.age * 16.0) * b.wave_a
		else:
			to = from + b.vel * dt
		var dead: bool = b.life <= 0.0
		# fuori dall'arena (i bordi sono aperti): il colpo si perde
		if not Rect2(Vector2(-500, -700), W.SIZE + Vector2(1000, 1200)).has_point(to):
			dead = true
		# --- 1) scudi e personaggi
		if not dead:
			for p in main.players:
				if not p.alive or p == o:
					continue
				if p.dash_t > 0.0 and p.S.dash_ghost > 0.0:
					continue
				var c: Vector2 = p.center()
				if p.parry_t > 0.0 and _seg_dist(from, to, c) < p.S.shield_r + b.r:
					if p.try_parry(b):
						fate["parati"] = fate.get("parati", 0) + 1
						to = b.pos
						if b.life <= 0.0:
							dead = true     # parata normale: il colpo si spegne subito
						if p.S.mirror > 0.0:
							for k in [-0.28, 0.28]:
								var cp: Dictionary = b.duplicate()
								cp.vel = (b.vel as Vector2).rotated(k)
								cp.trail = [b.pos]
								cp.hits = {}
								push(cp)
						break
				if p.body_dist(from, to) < p.BODY_R + b.r:
					if b.hits.has(p.idx):
						continue
					impact_player(b, p, to, (b.vel as Vector2).normalized())
					fate["a segno"] = fate.get("a segno", 0) + 1
					if b.pierce:
						b.hits[p.idx] = true
					else:
						dead = true
					break
		# --- 2) bersagli dell'allenamento
		if not dead:
			for t in main.targets_node.list:
				if t.dead > 0.0:
					continue
				if _seg_dist(from, to, t.pos) < t.r + b.r:
					main.hit_target(t, b)
					_effects(b, to, -(b.vel as Vector2).normalized(), null)
					dead = true
					break
		# --- 3) presse, stalattiti, lava
		if not dead:
			var bl: String = W.bullet_blocker(to)
			if bl != "":
				dead = true
				G.fx_add.spark(to, -(b.vel as Vector2).normalized(), 6, b.col, 400.0, 0.8)
				if bl in ["lava", "acid"]:
					G.fx.smoke(to, 2)
					Sfx.play("sizzle", -12.0)
				else:
					Sfx.play("wall_hit", -10.0)
		# --- 4) terreno
		if not dead and not b.ghost:
			var hit := sweep(from, to, b.r)
			if not hit.is_empty():
				var n: Vector2 = hit.normal
				if b.bounces > 0:
					b.bounces -= 1
					b.vel = (b.vel as Vector2).bounce(n)
					to = hit.position + n * 2.0
					b.wbase = to
					if b.elastic:
						b.dmg *= b.elastic_k
					if b.smart:
						var tg: Vector2 = main.nearest_enemy_pos(o, to)
						if tg != Vector2.INF:
							b.vel = (tg - to).normalized() * (b.vel as Vector2).length()
					G.fx_add.spark(to, n, 5, b.col, 400.0, 0.7)
					Sfx.play("bounce", -9.0, 1.0 + (3 - mini(3, b.bounces)) * 0.08)
					_block_hit(hit.collider, b.dmg * 0.5, to, (b.vel as Vector2).normalized())
					# ogni rimbalzo attiva gli effetti d'impatto: esplosioni, fulmini, frammenti
					_effects(b, to, n, null, true)
				else:
					dead = true
					to = hit.position
					impact_wall(b, to, n, hit.collider)
		# --- 5) portali
		if not dead and b.portal_cd <= 0.0:
			var pe: Dictionary = W.portal_enter(to)
			if not pe.is_empty():
				var ex: Vector2 = pe.pos
				b.vel = (pe.dir as Vector2) * (b.vel as Vector2).length()
				to = ex
				b.wbase = ex
				b.prev = ex
				b.trail = [ex]
				b.portal_cd = 0.3
		b.pos = to
		var tr: Array = b.trail
		tr.append(to)
		if tr.size() > (8 if b.wave else TRAIL_N):
			tr.pop_front()
		if dead or not Rect2(-200, -300, 2000, 1400).has_point(to):
			list.remove_at(i)
		i -= 1

## Punti della scia (uno per fotogramma): ~5 fotogrammi di volo, una cometa corta e sottile.
const TRAIL_N := 6

## Scia a cometa: un nastro che si assottiglia e sfuma verso la coda. Niente bagliore, niente somma di luce:
## si vede da tutto lo schermo ma non copre niente.
func _ribbon(pts: Array, head: Vector2, w0: float, c: Color, a0: float, dir: Vector2) -> void:
	# solo i punti dietro la testa (con l'interpolazione la testa può stare tra gli ultimi due)
	var p := []
	for q in pts:
		if ((q as Vector2) - head).dot(dir) < -0.5:
			p.append(q)
	p.append(head)
	var n := p.size()
	if n < 2 or (p[0] as Vector2).distance_to(head) < 3.0:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var cl := PackedColorArray()
	var cr := PackedColorArray()
	for k in n:
		var t := float(k) / (n - 1)
		var a: Vector2 = p[maxi(0, k - 1)]
		var b: Vector2 = p[mini(n - 1, k + 1)]
		var d := (b - a).normalized()
		if d == Vector2.ZERO:
			d = Vector2.RIGHT
		var nn := d.orthogonal()
		var w := w0 * maxf(0.12, pow(t, 0.7))
		left.append(p[k] + nn * w)
		right.append(p[k] - nn * w)
		var cc := Color(c.r, c.g, c.b, a0 * pow(t, 1.4))
		cl.append(cc); cr.append(cc)
	right.reverse(); cr.reverse()
	var poly := left + right
	var cols := cl + cr
	if Geometry2D.triangulate_polygon(poly).size() > 0:
		draw_polygon(poly, cols)

func _block_hit(col_obj: Object, dmg: float, p: Vector2, dir := Vector2.ZERO) -> void:
	if col_obj == null:
		return
	if col_obj.has_meta("box"):
		main.world.push_box(col_obj, dir * (160.0 + dmg * 5.0), p)
		return
	if col_obj.has_meta("block"):
		main.world.damage_block(col_obj.get_meta("block"), dmg, p)
	elif col_obj.has_meta("barrel"):
		main.world.damage_block(col_obj.get_meta("barrel"), dmg, p)

## Impatto contro il terreno: esplosioni, schegge, frammenti, fulmini, buchi neri.
func impact_wall(b: Dictionary, pos: Vector2, n: Vector2, col_obj: Object) -> void:
	G.fx_add.spark(pos, n, 9, b.col, 520.0, 0.9)
	G.fx_add.flash(pos, 26.0, Color(b.col.r, b.col.g, b.col.b, 0.8), 0.07)
	G.fx.smoke(pos + n * 6.0, 1)
	Sfx.play("wall_hit", -10.0)
	_block_hit(col_obj, b.dmg, pos, (b.vel as Vector2).normalized())
	if b.get("simple", false):
		return
	if b.get("nails", 0.0) > 0.0 and not b.shard and is_instance_valid(b.owner):
		main.gadgets.add_nail(b.owner, pos + n * 2.0, n, 22.0 + 8.0 * b.nails)
	_effects(b, pos + n * 4.0, n, null)
	if b.wall_split > 0:
		var refl: Vector2 = (b.vel as Vector2).bounce(n).normalized()
		for k in b.wall_split:
			shard(b, pos + n * 6.0, refl.rotated((k - 1) * 0.35) * 1100.0, b.dmg * 0.3)

func impact_player(b: Dictionary, p: Node, pos: Vector2, dir: Vector2) -> void:
	var o: Node = b.owner
	if is_instance_valid(o) and o != p and not b.shard and not b.get("simple", false) and not b.get("counted", false):
		o.st_hits += 1
		b.counted = true
	# chi è invulnerabile (appena rinato, round finito) non prende né veleno né gelo e non fa partire «quando colpisci»
	var shielded: bool = p.invuln > 0.0 or p.safe
	# Oliva in Fronte: preso nella parte alta del corpo = colpo in testa
	var kind := "crit" if b.crit else ""
	var dmg: float = b.dmg
	if b.get("head", 0.0) > 0.0 and pos.y < (p.center() as Vector2).y - 6.0:
		dmg *= 1.0 + b.head
		kind = "crit"
		G.fx_add.ring(pos, 4.0, 34.0, Color(1, 0.92, 0.3), 0.25, 4.0, 1.0)
		Sfx.play("crit", -2.0)
	p.hurt(dmg, dir, o, b.col, kind, b.knock)
	if shielded:
		G.fx_add.ring(p.center(), 10.0, 50.0, Color(1, 1, 1), 0.2, 3.0, 0.6)
		return
	if b.poison > 0.0:
		p.add_poison(b.poison, o)
	if b.slow > 0.0:
		p.slow_t = maxf(p.slow_t, b.slow)
	if is_instance_valid(o) and o.combos.has("valanga") and b.get("grow", 0.0) > 0.0 and b.age >= 0.8 and p.freeze_cd <= 0.0:
		p.freeze_t = 0.7
		p.freeze_cd = 3.0
		Sfx.play("freeze", -2.0)
	if is_instance_valid(o) and o.combos.has("zero") and p.poison_t > 0.0 and p.slow_t > 0.0 and p.freeze_cd <= 0.0:
		p.freeze_t = 0.7
		p.freeze_cd = 3.0
		Sfx.play("freeze", -2.0)
	main.on_hit(o, p)
	if b.get("simple", false):
		return
	_effects(b, pos, -dir, p)

## I colpi rimandati con la parata prendono anche gli effetti di chi para (Specchio + Esplosivo = rimandi bombe).
func add_payload(b: Dictionary, p: Node) -> void:
	var S: Dictionary = p.S
	b.explode = maxf(b.explode, S.explode); b.poison = maxf(b.poison, S.poison); b.slow = maxf(b.slow, S.slow)
	b.chain = maxf(b.chain, S.chain); b.frag = maxi(b.frag, int(S.frag)); b.well = b.well or S.well > 0.0
	b.gas = maxf(b.get("gas", 0.0), S.gas); b.fire = maxf(b.get("fire", 0.0), S.fire)
	b.wall_split = maxi(b.wall_split, int(S.wall_split))

## Gli effetti dei colpi di «p» in un punto, senza colpo (per le esplosioni delle carte): r = raggio dell'esplosione.
func payload_at(p: Node, pos: Vector2, r: float) -> void:
	var S: Dictionary = p.S
	var k := clampf(r / 120.0, 0.8, 1.6)
	if S.gas > 0.0:
		main.gadgets.add_gas(p, pos, k)
	if S.fire > 0.0:
		main.gadgets.add_fire(p, pos, k)
	if S.chain > 0.0:
		main.gadgets.chain(pos, p, S.chain, null, p.col)
	if S.well > 0.0:
		main.gadgets.add_well(p, pos)
	if S.frag > 0.0:
		var src := make(p, pos, Vector2.RIGHT, S.dmg)
		var nf := int(S.frag) + 3
		for i in nf:
			shard(src, pos, Vector2.from_angle(i * TAU / nf + randf() * 0.3) * 1000.0, S.dmg * 0.3)

## Effetti d'impatto. bounce = attivati da un rimbalzo (più piccoli, ma a ogni rimbalzo).
func _effects(b: Dictionary, pos: Vector2, n: Vector2, victim: Node, bounce := false) -> void:
	var o: Node = b.owner
	if not is_instance_valid(o):
		return
	# nube tossica e fuoco a ogni impatto (più piccoli per rimbalzi, pallini e schegge)
	var sk := 0.7 if (bounce or b.get("small", false) or b.shard) else 1.0
	if b.get("gas", 0.0) > 0.0:
		main.gadgets.add_gas(o, pos + n * 20.0, sk)
	if b.get("fire", 0.0) > 0.0:
		main.gadgets.add_fire(o, pos + n * 6.0, sk)
	if b.explode > 0.0:
		var k := 0.6 if bounce else 1.0
		if bounce and b.flipper:
			k = 1.2
		var rk := k * (0.7 if b.get("small", false) else 1.0)
		main.gadgets.explosion(pos, b.explode * rk, b.dmg * 0.6 * k, o, b.col, 0.25 if bounce else 0.4)
	if b.chain > 0.0:
		main.gadgets.chain(pos, o, b.chain * (2.0 if bounce and b.storm else (0.6 if bounce else 1.0)), victim, b.col)
	if bounce:
		if b.well and not b.shard:
			main.gadgets.add_well(o, pos + n * 10.0)
		if b.frag > 0 and not b.shard:
			var rb: Vector2 = (b.vel as Vector2).normalized()
			for k2 in b.frag:
				shard(b, pos + n * 6.0, rb.rotated((k2 - (b.frag - 1) * 0.5) * 0.5) * 1000.0, b.dmg * 0.25)
		return
	if b.frag > 0:
		var base: Vector2 = (b.vel as Vector2).normalized() if victim != null else (b.vel as Vector2).bounce(n).normalized()
		for k in b.frag:
			shard(b, pos + base * 30.0, base.rotated((k - (b.frag - 1) * 0.5) * 0.45) * 1200.0, b.dmg * 0.35)
	if b.chain > 0.0:
		main.gadgets.chain(pos, o, b.chain, victim, b.col)
	if b.well:
		main.gadgets.add_well(o, pos)

static func _seg_dist(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var f := Engine.get_physics_interpolation_fraction()
	for b in list:
		var pos: Vector2 = (b.prev as Vector2).lerp(b.pos, f)
		var c: Color = b.col
		var tr: Array = b.trail
		var R: float = b.r
		var big := 1.35 if b.perfect else 1.0
		var ghost_a := 0.55 if b.ghost else 1.0
		# colore della scia secondo l'effetto: si capisce subito che carta è
		var tc := c
		if b.poison > 0.0: tc = Color(0.45, 1.0, 0.3)
		elif b.slow > 0.0: tc = Color(0.6, 0.9, 1.0)
		elif b.explode > 0.0: tc = Color(1.0, 0.55, 0.15)
		elif b.homing > 0.0: tc = c.lerp(Color(0.8, 0.4, 1.0), 0.5)
		# scia a cometa nel colore del giocatore (o dell'effetto): sottile, affusolata, sfuma in coda
		_ribbon(tr, pos, maxf(2.2, R * 0.8) * big, tc.lightened(0.15), 0.85 * ghost_a, (b.vel as Vector2).normalized())
		if b.boomer > 0 or b.returning:
			var a: float = b.age * 25.0
			for k in 2:
				var d := Vector2.from_angle(a + k * PI / 2) * R * 1.6
				draw_line(pos - d, pos + d, Color(c.r, c.g, c.b, 0.95), 4.0, true)
		else:
			# testa del colpo: bordo scuro sottile (si stacca da ogni sfondo), corpo del colore, nucleo bianco
			draw_circle(pos, maxf(3.5, R) * big + 1.2, Color(0, 0, 0, 0.55 * ghost_a))
			draw_circle(pos, maxf(3.5, R) * big, Color(c.r, c.g, c.b, ghost_a))
		draw_circle(pos, maxf(3.5, R) * 0.55 * big, Color(1, 1, 1, ghost_a))
		if b.explode > 0.0:
			draw_arc(pos, R * 1.8 + sin(b.age * 30.0) * 2.0, 0, TAU, 16, Color(1.0, 0.6, 0.2, 0.8), 2.0, true)
		if b.slow > 0.0:
			for k in 4:
				var d2 := Vector2.from_angle(k * PI / 2 + b.age * 4.0) * R * 1.7
				draw_line(pos, pos + d2, Color(0.8, 0.95, 1.0, 0.9), 2.0, true)
		if b.poison > 0.0:
			draw_circle(pos + Vector2(0, R * 1.4), R * 0.45, Color(0.4, 1.0, 0.3, 0.9))
		if b.chain > 0.0 and int(b.age * 30.0) % 3 == 0:
			draw_line(pos + Vector2(-R * 2, -R), pos + Vector2(R * 2, R), Color(0.8, 0.95, 1.0, 0.9), 1.5, true)
		if b.perfect:
			draw_arc(pos, 20.0, 0, TAU, 20, Color(1, 1, 1, 0.6), 2.0, true)
		if b.crit:
			draw_arc(pos, R * 2.2, 0, TAU, 16, Color(1, 0.95, 0.4, 0.8), 2.0, true)
