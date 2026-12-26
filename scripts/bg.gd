extends Node2D
## Fondali dei 5 mondi, disegnati dal codice: cielo sfumato, sagome lontane, strutture vicine, luci,
## e particelle d'atmosfera (braci, neve, lucciole, stelle, bolle). Leggera parallasse con la camera.

const SIZE := Vector2(1600, 900)
var world := -1
var t := 0.0
var far: Node2D
var mid: Node2D
var anim: Node2D
var lights: Node2D
var seed_ := 1
var parts: Array = []

func _ready() -> void:
	z_as_relative = false
	z_index = -20
	far = Node2D.new(); add_child(far); far.draw.connect(_draw_far)
	mid = Node2D.new(); add_child(mid); mid.draw.connect(_draw_mid)
	lights = Node2D.new(); add_child(lights); lights.draw.connect(_draw_lights)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lights.material = m
	anim = Node2D.new(); add_child(anim); anim.draw.connect(_draw_anim)

func set_world(w: int, s: int) -> void:
	world = w
	seed_ = s
	parts.clear()
	var r := RandomNumberGenerator.new()
	r.seed = s
	for i in 70:
		parts.append({"p": Vector2(r.randf_range(-200, 1800), r.randf_range(-100, 1000)), "s": r.randf_range(0.5, 1.5), "ph": r.randf() * TAU})
	queue_redraw()
	far.queue_redraw(); mid.queue_redraw(); lights.queue_redraw()

func update_parallax(cam_pos: Vector2) -> void:
	var off := cam_pos - SIZE * 0.5
	far.position = off * 0.55
	mid.position = off * 0.25
	lights.position = off * 0.25

func _process(d: float) -> void:
	t += d
	anim.queue_redraw()
	if world == 0 or world == 2 or world == 3:
		lights.queue_redraw()

# ------------------------------------------------------------------ cielo (fisso)

func _draw() -> void:
	var top: Color
	var bot: Color
	match world:
		0: top = Color(0.07, 0.02, 0.03); bot = Color(0.42, 0.12, 0.04)
		1: top = Color(0.12, 0.3, 0.55); bot = Color(0.7, 0.88, 0.98)
		2: top = Color(0.02, 0.01, 0.06); bot = Color(0.1, 0.05, 0.17)
		3: top = Color(0.0, 0.0, 0.02); bot = Color(0.04, 0.05, 0.13)
		4: top = Color(0.08, 0.38, 0.46); bot = Color(0.0, 0.06, 0.12)
		_: top = Color(0.13, 0.13, 0.155); bot = Color(0.16, 0.16, 0.19)
	var r := Rect2(-600, -500, 2800, 1900)
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bot, bot]))
	if world == -1:
		var x := 0.0
		while x <= SIZE.x:
			var major := int(x) % 200 == 0
			draw_line(Vector2(x, 0), Vector2(x, SIZE.y), Color(1, 1, 1, 0.05 if major else 0.022), 2.0 if major else 1.0)
			x += 50.0
		var y := 0.0
		while y <= SIZE.y:
			var major2 := int(y) % 200 == 0
			draw_line(Vector2(0, y), Vector2(SIZE.x, y), Color(1, 1, 1, 0.05 if major2 else 0.022), 2.0 if major2 else 1.0)
			y += 50.0
	if world == 3:
		# stelle fisse e nebulose
		var rr := RandomNumberGenerator.new()
		rr.seed = seed_
		for i in 260:
			var p := Vector2(rr.randf_range(-500, 2100), rr.randf_range(-400, 1300))
			var s := rr.randf_range(0.6, 2.2)
			draw_circle(p, s, Color(1, 1, 1, rr.randf_range(0.3, 0.9)))
		for i in 7:
			var c := Vector2(rr.randf_range(-200, 1800), rr.randf_range(-200, 800))
			var col: Color = [Color(0.5, 0.2, 0.8), Color(0.2, 0.4, 0.9), Color(0.8, 0.2, 0.5)][i % 3]
			for k in 6:
				draw_circle(c + Vector2(k * 40 - 100, sin(k) * 50), 220.0 - k * 20, Color(col.r, col.g, col.b, 0.035))

