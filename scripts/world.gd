extends Node2D
## Mondo in gioco: costruisce il terreno della mappa (pezzi solidi, piattaforme attraversabili dal basso,
## blocchi distruttibili, barili), fa funzionare gli elementi interattivi, la "fine del mondo" e disegna
## tutto con lo stile del mondo.

const Maps := preload("res://scripts/maps.gd")
const SIZE := Vector2(1600, 900)
const L_SOLID := 1
const L_PLAT := 4

var main: Node
var data: Dictionary = {}
var world := -1
var pal: Dictionary = {}
var pieces: Array = []     # pezzi solidi {body, poly, rect, kind, alive, fall, ...}
var plats: Array = []      # {body, rect, kind:"plat"/"mover"/"crumble", ...}
var blocks: Array = []     # {body, rect, hp, max, alive}
var barrels: Array = []    # {body, pos, hp, alive}
var feats: Array = []
var rocks: Array = []      # stalattiti e detriti che cadono
var t := 0.0
var end_t := 35.0
var end_on := false
var end_k := 0.0
var water_y := 99999.0
var lava_y := 99999.0
var gas_c := Vector2(800, 450)
var gas_r := 2000.0
var bl := 0.0
var br := 1600.0
var collapse_t := 0.0
var grav_mul := 1.0
var wind_dir := 0.0
var wind_warn := 0.0
var sudden := false
var rng := RandomNumberGenerator.new()
var back: Node2D            # elementi animati dietro ai personaggi
var front: Node2D           # acqua, lava, nebbia, tormenta davanti
var dirty := true

const PALS := {
	-1: {"fill": Color(0.30, 0.30, 0.34), "top": Color(0.62, 0.62, 0.68), "dark": Color(0.08, 0.08, 0.1), "plat": Color(0.36, 0.36, 0.42), "accent": Color(1, 0.85, 0.3)},
	0: {"fill": Color(0.17, 0.13, 0.13), "top": Color(1.0, 0.55, 0.18), "dark": Color(0.05, 0.03, 0.03), "plat": Color(0.26, 0.22, 0.22), "accent": Color(1.0, 0.62, 0.15), "hot": Color(1.0, 0.45, 0.1)},
	1: {"fill": Color(0.45, 0.66, 0.84), "top": Color(0.95, 0.98, 1.0), "dark": Color(0.1, 0.2, 0.34), "plat": Color(0.62, 0.84, 0.97), "accent": Color(0.55, 0.95, 1.0)},
	2: {"fill": Color(0.1, 0.07, 0.15), "top": Color(0.35, 1.0, 0.55), "dark": Color(0.03, 0.01, 0.05), "plat": Color(0.16, 0.1, 0.22), "accent": Color(1.0, 0.3, 0.85)},
	3: {"fill": Color(0.25, 0.28, 0.35), "top": Color(0.35, 0.95, 1.0), "dark": Color(0.06, 0.07, 0.1), "plat": Color(0.3, 0.85, 1.0), "accent": Color(1.0, 0.7, 0.2)},
	4: {"fill": Color(0.17, 0.25, 0.28), "top": Color(0.3, 0.8, 0.6), "dark": Color(0.03, 0.07, 0.09), "plat": Color(0.34, 0.27, 0.2), "accent": Color(0.4, 1.0, 0.9)},
}

func _ready() -> void:
	z_index = -5
	back = Node2D.new()
	back.z_index = 1
	add_child(back)
	back.draw.connect(_draw_back)
	front = Node2D.new()
	front.z_as_relative = false
	front.z_index = 5
	add_child(front)
	front.draw.connect(_draw_front)

# =================================================================== costruzione

func clear_world() -> void:
	for a in [pieces, plats, blocks, barrels]:
		for o in a:
			if is_instance_valid(o.body):
				o.body.queue_free()
		a.clear()
	feats.clear()
	rocks.clear()

func build(m: Dictionary) -> void:
	clear_world()
	data = m
	world = m.world
	pal = PALS[world]
	rng.seed = hash(m.name) + randi()
	t = 0.0; end_on = false; end_k = 0.0; sudden = false
	water_y = 99999.0; lava_y = SIZE.y + 80.0; gas_r = 2400.0; bl = 0.0; br = SIZE.x
	collapse_t = 0.0; grav_mul = 1.0; wind_dir = 0.0; wind_warn = 0.0
	for s in m.solids:
		var o := {"poly": s.poly, "rect": s.rect, "kind": s.kind, "alive": true, "fall": -1.0, "off": Vector2.ZERO, "rot": 0.0}
		o.body = _body(L_SOLID, s.poly, false)
		pieces.append(o)
	for r in m.plats:
		plats.append({"rect": r, "kind": "plat", "body": _plat_body(r), "alive": true, "fall": -1.0, "off": Vector2.ZERO, "rot": 0.0})
	for r in m.blocks:
		var o := {"rect": r, "hp": 60.0, "max": 60.0, "alive": true, "hit": 0.0}
		o.body = _body(L_SOLID, Maps.rect_poly(r), false)
		o.body.set_meta("block", o)
		blocks.append(o)
	for p in m.barrels:
		var r := Rect2(p - Vector2(22, 28), Vector2(44, 56))
		var o := {"pos": p, "rect": r, "hp": 20.0, "alive": true, "hit": 0.0}
		o.body = _body(L_SOLID, Maps.rect_poly(r), false)
		o.body.set_meta("barrel", o)
		barrels.append(o)
	for f0 in m.feats:
		var f: Dictionary = f0.duplicate(true)
		match f.k:
			"mover":
				f.base = f.rect.position
				f.cur = f.rect.position
				f.vel = Vector2.ZERO
				f.body = _plat_body(Rect2(Vector2.ZERO, f.rect.size))
				f.body.position = f.cur
				plats.append({"rect": f.rect, "kind": "mover", "body": f.body, "alive": true, "feat": f, "fall": -1.0, "off": Vector2.ZERO, "rot": 0.0})
			"crumble":
				f.state = "ok"; f.tt = 0.0
				f.body = _plat_body(f.rect)
				plats.append({"rect": f.rect, "kind": "crumble", "body": f.body, "alive": true, "feat": f, "fall": -1.0, "off": Vector2.ZERO, "rot": 0.0})
			"icicle":
				f.state = "hang"; f.tt = 3.0 + f.ph; f.y = f.pos.y
			"water":
				water_y = f.level
			"debris":
				f.tt = 2.0
			"pad":
				f.squash = 0.0
		feats.append(f)
	if m.pit.has("kind") and m.pit.kind == "water":
		water_y = minf(water_y, m.pit.rect.position.y) if water_y < 99999.0 else 99999.0
	# fine del mondo: preparazione
	if world == 2:
		var cands := []
		for r in m.plats:
			cands.append(r.get_center() + Vector2(0, -40))
		cands.append(Vector2(800, 700))
		gas_c = cands[rng.randi() % cands.size()]
		gas_c.x = lerpf(gas_c.x, 800.0, 0.5)
	dirty = true
	queue_redraw()

func _body(layer: int, poly: PackedVector2Array, one_way: bool) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	var c := CollisionPolygon2D.new()
	c.polygon = poly
	c.one_way_collision = one_way
	b.add_child(c)
	add_child(b)
	return b

func _plat_body(r: Rect2) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = L_PLAT
	b.collision_mask = 0
	var c := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	c.shape = sh
	c.position = r.size * 0.5
	c.one_way_collision = true
	c.one_way_collision_margin = 6.0
	b.add_child(c)
	b.position = r.position
	add_child(b)
	return b

func _set_body_on(b: StaticBody2D, on: bool) -> void:
	b.collision_layer = 0 if not on else (L_PLAT if b.get_child(0) is CollisionShape2D else L_SOLID)

# =================================================================== domande dei personaggi e dei colpi

func world_def() -> Dictionary:
	return Maps.WORLDS[world] if world >= 0 else {"name": "Poligono", "end": "", "end_desc": ""}

