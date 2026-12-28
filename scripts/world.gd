extends Node2D
## Mondo in gioco: costruisce il terreno della mappa (pezzi solidi, piattaforme attraversabili dal basso,
## blocchi distruttibili, barili), fa funzionare gli elementi interattivi, la "fine del mondo" e disegna
## tutto con lo stile del mondo.

const Maps := preload("res://scripts/maps.gd")
const SIZE := Maps.SIZE
const L_SOLID := 1
const L_PLAT := 4

var main: Node
var data: Dictionary = {}
var world := -1
var pal: Dictionary = {}
var intro_age := 99.0     # entrata dell'arena: i pezzi arrivano in volo a inizio round (solo disegno)
const INTRO := 0.95
var pieces: Array = []     # pezzi solidi {body, poly, rect, kind, alive, fall, ...}
var plats: Array = []      # {body, rect, kind:"plat"/"mover"/"crumble", ...}
var blocks: Array = []     # {body, rect, hp, max, alive}
var barrels: Array = []    # {body, pos, hp, alive}
var boxes: Array = []      # casse fisiche (RigidBody2D): i colpi e le esplosioni le spingono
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
var shadow_grp: CanvasGroup
var shadows: Node2D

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
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	# ombre lunghe proiettate dal terreno sul fondale (dietro a tutto il resto del mondo):
	# un CanvasGroup così dove due ombre si sovrappongono non diventano più scure
	shadow_grp = CanvasGroup.new()
	shadow_grp.show_behind_parent = true
	add_child(shadow_grp)
	shadows = Node2D.new()
	shadow_grp.add_child(shadows)
	shadows.draw.connect(_draw_shadows)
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
				o.body.collision_layer = 0     # subito fuori dalla fisica: chi nasce sulla mappa nuova non resta "dentro" quella vecchia
				o.body.queue_free()
		a.clear()
	feats.clear()
	rocks.clear()
	for bx in boxes:
		if is_instance_valid(bx):
			bx.collision_layer = 0
			bx.queue_free()
	boxes.clear()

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
	for c in m.get("boxes", []):
		_add_box(c)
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
	intro_age = 0.0
	queue_redraw()

## Spostamento del pezzo n durante l'entrata: parte fuori schermo (il terreno da sotto, le piattaforme
## da sopra, a scatti sfalsati) e si ferma con un piccolo rimbalzo. Zero a entrata finita.
func _intro_off(n: int, from_top: bool) -> Vector2:
	if intro_age >= INTRO:
		return Vector2.ZERO
	var delay := fmod(n * 0.137, 1.0) * 0.38
	var k := clampf((intro_age - delay) / 0.5, 0.0, 1.0)
	var c1 := 1.4
	var e := 1.0 + (c1 + 1.0) * pow(k - 1.0, 3.0) + c1 * pow(k - 1.0, 2.0)    # uscita con rimbalzo
	return Vector2(0, (-700.0 if from_top else 700.0) * (1.0 - e))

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

## Piattaforma: solida da tutti i lati, per i personaggi e per i colpi (come ogni altra superficie).
func _plat_body(r: Rect2) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = L_SOLID
	b.collision_mask = 0
	var c := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	c.shape = sh
	c.position = r.size * 0.5
	b.add_child(c)
	b.position = r.position
	add_child(b)
	return b

func _add_box(c: Vector2) -> void:
	var b := RigidBody2D.new()
	b.collision_layer = L_SOLID
	b.collision_mask = L_SOLID | 2
	b.mass = 1.6
	b.gravity_scale = 1.6
	b.linear_damp = 0.4
	b.angular_damp = 1.5
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.1
	b.physics_material_override = pm
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(Maps.BOX, Maps.BOX)
	cs.shape = sh
	b.add_child(cs)
	b.position = c
	b.set_meta("box", true)
	add_child(b)
	boxes.append(b)

## Spinta su una cassa (colpi, esplosioni, personaggi).
func push_box(b: Object, imp: Vector2, at: Vector2) -> void:
	if b is RigidBody2D and is_instance_valid(b) and b.has_meta("box"):
		(b as RigidBody2D).apply_impulse(imp, at - (b as RigidBody2D).global_position)

func _set_body_on(b: Variant, on: bool) -> void:
	if not is_instance_valid(b):
		return
	b.collision_layer = 0 if not on else L_SOLID

# =================================================================== domande dei personaggi e dei colpi

func world_def() -> Dictionary:
	return Maps.WORLDS[world] if world >= 0 else {"name": "Poligono", "end": "", "end_desc": ""}

## Ambiente nel punto del personaggio.
func env_for(p: Node, on_floor: bool) -> Dictionary:
	var c: Vector2 = p.center()
	var feet: Vector2 = p.global_position + Vector2(0, p.FEET + 1.0)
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
					e.push.y -= 2800.0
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
const PORTAL_R := 30.0      # si entra quando il centro è a meno di così dalla bocca
const PORTAL_OUT := 58.0    # si esce un po' fuori dalla bocca d'uscita, nella sua direzione

## Si entra in un portale? {} se no, altrimenti {pos, dir, c}: punto e direzione d'uscita.
## Ogni bocca ha una direzione d'uscita fissa; nei sensi unici si entra solo dalla bocca a.
func portal_enter(pos: Vector2) -> Dictionary:
	for f in feats:
		if f.k != "portal":
			continue
		if pos.distance_to(f.a) < PORTAL_R:
			return {"pos": f.b + f.db * PORTAL_OUT, "dir": f.db, "c": f.c, "from": f.a}
		if not f.get("one", false) and pos.distance_to(f.b) < PORTAL_R:
			return {"pos": f.a + f.da * PORTAL_OUT, "dir": f.da, "c": f.c, "from": f.b}
	return {}

## Compatibilità: solo il punto d'uscita.
func portal_exit(pos: Vector2, _rad: float) -> Vector2:
	var e := portal_enter(pos)
	return e.pos if not e.is_empty() else Vector2.INF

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
	dirty = true; queue_redraw()
	if o.has("pos"):
		if o.hp <= 0.0:
			o.alive = false
			o.back_t = 9.0          # il barile ricompare dopo un po'
			o.body.queue_free()
			dirty = true; queue_redraw()
			main.gadgets.explosion(o.pos + Vector2(0, -10), 150.0, 42.0, null, pal.accent, 1.0)
			G.dbg.use_barrel = G.dbg.get("use_barrel", 0) + 1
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
	for bx in boxes:
		if is_instance_valid(bx):
			var d: Vector2 = bx.global_position - pos
			if d.length() < rad + 30.0:
				bx.apply_central_impulse(d.normalized() * (300.0 + dmg * 6.0) * (1.0 - d.length() / (rad + 30.0) * 0.5))
	for o in blocks:
		if o.alive and (o.rect as Rect2).grow(rad * 0.6).has_point(pos):
			damage_block(o, dmg * 2.0, pos)
	for o in barrels:
		if o.alive and (o.rect as Rect2).grow(rad * 0.5).has_point(pos):
			damage_block(o, 99.0, pos)