# ------------------------------------------------------------------ sagome lontane

func _rng(k: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 31 + k
	return r

func _draw_far() -> void:
	var ci := far
	var r := _rng(1)
	match world:
		0:  # ciminiere, serbatoi, gru
			var c1 := Color(0.16, 0.05, 0.04)
			var x := -400.0
			while x < 2000:
				var w := r.randf_range(60, 160)
				var h := r.randf_range(200, 520)
				ci.draw_rect(Rect2(x, 900 - h, w, h + 400), c1)
				if r.randf() < 0.5:
					ci.draw_rect(Rect2(x + w * 0.3, 900 - h - 160, w * 0.25, 170), c1)
				# finestre accese
				for k in 6:
					if r.randf() < 0.5:
						ci.draw_rect(Rect2(x + r.randf_range(8, w - 18), 900 - h + r.randf_range(20, h - 20), 10, 6), Color(1.0, 0.55, 0.15, 0.6))
				x += w + r.randf_range(10, 80)
			# gru
			ci.draw_rect(Rect2(1150, 80, 20, 900), Color(0.12, 0.04, 0.03))
			ci.draw_rect(Rect2(700, 80, 700, 18), Color(0.12, 0.04, 0.03))
			for k in 20:
				ci.draw_line(Vector2(700 + k * 35, 80), Vector2(700 + k * 35 + 35, 98), Color(0.2, 0.07, 0.05), 3.0)
		1:  # montagne innevate a strati
			for layer in 3:
				var base := 600.0 + layer * 110.0
				var col := Color(0.55, 0.72, 0.88).lerp(Color(0.3, 0.48, 0.7), layer / 2.0)
				var pts := PackedVector2Array([Vector2(-600, 1400)])
				var x2 := -600.0
				var peaks := []
				while x2 < 2200:
					var h2 := r.randf_range(150, 420) * (1.0 - layer * 0.2)
					pts.append(Vector2(x2, base))
					pts.append(Vector2(x2 + 140, base - h2))
					peaks.append(Vector2(x2 + 140, base - h2))
					x2 += 280.0 + r.randf_range(-40, 80)
				pts.append(Vector2(2200, base))
				pts.append(Vector2(2200, 1400))
				ci.draw_colored_polygon(pts, col)
				for pk in peaks:
					ci.draw_colored_polygon(PackedVector2Array([pk, pk + Vector2(46, 70), pk + Vector2(14, 56), pk + Vector2(-10, 76), pk + Vector2(-44, 68)]), Color(0.95, 0.98, 1.0, 0.9 - layer * 0.2))
		2:  # alberi giganti in controluce
			for k in 9:
				var x3 := -300.0 + k * 260.0 + r.randf_range(-60, 60)
				var w3 := r.randf_range(50, 110)
				ci.draw_rect(Rect2(x3, -300, w3, 1600), Color(0.04, 0.02, 0.08))
				for j in 4:
					var y3 := r.randf_range(-100, 500)
					ci.draw_line(Vector2(x3 + w3 / 2, y3), Vector2(x3 + w3 / 2 + r.randf_range(-240, 240), y3 - 120), Color(0.04, 0.02, 0.08), 18.0)
			for k in 30:
				var p := Vector2(r.randf_range(-300, 1900), r.randf_range(-200, 700))
				ci.draw_circle(p, r.randf_range(60, 140), Color(0.06, 0.03, 0.12, 0.9))
		3:  # pianeta con atmosfera
			var pc := Vector2(1350, 1150)
			for k in 8:
				ci.draw_circle(pc, 720.0 + k * 14.0, Color(0.25, 0.55, 1.0, 0.05))
			ci.draw_circle(pc, 720.0, Color(0.1, 0.25, 0.5))
			for k in 6:
				ci.draw_arc(pc, 720.0 - 60 - k * 70, PI * 1.05, PI * 1.6, 40, Color(0.2, 0.45, 0.75, 0.6), 30.0)
			ci.draw_arc(pc, 718.0, PI, PI * 1.75, 64, Color(0.6, 0.85, 1.0, 0.9), 5.0)
			# luna
			ci.draw_circle(Vector2(250, 160), 70.0, Color(0.72, 0.7, 0.78))
			ci.draw_circle(Vector2(280, 150), 66.0, Color(0.0, 0.0, 0.02, 0.85))
		4:  # città sommersa: cupole, torri, archi
			var c4 := Color(0.06, 0.25, 0.32)
			var x4 := -400.0
			while x4 < 2000:
				var w4 := r.randf_range(90, 200)
				var h4 := r.randf_range(220, 560)
				ci.draw_rect(Rect2(x4, 900 - h4, w4, h4 + 400), c4)
				var kind := r.randi() % 3
				if kind == 0:
					ci.draw_circle(Vector2(x4 + w4 / 2, 900 - h4), w4 / 2, c4)
				elif kind == 1:
					ci.draw_colored_polygon(PackedVector2Array([Vector2(x4, 900 - h4), Vector2(x4 + w4 / 2, 900 - h4 - 140), Vector2(x4 + w4, 900 - h4)]), c4)
				for k in 4:
					var wy := 900 - h4 + 40 + k * 70
					if wy < 880:
						ci.draw_rect(Rect2(x4 + w4 * 0.3, wy, w4 * 0.4, 36), Color(0.02, 0.12, 0.17))
				x4 += w4 + r.randf_range(20, 90)

# ------------------------------------------------------------------ strutture vicine

func _draw_mid() -> void:
	var ci := mid
	var r := _rng(2)
	match world:
		0:
			# grande crogiolo che versa metallo fuso
			var cc := Vector2(380, 150)
			ci.draw_colored_polygon(PackedVector2Array([cc + Vector2(-120, -70), cc + Vector2(120, -70), cc + Vector2(90, 70), cc + Vector2(-90, 70)]), Color(0.13, 0.08, 0.07))
			ci.draw_rect(Rect2(cc.x - 130, cc.y - 80, 260, 18), Color(0.2, 0.12, 0.1))
			ci.draw_line(cc + Vector2(-140, -80), Vector2(cc.x - 160, -200), Color(0.1, 0.06, 0.05), 10.0)
			ci.draw_line(cc + Vector2(140, -80), Vector2(cc.x + 160, -200), Color(0.1, 0.06, 0.05), 10.0)
			# catene
			for k in 5:
				var x := 120.0 + k * 340.0 + r.randf_range(-40, 40)
				var l := r.randf_range(150, 330)
				for j in int(l / 20.0):
					ci.draw_arc(Vector2(x, 40 + j * 20), 7.0, 0, TAU, 10, Color(0.12, 0.07, 0.06), 4.0)
				ci.draw_arc(Vector2(x, 40 + l + 14), 14.0, 0, PI * 1.4, 14, Color(0.15, 0.09, 0.07), 6.0)
			# ingranaggi
			for k in 2:
				var gc := Vector2(1250 + k * 220, 260 + k * 120)
				var rad := 90.0 - k * 30.0
				var pts := PackedVector2Array()
				for i in 32:
					var a := i * TAU / 32.0
					pts.append(gc + Vector2.from_angle(a) * (rad + (14.0 if i % 4 < 2 else 0.0)))
				ci.draw_colored_polygon(pts, Color(0.12, 0.06, 0.05))
				ci.draw_circle(gc, rad * 0.35, Color(0.07, 0.03, 0.03))
		1:
			# scogliere di ghiaccio con cristalli
			for k in 6:
				var x2 := -100.0 + k * 330.0 + r.randf_range(-50, 50)
				var h2 := r.randf_range(250, 450)
				var pts2 := PackedVector2Array([Vector2(x2, 1000), Vector2(x2 + 20, 1000 - h2), Vector2(x2 + 70, 1000 - h2 - 60), Vector2(x2 + 150, 1000 - h2 + 30), Vector2(x2 + 190, 1000)])
				ci.draw_colored_polygon(pts2, Color(0.5, 0.75, 0.92, 0.75))
				ci.draw_polyline(pts2, Color(0.85, 0.96, 1.0, 0.8), 3.0)
			for k in 10:
				var p := Vector2(r.randf_range(0, 1600), r.randf_range(500, 860))
				var s := r.randf_range(20, 50)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 2), p + Vector2(s * 0.5, 0), p + Vector2(0, s * 0.4), p + Vector2(-s * 0.5, 0)]), Color(0.6, 0.95, 1.0, 0.55))
		2:
			# foglie giganti con venature al neon
			for k in 8:
				var base := Vector2(r.randf_range(-100, 1700), r.randf_range(100, 900))
				var ang := r.randf_range(-PI, 0)
				var l2 := r.randf_range(220, 420)
				var tip := base + Vector2.from_angle(ang) * l2
				var n2 := Vector2.from_angle(ang).orthogonal()
				var mid_ := base.lerp(tip, 0.5)
				var leaf := PackedVector2Array([base, mid_ + n2 * l2 * 0.22, tip, mid_ - n2 * l2 * 0.22])
				ci.draw_colored_polygon(leaf, Color(0.05, 0.12, 0.13, 0.95))
				var vc: Color = [Color(1.0, 0.3, 0.85), Color(0.3, 1.0, 0.7), Color(0.4, 0.6, 1.0)][k % 3]
				ci.draw_line(base, tip, Color(vc.r, vc.g, vc.b, 0.8), 2.5)
				for j in 5:
					var q := base.lerp(tip, 0.15 + j * 0.16)
					ci.draw_line(q, q + (n2 * 50.0 + (tip - base).normalized() * 30.0), Color(vc.r, vc.g, vc.b, 0.45), 1.5)
					ci.draw_line(q, q + (-n2 * 50.0 + (tip - base).normalized() * 30.0), Color(vc.r, vc.g, vc.b, 0.45), 1.5)
			# funghi luminosi giganti
			for k in 4:
				var fx := 150.0 + k * 420.0 + r.randf_range(-60, 60)
				var fh := r.randf_range(160, 300)
				ci.draw_line(Vector2(fx, 900), Vector2(fx, 900 - fh), Color(0.5, 0.6, 0.6, 0.6), 14.0)
				var cap := PackedVector2Array()
				for i in 17:
					var a2 := PI + i * PI / 16.0
					cap.append(Vector2(fx, 900 - fh) + Vector2(cos(a2) * 90.0, sin(a2) * 55.0))
				ci.draw_colored_polygon(cap, Color(0.55, 0.15, 0.6, 0.8))
		3:
			# travi della stazione e grandi oblò
			var c3 := Color(0.12, 0.13, 0.17)
			for k in 4:
				var x3 := -100.0 + k * 520.0
				ci.draw_rect(Rect2(x3, -100, 36, 1100), c3)
				for j in 14:
					ci.draw_line(Vector2(x3, j * 80 - 100), Vector2(x3 + 36, j * 80 - 60), Color(0.18, 0.19, 0.24), 3.0)
			ci.draw_rect(Rect2(-100, 120, 1800, 26), c3)
			ci.draw_rect(Rect2(-100, 620, 1800, 22), c3)
			for k in 7:
				var wc := Vector2(130 + k * 230, 380)
				ci.draw_arc(wc, 70.0, 0, TAU, 32, Color(0.2, 0.22, 0.28), 12.0)
				ci.draw_arc(wc, 62.0, -2.4, -1.4, 12, Color(0.6, 0.8, 1.0, 0.25), 4.0)
		4:
			# colonne e archi con alghe
			for k in 5:
				var x4 := -50.0 + k * 400.0 + r.randf_range(-30, 30)
				ci.draw_rect(Rect2(x4, 180, 60, 900), Color(0.05, 0.2, 0.25, 0.85))
				ci.draw_rect(Rect2(x4 - 14, 170, 88, 24), Color(0.06, 0.24, 0.3))
				if k < 4:
					ci.draw_arc(Vector2(x4 + 230, 190), 170.0, PI, TAU, 24, Color(0.05, 0.2, 0.25, 0.85), 30.0)
				for j in 6:
					var yy := 230 + j * 90
					ci.draw_line(Vector2(x4 + 5, yy), Vector2(x4 + 12, yy + 70), Color(0.15, 0.45, 0.3, 0.6), 4.0)