## Ambiente nel punto del personaggio.
func env_for(p: Node, on_floor: bool) -> Dictionary:
	var c: Vector2 = p.center()
	var feet: Vector2 = p.global_position + Vector2(0, 33)
	var e := {"grav": grav_mul, "water": false, "under": false, "ice": false, "carry": Vector2.ZERO, "push": Vector2.ZERO, "vine": false}
	for f in feats:
		match f.k:
			"ice":
				e.ice = on_floor
			"conveyor":
				if on_floor and (f.rect as Rect2).grow(6).has_point(feet):
					e.carry.x += f.speed
			"lowg":
				if (f.rect as Rect2).has_point(c):
					e.grav *= 0.38
			"current":
				if (f.rect as Rect2).has_point(c):
					e.push += f.dir * 1500.0
			"bubbles":
				if (f.rect as Rect2).has_point(c):
					e.push.y -= 4200.0
					e.lift = true
			"vine":
				if absf(c.x - f.x) < 24.0 and c.y > f.top and c.y < f.bottom:
					e.vine = true
			"wind":
				if wind_dir != 0.0:
					e.push.x += wind_dir * (700.0 if on_floor else 1500.0)
	for pl in plats:
		if pl.kind == "mover" and on_floor and pl.alive:
			var r := Rect2(pl.feat.cur, pl.rect.size)
			if feet.x > r.position.x - 4 and feet.x < r.end.x + 4 and absf(feet.y - r.position.y) < 10.0:
				e.carry += pl.feat.vel
	if c.y + 10.0 > water_y or _in_pit_water(c):
		e.water = true
	if c.y - 30.0 > water_y:
		e.under = true
	return e

func _in_pit_water(c: Vector2) -> bool:
	if data.get("pit", {}).get("kind", "") != "water":
		return false
	return (data.pit.rect as Rect2).has_point(c)

func in_water(pos: Vector2) -> bool:
	return pos.y > water_y or _in_pit_water(pos)

## Forza su un proiettile.
func bullet_force(pos: Vector2) -> Vector2:
	var f := Vector2.ZERO
	for ft in feats:
		match ft.k:
			"current":
				if (ft.rect as Rect2).has_point(pos): f += ft.dir * 700.0
			"wind":
				f.x += wind_dir * 520.0
	return f

func bullet_grav(pos: Vector2) -> float:
	var g := grav_mul
	for ft in feats:
		if ft.k == "lowg" and (ft.rect as Rect2).has_point(pos):
			g *= 0.15
	return g

## Portali: restituisce il punto di uscita (o INF).
func portal_exit(pos: Vector2, rad: float) -> Vector2:
	for f in feats:
		if f.k != "portal":
			continue
		if pos.distance_to(f.a) < 40.0 + rad:
			return f.b + (pos - f.a)
		if pos.distance_to(f.b) < 40.0 + rad:
			return f.a + (pos - f.b)
	return Vector2.INF

## Un punto solido per i colpi oltre al terreno: presse abbassate, stalattiti.
func bullet_blocker(pos: Vector2) -> String:
	for f in feats:
		if f.k == "crusher" and _crusher_rect(f).has_point(pos):
			return "crusher"
		if f.k == "icicle" and f.state in ["hang", "shake"] and pos.distance_to(f.pos + Vector2(0, 34)) < 24.0:
			f.state = "fall"; f.vy = 0.0
			return "icicle"
	if lava_y < SIZE.y and pos.y > lava_y + 6.0:
		return "lava"
	var pk: String = data.get("pit", {}).get("kind", "")
	if pk in ["lava", "acid"] and (data.pit.rect as Rect2).has_point(pos):
		return pk
	return ""

func damage_block(o: Dictionary, dmg: float, from: Vector2) -> void:
	if not o.alive:
		return
	o.hp -= dmg
	o.hit = 1.0
	if o.has("pos"):
		if o.hp <= 0.0:
			o.alive = false
			o.body.queue_free()
			dirty = true; queue_redraw()
			main.gadgets.explosion(o.pos + Vector2(0, -10), 150.0, 42.0, null, pal.accent, 1.0)
		return
	if o.hp <= 0.0:
		o.alive = false
		o.body.queue_free()
		dirty = true; queue_redraw()
		var r: Rect2 = o.rect
		Sfx.play("break", -3.0)
		for k in 9:
			var poly := PackedVector2Array()
			var sz := randf_range(8, 16)
			for a in 5:
				poly.append(Vector2.from_angle(a * TAU / 5.0 + randf() * 0.5) * sz * randf_range(0.6, 1.0))
			var p := r.position + Vector2(randf() * r.size.x, randf() * r.size.y)
			G.fx.chunk(poly, p, (p - from).normalized() * randf_range(250, 600) + Vector2(0, -350), randf_range(-12, 12), _block_col(), 2.2)
		G.fx.smoke(r.get_center(), 5)
		G.cam.kick(Vector2.ZERO, 0.2)
	else:
		Sfx.play("wall_hit", -8.0, 0.8)

func damage_area(pos: Vector2, rad: float, dmg: float) -> void:
	for o in blocks:
		if o.alive and (o.rect as Rect2).grow(rad * 0.6).has_point(pos):
			damage_block(o, dmg * 2.0, pos)
	for o in barrels:
		if o.alive and (o.rect as Rect2).grow(rad * 0.5).has_point(pos):
			damage_block(o, 99.0, pos)

func _block_col() -> Color:
	match world:
		0: return Color(0.45, 0.32, 0.2)
		1: return Color(0.75, 0.92, 1.0)
		2: return Color(0.9, 0.3, 0.85)
		3: return Color(0.55, 0.9, 1.0)
		4: return Color(0.4, 0.45, 0.42)
	return Color(0.5, 0.5, 0.55)

func _crusher_rect(f: Dictionary) -> Rect2:
	var y_end: float = f.get("y", f.top + 40.0)
	return Rect2(f.x - f.w / 2.0, f.top, f.w, y_end - f.top)

# =================================================================== simulazione

func step(dt: float, round_live: bool) -> void:
	if dt <= 0.0:
		return
	t += dt
	_step_feats(dt)
	_step_rocks(dt)
	for o in blocks:
		o.hit = maxf(0.0, o.hit - dt * 6.0)
	if round_live and world >= 0 and main.end_enabled:
		if t >= end_t and not end_on:
			end_on = true
			main.on_end_of_world()
		if end_on:
			end_k += dt
			_step_end(dt)
		if t >= end_t + 45.0 and not sudden:
			sudden = true
			main.banner("MORTE IMPROVVISA", Color(1, 0.3, 0.3), 2.0)
	_hazards(dt)
	for pc in pieces:
		if pc.fall >= 0.0:
			pc.fall += dt
	for pl in plats:
		if pl.fall >= 0.0:
			pl.fall += dt
	back.queue_redraw()
	front.queue_redraw()
	if dirty:
		queue_redraw()
		dirty = false

func _step_feats(dt: float) -> void:
	for f in feats:
		match f.k:
			"mover":
				var np: Vector2 = f.base + f.off * sin(t * TAU / f.period)
				f.vel = (np - f.cur) / dt
				f.cur = np
				f.body.position = np
			"crusher":
				var c: float = fmod(t + f.ph, 5.0)
				var down: float = f.bottom
				var up: float = f.top + 40.0
				if c < 3.2: f.y = move_toward(f.get("y", up), up, 700.0 * dt); f.st = "up"
				elif c < 4.0: f.y = up + sin(t * 60.0) * 3.0; f.st = "warn"
				elif c < 4.12: f.y = lerpf(up, down, (c - 4.0) / 0.12); f.st = "slam"
				elif c < 4.6:
					if f.st == "slam":
						Sfx.play("slam", -2.0)
						G.cam.kick(Vector2.DOWN, 0.3)
						G.fx.dust(Vector2(f.x, down), 10, 0.0)
						G.fx.dust(Vector2(f.x - 50, down), 4, -300.0)
						G.fx.dust(Vector2(f.x + 50, down), 4, 300.0)
					f.y = down; f.st = "down"
				else: f.y = lerpf(down, up, (c - 4.6) / 0.4); f.st = "rise"
			"vent":
				var c2: float = fmod(t + f.ph, 4.5)
				var prev: String = f.get("st", "")
				f.st = "idle" if c2 < 2.7 else ("warn" if c2 < 3.4 else "fire")
				if f.st == "fire" and prev != "fire":
					Sfx.play("vent", -3.0)
					f.hit = {}
				if f.st == "warn" and randf() < 0.4:
					G.fx_add.spark(f.pos, Vector2.UP, 1, pal.accent, 300.0, 0.4)
				if f.st == "fire":
					if randf() < 0.9:
						G.fx_add.spark(f.pos + Vector2(randf_range(-20, 20), 0), Vector2.UP, 2, Color(1.0, 0.6, 0.2), 1100.0, 0.18)
					if randf() < 0.3:
						G.fx.smoke(f.pos + Vector2(0, -f.h * randf()), 1)
			"icicle":
				_step_icicle(f, dt)
			"wind":
				var c3: float = fmod(t, f.period)
				var cyc := int(t / f.period)
				var dir := 1.0 if cyc % 2 == 0 else -1.0
				var was := wind_dir
				wind_warn = dir if c3 > f.period - 1.2 else 0.0
				wind_dir = dir if c3 < 2.4 and t > 2.0 else 0.0
				if wind_dir != 0.0 and was == 0.0:
					Sfx.play("wind", -4.0)
			"crumble":
				if f.state == "shaking":
					f.tt -= dt
					if f.tt <= 0.0:
						f.state = "broken"; f.tt = 4.0
						_set_body_on(f.body, false)
						Sfx.play("break", -4.0, 1.3)
						var r: Rect2 = f.rect
						for k in 7:
							var poly := PackedVector2Array([Vector2(-8, -4), Vector2(8, -3), Vector2(2, 6)])
							G.fx.chunk(poly, r.position + Vector2(randf() * r.size.x, 8), Vector2(randf_range(-150, 150), randf_range(-200, 50)), randf_range(-10, 10), pal.plat, 1.6)
				elif f.state == "broken":
					f.tt -= dt
					if f.tt <= 0.0:
						var free := true
						for p in main.players:
							if p.alive and (f.rect as Rect2).grow(40).has_point(p.center()):
								free = false
						if free:
							f.state = "ok"
							_set_body_on(f.body, true)
							G.fx_add.ring(f.rect.get_center(), 10.0, 80.0, pal.accent, 0.3, 3.0, 0.6)
			"debris":
				f.tt -= dt
				if f.tt <= 0.0:
					f.tt = f.period * randf_range(0.7, 1.2)
					var x := randf_range(120, 1480)
					var alive_p: Array = main.players.filter(func(p): return p.alive)
					if not alive_p.is_empty() and randf() < 0.6:
						x = clampf(alive_p[randi() % alive_p.size()].global_position.x + randf_range(-120, 120), 80, 1520)
					rocks.append({"pos": Vector2(x, 44), "vy": 0.0, "warn": 0.8, "r": randf_range(16, 24), "rot": randf() * TAU, "kind": "rock"})
			"pad":
				f.squash = maxf(0.0, f.squash - dt * 4.0)