func _block_col() -> Color:
	return BREAK_COL[world if BREAK_COL.has(world) else -1]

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
	# barili esplosi: ricompaiono quando nessuno ci sta sopra
	for o in barrels:
		if not o.alive and o.get("back_t", -1.0) > 0.0:
			o.back_t -= dt
			if o.back_t <= 0.0:
				var busy := false
				for p in main.players:
					if p.alive and (o.rect as Rect2).grow(30.0).has_point(p.center()):
						busy = true
				if busy:
					o.back_t = 0.5
				else:
					o.alive = true; o.hp = 20.0
					o.body = _body(L_SOLID, Maps.rect_poly(o.rect), false)
					o.body.set_meta("barrel", o)
					o.spawn_t = 1.0
					dirty = true; queue_redraw()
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
	# casse: ferme durante pausa e scelta delle carte; quelle cadute nel vuoto spariscono
	var live: bool = main.state in ["play", "round_end", "countdown"]
	for bx in boxes.duplicate():
		if not is_instance_valid(bx):
			boxes.erase(bx); continue
		bx.freeze = not live
		if bx.global_position.y > SIZE.y + 300.0 or absf(bx.global_position.x - SIZE.x * 0.5) > SIZE.x:
			bx.queue_free(); boxes.erase(bx)
	for o in oob_fx:
		o[1] += dt
	oob_fx = oob_fx.filter(func(o): return o[1] < 0.6)
	for pc in pieces:
		if pc.fall >= 0.0:
			pc.fall += dt
	for pl in plats:
		if pl.fall >= 0.0:
			pl.fall += dt
	if intro_age < INTRO:
		intro_age += dt
		dirty = true
		if intro_age >= INTRO:
			Sfx.play("land", -6.0, 0.7)
	shadow_grp.visible = intro_age >= INTRO
	back.queue_redraw()
	shadows.queue_redraw()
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
				# pericoli più rari: l'arena resta un posto dove si duella, non una giostra
				var c: float = fmod(t + f.ph, 8.0)
				var down: float = f.bottom
				var up: float = f.top + 40.0
				if c < 6.2: f.y = move_toward(f.get("y", up), up, 700.0 * dt); f.st = "up"
				elif c < 7.0: f.y = up + sin(t * 60.0) * 3.0; f.st = "warn"
				elif c < 7.12: f.y = lerpf(up, down, (c - 7.0) / 0.12); f.st = "slam"
				elif c < 7.6:
					if f.st == "slam":
						Sfx.play("slam", -2.0)
						G.cam.kick(Vector2.DOWN, 0.3)
						G.fx.dust(Vector2(f.x, down), 10, 0.0)
						G.fx.dust(Vector2(f.x - 50, down), 4, -300.0)
						G.fx.dust(Vector2(f.x + 50, down), 4, 300.0)
					f.y = down; f.st = "down"
				else: f.y = lerpf(down, up, (c - 7.6) / 0.4); f.st = "rise"
			"vent":
				var c2: float = fmod(t + f.ph, 7.0)
				var prev: String = f.get("st", "")
				f.st = "idle" if c2 < 5.2 else ("warn" if c2 < 5.9 else "fire")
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
			if p.alive and p.center().distance_to(np) < r.r + 12.0:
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
		if not o.alive or not is_instance_valid(o.body):
			return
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
		var feet: Vector2 = p.global_position + Vector2(0, p.FEET + 1.0)
		# bordi aperti: chi esce dallo schermo rimbalza dentro e perde vita
		if _out_of_bounds(p, c):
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
							G.dbg.use_crush = G.dbg.get("use_crush", 0) + 1
							p.env_cd = 0.6
						p.velocity = Vector2(side * 900.0, -300.0)
						p.global_position.x = f.x + side * (f.w / 2.0 + 26.0)
				"vent":
					if f.st == "fire" and Rect2(f.pos.x - 36, f.pos.y - f.h, 72, f.h).has_point(c):
						if not f.hit.has(p.idx):
							f.hit[p.idx] = true
							p.hurt(22.0, Vector2.UP, null, Color(1, 0.6, 0.2))
							G.dbg.use_vent = G.dbg.get("use_vent", 0) + 1
						p.velocity.y = minf(p.velocity.y, -1020.0)
				"laser":
					if f.get("on", false) and Rect2(f.a.x - 20, f.a.y, 40, f.b.y - f.a.y).has_point(c):
						_env_hit(p, 28.0, Vector2(signf(c.x - f.a.x), -0.3), Color(1, 0.25, 0.3), false)
						p.velocity.x = signf(c.x - f.a.x + 0.01) * 700.0
				"portal":
					if p.portal_cd <= 0.0:
						var pe := portal_enter(c)
						if not pe.is_empty():
							G.fx_add.ring(c, 10.0, 70.0, pe.c, 0.3, 4.0, 0.9)
							p.global_position = pe.pos - (c - p.global_position)
							# si esce nella direzione della bocca, con una velocità sensata (né ferma né sparata)
							var spd := clampf(p.velocity.length(), 380.0, 650.0)
							p.velocity = pe.dir * spd
							p.reset_physics_interpolation()
							p.portal_cd = 0.5
							G.dbg.use_portal = G.dbg.get("use_portal", 0) + 1
							# protezione: chi passa 3 volte in 2,5 s lascia stare i portali per 2 s
							var now := t
							p.portal_log = p.portal_log.filter(func(x): return now - x < 2.5)
							p.portal_log.append(now)
							if p.portal_log.size() >= 3:
								p.portal_cd = 2.0
								p.portal_log.clear()
							Sfx.play("portal", -3.0)
							G.fx_add.ring(pe.pos, 10.0, 70.0, pe.c, 0.3, 4.0, 0.9)
				"pad":
					if p.is_on_floor() and absf(feet.x - f.pos.x) < 44.0 and absf(feet.y - f.pos.y) < 14.0 and p.velocity.y >= -10.0:
						p.velocity.y = -f.power
						G.dbg.use_pad = G.dbg.get("use_pad", 0) + 1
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
			var c4: float = fmod(t + f.ph, 8.0)
			var was: bool = f.get("on", false)
			f.warn = c4 > 5.6 and c4 < 6.3
			f.on = c4 >= 6.3
			if f.on and not was:
				Sfx.play("laser", -6.0, 0.7)

var oob_fx: Array = []    # lampi sui bordi: [punto, tempo, colore]