# ------------------------------------------------------------------ luci (additive)

func _glow(ci: CanvasItem, p: Vector2, rad: float, c: Color) -> void:
	for k in 5:
		var f := 1.0 - k / 5.0
		ci.draw_circle(p, rad * f, Color(c.r, c.g, c.b, c.a * 0.22))

func _draw_lights() -> void:
	var ci := lights
	match world:
		0:
			# colata dal crogiolo
			var fl := 0.85 + 0.15 * sin(t * 9.0)
			var cc := Vector2(380, 220)
			var pts := PackedVector2Array()
			for i in 12:
				var y := cc.y + i * 70.0
				pts.append(Vector2(cc.x + 60 + sin(t * 6.0 + i) * 4.0, y))
			for i in range(11, -1, -1):
				var y2 := cc.y + i * 70.0
				pts.append(Vector2(cc.x + 92 + sin(t * 5.0 + i * 1.3) * 4.0 + i * 1.5, y2))
			ci.draw_colored_polygon(pts, Color(1.0, 0.55, 0.12, 0.9 * fl))
			_glow(ci, Vector2(450, 600), 360.0, Color(1.0, 0.4, 0.1, 0.5 * fl))
			_glow(ci, Vector2(1200, 950), 600.0, Color(1.0, 0.35, 0.08, 0.6))
			_glow(ci, Vector2(400, 150), 160.0, Color(1.0, 0.7, 0.2, 0.6 * fl))
		1:
			# aurora
			for k in 3:
				var pts2 := PackedVector2Array()
				var pts3 := PackedVector2Array()
				for i in 30:
					var x := -200.0 + i * 70.0
					var y := 120.0 + k * 50.0 + sin(i * 0.4 + t * 0.4 + k) * 40.0
					pts2.append(Vector2(x, y))
					pts3.append(Vector2(x, y + 110))
				pts3.reverse()
				var poly := pts2 + pts3
				ci.draw_colored_polygon(poly, [Color(0.2, 1.0, 0.7, 0.12), Color(0.3, 0.8, 1.0, 0.1), Color(0.7, 0.5, 1.0, 0.08)][k])
			_glow(ci, Vector2(1300, 100), 300.0, Color(1.0, 1.0, 0.9, 0.35))
		2:
			var r := _rng(5)
			for k in 10:
				var p := Vector2(r.randf_range(0, 1600), r.randf_range(100, 880))
				var c: Color = [Color(1.0, 0.3, 0.85), Color(0.3, 1.0, 0.7), Color(0.3, 0.6, 1.0)][k % 3]
				_glow(ci, p, r.randf_range(90, 200) * (0.9 + 0.1 * sin(t * 2.0 + k)), Color(c.r, c.g, c.b, 0.35))
		3:
			var blink := 1.0 if fmod(t, 1.4) < 0.7 else 0.25
			for k in 7:
				_glow(ci, Vector2(130 + k * 230, 133), 40.0, Color(1.0, 0.3, 0.25, 0.6 * blink))
			_glow(ci, Vector2(1350, 450), 700.0, Color(0.2, 0.5, 1.0, 0.18))
		4:
			# raggi di luce dall'alto
			for k in 6:
				var x := 100.0 + k * 300.0 + sin(t * 0.3 + k) * 40.0
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x, -100), Vector2(x + 90, -100), Vector2(x + 260, 1000), Vector2(x + 60, 1000)]), Color(0.6, 1.0, 1.0, 0.05))