func _step_icicle(f: Dictionary, dt: float) -> void:
	match f.state:
		"hang":
			f.tt -= dt
			if f.tt <= 0.0:
				f.state = "shake"; f.tt = 0.8
				Sfx.play("crack", -6.0)
		"shake":
			f.tt -= dt
			if f.tt <= 0.0:
				f.state = "fall"; f.vy = 0.0
		"fall":
			rocks.append({"pos": f.pos + Vector2(0, 30), "vy": 0.0, "warn": 0.0, "r": 16.0, "rot": 0.0, "kind": "icicle"})
			f.state = "gone"; f.tt = 5.0
		"gone":
			f.tt -= dt
			if f.tt <= 0.0:
				f.state = "hang"; f.tt = randf_range(4.0, 7.0)

func _step_rocks(dt: float) -> void:
	var i := rocks.size() - 1
	while i >= 0:
		var r: Dictionary = rocks[i]
		if r.warn > 0.0:
			r.warn -= dt
			i -= 1
			continue
		r.vy = minf(r.vy + 2600.0 * dt, 1700.0)
		var np: Vector2 = r.pos + Vector2(0, r.vy * dt)
		r.rot += dt * 3.0
		var dead := false
		for p in main.players:
			if p.alive and p.center().distance_to(np) < r.r + 26.0:
				p.hurt(24.0, Vector2(0, 1), null, Color(0.8, 0.9, 1.0) if r.kind == "icicle" else Color(0.7, 0.65, 0.55))
				dead = true
		if not dead:
			var q := PhysicsRayQueryParameters2D.create(r.pos, np + Vector2(0, r.r), L_SOLID | L_PLAT)
			var hit := G.space.intersect_ray(q)
			if hit or np.y > SIZE.y + 50:
				dead = true
				if hit:
					np = hit.position
		if dead:
			Sfx.play("break", -6.0, 1.4 if r.kind == "icicle" else 0.8)
			var c := Color(0.8, 0.95, 1.0) if r.kind == "icicle" else Color(0.45, 0.5, 0.48)
			for k in 6:
				G.fx.chunk(PackedVector2Array([Vector2(-6, -4), Vector2(6, -2), Vector2(0, 6)]), np, Vector2(randf_range(-300, 300), randf_range(-400, -100)), randf_range(-12, 12), c, 1.4)
			rocks.remove_at(i)
		else:
			r.pos = np
		i -= 1

func _step_end(dt: float) -> void:
	var k := clampf(end_k / 28.0, 0.0, 1.0)
	match world:
		0:
			lava_y = maxf(270.0, SIZE.y + 80.0 - end_k * 24.0)
			if randf() < 0.3:
				G.fx_add.spark(Vector2(randf_range(40, 1560), lava_y), Vector2.UP, 1, Color(1, 0.6, 0.2), 500.0, 0.5)
		1:
			bl = lerpf(0.0, 600.0, k)
			br = lerpf(SIZE.x, 1000.0, k)
		2:
			gas_r = lerpf(1150.0, 150.0, clampf(end_k / 30.0, 0.0, 1.0))
		3:
			grav_mul = 0.75
			collapse_t -= dt
			if collapse_t <= 0.0:
				collapse_t = 2.6
				_collapse_one()
		4:
			var start := minf(water_y, SIZE.y + 40.0)
			water_y = maxf(240.0, start - 21.0 * dt) if water_y < 99999.0 else SIZE.y + 40.0

func _collapse_one() -> void:
	var cands := []
	for pc in pieces:
		if pc.alive and pc.fall < 0.0 and pc.kind in ["floor", "solid", "hill"] and pc.get("warn", 0.0) <= 0.0:
			cands.append(pc)
	for pl in plats:
		if pl.alive and pl.fall < 0.0 and pl.kind == "plat":
			cands.append(pl)
	if cands.is_empty():
		return
	var o: Dictionary = cands[rng.randi() % cands.size()]
	o.warn = 1.3
	var tw := create_tween()
	tw.tween_interval(1.3)
	tw.tween_callback(func():
		o.fall = 0.0
		o.alive = false
		_set_body_on(o.body, false)
		Sfx.play("break", -2.0, 0.6)
		G.cam.kick(Vector2.DOWN, 0.25)
		dirty = true)

func _hazards(dt: float) -> void:
	var pk: String = data.get("pit", {}).get("kind", "")
	for p in main.players:
		if not p.alive:
			continue
		p.env_cd -= dt
		var c: Vector2 = p.center()
		var feet: Vector2 = p.global_position + Vector2(0, 33)
		# caduta nel vuoto
		if c.y > SIZE.y + 60.0:
			p.die(Vector2.DOWN, null)
			continue
		if pk in ["lava", "acid", "spikes"] and (data.pit.rect as Rect2).has_point(feet + Vector2(0, 4)):
			_env_hit(p, 30.0, Vector2(0, -1), _pit_col(pk), true)
		if lava_y < SIZE.y and feet.y > lava_y + 8.0:
			_env_hit(p, 32.0, Vector2(0, -1), Color(1, 0.5, 0.15), true)
		for f in feats:
			match f.k:
				"crusher":
					if f.st in ["slam", "down"] and _crusher_rect(f).grow(4).has_point(c):
						var side := signf(c.x - f.x) if absf(c.x - f.x) > 1 else 1.0
						if p.env_cd <= 0.0:
							p.hurt(45.0, Vector2(side, 0), null, pal.accent)
							p.env_cd = 0.6
						p.velocity = Vector2(side * 900.0, -300.0)
						p.global_position.x = f.x + side * (f.w / 2.0 + 26.0)
				"vent":
					if f.st == "fire" and Rect2(f.pos.x - 36, f.pos.y - f.h, 72, f.h).has_point(c):
						if not f.hit.has(p.idx):
							f.hit[p.idx] = true
							p.hurt(22.0, Vector2.UP, null, Color(1, 0.6, 0.2))
						p.velocity.y = minf(p.velocity.y, -1250.0)
				"laser":
					if f.get("on", false) and Rect2(f.a.x - 20, f.a.y, 40, f.b.y - f.a.y).has_point(c):
						_env_hit(p, 28.0, Vector2(signf(c.x - f.a.x), -0.3), Color(1, 0.25, 0.3), false)
						p.velocity.x = signf(c.x - f.a.x + 0.01) * 700.0
				"portal":
					if p.portal_cd <= 0.0:
						var ex := portal_exit(c, 0.0)
						if ex != Vector2.INF:
							G.fx_add.ring(c, 10.0, 70.0, f.c, 0.3, 4.0, 0.9)
							p.global_position = ex - (c - p.global_position)
							p.reset_physics_interpolation()
							p.portal_cd = 0.4
							Sfx.play("portal", -3.0)
							G.fx_add.ring(ex, 10.0, 70.0, f.c, 0.3, 4.0, 0.9)
				"pad":
					if p.is_on_floor() and absf(feet.x - f.pos.x) < 44.0 and absf(feet.y - f.pos.y) < 14.0 and p.velocity.y >= -10.0:
						p.velocity.y = -f.power
						p.air_jumps = int(p.S.air_jumps)
						p.sq = Vector2(0.6, 1.5)
						f.squash = 1.0
						Sfx.play("boing", -2.0)
						G.fx_add.ring(f.pos, 10.0, 70.0, pal.accent, 0.3, 4.0, 0.8)
				"crumble":
					if f.state == "ok" and p.is_on_floor() and feet.x > f.rect.position.x - 6 and feet.x < f.rect.end.x + 6 and absf(feet.y - f.rect.position.y) < 10.0:
						f.state = "shaking"; f.tt = 0.55
						Sfx.play("crack", -5.0)
		# fine del mondo
		if end_on:
			match world:
				1:
					if c.x < bl or c.x > br:
						_env_hit(p, 10.0, Vector2(signf(800.0 - c.x), 0), Color(0.85, 0.95, 1.0), false, 0.35)
						p.slow_t = maxf(p.slow_t, 0.3)
				2:
					if c.distance_to(gas_c) > gas_r:
						_env_hit(p, 9.0, (gas_c - c).normalized(), Color(0.5, 1.0, 0.4), false, 0.35)
		if sudden:
			if p.env_cd2 <= 0.0:
				p.env_cd2 = 0.5
				p.hurt(6.0, Vector2.ZERO, null, Color(1, 0.3, 0.3))
			p.env_cd2 -= dt
		# respiro sott'acqua
		if c.y - 30.0 > water_y:
			p.breath -= dt
			if p.breath <= 0.0:
				_env_hit(p, 9.0, Vector2.UP, Color(0.4, 0.8, 1.0), false, 0.45)
		else:
			p.breath = minf(3.0, p.breath + dt * 2.0)
	# laser: accensione
	for f in feats:
		if f.k == "laser":
			var c4: float = fmod(t + f.ph, 5.0)
			var was: bool = f.get("on", false)
			f.warn = c4 > 2.6 and c4 < 3.3
			f.on = c4 >= 3.3
			if f.on and not was:
				Sfx.play("laser", -6.0, 0.7)

