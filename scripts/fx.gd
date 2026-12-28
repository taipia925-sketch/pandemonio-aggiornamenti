extends Node2D
## Effetti. Un'istanza "normale" (fumo, polvere, bossoli, detriti, schegge, numeri del danno, scie dello scatto)
## e una "additiva" luminosa (scintille, lampi, anelli, vampate).

var additive := false
var parts: Array[Dictionary] = []
const MAX := 900
const Robot := preload("res://scripts/robot.gd")

func setup(add_: bool) -> void:
	additive = add_
	if add_:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

func clear() -> void:
	parts.clear()

func _add(d: Dictionary) -> void:
	if parts.size() >= MAX:
		parts.pop_front()
	d.prev = d.p
	d.t = 0.0
	parts.append(d)

# ------------------------------------------------------------------ generatori

func spark(p: Vector2, dir: Vector2, n: int, c: Color, speed: float, spread: float) -> void:
	for i in n:
		var a := dir.angle() + randf_range(-spread, spread)
		var v := Vector2.from_angle(a) * speed * randf_range(0.35, 1.0)
		_add({"k": "spark", "p": p, "v": v, "life": randf_range(0.15, 0.38), "c": c.lightened(0.3), "s": randf_range(2.0, 3.5), "g": 900.0, "drag": 3.0})

func flash(p: Vector2, r: float, c: Color, life: float) -> void:
	if not G.flash_on():
		c.a *= 0.35
	_add({"k": "flash", "p": p, "v": Vector2.ZERO, "life": life, "c": c, "s": r, "g": 0.0, "drag": 0.0})

func ring(p: Vector2, r0: float, r1: float, c: Color, life: float, w: float, a: float) -> void:
	_add({"k": "ring", "p": p, "v": Vector2.ZERO, "life": life, "c": Color(c.r, c.g, c.b, a), "s": r0, "s1": r1, "w": w, "g": 0.0, "drag": 0.0})

func muzzle(p: Vector2, dir: Vector2, c: Color) -> void:
	_add({"k": "muzzle", "p": p, "v": Vector2.ZERO, "life": 0.07, "c": c.lightened(0.4), "s": 1.0, "dir": dir, "g": 0.0, "drag": 0.0})
	flash(p, 34.0, Color(c.r, c.g, c.b, 0.7), 0.06)
	spark(p, dir, 4, c, 500.0, 0.35)

## Schizzo d'impatto: gocce piene del colore del colpo, partono a ventaglio, si allungano con la velocità e
## cadono. Colore pieno (non luce): si vedono anche sugli sfondi chiari e non abbagliano.
func splash(p: Vector2, dir: Vector2, n: int, c: Color, speed := 520.0, spread := 0.9) -> void:
	for i in n:
		var a := dir.angle() + randf_range(-spread, spread)
		var v := Vector2.from_angle(a) * speed * randf_range(0.3, 1.0)
		_add({"k": "drop", "p": p, "v": v, "life": randf_range(0.25, 0.5), "c": c, "s": randf_range(2.2, 4.2), "g": 1300.0, "drag": 2.2})

func dust(p: Vector2, n: int, vx: float) -> void:
	for i in n:
		_add({"k": "smoke", "p": p + Vector2(randf_range(-10, 10), 0), "v": Vector2(vx * randf_range(0.4, 1.0) + randf_range(-90, 90), randf_range(-90, -20)),
			"life": randf_range(0.3, 0.55), "c": Color(0.75, 0.75, 0.8, 0.5), "s": randf_range(5, 10), "g": -60.0, "drag": 4.0})

func smoke(p: Vector2, n: int) -> void:
	for i in n:
		_add({"k": "smoke", "p": p + Vector2(randf_range(-14, 14), randf_range(-14, 14)), "v": Vector2(randf_range(-120, 120), randf_range(-160, -20)),
			"life": randf_range(0.5, 1.0), "c": Color(0.55, 0.55, 0.6, 0.45), "s": randf_range(10, 20), "g": -80.0, "drag": 2.5})