func _out_of_bounds(p: Node, c: Vector2) -> bool:
	var dir := Vector2.ZERO
	if c.y > SIZE.y + 24.0:
		dir = Vector2.UP
	elif c.x < -20.0:
		dir = Vector2.RIGHT
	elif c.x > SIZE.x + 20.0:
		dir = Vector2.LEFT
	elif c.y < -260.0:
		p.velocity.y = maxf(p.velocity.y, 250.0)
		return false
	if dir == Vector2.ZERO:
		return false
	if dir == Vector2.UP:
		p.velocity = Vector2(p.velocity.x * 0.5, -1150.0)
	else:
		p.velocity = Vector2(dir.x * 820.0, minf(p.velocity.y, -420.0))
	p.air_jumps = int(p.S.air_jumps)
	p.global_position += dir * 6.0
	if p.env_cd <= 0.0:
		p.env_cd = 0.35
		G.dbg["oob"] = G.dbg.get("oob", 0) + 1
		p.hurt(OOB_DMG, dir, null, Color(1, 0.3, 0.3))
		Sfx.play("boing", -2.0, 0.8)
		G.cam.kick(dir, 0.25)
	var edge := Vector2(clampf(c.x, 0.0, SIZE.x), clampf(c.y, 0.0, SIZE.y))
	oob_fx.append([edge, 0.0, p.col])
	return not p.alive

const OOB_DMG := 25.0

func _env_hit(p: Node, dmg: float, dir: Vector2, col: Color, bounce: bool, cd := 0.6) -> void:
	if p.env_cd > 0.0:
		return
	p.env_cd = cd
	p.hurt(dmg, dir, null, col)
	if bounce:
		p.velocity.y = -1225.0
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

## Un pericolo dell'arena sta per colpire questo punto (pressa che sta per battere, getto di fuoco, stalattite
## che trema): le CPU lo usano per spostarsi, come farebbe un giocatore che guarda l'avviso.
func hazard_at(p: Vector2) -> bool:
	for f in feats:
		match f.k:
			"crusher":
				var c: float = fmod(t + f.ph, 8.0)
				if c > 5.7 and c < 7.6 and absf(p.x - f.x) < f.w * 0.5 + 34.0 and p.y > f.top and p.y < f.bottom + 10.0:
					return true
			"vent":
				var c2: float = fmod(t + f.ph, 7.0)
				if c2 > 4.8 and absf(p.x - f.pos.x) < 64.0 and p.y < f.pos.y + 10.0 and p.y > f.pos.y - f.h:
					return true
			"icicle":
				if f.get("state", "") == "shake" and absf(p.x - f.pos.x) < 46.0 and p.y > f.pos.y:
					return true
	return false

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
	if intro_age >= INTRO:
		_draw_chains()
	var n := 0
	# (le texture del terreno azzerano draw_set_transform: durante l'entrata si spostano direttamente i pezzi)
	for o in pieces:
		n += 1
		if o.fall < 0.0:
			var off := _intro_off(n, false)
			if off == Vector2.ZERO:
				_draw_piece(o.poly, o.rect, o.kind)
			else:
				var pp := PackedVector2Array()
				for q in o.poly: pp.append(q + off)
				_draw_piece(pp, Rect2(o.rect.position + off, o.rect.size), o.kind)
	for o in blocks:
		n += 1
		if o.alive:
			_draw_block(Rect2(o.rect.position + _intro_off(n, true), o.rect.size), o.hp / o.max)
	for o in plats:
		n += 1
		if o.kind == "plat" and o.fall < 0.0:
			_draw_plat(Rect2(o.rect.position + _intro_off(n, true), o.rect.size), 1.0)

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

const BS := 0.42   # scala dei blocchi dipinti (pixel della texture → mondo)

func _wi() -> int:
	return world if world >= 0 else 3

func _is_rect(poly: PackedVector2Array) -> bool:
	return poly.size() == 4 and is_equal_approx(poly[0].y, poly[1].y) and is_equal_approx(poly[1].x, poly[2].x)

## Terreno dipinto dei 5 mondi (lo stile delle immagini di riferimento): fonderia di ferro e lava, ghiacciaio,
## rovine della giungla al neon, metallo della stazione orbitale, pietra della città sommersa.
## Blocchi: materiale del mondo ripetuto + bordo superiore dipinto + ombra e contorno scuro sottile,
## così ciò che è solido si stacca dal fondale. Piattaforme sottili: la lastra dipinta del mondo.
## [luce del bordo, contorno, colore pieno, dettaglio, catena]
const FLAT := {
	-1: [Color(1.0, 0.55, 0.2), Color(0.03, 0.02, 0.02), Color(0.22, 0.13, 0.1), Color(0.5, 0.3, 0.2), Color(0.35, 0.32, 0.3)],
	0: [Color(1.0, 0.5, 0.15), Color(0.03, 0.02, 0.02), Color(0.24, 0.13, 0.1), Color(1.0, 0.45, 0.1), Color(0.3, 0.27, 0.26)],
	1: [Color(0.85, 0.97, 1.0), Color(0.03, 0.06, 0.12), Color(0.36, 0.55, 0.78), Color(0.75, 0.9, 1.0), Color(0.6, 0.7, 0.8)],
	2: [Color(0.35, 1.0, 0.75), Color(0.02, 0.05, 0.04), Color(0.2, 0.3, 0.22), Color(0.95, 0.35, 0.95), Color(0.2, 0.5, 0.25)],
	3: [Color(0.35, 0.85, 1.0), Color(0.02, 0.03, 0.05), Color(0.28, 0.3, 0.35), Color(1.0, 0.65, 0.2), Color(0.45, 0.48, 0.55)],
	4: [Color(0.45, 1.0, 0.85), Color(0.02, 0.06, 0.06), Color(0.24, 0.38, 0.34), Color(0.95, 0.5, 0.4), Color(0.3, 0.33, 0.3)],
}
const FILL_S := 0.3     # scala della texture del materiale (pixel della texture -> mondo)
const CAP_S := 0.42     # scala del bordo superiore dipinto

func _fc() -> Array:
	return FLAT[world if FLAT.has(world) else -1]

func _draw_piece(poly: PackedVector2Array, r: Rect2, _kind: String) -> void:
	var fc := _fc()
	if _is_rect(poly):
		_draw_slab(self, r, fc)
		return
	# sagome libere (la vasca in rovina): materiale del mondo ripetuto, bordo acceso sui lati rivolti in alto
	var sh := PackedVector2Array()
	for p in poly: sh.append(p + Vector2(6, 8))
	_safe_poly(self, sh, Color(0, 0, 0, 0.35))
	var ftx: Texture2D = Tex.t("fill_%d" % _wi())
	if ftx != null:
		var uv := PackedVector2Array()
		for p in poly: uv.append(p / (ftx.get_size() * FILL_S))
		var cols := PackedColorArray()
		for p in poly: cols.append(Color(1, 1, 1))
		draw_polygon(poly, cols, uv, ftx)
	else:
		_safe_poly(self, poly, fc[2])
	for e in _edges(poly):
		var a: Vector2 = e[0]; var b: Vector2 = e[1]; var n: Vector2 = e[2]
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + n * 4.0, poly):
			n = -n
		if n.y < -0.5:
			draw_line(a + Vector2(0, 3), b + Vector2(0, 3), Color(fc[0].r, fc[0].g, fc[0].b, 0.3), 8.0, true)
			draw_line(a + Vector2(0, 1.5), b + Vector2(0, 1.5), fc[0], 3.0, true)
	var cl := poly.duplicate(); cl.append(poly[0])
	draw_polyline(cl, fc[1], 3.0, true)