func _env_hit(p: Node, dmg: float, dir: Vector2, col: Color, bounce: bool, cd := 0.6) -> void:
	if p.env_cd > 0.0:
		return
	p.env_cd = cd
	p.hurt(dmg, dir, null, col)
	if bounce:
		p.velocity.y = -1500.0
		p.air_jumps = int(p.S.air_jumps)
		Sfx.play("sizzle", -4.0)

func _pit_col(k: String) -> Color:
	match k:
		"lava": return Color(1, 0.5, 0.15)
		"acid": return Color(0.5, 1, 0.3)
	return Color(0.8, 0.95, 1.0)

## Il punto più alto e sicuro (per la CPU durante la fine del mondo).
func safe_point() -> Vector2:
	match world:
		0, 4:
			var best := Vector2(800, 300)
			var by := 99999.0
			for pl in plats:
				if pl.alive and pl.kind != "crumble":
					var top: float = pl.rect.position.y if pl.kind != "mover" else pl.feat.cur.y
					if top < by:
						by = top; best = Vector2(pl.rect.get_center().x if pl.kind != "mover" else pl.feat.cur.x + pl.rect.size.x / 2, top - 40)
			return best
		1:
			return Vector2(800, 700)
		2:
			return gas_c
	return Vector2(800, 600)

func danger_at(p: Vector2) -> bool:
	if p.y > lava_y - 60.0:
		return true
	if end_on and world == 1 and (p.x < bl + 60 or p.x > br - 60):
		return true
	if end_on and world == 2 and p.distance_to(gas_c) > gas_r - 60:
		return true
	var pk: String = data.get("pit", {}).get("kind", "")
	if pk in ["lava", "acid", "spikes", "void"]:
		var r: Rect2 = data.pit.rect
		if p.x > r.position.x and p.x < r.end.x and p.y > 700:
			return true
	return false

# =================================================================== disegno (terreno: si ridisegna solo quando cambia)

func _draw() -> void:
	if data.is_empty():
		return
	for o in pieces:
		if o.fall < 0.0:
			_draw_piece(o.poly, o.rect, o.kind)
	for o in blocks:
		if o.alive:
			_draw_block(o.rect)
	for o in plats:
		if o.kind == "plat" and o.fall < 0.0:
			_draw_plat(o.rect, 1.0)

func _grad_poly(poly: PackedVector2Array, top_c: Color, bot_c: Color, y0: float, y1: float) -> void:
	var cols := PackedColorArray()
	for p in poly:
		cols.append(top_c.lerp(bot_c, clampf((p.y - y0) / maxf(1.0, y1 - y0), 0.0, 1.0)))
	draw_polygon(poly, cols)

func _edges(poly: PackedVector2Array) -> Array:
	var out := []
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n := (b - a).orthogonal().normalized()
		out.append([a, b, n])
	return out

func _draw_piece(poly: PackedVector2Array, r: Rect2, kind: String) -> void:
	var fill: Color = pal.fill
	var dark: Color = pal.dark
	var top: Color = pal.top
	var is_wall := kind == "wall"
	# ombra
	var sh := PackedVector2Array()
	for p in poly: sh.append(p + Vector2(8, 12))
	if not is_wall:
		_safe_poly(self, sh, Color(0, 0, 0, 0.28))
	var y0 := r.position.y
	var y1 := minf(r.end.y, y0 + 300.0)
	match world:
		0:  # ferro scuro rivettato, bordo rovente
			_grad_poly(poly, fill.lightened(0.12), fill.darkened(0.45), y0, y1)
			if not is_wall:
				_plate_lines(r, Color(0, 0, 0, 0.35), 64.0)
				_rivets(r, Color(0.35, 0.3, 0.3), 9.0)
		1:  # ghiaccio con crepe e neve sopra
			_grad_poly(poly, fill.lightened(0.15), fill.darkened(0.35), y0, y1)
			_cracks(r, Color(1, 1, 1, 0.22))
		2:  # terra viola scura, venature al neon
			_grad_poly(poly, fill.lightened(0.08), fill.darkened(0.5), y0, y1)
			_veins(r, Color(0.9, 0.3, 0.85, 0.35))
		3:  # pannelli metallici con luci
			_grad_poly(poly, fill.lightened(0.1), fill.darkened(0.35), y0, y1)
			if not is_wall:
				_plate_lines(r, Color(0, 0, 0, 0.3), 80.0)
				_panel_lights(r)
		4:  # pietra a mattoni con alghe
			_grad_poly(poly, fill.lightened(0.08), fill.darkened(0.45), y0, y1)
			_bricks(r, Color(0, 0, 0, 0.28))
		_:
			_safe_poly(self, poly, fill)
	# bordi: in alto chiaro (si capisce dove si appoggia), il resto scuro
	for e in _edges(poly):
		var up: bool = e[2].y < -0.5
		if up:
			_top_edge(e[0], e[1], is_wall)
		else:
			draw_line(e[0], e[1], dark, 3.0, true)
	if world == 0 and not is_wall:
		# strisce di pericolo sul bordo dei pavimenti
		if kind == "floor" and r.size.y >= 50:
			_hazard_stripes(Rect2(r.position + Vector2(0, 10), Vector2(r.size.x, 8)))
	if world == 2 and not is_wall:
		_mushrooms(r)
	if world == 1 and not is_wall and r.size.x > 60:
		_hanging_icicles(r)