func shell(p: Vector2, v: Vector2) -> void:
	_add({"k": "shell", "p": p, "v": v, "life": 2.5, "c": Color(0.95, 0.75, 0.3), "s": 1.0, "g": 2200.0, "drag": 0.3,
		"rot": randf() * TAU, "av": randf_range(-25, 25), "bounce": 0.45, "clink": true})

func shards(p: Vector2, dir: Vector2, n: int, c: Color) -> void:
	for i in n:
		var poly := PackedVector2Array([Vector2(-4, -3), Vector2(5, -1), Vector2(-2, 4)])
		chunk(poly, p, Vector2.from_angle(dir.angle() + randf_range(-0.9, 0.9)) * randf_range(300, 700) + Vector2(0, -200), randf_range(-20, 20), c, 0.9)

func chunk(poly: PackedVector2Array, p: Vector2, v: Vector2, av: float, c: Color, life: float, glow := Color(0, 0, 0, 0)) -> void:
	_add({"k": "chunk", "p": p, "v": v, "life": life, "c": c, "s": 1.0, "g": 2000.0, "drag": 0.4, "poly": poly,
		"rot": randf() * TAU, "av": av, "bounce": 0.35, "glow": glow})

## Un pezzo dipinto che vola via (testa, gambe, cannone...). w = larghezza a schermo.
func part(tx: Texture2D, p: Vector2, v: Vector2, av: float, w: float, mod: Color, life: float) -> void:
	if tx == null:
		return
	_add({"k": "tex", "p": p, "v": v, "life": life, "c": mod, "s": w / tx.get_width(), "g": 2000.0, "drag": 0.4, "tx": tx,
		"rot": randf() * TAU, "av": av, "bounce": 0.4, "clink": true})

func number(p: Vector2, val: int, c: Color, big: bool) -> void:
	if not G.settings.get("numbers", false):
		return            # come nei giochi del genere: niente numeri, parlano barra ed effetti
	if G.hud != null and G.hud.main != null and G.hud.main.demo:
		return            # la partita dimostrativa dietro ai menu non sporca le scritte
	_add({"k": "num", "p": p + Vector2(randf_range(-12, 12), 0), "v": Vector2(randf_range(-60, 60), -420), "life": 0.85,
		"c": c.lightened(0.35), "s": 38.0 if big else 29.0, "g": 900.0, "drag": 1.5, "txt": str(val)})

func ghost(pl: Node) -> void:
	# scia dello scatto: copie trasparenti del robot vero (non più la vecchia forma geometrica)
	if pl.robot_opts.is_empty():
		return
	var o: Dictionary = pl.robot_opts.duplicate()
	o.flash = false
	_add({"k": "ghost", "p": pl.global_position + pl.R_AT, "v": Vector2.ZERO, "life": 0.2, "c": pl.col, "s": pl.RS, "g": 0.0, "drag": 0.0, "opts": o})

# ------------------------------------------------------------------ simulazione