## Un blocco rettangolare nel materiale dipinto del mondo. Le lastre sottili sono le piattaforme dipinte.
func _draw_slab(ci: CanvasItem, r: Rect2, fc: Array, a := 1.0) -> void:
	var wi := _wi()
	if r.size.y <= 22.0:
		_draw_thin(ci, r, a)
		return
	# ombra portata: il blocco si stacca dal fondale
	ci.draw_rect(Rect2(r.position + Vector2(7, 9), r.size), Color(0, 0, 0, 0.32 * a))
	var ftx: Texture2D = Tex.t("fill_%d" % wi)
	if ftx != null:
		Tex.nine(ci, ftx, r, [0, 0, 0, 0], FILL_S, Color(1, 1, 1, a))
	else:
		ci.draw_rect(r, Color(fc[2].r, fc[2].g, fc[2].b, a))
	# un po' più scuro in basso: volume
	var sh := minf(40.0, r.size.y * 0.45)
	ci.draw_rect(Rect2(r.position.x, r.end.y - sh, r.size.x, sh), Color(0, 0, 0, 0.22 * a))
	ci.draw_rect(r, Color(fc[1].r, fc[1].g, fc[1].b, 0.9 * a), false, 2.0)
	# bordo superiore dipinto (lava, neve, muschio al neon, luci, coralli): dove si cammina si vede subito
	var ctx: Texture2D = Tex.t("cap_%d" % wi)
	if ctx != null:
		var mt: Dictionary = Tex.m("cap_%d" % wi)
		var surf: float = mt.get("surf", 0)
		var dr := Rect2(r.position.x - 3.0, r.position.y - surf * CAP_S - 2.0, r.size.x + 6.0, ctx.get_height() * CAP_S)
		Tex.nine(ci, ctx, dr, [60, 0, 60, 0], CAP_S, Color(1, 1, 1, a))
	else:
		ci.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 6.0), Color(fc[0].r, fc[0].g, fc[0].b, a))

## Lastra sottile dipinta del mondo (passerella di ferro, lastra di ghiaccio, tronco con muschio, trave della
## stazione, architrave sommerso).
func _draw_thin(ci: CanvasItem, r: Rect2, a: float) -> void:
	var wi := _wi()
	var tx: Texture2D = Tex.t("plat_%d" % wi)
	ci.draw_rect(Rect2(r.position + Vector2(6, 10), Vector2(r.size.x, maxf(r.size.y, 14.0))), Color(0, 0, 0, 0.28 * a))
	if tx == null:
		ci.draw_rect(r, Color(0.3, 0.3, 0.3, a))
		return
	var mt: Dictionary = Tex.m("plat_%d" % wi)
	var surf: float = mt.get("surf", 0)
	var sp := maxf(r.size.y, 16.0) / maxf(10.0, mt.get("bottom", 100) - surf)
	var dr := Rect2(r.position.x - 4, r.position.y - surf * sp, r.size.x + 8, tx.get_height() * sp)
	var ml: float = mt.get("left", 0) + 80
	var mr: float = mt.get("w", 1400) - mt.get("right", 1400) + 80
	Tex.nine(ci, tx, dr, [ml, 0, mr, 0], sp, Color(1, 1, 1, a))

## Da cosa pendono le piattaforme sottili che non toccano niente ai lati (solo decorazione, dietro):
## catene di ferro nella fonderia, liane al neon nella giungla, cavi luminosi nella stazione, catene
## arrugginite nella città sommersa. Nel ghiacciaio le lastre galleggiano: niente.
func _draw_chains() -> void:
	var fc := _fc()
	var cc: Color = fc[4]
	cc.a = 0.95
	if world == 1:
		return
	for o in pieces:
		var r: Rect2 = o.rect
		if r.size.y > 22.0 or not _is_rect(o.poly):
			continue
		# attaccata a un muro, a un gambo o al bordo: non pende da niente
		if r.position.x <= 2.0 or r.end.x >= SIZE.x - 2.0:
			continue
		var attached := false
		for q in pieces:
			if q == o:
				continue
			var qr: Rect2 = q.rect
			if qr.grow(3.0).intersects(r) and (qr.end.y > r.end.y + 4.0 or qr.position.y < r.position.y - 4.0):
				attached = true
				break
		if attached:
			continue
		for xa in [r.position.x + 14.0, r.end.x - 14.0]:
			var top := -40.0
			for q in pieces:
				var qr: Rect2 = q.rect
				if q != o and xa > qr.position.x and xa < qr.end.x and qr.end.y <= r.position.y + 1.0:
					top = maxf(top, qr.end.y)
			if r.position.y - top < 60.0:
				continue
			match world:
				2:
					# liana dipinta con i fiori al neon
					var vt: Texture2D = Tex.t("vine")
					if vt != null:
						var vw := 26.0
						var L := r.position.y - top + 6.0
						var yv := top
						while yv < r.position.y:
							var hh := minf(vw * vt.get_height() / vt.get_width(), r.position.y - yv + 6.0)
							draw_texture_rect_region(vt, Rect2(xa - vw / 2, yv, vw, hh), Rect2(0, 0, vt.get_width(), hh / vw * vt.get_width()))
							yv += hh
				3:
					# cavo d'acciaio con luci che scorrono
					draw_line(Vector2(xa, top), Vector2(xa, r.position.y), Color(0.12, 0.13, 0.16), 5.0)
					draw_line(Vector2(xa - 1, top), Vector2(xa - 1, r.position.y), Color(0.5, 0.55, 0.62), 2.0)
					var yl := top + fmod(t * 60.0, 40.0)
					while yl < r.position.y - 4.0:
						draw_circle(Vector2(xa, yl), 2.5, Color(fc[0].r, fc[0].g, fc[0].b, 0.8))
						yl += 40.0
				_:
					# catena a maglie (ferro scuro; arrugginita e con alghe nella città sommersa)
					var yy := top
					var k := 0
					while yy < r.position.y - 4.0:
						if k % 2 == 0:
							draw_rect(Rect2(xa - 4, yy, 8, 12), Color(0.05, 0.04, 0.04, 0.95), false, 4.0)
							draw_rect(Rect2(xa - 4, yy, 8, 12), cc, false, 2.0)
						else:
							draw_line(Vector2(xa, yy - 1), Vector2(xa, yy + 12.0), Color(0.05, 0.04, 0.04, 0.95), 5.0)
							draw_line(Vector2(xa, yy - 1), Vector2(xa, yy + 12.0), cc, 2.5)
						if world == 4 and k % 5 == 2:
							draw_colored_polygon(PackedVector2Array([Vector2(xa, yy), Vector2(xa + 9, yy + 4), Vector2(xa + 2, yy + 14)]), Color(0.2, 0.55, 0.35, 0.85))
						yy += 10.0; k += 1