func _top_edge(a: Vector2, b: Vector2, wall: bool) -> void:
	var top: Color = pal.top
	match world:
		0:
			draw_line(a, b, Color(0.1, 0.06, 0.05), 6.0, true)
			draw_line(a + Vector2(0, 1), b + Vector2(0, 1), top, 3.0, true)
		1:
			# cappello di neve a bolle
			var l := a.distance_to(b)
			var n := maxi(2, int(l / 26.0))
			var pts := PackedVector2Array()
			pts.append(a + Vector2(0, 6))
			for i in n + 1:
				var p := a.lerp(b, float(i) / n)
				pts.append(p + Vector2(0, -5.0 - absf(sin(i * 1.7 + a.x)) * 5.0))
			pts.append(b + Vector2(0, 6))
			_safe_poly(self, pts, Color(0.96, 0.99, 1.0))
			draw_polyline(pts, Color(0.75, 0.88, 1.0), 2.0, true)
		2:
			draw_line(a, b, Color(0.02, 0.0, 0.04), 6.0, true)
			draw_line(a + Vector2(0, -1), b + Vector2(0, -1), top, 3.0, true)
			# muschio luminoso a ciuffi
			var l2 := a.distance_to(b)
			for i in int(l2 / 22.0):
				var p := a.lerp(b, (i + 0.5) / maxf(1.0, l2 / 22.0))
				draw_circle(p + Vector2(0, -2), 4.0 + fmod(p.x * 0.37, 3.0), Color(0.3, 0.95, 0.55, 0.9))
		3:
			draw_line(a, b, Color(0.04, 0.05, 0.08), 6.0, true)
			draw_line(a + Vector2(0, 1), b + Vector2(0, 1), Color(0.7, 0.75, 0.85), 2.0, true)
			draw_line(a + Vector2(0, 5), b + Vector2(0, 5), top, 2.0, true)
		4:
			draw_line(a, b, Color(0.02, 0.05, 0.05), 6.0, true)
			var l3 := a.distance_to(b)
			var pts2 := PackedVector2Array()
			var n2 := maxi(2, int(l3 / 18.0))
			for i in n2 + 1:
				var p := a.lerp(b, float(i) / n2)
				pts2.append(p + Vector2(0, -2.0 + absf(sin(i * 2.3 + a.x)) * 7.0))
			draw_polyline(pts2, top, 5.0, true)
		_:
			draw_line(a, b, top, 4.0, true)

func _plate_lines(r: Rect2, c: Color, step: float) -> void:
	var x := r.position.x + step
	while x < r.end.x - 10:
		draw_line(Vector2(x, r.position.y + 6), Vector2(x, minf(r.end.y, r.position.y + 300)), c, 2.0)
		x += step

func _rivets(r: Rect2, c: Color, inset: float) -> void:
	var x := r.position.x + inset + 6
	while x < r.end.x - inset:
		draw_circle(Vector2(x, r.position.y + inset + 6), 2.5, c)
		if r.size.y > 40:
			draw_circle(Vector2(x, minf(r.end.y, r.position.y + 300) - inset), 2.5, c)
		x += 32.0

func _cracks(r: Rect2, c: Color) -> void:
	var n := int(r.size.x * minf(r.size.y, 200) / 5000.0) + 1
	for i in n:
		var p := r.position + Vector2(fmod(i * 97.3 + r.position.x, r.size.x), 10 + fmod(i * 53.1, maxf(10, minf(r.size.y, 200) - 20)))
		var q := p + Vector2(18, 12)
		draw_line(p, q, c, 1.5, true)
		draw_line(q, q + Vector2(-6, 14), c, 1.2, true)
		draw_line(q, q + Vector2(14, 4), c, 1.0, true)

func _veins(r: Rect2, c: Color) -> void:
	var n := int(r.size.x / 70.0) + 1
	for i in n:
		var x := r.position.x + 20 + i * 70.0 + fmod(r.position.y, 17)
		if x > r.end.x - 10: break
		var pts := PackedVector2Array()
		for k in 5:
			pts.append(Vector2(x + sin(k * 1.3 + i) * 10.0, r.position.y + 14 + k * minf(r.size.y, 160) / 5.0))
		draw_polyline(pts, c, 2.0, true)

func _panel_lights(r: Rect2) -> void:
	if r.size.y < 30:
		return
	var x := r.position.x + 40.0
	while x < r.end.x - 30:
		draw_rect(Rect2(x - 10, r.position.y + 16, 20, 4), Color(0.35, 0.95, 1.0, 0.9))
		x += 80.0

func _bricks(r: Rect2, c: Color) -> void:
	var y := r.position.y + 22.0
	var row := 0
	var yb := minf(r.end.y, r.position.y + 300)
	while y < yb:
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), c, 2.0)
		var x := r.position.x + (20.0 if row % 2 == 0 else 50.0)
		while x < r.end.x:
			draw_line(Vector2(x, y - 22), Vector2(x, y), c, 2.0)
			x += 60.0
		y += 22.0; row += 1
	# cirripedi e alghe
	var k := 0
	var x2 := r.position.x + 14
	while x2 < r.end.x - 10:
		if k % 3 == 0:
			draw_circle(Vector2(x2, r.position.y + 10 + fmod(x2, 9)), 3.0, Color(0.75, 0.75, 0.65, 0.6))
		x2 += 23.0; k += 1

func _hazard_stripes(r: Rect2) -> void:
	var x := r.position.x
	var i := 0
	while x < r.end.x:
		var w := minf(16.0, r.end.x - x)
		var c := Color(1.0, 0.75, 0.1, 0.85) if i % 2 == 0 else Color(0.08, 0.06, 0.05, 0.85)
		_safe_poly(self, PackedVector2Array([Vector2(x, r.end.y), Vector2(x + 8, r.position.y), Vector2(minf(x + 8 + w, r.end.x), r.position.y), Vector2(minf(x + w, r.end.x), r.end.y)]), c)
		x += w; i += 1

func _mushrooms(r: Rect2) -> void:
	var x := r.position.x + 26.0 + fmod(r.position.y * 1.3, 40.0)
	var i := 0
	while x < r.end.x - 20:
		if i % 2 == 0:
			var h := 10.0 + fmod(x * 0.7, 10.0)
			var c := Color(1.0, 0.35, 0.85) if i % 4 == 0 else Color(0.3, 0.9, 1.0)
			draw_line(Vector2(x, r.position.y), Vector2(x, r.position.y - h), Color(0.75, 0.85, 0.8), 2.0)
			draw_circle(Vector2(x, r.position.y - h), 6.0, c)
			draw_circle(Vector2(x - 1.5, r.position.y - h - 1.5), 2.0, Color(1, 1, 1, 0.8))
		x += 45.0 + fmod(x, 30.0); i += 1

func _hanging_icicles(r: Rect2) -> void:
	if r.end.y > 880:
		return
	var x := r.position.x + 12.0
	var i := 0
	while x < r.end.x - 8:
		var h := 8.0 + fmod(x * 1.37, 14.0)
		_safe_poly(self, PackedVector2Array([Vector2(x - 5, r.end.y), Vector2(x + 5, r.end.y), Vector2(x, r.end.y + h)]), Color(0.8, 0.93, 1.0, 0.85))
		x += 18.0 + fmod(x, 11.0); i += 1

func _block_style() -> Dictionary:
	match world:
		0: return {"c": Color(0.42, 0.3, 0.2), "e": Color(0.2, 0.12, 0.08), "x": true}
		1: return {"c": Color(0.7, 0.9, 1.0, 0.8), "e": Color(0.95, 1, 1), "x": false}
		2: return {"c": Color(0.75, 0.2, 0.75, 0.85), "e": Color(1.0, 0.6, 1.0), "x": false}
		3: return {"c": Color(0.4, 0.8, 1.0, 0.45), "e": Color(0.7, 0.95, 1.0), "x": false}
		4: return {"c": Color(0.34, 0.38, 0.36), "e": Color(0.15, 0.18, 0.17), "x": true}
	return {"c": Color(0.45, 0.42, 0.38), "e": Color(0.2, 0.18, 0.16), "x": true}

func _draw_block(r: Rect2) -> void:
	var s := _block_style()
	draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.25))
	draw_rect(r, s.c)
	draw_rect(r, s.e, false, 3.0)
	if s.x:
		draw_line(r.position + Vector2(5, 5), r.end - Vector2(5, 5), s.e, 3.0)
		draw_line(Vector2(r.end.x - 5, r.position.y + 5), Vector2(r.position.x + 5, r.end.y - 5), s.e, 3.0)
	else:
		draw_line(r.position + Vector2(8, 10), r.position + Vector2(r.size.x * 0.45, 10), Color(1, 1, 1, 0.6), 3.0)
		draw_line(r.position + Vector2(8, 10), r.position + Vector2(8, r.size.y * 0.45), Color(1, 1, 1, 0.4), 3.0)