func step(dt: float) -> void:
	if dt <= 0.0:
		return
	var space := get_world_2d().direct_space_state
	var i := 0
	while i < parts.size():
		var d: Dictionary = parts[i]
		d.prev = d.p
		d.t += dt
		if d.t >= d.life:
			parts.remove_at(i)
			continue
		d.v.y += d.g * dt
		d.v *= maxf(0.0, 1.0 - d.drag * dt)
		var np: Vector2 = d.p + d.v * dt
		if d.has("bounce"):
			var q := PhysicsRayQueryParameters2D.create(d.p, np + d.v.normalized() * 3.0, 1)
			var hit := space.intersect_ray(q)
			if hit:
				var n: Vector2 = hit.normal
				if n.length_squared() < 0.25:
					n = Vector2.UP   # il pezzetto è partito dentro un muro
				d.v = d.v.bounce(n) * d.bounce
				d.v.x *= 0.8
				d.av *= 0.6
				np = hit.position + n * 2.0
				if d.get("clink", false) and d.v.length() > 120.0:
					Sfx.play("shell", -14.0, 1.0, 0.15)
		d.p = np
		if d.has("av"):
			d.rot += d.av * dt
		i += 1

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var f := Engine.get_physics_interpolation_fraction()
	for d in parts:
		var k: float = d.t / d.life
		var p: Vector2 = (d.prev as Vector2).lerp(d.p, f)
		var c: Color = d.c
		match d.k:
			"spark":
				var tail: Vector2 = (d.v as Vector2) * 0.03
				draw_line(p - tail, p, Color(c.r, c.g, c.b, (1.0 - k)), d.s, true)
			"flash":
				var e := 1.0 - k
				draw_circle(p, d.s * (0.6 + 0.4 * k), Color(c.r, c.g, c.b, c.a * e * e * 0.65))
			"ring":
				var r: float = lerpf(d.s, d.s1, 1.0 - pow(1.0 - k, 3.0))
				draw_arc(p, r, 0, TAU, 40, Color(c.r, c.g, c.b, c.a * (1.0 - k)), d.w * (1.0 - k * 0.6), true)
			"muzzle":
				var dir: Vector2 = d.dir
				var n := dir.orthogonal()
				var l := 38.0 * (1.0 - k * 0.5)
				draw_colored_polygon(PackedVector2Array([p + n * 9.0, p + dir * l, p - n * 9.0, p - dir * 4.0]), Color(c.r, c.g, c.b, 0.9 * (1.0 - k)))
				draw_colored_polygon(PackedVector2Array([p + n * 4.0, p + dir * l * 0.6, p - n * 4.0]), Color(1, 1, 1, 1.0 - k))
			"drop":
				var dv: Vector2 = d.v
				var rr: float = d.s * (1.0 - k * 0.6)
				var st := dv * 0.018
				var aa := 1.0 if k < 0.6 else (1.0 - k) / 0.4
				draw_line(p - st, p, Color(c.r, c.g, c.b, aa), rr * 1.6, true)
				draw_circle(p, rr, Color(c.r, c.g, c.b, aa))
			"smoke":
				draw_circle(p, d.s * (1.0 + k * 1.4), Color(c.r, c.g, c.b, c.a * (1.0 - k)))
			"shell":
				var a := 1.0 if k < 0.8 else (1.0 - k) / 0.2
				draw_set_transform(p, d.rot)
				draw_rect(Rect2(-4, -2, 8, 4), Color(c.r, c.g, c.b, a))
				draw_set_transform(Vector2.ZERO)
			"tex":
				var a5 := 1.0 if k < 0.8 else (1.0 - k) / 0.2
				var txx: Texture2D = d.tx
				draw_set_transform(p, d.rot, Vector2(d.s, d.s))
				draw_texture(txx, -txx.get_size() / 2, Color(c.r, c.g, c.b, a5))
				draw_set_transform(Vector2.ZERO)
			"chunk":
				var a2 := 1.0 if k < 0.75 else (1.0 - k) / 0.25
				draw_set_transform(p, d.rot)
				var poly: PackedVector2Array = d.poly
				draw_colored_polygon(poly, Color(c.r, c.g, c.b, a2))
				var g: Color = d.glow
				if g.a > 0.0:
					draw_circle(Vector2.ZERO, 3.0, Color(g.r, g.g, g.b, a2))
				var q := poly.duplicate(); q.append(poly[0])
				var oc: Color = c.darkened(0.45)     # contorno del suo colore: un contorno nero li faceva sembrare spuntoni
				draw_polyline(q, Color(oc.r, oc.g, oc.b, a2 * 0.8), 1.2, true)
				draw_set_transform(Vector2.ZERO)
			"num":
				var a3 := 1.0 if k < 0.6 else (1.0 - k) / 0.4
				var sc := 1.0 + maxf(0.0, 0.35 - k) * 2.0
				var fs := int(d.s * sc)
				var txt: String = d.txt
				var font: Font = G.font_title
				var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
				var o := p - Vector2(w / 2.0, 0)
				draw_string_outline(font, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.05, 0.03, 0.08, a3))
				draw_string(font, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(c.r, c.g, c.b, a3))
			"ghost":
				var go: Dictionary = d.opts
				go.a = 0.3 * (1.0 - k)
				Robot.draw(self, d.p, d.s, go)