## Colore dei frammenti dei blocchi che si rompono e dei ponti che crollano (materiale del mondo).
const BREAK_COL := {-1: Color(0.4, 0.25, 0.2), 0: Color(0.4, 0.22, 0.16), 1: Color(0.72, 0.87, 1.0),
	2: Color(0.32, 0.45, 0.3), 3: Color(0.5, 0.53, 0.6), 4: Color(0.38, 0.52, 0.47)}

## Blocco che si rompe: un pezzo del materiale del mondo con crepe accese che si allargano man mano che si rovina.
func _draw_block(r: Rect2, life := 1.0) -> void:
	var fc := _fc()
	draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.3))
	var ftx: Texture2D = Tex.t("fill_%d" % _wi())
	if ftx != null:
		Tex.nine(self, ftx, r, [0, 0, 0, 0], FILL_S * 0.7)
	draw_rect(r, Color(0, 0, 0, 0.18))
	var c := r.get_center()
	var dmg := 1.0 - life
	var arms := [Vector2(-0.45, -0.4), Vector2(0.4, -0.3), Vector2(0.1, 0.45), Vector2(-0.3, 0.35)]
	var glow: Color = fc[3]
	for v in arms:
		var tip: Vector2 = c + v * r.size * (0.5 + 0.5 * dmg)
		var mid: Vector2 = c + v * r.size * 0.3 + Vector2(v.y, -v.x) * 6.0
		draw_polyline(PackedVector2Array([c, mid, tip]), Color(0.02, 0.02, 0.02, 0.9), 4.0 + 2.0 * dmg, true)
		draw_polyline(PackedVector2Array([c, mid, tip]), Color(glow.r, glow.g, glow.b, 0.5 + 0.5 * dmg), 1.5 + 1.0 * dmg, true)
	draw_rect(r, fc[1], false, 3.0)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3.0), fc[0])

func _draw_plat(r: Rect2, a: float, ci: CanvasItem = null) -> void:
	var c := ci if ci != null else self
	_draw_thin(c, Rect2(r.position, Vector2(r.size.x, maxf(r.size.y, 14.0))), a)

# =================================================================== ombre proiettate

## Da dove arriva la luce di ogni mondo (sopra l'arena, dietro): le ombre si allungano verso il basso e
## si aprono a ventaglio. Danno profondità senza aggiungere disegni. [punto luce, forza dell'ombra]
const LIGHT := {
	-1: [Vector2(560, -520), 0.55], 0: [Vector2(420, -480), 0.6], 1: [Vector2(700, -560), 0.5],
	2: [Vector2(560, -440), 0.55], 3: [Vector2(840, -520), 0.6], 4: [Vector2(560, -600), 0.5],
}
const SHADOW_LEN := 900.0

func _shadow_of(poly: PackedVector2Array, L: Vector2) -> void:
	var pts := PackedVector2Array()
	for p in poly:
		pts.append(p)
		pts.append(p + (p - L).normalized() * SHADOW_LEN)
	var hull := Geometry2D.convex_hull(pts)
	if hull.size() < 3:
		return
	hull.remove_at(hull.size() - 1)
	var cols := PackedColorArray()
	# piena vicino al blocco, sfuma lontano
	var c0 := poly[0]
	var ymin := 1e9
	for p in poly: ymin = minf(ymin, p.y)
	for h in hull:
		var near := false
		for p in poly:
			if p.distance_squared_to(h) < 1.0:
				near = true
				break
		cols.append(Color(0, 0, 0, 1.0 if near else 0.0))
	shadows.draw_polygon(hull, cols)

func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

func _draw_shadows() -> void:
	if data.is_empty():
		return
	var lc: Array = LIGHT[world if LIGHT.has(world) else -1]
	var L: Vector2 = lc[0]
	shadow_grp.self_modulate = Color(1, 1, 1, lc[1])
	for o in pieces:
		if o.fall < 0.0:
			_shadow_of(o.poly, L)
	for o in blocks:
		if o.alive:
			_shadow_of(_rect_poly(o.rect), L)
	for o in plats:
		if o.kind == "plat" and o.fall < 0.0:
			_shadow_of(_rect_poly(Rect2(o.rect.position, Vector2(o.rect.size.x, maxf(o.rect.size.y, 14.0)))), L)
	for f in feats:
		if f.k == "mover":
			_shadow_of(_rect_poly(Rect2(f.cur, Vector2(f.rect.size.x, 14.0))), L)
		elif f.k == "crumble" and f.get("state", "") != "broken":
			_shadow_of(_rect_poly(Rect2(f.rect.position, Vector2(f.rect.size.x, 16.0))), L)

# =================================================================== disegno animato (dietro ai personaggi)