func _draw_plat(r: Rect2, a: float, ci: CanvasItem = null) -> void:
	var c := ci if ci != null else self
	var pc: Color = pal.plat
	pc.a *= a
	match world:
		0:  # grata metallica
			c.draw_rect(Rect2(r.position + Vector2(5, 8), r.size), Color(0, 0, 0, 0.25 * a))
			c.draw_rect(r, Color(0.2, 0.17, 0.16, a))
			var x := r.position.x + 6
			while x < r.end.x - 4:
				c.draw_line(Vector2(x, r.position.y + 3), Vector2(x + 6, r.end.y - 3), Color(0.08, 0.05, 0.05, a), 2.0)
				x += 10.0
			c.draw_line(r.position, Vector2(r.end.x, r.position.y), Color(1.0, 0.75, 0.15, a), 3.0)
			c.draw_rect(r, Color(0.05, 0.03, 0.03, a), false, 2.0)
		1:  # lastra di ghiaccio
			c.draw_rect(r, Color(0.72, 0.9, 1.0, 0.85 * a))
			c.draw_line(r.position + Vector2(0, 2), Vector2(r.end.x, r.position.y + 2), Color(1, 1, 1, a), 3.0)
			c.draw_line(Vector2(r.position.x, r.end.y), r.end, Color(0.35, 0.55, 0.8, a), 2.0)
		2:  # foglia/fungo al neon
			var pts := PackedVector2Array()
			for i in 13:
				var k := float(i) / 12.0
				pts.append(Vector2(lerpf(r.position.x, r.end.x, k), r.position.y + 4 - sin(k * PI) * 8.0))
			for i in 13:
				var k := 1.0 - float(i) / 12.0
				pts.append(Vector2(lerpf(r.position.x, r.end.x, k), r.end.y - sin(k * PI) * 3.0))
			_safe_poly(c, pts, Color(0.18, 0.08, 0.25, a))
			var top := pts.slice(0, 13)
			c.draw_polyline(top, Color(1.0, 0.35, 0.9, a), 3.0, true)
			c.draw_line(Vector2(r.position.x + 6, r.get_center().y), Vector2(r.end.x - 6, r.get_center().y), Color(0.4, 1.0, 0.6, 0.6 * a), 1.5)
		3:  # piattaforma olografica
			c.draw_rect(r, Color(0.2, 0.7, 1.0, 0.25 * a))
			c.draw_line(r.position, Vector2(r.end.x, r.position.y), Color(0.5, 1.0, 1.0, a), 3.0)
			var x := r.position.x + 10
			while x < r.end.x:
				c.draw_line(Vector2(x, r.position.y + 3), Vector2(x, r.end.y), Color(0.4, 0.9, 1.0, 0.35 * a), 1.0)
				x += 16.0
			c.draw_rect(Rect2(r.position.x - 4, r.position.y - 2, 8, r.size.y + 4), Color(0.3, 0.35, 0.45, a))
			c.draw_rect(Rect2(r.end.x - 4, r.position.y - 2, 8, r.size.y + 4), Color(0.3, 0.35, 0.45, a))
		4:  # trave di legno marcio
			c.draw_rect(Rect2(r.position + Vector2(5, 8), r.size), Color(0, 0, 0, 0.25 * a))
			c.draw_rect(r, Color(0.36, 0.28, 0.2, a))
			c.draw_line(r.position + Vector2(0, 6), Vector2(r.end.x, r.position.y + 6), Color(0.25, 0.18, 0.12, a), 2.0)
			c.draw_line(r.position, Vector2(r.end.x, r.position.y), Color(0.35, 0.8, 0.6, a), 3.0)
			c.draw_rect(r, Color(0.1, 0.07, 0.05, a), false, 2.0)
		_:
			c.draw_rect(r, Color(0.36, 0.36, 0.42, a))
			c.draw_line(r.position, Vector2(r.end.x, r.position.y), Color(0.7, 0.7, 0.76, a), 4.0)
			c.draw_rect(r, Color(0.08, 0.08, 0.1, a), false, 2.0)

# =================================================================== disegno animato (dietro ai personaggi)