# ------------------------------------------------------------------ particelle d'atmosfera

func _draw_anim() -> void:
	var ci := anim
	match world:
		0:  # braci che salgono
			for q in parts:
				var y := 1000.0 - fmod(t * 90.0 * q.s + q.ph * 100.0, 1100.0)
				var x: float = q.p.x + sin(t * 2.0 + q.ph) * 30.0
				ci.draw_circle(Vector2(x, y), 2.0 * q.s, Color(1.0, 0.6 + 0.3 * sin(t * 5.0 + q.ph), 0.2, 0.8))
		1:  # neve
			for q in parts:
				var y2 := fmod(t * 60.0 * q.s + q.ph * 150.0, 1100.0) - 100.0
				var x2: float = q.p.x + sin(t * 0.8 + q.ph) * 40.0 - t * 15.0 * q.s
				x2 = fposmod(x2 + 200, 2000) - 200
				ci.draw_circle(Vector2(x2, y2), 2.5 * q.s, Color(1, 1, 1, 0.8))
		2:  # lucciole e spore
			for q in parts:
				var p: Vector2 = q.p + Vector2(sin(t * 0.7 + q.ph) * 40.0, cos(t * 0.5 + q.ph * 1.3) * 30.0)
				var a := 0.4 + 0.6 * maxf(0.0, sin(t * 2.5 + q.ph))
				var c := Color(0.6, 1.0, 0.5, a) if int(q.ph * 10) % 2 == 0 else Color(1.0, 0.5, 0.95, a)
				ci.draw_circle(p, 2.5 * q.s, c)
		3:  # stelle che brillano e detriti
			for i in 25:
				var q: Dictionary = parts[i]
				var a2 := 0.3 + 0.7 * maxf(0.0, sin(t * 3.0 + q.ph))
				ci.draw_circle(q.p, 1.8 * q.s, Color(1, 1, 1, a2))
			for i in range(25, 32):
				var q2: Dictionary = parts[i]
				var p2: Vector2 = q2.p + Vector2(t * 12.0 * q2.s, sin(t * 0.3 + q2.ph) * 20.0)
				p2.x = fposmod(p2.x + 200, 2000) - 200
				ci.draw_rect(Rect2(p2, Vector2(6, 3) * q2.s), Color(0.4, 0.42, 0.5, 0.8))
		4:  # bolle e alghe
			for q in parts:
				var y3 := 1000.0 - fmod(t * 70.0 * q.s + q.ph * 120.0, 1100.0)
				var x3: float = q.p.x + sin(t * 1.5 + q.ph) * 12.0
				ci.draw_arc(Vector2(x3, y3), 3.0 * q.s, 0, TAU, 10, Color(0.7, 0.95, 1.0, 0.45), 1.2)
			for k in 12:
				var bx := 40.0 + k * 140.0
				var pts := PackedVector2Array()
				for i in 9:
					pts.append(Vector2(bx + sin(t * 1.2 + i * 0.6 + k) * 6.0 * i * 0.4, 900 - i * 22.0))
				ci.draw_polyline(pts, Color(0.12, 0.4, 0.28, 0.8), 6.0, true)
			# pesci in banco
			for k in 9:
				var fp := Vector2(fposmod(t * 60.0 + k * 30.0, 2200.0) - 300.0, 240.0 + sin(t + k) * 20.0 + (k % 3) * 25.0)
				ci.draw_colored_polygon(PackedVector2Array([fp, fp + Vector2(-16, -6), fp + Vector2(-16, 6)]), Color(0.03, 0.15, 0.2, 0.8))
				ci.draw_colored_polygon(PackedVector2Array([fp + Vector2(-14, 0), fp + Vector2(-22, -5), fp + Vector2(-22, 5)]), Color(0.03, 0.15, 0.2, 0.8))