func _draw_back() -> void:
	if data.is_empty():
		return
	var ci := back
	var fcb: Array = FLAT[world if FLAT.has(world) else -1]
	for bx in boxes:
		if not is_instance_valid(bx):
			continue
		var h := Maps.BOX / 2.0
		ci.draw_set_transform(bx.global_position + Vector2(5, 7), bx.rotation)
		ci.draw_rect(Rect2(-h, -h, h * 2, h * 2), Color(0, 0, 0, 0.3))
		ci.draw_set_transform(bx.global_position, bx.rotation)
		var ctx2: Texture2D = Tex.t("crate_%d" % _wi())
		if ctx2 != null:
			ci.draw_texture_rect(ctx2, Rect2(-h - 2, -h - 2, h * 2 + 4, h * 2 + 4), false)
		else:
			ci.draw_rect(Rect2(-h, -h, h * 2, h * 2), fcb[2])
		ci.draw_rect(Rect2(-h, -h, h * 2, h * 2), fcb[1], false, 2.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0)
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
				# binario della piattaforma mobile: si vede dove va
				var ra: Vector2 = f.base + Vector2(f.rect.size.x / 2, 7) - f.off
				var rb: Vector2 = f.base + Vector2(f.rect.size.x / 2, 7) + f.off
				var rc: Color = _fc()[1]
				rc.a = 0.45
				ci.draw_line(ra, rb, rc, 4.0)
				ci.draw_circle(ra, 6.0, rc); ci.draw_circle(rb, 6.0, rc)
				_draw_plat(Rect2(f.cur, f.rect.size), 1.0, ci)
			"crumble":
				if f.state != "broken":
					# ponte che crolla: pezzi del materiale del mondo staccati tra loro, con crepe (si capisce che non regge)
					var sh := Vector2(sin(t * 70.0) * 3.0, 0) if f.get("state", "") == "shaking" else Vector2.ZERO
					var bc: Color = BREAK_COL[world if BREAK_COL.has(world) else -1]
					var fr: Rect2 = f.rect
					var nseg := maxi(2, int(fr.size.x / 34.0))
					var sw := fr.size.x / nseg
					for k in nseg:
						var dy := sin(k * 2.3) * 1.5
						var seg := Rect2(fr.position + sh + Vector2(k * sw + 2.0, dy), Vector2(sw - 4.0, 16.0))
						var ftx2: Texture2D = Tex.t("fill_%d" % _wi())
						if ftx2 != null:
							Tex.nine(ci, ftx2, seg, [0, 0, 0, 0], FILL_S * 0.6)
						else:
							ci.draw_rect(seg, bc)
						if f.get("state", "") == "shaking":
							ci.draw_rect(seg, Color(1, 0.35, 0.2, 0.45))
						ci.draw_line(seg.position + Vector2(sw * 0.3, 2), seg.position + Vector2(sw * 0.5, 13), Color(0, 0, 0, 0.7), 2.0)
						ci.draw_rect(seg, _fc()[1], false, 2.0)
						ci.draw_line(seg.position, Vector2(seg.end.x, seg.position.y), _fc()[0], 2.0)
			"conveyor":
				var r: Rect2 = f.rect
				var ctx: Texture2D = Tex.t("conveyor")
				var cs := (r.size.y + 22.0) / ctx.get_height()
				Tex.nine(ci, ctx, Rect2(r.position.x - 6, r.position.y - 4, r.size.x + 12, ctx.get_height() * cs), [110, 0, 110, 0], cs)
				var off := fmod(t * f.speed, 40.0)
				var x := r.position.x - 40.0 + off
				while x < r.end.x:
					if x > r.position.x + 8 and x < r.end.x - 16:
						var d := signf(f.speed)
						ci.draw_polyline(PackedVector2Array([Vector2(x, r.position.y - 1), Vector2(x + 7 * d, r.position.y + 3), Vector2(x, r.position.y + 7)]), Color(1.0, 0.7, 0.2, 0.9), 2.5)
					x += 40.0
			"crusher":
				# pressa d'acciaio dipinta: asta e testa con le strisce di pericolo; prima di battere lampeggia e mostra dove cade
				var cr := _crusher_rect(f)
				var head := Rect2(f.x - f.w / 2.0, cr.end.y - 34.0, f.w, 34.0)
				var rod: Texture2D = Tex.t("press_rod")
				var ph: Texture2D = Tex.t("press_head")
				var rl := maxf(0.0, head.position.y - f.top + 6.0)
				if rod != null and rl > 0.0:
					Tex.nine(ci, rod, Rect2(f.x - 12, f.top, 24, rl), [0, 40, 0, 40], 24.0 / rod.get_width())
				if ph != null:
					var hh2: float = f.w * ph.get_height() / ph.get_width()
					ci.draw_texture_rect(ph, Rect2(head.position.x, head.end.y - hh2, f.w, hh2), false)
				else:
					ci.draw_rect(head, Color(0.75, 0.76, 0.8))
				if f.get("st", "") == "warn":
					var a := 0.5 + 0.5 * sin(t * 30.0)
					ci.draw_rect(Rect2(f.x - f.w / 2, cr.end.y, f.w, f.bottom - cr.end.y), Color(1, 0.25, 0.1, 0.22 * a))
					ci.draw_rect(head, Color(1, 0.3, 0.1, 0.6 * a))
			"vent":
				# griglia del fuoco (nella stazione: ugello del propulsore); avviso = fiammella che trema, poi colonna di fuoco
				var p: Vector2 = f.pos
				var stv: String = f.get("st", "")
				var vtx: Texture2D = Tex.t("vent")
				if vtx != null:
					ci.draw_texture_rect(vtx, Rect2(p.x - 32, p.y - 18, 64, 64.0 * vtx.get_height() / vtx.get_width()), false)
				else:
					ci.draw_rect(Rect2(p.x - 26, p.y - 12, 52, 12), Color(0.3, 0.3, 0.33))
				if stv == "warn":
					var fl := 10.0 + 6.0 * sin(t * 40.0)
					ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -16), p + Vector2(8, -16), p + Vector2(0, -16 - fl)]), Color(1.0, 0.75, 0.2))
					ci.draw_rect(Rect2(p.x - 36, p.y - f.h, 72, f.h - 16), Color(1, 0.5, 0.1, 0.08 + 0.06 * sin(t * 30.0)))
				elif stv == "fire":
					var hh: float = f.h - 16.0
					for k in 3:
						var wv := 30.0 - k * 9.0 + sin(t * 25.0 + k) * 4.0
						var cc: Color = [Color(1.0, 0.45, 0.1), Color(1.0, 0.7, 0.2), Color(1.0, 0.95, 0.6)][k]
						ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-wv, -16), p + Vector2(wv, -16), p + Vector2(wv * 0.5, -16 - hh * (1.0 - k * 0.2)), p + Vector2(-wv * 0.5, -16 - hh * (1.0 - k * 0.2))]), cc)
			"icicle":
				if f.get("state", "") in ["hang", "shake"]:
					var sh2 := Vector2(sin(t * 60.0) * 2.5, 0) if f.get("state", "") == "shake" else Vector2.ZERO
					var b: Vector2 = f.pos + sh2
					var itx: Texture2D = Tex.t("icicle")
					if itx != null:
						ci.draw_texture_rect(itx, Rect2(b.x - 17, b.y - 4, 34, 34.0 * itx.get_height() / itx.get_width()), false)
					else:
						ci.draw_colored_polygon(PackedVector2Array([b + Vector2(-16, 0), b + Vector2(16, 0), b + Vector2(0, 52)]), Color(0.9, 0.97, 1.0))
			"pad":
				# trampolino piatto: molla gialla che si schiaccia quando lancia
				var p2: Vector2 = f.pos
				var sq: float = f.squash
				var hp2 := 14.0 * (1.0 - sq * 0.5)
				ci.draw_rect(Rect2(p2.x - 30, p2.y - 6, 60, 6), Color(0.3, 0.3, 0.33))
				for k in 3:
					ci.draw_line(Vector2(p2.x - 18 + k * 18, p2.y - 6), Vector2(p2.x - 18 + k * 18, p2.y - 6 - hp2), Color(0.5, 0.5, 0.55), 3.0)
				ci.draw_rect(Rect2(p2.x - 34, p2.y - 12 - hp2, 68, 8), Color(1.0, 0.85, 0.2))
			"portal":
				# l'entrata risucchia (vortice scuro, frecce verso dentro), l'uscita spinge fuori (anello pieno,
				# freccia grande nella direzione in cui si esce); la coppia ha lo stesso colore
				for e in [[f.a, f.da, true], [f.b, f.db, false]]:
					var pp: Vector2 = e[0]
					var pc2: Color = f.c
					var dr: Vector2 = e[1]
					var one: bool = f.get("one", false)
					var is_entry: bool = (not one) or e[2]
					var is_exit: bool = (not one) or not e[2]
					ci.draw_circle(pp, PORTAL_R + 4.0, Color(pc2.r * 0.12, pc2.g * 0.12, pc2.b * 0.16, 0.95))
					var ptx: Texture2D = Tex.t("portal_metal" if world == 3 else "portal_stone")
					if ptx != null:
						var pw := (PORTAL_R + 16.0) * 2.0
						ci.draw_texture_rect(ptx, Rect2(pp.x - pw / 2, pp.y - pw / 2 - 2, pw, pw * ptx.get_height() / ptx.get_width()), false, Color(1, 1, 1).lerp(pc2, 0.3))
					ci.draw_circle(pp, PORTAL_R - 3.0, Color(pc2.r * 0.1, pc2.g * 0.1, pc2.b * 0.14, 0.95))
					if is_entry and not is_exit:
						# vortice che gira verso il centro + 4 frecce che puntano dentro
						for kk in 3:
							var ph := fmod(t * 0.9 + kk / 3.0, 1.0)
							var rr2 := (PORTAL_R - 4.0) * (1.0 - ph)
							ci.draw_arc(pp, rr2, -t * 5.0 + kk * 2.0, -t * 5.0 + kk * 2.0 + TAU * 0.65, 18, Color(pc2.r, pc2.g, pc2.b, 0.9 * (1.0 - ph * 0.6)), 3.0, true)
						for q in 4:
							var dq := Vector2.from_angle(q * TAU / 4.0 + PI / 4.0)
							var bp := pp + dq * (PORTAL_R + 13.0 - 4.0 * fmod(t * 2.0, 1.0))
							ci.draw_colored_polygon(PackedVector2Array([bp - dq * 9.0, bp + dq.orthogonal() * 6.0, bp - dq.orthogonal() * 6.0]), pc2)
					else:
						# anelli che escono + freccia grande verso cui si viene sparati
						for kk in 2:
							var ph2 := fmod(t * 1.2 + kk * 0.5, 1.0)
							ci.draw_arc(pp, 6.0 + (PORTAL_R - 4.0) * ph2, 0, TAU, 20, Color(pc2.r, pc2.g, pc2.b, 0.9 * (1.0 - ph2)), 3.0, true)
						ci.draw_circle(pp, 7.0, pc2)
						var tip := pp + dr * (PORTAL_R + 26.0 + 3.0 * sin(t * 6.0))
						var base2 := pp + dr * (PORTAL_R + 6.0)
						ci.draw_colored_polygon(PackedVector2Array([tip, base2 + dr.orthogonal() * 13.0, base2 - dr.orthogonal() * 13.0]), Color(0, 0, 0, 0.6))
						ci.draw_colored_polygon(PackedVector2Array([tip - dr * 3.0, base2 + dr.orthogonal() * 10.0 + dr * 1.5, base2 - dr.orthogonal() * 10.0 + dr * 1.5]), pc2)
					ci.draw_arc(pp, PORTAL_R + 4.0, 0, TAU, 32, Color(pc2.r, pc2.g, pc2.b, 0.85), 3.0, true)
			"vine":
				var vt2: Texture2D = Tex.t("vine")
				var L: float = f.bottom - f.top
				var vw2 := 34.0
				var sway := sin(t * 1.5) * 0.05
				ci.draw_set_transform(Vector2(f.x, f.top), sway, Vector2.ONE)
				ci.draw_texture_rect(vt2, Rect2(-vw2 / 2, 0, vw2, L), false)
				ci.draw_set_transform(Vector2.ZERO)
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
				var lt: Texture2D = Tex.t("laser")
				var a3: Vector2 = f.a
				var b3: Vector2 = f.b
				var dirv: Vector2 = (b3 - a3).normalized()
				for e2 in [[a3, dirv], [b3, -dirv]]:
					Tex.draw_centered(ci, lt, e2[0] - e2[1] * 14.0, 44.0, (e2[1] as Vector2).angle())
					ci.draw_circle(e2[0], 6.0, Color(1, 0.25, 0.3, 1.0 if f.get("on", false) else 0.35))
			"bubbles":
				var r3: Rect2 = f.rect
				for k in 12:
					var y3 := r3.end.y - fmod(t * 260.0 + k * 47.0, r3.size.y)
					var x3 := r3.position.x + r3.size.x * 0.5 + sin(t * 3.0 + k) * 22.0
					ci.draw_arc(Vector2(x3, y3), 4.0 + (k % 3) * 2.0, 0, TAU, 12, Color(0.7, 0.95, 1.0, 0.7), 1.5, true)
				# bocchetta piatta in fondo alla colonna, e la colonna appena visibile
				ci.draw_rect(r3, Color(0.6, 1.0, 1.0, 0.05))
				var btx: Texture2D = Tex.t("bubble_vent")
				if btx != null:
					ci.draw_texture_rect(btx, Rect2(r3.get_center().x - 40, r3.end.y - 30, 80, 80.0 * btx.get_height() / btx.get_width()), false)
				else:
					ci.draw_rect(Rect2(r3.get_center().x - 30, r3.end.y - 10, 60, 10), Color(0.85, 0.95, 1.0))
	# rocce che cadono e avvisi
	for r4 in rocks:
		if r4.warn > 0.0:
			var a4 := 0.4 + 0.4 * sin(t * 30.0)
			ci.draw_line(Vector2(r4.pos.x, 44), Vector2(r4.pos.x, Maps.surface_below(data, r4.pos)), Color(1, 0.4, 0.3, 0.12 * a4), 26.0)
			ci.draw_circle(r4.pos + Vector2(0, 10), 8.0, Color(1, 0.4, 0.3, a4))
			continue
		if r4.kind == "icicle":
			var b4: Vector2 = r4.pos
			var it2: Texture2D = Tex.t("icicle")
			ci.draw_texture_rect(it2, Rect2(b4.x - 15, b4.y - 34, 30, 30 * it2.get_height() / it2.get_width()), false)
		else:
			Tex.draw_centered(ci, Tex.t("column"), r4.pos, r4.r * 2.6, r4.rot)