func _draw_back() -> void:
	if data.is_empty():
		return
	var ci := back
	# pezzi che crollano o lampeggiano
	for o in pieces:
		if o.get("warn", 0.0) > 0.0 and o.fall < 0.0:
			o.warn -= get_physics_process_delta_time()
			if int(t * 12.0) % 2 == 0:
				_safe_poly(ci, o.poly, Color(1, 0.3, 0.2, 0.45))
		if o.fall >= 0.0 and o.fall < 2.0:
			var off := Vector2(0, 900.0 * o.fall * o.fall)
			var poly := PackedVector2Array()
			for p in o.poly: poly.append(p + off)
			_safe_poly(ci, poly, Color(pal.fill.r, pal.fill.g, pal.fill.b, 1.0 - o.fall / 2.0))
	for o in plats:
		if o.kind == "plat" and o.get("warn", 0.0) > 0.0 and o.fall < 0.0:
			o.warn -= get_physics_process_delta_time()
			if int(t * 12.0) % 2 == 0:
				ci.draw_rect(o.rect, Color(1, 0.3, 0.2, 0.55))
		if o.kind == "plat" and o.fall >= 0.0 and o.fall < 2.0:
			_draw_plat(Rect2(o.rect.position + Vector2(0, 900.0 * o.fall * o.fall), o.rect.size), 1.0 - o.fall / 2.0, ci)
	for o in blocks:
		if o.alive and o.hit > 0.0:
			ci.draw_rect(o.rect, Color(1, 1, 1, o.hit * 0.5))
	for o in barrels:
		if o.alive:
			_draw_barrel(ci, o)
	for f in feats:
		match f.k:
			"mover":
				_draw_plat(Rect2(f.cur, f.rect.size), 1.0, ci)
				ci.draw_line(f.base + Vector2(f.rect.size.x / 2, 10) - f.off, f.base + Vector2(f.rect.size.x / 2, 10) + f.off, Color(pal.accent.r, pal.accent.g, pal.accent.b, 0.15), 2.0)
			"crumble":
				if f.state != "broken":
					var sh := Vector2(sin(t * 70.0) * 3.0, 0) if f.get("state", "") == "shaking" else Vector2.ZERO
					_draw_plat(Rect2(f.rect.position + sh, f.rect.size), 1.0, ci)
					for k in 3:
						var x: float = f.rect.position.x + f.rect.size.x * (0.25 + k * 0.25)
						ci.draw_line(Vector2(x, f.rect.position.y + 2) + sh, Vector2(x + 6, f.rect.end.y - 2) + sh, Color(1, 1, 1, 0.5), 1.5)
			"conveyor":
				var r: Rect2 = f.rect
				ci.draw_rect(r, Color(0.1, 0.08, 0.08))
				var off := fmod(t * f.speed, 40.0)
				var x := r.position.x - 40.0 + off
				while x < r.end.x:
					if x > r.position.x and x < r.end.x - 12:
						var d := signf(f.speed)
						ci.draw_polyline(PackedVector2Array([Vector2(x, r.position.y + 2), Vector2(x + 8 * d, r.position.y + 7), Vector2(x, r.position.y + 12)]), Color(1.0, 0.7, 0.2, 0.9), 2.5)
					x += 40.0
				ci.draw_line(r.position, Vector2(r.end.x, r.position.y), Color(0.45, 0.4, 0.38), 2.0)
			"crusher":
				var cr := _crusher_rect(f)
				ci.draw_rect(Rect2(f.x - 14, f.top, 28, cr.size.y), Color(0.32, 0.3, 0.3))
				var head := Rect2(cr.position.x, cr.end.y - 50, cr.size.x, 50)
				ci.draw_rect(Rect2(head.position + Vector2(6, 8), head.size), Color(0, 0, 0, 0.3))
				ci.draw_rect(head, Color(0.3, 0.27, 0.27))
				_hazard_stripes_on(ci, Rect2(head.position.x, head.end.y - 14, head.size.x, 12))
				ci.draw_rect(head, Color(0.06, 0.04, 0.04), false, 3.0)
				if f.get("st", "") == "warn":
					var a := 0.5 + 0.5 * sin(t * 30.0)
					ci.draw_rect(Rect2(f.x - f.w / 2, cr.end.y, f.w, f.bottom - cr.end.y), Color(1, 0.3, 0.1, 0.18 * a))
					ci.draw_circle(Vector2(f.x, head.position.y + 16), 7.0, Color(1, 0.3, 0.1, a))
			"vent":
				var p: Vector2 = f.pos
				ci.draw_rect(Rect2(p.x - 30, p.y - 10, 60, 10), Color(0.15, 0.12, 0.12))
				for k in 4:
					ci.draw_line(Vector2(p.x - 22 + k * 15, p.y - 9), Vector2(p.x - 22 + k * 15, p.y - 1), Color(0.05, 0.03, 0.03), 3.0)
				var hot := 0.3 if f.get("st", "") == "idle" else (0.7 + 0.3 * sin(t * 40.0) if f.get("st", "") == "warn" else 1.0)
				ci.draw_rect(Rect2(p.x - 28, p.y - 12, 56, 3), Color(1.0, 0.5, 0.15, hot))
			"icicle":
				if f.get("state", "") in ["hang", "shake"]:
					var sh2 := Vector2(sin(t * 60.0) * 2.5, 0) if f.get("state", "") == "shake" else Vector2.ZERO
					var b: Vector2 = f.pos + sh2
					_safe_poly(ci, PackedVector2Array([b + Vector2(-16, 0), b + Vector2(16, 0), b + Vector2(0, 64)]), Color(0.8, 0.94, 1.0, 0.95))
					ci.draw_line(b + Vector2(-6, 2), b + Vector2(-1, 48), Color(1, 1, 1, 0.8), 2.0)
			"pad":
				var p2: Vector2 = f.pos
				var sq: float = f.squash
				var h := 18.0 - sq * 8.0
				var w := 44.0 + sq * 10.0
				ci.draw_line(p2 + Vector2(0, 0), p2 + Vector2(0, -h + 4), Color(0.75, 0.85, 0.8), 6.0)
				var cap := PackedVector2Array()
				for i in 15:
					var a2 := PI + i * PI / 14.0
					cap.append(p2 + Vector2(0, -h) + Vector2(cos(a2) * w, sin(a2) * 22.0 * (1.0 - sq * 0.4)))
				var pc: Color = pal.accent if world == 2 else Color(0.5, 0.9, 1.0)
				_safe_poly(ci, cap, pc.darkened(0.2))
				ci.draw_polyline(cap, pc.lightened(0.4), 3.0, true)
				for k in 3:
					ci.draw_circle(p2 + Vector2(-20 + k * 20, -h - 10), 4.0, Color(1, 1, 1, 0.7))
			"portal":
				for e in [[f.a, f.c], [f.b, f.c]]:
					var pp: Vector2 = e[0]
					var pc2: Color = e[1]
					ci.draw_circle(pp, 44.0, Color(0.02, 0.0, 0.05, 0.85))
					for k in 3:
						var rr := 44.0 - k * 10.0
						ci.draw_arc(pp, rr, t * (3.0 + k) , t * (3.0 + k) + TAU * 0.7, 24, Color(pc2.r, pc2.g, pc2.b, 0.9 - k * 0.25), 4.0 - k, true)
					ci.draw_arc(pp, 46.0, 0, TAU, 40, pc2.lightened(0.3), 3.0, true)
			"vine":
				var pts := PackedVector2Array()
				var n := 14
				for i in n + 1:
					var k3 := float(i) / n
					var y: float = lerpf(f.top, f.bottom, k3)
					pts.append(Vector2(f.x + sin(t * 1.5 + k3 * 3.0) * 10.0 * k3, y))
				ci.draw_polyline(pts, Color(0.1, 0.35, 0.2), 7.0, true)
				ci.draw_polyline(pts, Color(0.25, 0.75, 0.4), 3.0, true)
				for i in range(1, n, 2):
					var q := pts[i]
					var sgn := 1.0 if i % 4 == 1 else -1.0
					_safe_poly(ci, PackedVector2Array([q, q + Vector2(14 * sgn, -6), q + Vector2(20 * sgn, 2), q + Vector2(8 * sgn, 6)]), Color(0.2, 0.7, 0.4))
					if i % 4 == 3:
						ci.draw_circle(q + Vector2(0, 6), 4.0, Color(1.0, 0.4, 0.9))
			"lowg":
				var r2: Rect2 = f.rect
				ci.draw_rect(r2, Color(0.5, 0.4, 1.0, 0.05))
				for k in 14:
					var y2 := r2.end.y - fmod(t * 40.0 + k * 61.0, r2.size.y)
					var x2 := r2.position.x + fmod(k * 137.0, r2.size.x)
					ci.draw_circle(Vector2(x2, y2), 2.5, Color(0.7, 0.6, 1.0, 0.5))
				ci.draw_line(r2.position, Vector2(r2.position.x, r2.end.y), Color(0.6, 0.5, 1.0, 0.25), 2.0)
				ci.draw_line(Vector2(r2.end.x, r2.position.y), r2.end, Color(0.6, 0.5, 1.0, 0.25), 2.0)
			"laser":
				var a3: Vector2 = f.a
				var b3: Vector2 = f.b
				for e2 in [a3, b3]:
					ci.draw_rect(Rect2(e2.x - 16, e2.y - 8 if e2 == b3 else e2.y, 32, 8), Color(0.3, 0.32, 0.4))
					ci.draw_circle(e2 + Vector2(0, 4 if e2 == a3 else -4), 5.0, Color(1, 0.25, 0.3, 1.0 if f.get("on", false) else 0.4))
			"bubbles":
				var r3: Rect2 = f.rect
				for k in 12:
					var y3 := r3.end.y - fmod(t * 260.0 + k * 47.0, r3.size.y)
					var x3 := r3.position.x + r3.size.x * 0.5 + sin(t * 3.0 + k) * 22.0
					ci.draw_arc(Vector2(x3, y3), 4.0 + (k % 3) * 2.0, 0, TAU, 12, Color(0.7, 0.95, 1.0, 0.7), 1.5, true)
				ci.draw_rect(Rect2(r3.position.x + 10, r3.end.y - 10, r3.size.x - 20, 10), Color(0.25, 0.3, 0.32))
	# rocce che cadono e avvisi
	for r4 in rocks:
		if r4.warn > 0.0:
			var a4 := 0.4 + 0.4 * sin(t * 30.0)
			ci.draw_line(Vector2(r4.pos.x, 44), Vector2(r4.pos.x, Maps.surface_below(data, r4.pos)), Color(1, 0.4, 0.3, 0.12 * a4), 26.0)
			ci.draw_circle(r4.pos + Vector2(0, 10), 8.0, Color(1, 0.4, 0.3, a4))
			continue
		if r4.kind == "icicle":
			var b4: Vector2 = r4.pos
			_safe_poly(ci, PackedVector2Array([b4 + Vector2(-14, -30), b4 + Vector2(14, -30), b4 + Vector2(0, 34)]), Color(0.85, 0.96, 1.0))
		else:
			var poly2 := PackedVector2Array()
			for k in 7:
				poly2.append(r4.pos + Vector2.from_angle(r4.rot + k * TAU / 7.0) * r4.r * (0.8 + 0.2 * sin(k * 2.1)))
			_safe_poly(ci, poly2, Color(0.4, 0.44, 0.42))
			ci.draw_polyline(poly2 + PackedVector2Array([poly2[0]]), Color(0.1, 0.12, 0.12), 2.0)

func _hazard_stripes_on(ci: CanvasItem, r: Rect2) -> void:
	var x := r.position.x
	var i := 0
	while x < r.end.x:
		var w := minf(14.0, r.end.x - x)
		ci.draw_rect(Rect2(x, r.position.y, w, r.size.y), Color(1.0, 0.75, 0.1) if i % 2 == 0 else Color(0.08, 0.06, 0.05))
		x += w; i += 1

func _draw_barrel(ci: CanvasItem, o: Dictionary) -> void:
	var r: Rect2 = o.rect
	var flash: float = o.hit
	match world:
		2:  # baccello di spore
			ci.draw_circle(r.get_center() + Vector2(0, 4), 26.0, Color(0.25, 0.1, 0.3))
			ci.draw_circle(r.get_center() + Vector2(0, 4), 20.0, Color(0.5, 1.0, 0.4, 0.8 + 0.2 * sin(t * 4.0)).lerp(Color.WHITE, flash))
			ci.draw_circle(r.get_center() + Vector2(-6, -2), 5.0, Color(1, 1, 1, 0.6))
		3:  # cella di carburante
			ci.draw_rect(r, Color(0.25, 0.28, 0.34).lerp(Color.WHITE, flash))
			ci.draw_rect(Rect2(r.position.x + 8, r.position.y + 10, r.size.x - 16, r.size.y - 20), Color(1.0, 0.6, 0.2, 0.85))
			ci.draw_rect(r, Color(0.05, 0.06, 0.08), false, 3.0)
		_:
			var c := Color(0.75, 0.15, 0.1) if world != 1 else Color(0.85, 0.3, 0.15)
			if world == 4: c = Color(0.3, 0.32, 0.28)
			ci.draw_rect(Rect2(r.position + Vector2(5, 6), r.size), Color(0, 0, 0, 0.25))
			ci.draw_rect(r, c.lerp(Color.WHITE, flash))
			ci.draw_rect(Rect2(r.position.x, r.position.y + 12, r.size.x, 5), Color(0, 0, 0, 0.35))
			ci.draw_rect(Rect2(r.position.x, r.end.y - 17, r.size.x, 5), Color(0, 0, 0, 0.35))
			ci.draw_rect(r, Color(0.08, 0.04, 0.03), false, 3.0)
			# simbolo di pericolo
			var cc := r.get_center()
			_safe_poly(ci, PackedVector2Array([cc + Vector2(0, -10), cc + Vector2(10, 8), cc + Vector2(-10, 8)]), Color(1, 0.85, 0.1))
			ci.draw_line(cc + Vector2(0, -4), cc + Vector2(0, 3), Color(0.1, 0.05, 0), 2.5)