func _hazard_stripes_on(ci: CanvasItem, r: Rect2) -> void:
	var x := r.position.x
	var i := 0
	while x < r.end.x:
		var w := minf(14.0, r.end.x - x)
		ci.draw_rect(Rect2(x, r.position.y, w, r.size.y), Color(1.0, 0.75, 0.1) if i % 2 == 0 else Color(0.08, 0.06, 0.05))
		x += w; i += 1

## Barile esplosivo piatto: rosso con la fascia e il simbolo; lampeggia quando viene colpito, appare piano quando torna.
func _draw_barrel(ci: CanvasItem, o: Dictionary) -> void:
	var r: Rect2 = o.rect
	var a := 1.0
	if o.get("spawn_t", 0.0) > 0.0:
		o.spawn_t = maxf(0.0, o.spawn_t - get_physics_process_delta_time())
		a = 1.0 - o.spawn_t
	var tx: Texture2D = Tex.t("barrel_%d" % _wi())
	if tx != null:
		# barile dipinto (simbolo dell'esplosione ben visibile); lampeggia bianco quando lo colpisci
		Tex.draw_fit(ci, tx, r.grow(4.0), Color(1, 1, 1, a).lerp(Color(2, 2, 2, a), o.hit))
		return
	var body := Color(0.86, 0.18, 0.16, a).lerp(Color(1, 1, 1, a), o.hit)
	ci.draw_rect(Rect2(r.position + Vector2(4, 0), r.size - Vector2(8, 0)), body)
	var c := r.get_center()
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11), c + Vector2(11, 8), c + Vector2(-11, 8)]), Color(1, 0.9, 0.3, a))