# =================================================================== disegno davanti (liquidi, nebbia, tormenta)

func _draw_front() -> void:
	if data.is_empty():
		return
	var ci := front
	var pit: Dictionary = data.get("pit", {})
	if pit.has("kind") and pit.kind in ["lava", "acid", "spikes"]:
		var r: Rect2 = pit.rect
		match pit.kind:
			"lava": _liquid(ci, r.position.y, r.position.x, r.end.x, Color(1.0, 0.42, 0.08), Color(1.0, 0.85, 0.35), 900.0)
			"acid": _liquid(ci, r.position.y, r.position.x, r.end.x, Color(0.3, 0.95, 0.25, 0.9), Color(0.7, 1.0, 0.5), 900.0)
			"spikes":
				var x := r.position.x
				while x < r.end.x:
					_safe_poly(ci, PackedVector2Array([Vector2(x, 900), Vector2(x + 20, r.position.y), Vector2(x + 40, 900)]), Color(0.75, 0.92, 1.0))
					ci.draw_line(Vector2(x + 20, r.position.y), Vector2(x + 8, 900), Color(1, 1, 1, 0.6), 2.0)
					x += 40.0
	if pit.has("kind") and pit.kind == "void":
		var r2: Rect2 = pit.rect
		ci.draw_rect(Rect2(r2.position.x, 860, r2.size.x, 60), Color(0, 0, 0, 0.0))
	if lava_y < SIZE.y + 60:
		_liquid(ci, lava_y, 0, SIZE.x, Color(1.0, 0.42, 0.08), Color(1.0, 0.88, 0.4), SIZE.y + 100)
	if water_y < SIZE.y + 60:
		_water(ci, water_y, 40.0, SIZE.x - 40.0)
	elif pit.has("kind") and pit.kind == "water":
		_water(ci, pit.rect.position.y, pit.rect.position.x, pit.rect.end.x)
	for f in feats:
		match f.k:
			"vent":
				if f.get("st", "") == "fire":
					var p: Vector2 = f.pos
					var h: float = f.h
					for k in 3:
						var w := 34.0 - k * 9.0
						var cc = [Color(1.0, 0.3, 0.05, 0.55), Color(1.0, 0.6, 0.15, 0.7), Color(1.0, 0.95, 0.6, 0.85)][k]
						var pts := PackedVector2Array()
						for i in 9:
							var yy := p.y - h * i / 8.0
							pts.append(Vector2(p.x - w * (1.0 - i / 10.0) + sin(t * 30.0 + i) * 5.0, yy))
						for i in range(8, -1, -1):
							var yy2 := p.y - h * i / 8.0
							pts.append(Vector2(p.x + w * (1.0 - i / 10.0) + sin(t * 27.0 + i) * 5.0, yy2))
						_safe_poly(ci, pts, cc)
			"laser":
				if f.get("on", false):
					var flick := 0.85 + 0.15 * sin(t * 50.0)
					ci.draw_line(f.a, f.b, Color(1, 0.15, 0.25, 0.35 * flick), 30.0)
					ci.draw_line(f.a, f.b, Color(1, 0.4, 0.45, 0.9), 10.0)
					ci.draw_line(f.a, f.b, Color(1, 0.95, 0.95), 3.0)
				elif f.get("warn", false):
					if int(t * 20.0) % 2 == 0:
						ci.draw_line(f.a, f.b, Color(1, 0.3, 0.35, 0.5), 2.0)
	# vento: strisce
	if wind_dir != 0.0 or wind_warn != 0.0:
		var d := wind_dir if wind_dir != 0.0 else wind_warn
		var a := 0.35 if wind_dir != 0.0 else 0.12
		for k in 26:
			var y := fmod(k * 83.0, 860.0) + 20.0
			var x := fmod(t * 1400.0 * d + k * 211.0, 1800.0) - 100.0
			if d < 0: x = 1600.0 - fmod(t * 1400.0 + k * 211.0, 1800.0) + 100.0
			ci.draw_line(Vector2(x, y), Vector2(x - d * 90.0, y), Color(1, 1, 1, a), 2.0)
	if end_on:
		match world:
			1:
				for side in [0, 1]:
					var x0 := 0.0 if side == 0 else br
					var x1 := bl if side == 0 else SIZE.x
					if x1 - x0 > 1.0:
						ci.draw_rect(Rect2(x0 - 200 * (1 - side), -100, x1 - x0 + 200, 1100), Color(0.85, 0.93, 1.0, 0.55))
					var ex := bl if side == 0 else br
					for k in 12:
						var yy := fmod(k * 97.0 + t * 300.0, 1000.0) - 50
						ci.draw_line(Vector2(ex, yy), Vector2(ex + (40 if side == 0 else -40), yy + 30), Color(1, 1, 1, 0.8), 3.0)
					ci.draw_line(Vector2(ex, -100), Vector2(ex, 1000), Color(1, 1, 1, 0.9), 4.0)
			2:
				var n := 64
				var outer := 2600.0
				for i in n:
					var a0 := i * TAU / n
					var a1 := (i + 1) * TAU / n
					var p0 := gas_c + Vector2.from_angle(a0) * gas_r
					var p1 := gas_c + Vector2.from_angle(a1) * gas_r
					_safe_poly(ci, PackedVector2Array([p0, p1, gas_c + Vector2.from_angle(a1) * outer, gas_c + Vector2.from_angle(a0) * outer]), Color(0.2, 0.75, 0.25, 0.42))
				ci.draw_arc(gas_c, gas_r, 0, TAU, 96, Color(0.6, 1.0, 0.4, 0.9), 4.0, true)
				ci.draw_arc(gas_c, gas_r + 10.0, 0, TAU, 96, Color(0.6, 1.0, 0.4, 0.3), 10.0, true)

func _liquid(ci: CanvasItem, y: float, x0: float, x1: float, c: Color, hi: Color, bottom: float) -> void:
	var pts := PackedVector2Array()
	var n := int((x1 - x0) / 24.0) + 1
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		pts.append(Vector2(x, y + sin(t * 3.0 + x * 0.03) * 4.0 + sin(t * 5.3 + x * 0.071) * 2.5))
	var surf := pts.duplicate()
	pts.append(Vector2(x1, bottom))
	pts.append(Vector2(x0, bottom))
	_safe_poly(ci, pts, c)
	ci.draw_polyline(surf, hi, 5.0, true)
	ci.draw_rect(Rect2(x0, y + 30, x1 - x0, bottom - y), Color(c.r * 0.6, c.g * 0.3, c.b * 0.2, 0.5))
	# bolle
	for k in int((x1 - x0) / 90.0):
		var bx := x0 + fmod(k * 131.0 + floor(t * 0.7 + k) * 53.0, x1 - x0)
		var ph := fmod(t * 0.7 + k * 0.37, 1.0)
		ci.draw_circle(Vector2(bx, y + 6 - ph * 10.0), 3.0 + ph * 6.0, Color(hi.r, hi.g, hi.b, 1.0 - ph))

func _water(ci: CanvasItem, y: float, x0: float, x1: float) -> void:
	var pts := PackedVector2Array()
	var n := int((x1 - x0) / 24.0) + 1
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		pts.append(Vector2(x, y + sin(t * 2.0 + x * 0.02) * 5.0))
	var surf := pts.duplicate()
	pts.append(Vector2(x1, SIZE.y + 100))
	pts.append(Vector2(x0, SIZE.y + 100))
	_safe_poly(ci, pts, Color(0.1, 0.55, 0.7, 0.38))
	ci.draw_polyline(surf, Color(0.6, 0.95, 1.0, 0.85), 3.0, true)
	for k in 6:
		var x2 := x0 + fmod(k * 263.0 + t * 30.0, x1 - x0)
		ci.draw_line(Vector2(x2, y + 14 + k * 7), Vector2(x2 + 60, y + 14 + k * 7), Color(0.7, 0.95, 1.0, 0.2), 2.0)

## Disegna un poligono solo se è valido (le onde e le strisce a volte degenerano in un segmento).
static func _safe_poly(ci: CanvasItem, pts: PackedVector2Array, c: Color) -> void:
	if pts.size() >= 3 and not Geometry2D.triangulate_polygon(pts).is_empty():
		ci.draw_colored_polygon(pts, c)