# =================================================================== disegno davanti (liquidi, nebbia, tormenta)

func _draw_front() -> void:
	if data.is_empty():
		return
	var ci := front
	# lampi sui bordi dove qualcuno è rimbalzato fuori
	for o in oob_fx:
		var k: float = 1.0 - o[1] / 0.6
		var pt: Vector2 = o[0]
		var horiz: bool = pt.y >= SIZE.y - 1.0 or pt.y <= 1.0
		var c: Color = o[2]
		for w in [34.0, 16.0, 6.0]:
			var al := k * (0.25 if w > 20 else (0.5 if w > 10 else 0.95))
			if horiz:
				ci.draw_line(pt + Vector2(-140, 0), pt + Vector2(140, 0), Color(1, 0.3, 0.3, al), w)
			else:
				ci.draw_line(pt + Vector2(0, -120), pt + Vector2(0, 120), Color(1, 0.3, 0.3, al), w)
		ci.draw_circle(pt, 26.0 * k, Color(c.r, c.g, c.b, 0.5 * k))
	var pit: Dictionary = data.get("pit", {})
	if pit.has("kind") and pit.kind in ["lava", "acid", "spikes"]:
		var r: Rect2 = pit.rect
		match pit.kind:
			"lava": _liquid(ci, r.position.y, r.position.x, r.end.x, Color(1.0, 0.42, 0.08), Color(1.0, 0.85, 0.35), 900.0)
			"acid": _liquid(ci, r.position.y, r.position.x, r.end.x, Color(0.25, 0.85, 0.3), Color(0.75, 1.0, 0.45), 900.0)
			"spikes":
				var st: Texture2D = Tex.t("ice_spikes")
				var sw := 110.0
				var shh := sw * st.get_height() / st.get_width()
				var x := r.position.x - 10.0
				while x < r.end.x:
					ci.draw_texture_rect(st, Rect2(x, r.position.y - 8, sw, shh), false)
					var top_c := Color(0.35, 0.55, 0.75)
					var bot_c := Color(0.05, 0.1, 0.2)
					var yy := r.position.y - 8 + shh - 2
					ci.draw_polygon(PackedVector2Array([Vector2(x, yy), Vector2(x + sw, yy), Vector2(x + sw, yy + 100), Vector2(x, yy + 100)]), PackedColorArray([top_c, top_c, bot_c, bot_c]))
					x += sw - 14.0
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
	var n := int((x1 - x0) / 20.0) + 1
	var surf := PackedVector2Array()
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		surf.append(Vector2(x, y + sin(t * 3.0 + x * 0.03) * 4.0 + sin(t * 5.3 + x * 0.071) * 2.5))
	var deep := Color(c.r * 0.35, c.g * 0.2, c.b * 0.15, 1.0)
	var mid := Color(c.r, c.g, c.b, 1.0)
	# alone sopra la superficie
	var g0 := Color(hi.r, hi.g, hi.b, 0.0)
	var g1 := Color(c.r, c.g, c.b, 0.35)
	ci.draw_polygon(PackedVector2Array([Vector2(x0, y - 70), Vector2(x1, y - 70), Vector2(x1, y), Vector2(x0, y)]), PackedColorArray([g0, g0, g1, g1]))
	# fascia luminosa vicino alla superficie, poi sempre più scuro
	var band := surf.duplicate()
	var cols := PackedColorArray()
	for i in surf.size(): cols.append(hi)
	for i in range(surf.size() - 1, -1, -1):
		band.append(Vector2(surf[i].x, y + 34))
		cols.append(mid)
	ci.draw_polygon(band, cols)
	ci.draw_polygon(PackedVector2Array([Vector2(x0, y + 34), Vector2(x1, y + 34), Vector2(x1, bottom), Vector2(x0, bottom)]), PackedColorArray([mid, mid, deep, deep]))
	# correnti che scorrono
	for k in 3:
		var dy := 46.0 + k * 26.0
		var pts := PackedVector2Array()
		for i in n + 1:
			var x2 := lerpf(x0, x1, float(i) / n)
			pts.append(Vector2(x2, y + dy + sin(t * (1.2 + k * 0.4) + x2 * (0.02 + k * 0.007)) * 6.0))
		ci.draw_polyline(pts, Color(hi.r, hi.g, hi.b, 0.28 - k * 0.07), 4.0 - k, true)
	# crosta scura che galleggia
	for k in int((x1 - x0) / 160.0):
		var cx := x0 + fposmod(k * 211.0 + t * (14.0 + k % 3 * 6.0), x1 - x0)
		var cy := y + 10.0 + sin(t * 2.0 + k) * 2.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - 22, cy), Vector2(cx - 8, cy - 4), Vector2(cx + 14, cy - 3), Vector2(cx + 24, cy + 2), Vector2(cx + 6, cy + 6), Vector2(cx - 16, cy + 5)]), Color(deep.r, deep.g, deep.b, 0.75))
	ci.draw_polyline(surf, Color(1, 1, 0.9, 0.9).lerp(hi, 0.5), 3.0, true)
	# bolle
	for k in int((x1 - x0) / 80.0):
		var bx := x0 + fmod(k * 131.0 + floor(t * 0.7 + k) * 53.0, x1 - x0)
		var ph := fmod(t * 0.7 + k * 0.37, 1.0)
		var br := 3.0 + ph * 7.0
		ci.draw_arc(Vector2(bx, y + 4 - ph * 12.0), br, 0, TAU, 14, Color(hi.r, hi.g, hi.b, 1.0 - ph), 2.0, true)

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
