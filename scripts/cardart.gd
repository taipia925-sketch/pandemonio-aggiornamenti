extends RefCounted
## Icone delle carte, disegnate a vettori (niente immagini esterne). Ogni icona sta in un quadrato di lato 2*s centrato in c.

static func _poly(ci: CanvasItem, pts: Array, c: Vector2, s: float, col: Color, fill := true, w := 4.0) -> void:
	var pp := PackedVector2Array()
	for p in pts:
		pp.append(c + (p as Vector2) * s)
	if fill:
		ci.draw_colored_polygon(pp, col)
	else:
		pp.append(pp[0])
		ci.draw_polyline(pp, col, w, true)

static func _l(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, s: float, col: Color, w := 5.0) -> void:
	ci.draw_line(c + a * s, c + b * s, col, w, true)

static func _star(ci: CanvasItem, c: Vector2, r: float, n: int, col: Color, inner := 0.45, rot := -PI / 2) -> void:
	var pp := PackedVector2Array()
	for i in n * 2:
		var rr := r if i % 2 == 0 else r * inner
		pp.append(c + Vector2.from_angle(rot + i * PI / n) * rr)
	ci.draw_colored_polygon(pp, col)

static func draw_icon(ci: CanvasItem, icon: String, c: Vector2, s: float, col: Color) -> void:
	var dk := col.darkened(0.55)
	var lw := maxf(2.0, s * 0.11)
	match icon:
		"barrel":
			ci.draw_rect(Rect2(c + Vector2(-0.9, -0.18) * s, Vector2(1.5, 0.36) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.95, -0.28) * s, Vector2(0.4, 0.56) * s), col.darkened(0.2))
			ci.draw_circle(c + Vector2(0.85, 0) * s, s * 0.14, Color(1, 1, 1, 0.9))
		"mag":
			for i in 4:
				ci.draw_rect(Rect2(c + Vector2(-0.55 + i * 0.3, -0.7) * s, Vector2(0.2, 1.1) * s), col)
				ci.draw_circle(c + Vector2(-0.45 + i * 0.3, -0.7) * s, s * 0.1, col.lightened(0.3))
			ci.draw_rect(Rect2(c + Vector2(-0.7, 0.5) * s, Vector2(1.4, 0.25) * s), dk)
		"hand":
			ci.draw_circle(c + Vector2(0, 0.2) * s, s * 0.45, col)
			for i in 4:
				ci.draw_rect(Rect2(c + Vector2(-0.4 + i * 0.22, -0.75) * s, Vector2(0.16, 0.7) * s), col)
			_l(ci, Vector2(-0.9, -0.3), Vector2(-0.6, -0.3), c, s, col.lightened(0.4), lw)
			_l(ci, Vector2(-0.9, 0.0), Vector2(-0.6, 0.0), c, s, col.lightened(0.4), lw)
		"trigger":
			ci.draw_arc(c + Vector2(0, 0.1) * s, s * 0.55, 0, TAU, 24, col, lw, true)
			_l(ci, Vector2(0, -0.2), Vector2(-0.15, 0.45), c, s, col, lw * 1.3)
			_l(ci, Vector2(0.5, -0.8), Vector2(0.8, -0.95), c, s, Color(1, 1, 1, 0.8), lw * 0.7)
			_l(ci, Vector2(0.6, -0.6), Vector2(0.95, -0.6), c, s, Color(1, 1, 1, 0.8), lw * 0.7)
		"heart":
			ci.draw_circle(c + Vector2(-0.33, -0.2) * s, s * 0.4, col)
			ci.draw_circle(c + Vector2(0.33, -0.2) * s, s * 0.4, col)
			_poly(ci, [Vector2(-0.72, -0.05), Vector2(0.72, -0.05), Vector2(0, 0.85)], c, s, col)
			ci.draw_circle(c + Vector2(-0.4, -0.3) * s, s * 0.1, Color(1, 1, 1, 0.7))
		"spring":
			var pts := PackedVector2Array()
			for i in 13:
				pts.append(c + Vector2(-0.5 if i % 2 == 0 else 0.5, 0.75 - i * 0.12) * s)
			ci.draw_polyline(pts, col, lw, true)
			ci.draw_rect(Rect2(c + Vector2(-0.7, 0.75) * s, Vector2(1.4, 0.18) * s), dk)
			ci.draw_rect(Rect2(c + Vector2(-0.7, -0.85) * s, Vector2(1.4, 0.18) * s), col)
		"wing":
			for k in 3:
				_poly(ci, [Vector2(-0.8, 0.5 - k * 0.1), Vector2(0.8, -0.7 + k * 0.35), Vector2(0.4, 0.2 + k * 0.1)], c, s, col.lightened(k * 0.15))
		"boot":
			_poly(ci, [Vector2(-0.4, -0.8), Vector2(0.1, -0.8), Vector2(0.1, 0.2), Vector2(0.8, 0.35), Vector2(0.8, 0.65), Vector2(-0.4, 0.65)], c, s, col)
			_poly(ci, [Vector2(-0.4, 0.4), Vector2(-0.95, 0.25), Vector2(-0.95, 0.85), Vector2(-0.4, 0.7)], c, s, Color(1, 0.6, 0.2))
		"dash":
			for k in 3:
				_l(ci, Vector2(-0.9, -0.4 + k * 0.4), Vector2(-0.1, -0.4 + k * 0.4), c, s, Color(col.r, col.g, col.b, 0.5 + k * 0.2), lw)
			_poly(ci, [Vector2(0.0, -0.6), Vector2(0.9, 0.0), Vector2(0.0, 0.6)], c, s, col)
		"bounce":
			var pts := PackedVector2Array([c + Vector2(-0.85, -0.7) * s, c + Vector2(-0.3, 0.6) * s, c + Vector2(0.25, -0.4) * s, c + Vector2(0.8, 0.5) * s])
			ci.draw_polyline(pts, col, lw, true)
			ci.draw_rect(Rect2(c + Vector2(-0.95, 0.65) * s, Vector2(1.9, 0.15) * s), dk)
			ci.draw_circle(c + Vector2(0.8, 0.5) * s, s * 0.16, Color(1, 1, 1))
		"ball":
			ci.draw_circle(c, s * 0.7, dk.lightened(0.2))
			ci.draw_circle(c + Vector2(-0.2, -0.2) * s, s * 0.25, col)
			ci.draw_arc(c, s * 0.7, 0, TAU, 28, col, lw * 0.7, true)
		"shield":
			_poly(ci, [Vector2(0, -0.85), Vector2(0.7, -0.55), Vector2(0.6, 0.3), Vector2(0, 0.85), Vector2(-0.6, 0.3), Vector2(-0.7, -0.55)], c, s, col)
			_poly(ci, [Vector2(0, -0.6), Vector2(0.45, -0.4), Vector2(0.38, 0.2), Vector2(0, 0.55)], c, s, col.lightened(0.35))
		"shield_big":
			ci.draw_arc(c, s * 0.85, PI * 0.7, PI * 2.3, 30, col, lw * 1.5, true)
			ci.draw_arc(c, s * 0.55, PI * 0.7, PI * 2.3, 30, col.lightened(0.3), lw, true)
			ci.draw_circle(c, s * 0.2, col)
		"fist":
			ci.draw_rect(Rect2(c + Vector2(-0.6, -0.5) * s, Vector2(1.0, 0.9) * s), col)
			for i in 4:
				_l(ci, Vector2(0.4, -0.5 + i * 0.25), Vector2(0.55, -0.5 + i * 0.25), c, s, dk, lw * 0.6)
			for k in 3:
				_l(ci, Vector2(0.65, -0.4 + k * 0.4), Vector2(0.95, -0.5 + k * 0.5), c, s, Color(1, 1, 1, 0.8), lw * 0.6)
		"feather":
			_poly(ci, [Vector2(0.7, -0.85), Vector2(0.3, 0.2), Vector2(-0.6, 0.7), Vector2(-0.2, -0.2)], c, s, col)
			_l(ci, Vector2(0.7, -0.85), Vector2(-0.8, 0.9), c, s, dk, lw * 0.6)
		"anvil":
			_poly(ci, [Vector2(-0.9, -0.5), Vector2(0.6, -0.5), Vector2(0.9, -0.2), Vector2(0.3, 0.0), Vector2(0.3, 0.4), Vector2(0.6, 0.7), Vector2(-0.6, 0.7), Vector2(-0.3, 0.4), Vector2(-0.3, 0.0), Vector2(-0.9, -0.2)], c, s, col)
		"hourglass":
			_poly(ci, [Vector2(-0.6, -0.85), Vector2(0.6, -0.85), Vector2(0.08, 0), Vector2(0.6, 0.85), Vector2(-0.6, 0.85), Vector2(-0.08, 0)], c, s, col, false, lw)
			_poly(ci, [Vector2(-0.35, 0.75), Vector2(0.35, 0.75), Vector2(0, 0.35)], c, s, col)
			_poly(ci, [Vector2(-0.3, -0.55), Vector2(0.3, -0.55), Vector2(0, -0.2)], c, s, col)
		"armor":
			_poly(ci, [Vector2(-0.8, -0.6), Vector2(-0.3, -0.8), Vector2(0, -0.6), Vector2(0.3, -0.8), Vector2(0.8, -0.6), Vector2(0.6, 0.1), Vector2(0.5, 0.8), Vector2(-0.5, 0.8), Vector2(-0.6, 0.1)], c, s, col)
			_l(ci, Vector2(0, -0.5), Vector2(0, 0.7), c, s, dk, lw * 0.6)
		"plus":
			ci.draw_rect(Rect2(c + Vector2(-0.25, -0.8) * s, Vector2(0.5, 1.6) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.8, -0.25) * s, Vector2(1.6, 0.5) * s), col)
		"ghost":
			ci.draw_circle(c + Vector2(0, -0.2) * s, s * 0.55, Color(col.r, col.g, col.b, 0.8))
			_poly(ci, [Vector2(-0.55, -0.2), Vector2(0.55, -0.2), Vector2(0.55, 0.8), Vector2(0.3, 0.55), Vector2(0.1, 0.8), Vector2(-0.1, 0.55), Vector2(-0.3, 0.8), Vector2(-0.55, 0.55)], c, s, Color(col.r, col.g, col.b, 0.8))
			ci.draw_circle(c + Vector2(-0.2, -0.25) * s, s * 0.1, dk)
			ci.draw_circle(c + Vector2(0.2, -0.25) * s, s * 0.1, dk)
		"shards":
			ci.draw_rect(Rect2(c + Vector2(-0.95, -0.9) * s, Vector2(0.2, 1.8) * s), dk)
			for k in 3:
				var a := -0.6 + k * 0.6
				_poly(ci, [Vector2(-0.7, 0), Vector2.from_angle(a) * 0.9 + Vector2(-0.1, 0) + Vector2.from_angle(a + 1.6) * 0.1, Vector2.from_angle(a) * 0.9 + Vector2(-0.1, 0) - Vector2.from_angle(a + 1.6) * 0.1], c, s, col)
		"recoil":
			ci.draw_rect(Rect2(c + Vector2(-0.2, -0.15) * s, Vector2(0.9, 0.3) * s), col)
			_poly(ci, [Vector2(-0.3, -0.5), Vector2(-0.9, 0), Vector2(-0.3, 0.5)], c, s, Color(1, 0.6, 0.2))
		"last":
			ci.draw_rect(Rect2(c + Vector2(-0.2, -0.6) * s, Vector2(0.4, 1.3) * s), col)
			ci.draw_circle(c + Vector2(0, -0.6) * s, s * 0.2, col)
			_star(ci, c + Vector2(0.55, -0.55) * s, s * 0.35, 4, Color(1, 1, 1))
		"line":
			_l(ci, Vector2(-0.9, 0), Vector2(0.9, 0), c, s, col, lw)
			ci.draw_circle(c + Vector2(0.75, 0) * s, s * 0.16, Color(1, 1, 1))
			for k in 3:
				_l(ci, Vector2(-0.8 + k * 0.5, -0.3), Vector2(-0.8 + k * 0.5, 0.3), c, s, dk, lw * 0.5)
		"clover":
			for k in 4:
				ci.draw_circle(c + Vector2.from_angle(k * PI / 2 + PI / 4) * s * 0.35, s * 0.33, col)
			_l(ci, Vector2(0, 0), Vector2(0.35, 0.9), c, s, col.darkened(0.2), lw * 0.7)
		"pulse":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.95, 0) * s, c + Vector2(-0.4, 0) * s, c + Vector2(-0.2, -0.7) * s, c + Vector2(0.1, 0.7) * s, c + Vector2(0.3, -0.3) * s, c + Vector2(0.45, 0) * s, c + Vector2(0.95, 0) * s]), col, lw, true)
		"shotgun":
			for k in 4:
				var a := -0.45 + k * 0.3
				ci.draw_circle(c + Vector2(-0.6, 0) * s + Vector2.from_angle(a) * s * 1.2, s * 0.13, col)
				_l(ci, Vector2(-0.8, 0), Vector2(-0.6, 0) + Vector2.from_angle(a) * 0.9, c, s, Color(col.r, col.g, col.b, 0.4), lw * 0.4)
		"eye":
			ci.draw_arc(c + Vector2(0, 0.55) * s, s * 1.0, -PI * 0.8, -PI * 0.2, 20, col, lw, true)
			ci.draw_arc(c + Vector2(0, -0.55) * s, s * 1.0, PI * 0.2, PI * 0.8, 20, col, lw, true)
			ci.draw_circle(c, s * 0.3, col)
			ci.draw_circle(c, s * 0.13, dk)
		"boom":
			_star(ci, c, s * 0.9, 9, Color(1, 0.55, 0.15), 0.55)
			_star(ci, c, s * 0.55, 9, Color(1, 0.9, 0.4), 0.55, 0.3)
		"drop":
			ci.draw_circle(c + Vector2(0, 0.25) * s, s * 0.5, col)
			_poly(ci, [Vector2(-0.45, 0.05), Vector2(0, -0.85), Vector2(0.45, 0.05)], c, s, col)
			ci.draw_circle(c + Vector2(-0.18, 0.2) * s, s * 0.12, Color(1, 1, 1, 0.6))
		"snow":
			for k in 3:
				var d := Vector2.from_angle(k * PI / 3)
				_l(ci, -d * 0.85, d * 0.85, c, s, col, lw)
				for sg in [-1.0, 1.0]:
					_l(ci, d * 0.5 * sg, d * 0.5 * sg + d.rotated(0.8) * 0.25 * sg, c, s, col, lw * 0.6)
					_l(ci, d * 0.5 * sg, d * 0.5 * sg + d.rotated(-0.8) * 0.25 * sg, c, s, col, lw * 0.6)
		"fang":
			_poly(ci, [Vector2(-0.6, -0.6), Vector2(-0.2, -0.6), Vector2(-0.4, 0.6)], c, s, Color(1, 1, 1))
			_poly(ci, [Vector2(0.2, -0.6), Vector2(0.6, -0.6), Vector2(0.4, 0.6)], c, s, Color(1, 1, 1))
			ci.draw_circle(c + Vector2(-0.4, 0.75) * s, s * 0.1, Color(1, 0.15, 0.2))
			ci.draw_arc(c + Vector2(0, -1.0) * s, s * 0.8, PI * 0.2, PI * 0.8, 16, col, lw, true)
		"portal":
			for k in 3:
				ci.draw_arc(c, s * (0.85 - k * 0.25), 0, TAU, 28, Color(col.r, col.g, col.b, 1.0 - k * 0.25), lw, true)
			ci.draw_circle(c, s * 0.12, Color(1, 1, 1))
		"boomerang":
			_poly(ci, [Vector2(-0.8, 0.5), Vector2(0, -0.6), Vector2(0.8, 0.5), Vector2(0.55, 0.65), Vector2(0, -0.15), Vector2(-0.55, 0.65)], c, s, col)
		"mine":
			ci.draw_circle(c + Vector2(0, 0.3) * s, s * 0.45, dk.lightened(0.15))
			ci.draw_rect(Rect2(c + Vector2(-0.8, 0.5) * s, Vector2(1.6, 0.25) * s), dk)
			ci.draw_circle(c + Vector2(0, 0.15) * s, s * 0.15, Color(1, 0.2, 0.2))
			for k in 3:
				_l(ci, Vector2(0, -0.2), Vector2(-0.4 + k * 0.4, -0.75), c, s, col, lw * 0.5)
		"mirror":
			_poly(ci, [Vector2(-0.5, -0.8), Vector2(0.5, -0.8), Vector2(0.5, 0.8), Vector2(-0.5, 0.8)], c, s, Color(col.r, col.g, col.b, 0.5))
			_l(ci, Vector2(-0.3, -0.4), Vector2(0.1, -0.7), c, s, Color(1, 1, 1, 0.9), lw * 0.6)
			_l(ci, Vector2(-0.3, 0.0), Vector2(0.3, -0.45), c, s, Color(1, 1, 1, 0.7), lw * 0.6)
			_poly(ci, [Vector2(-0.5, -0.8), Vector2(0.5, -0.8), Vector2(0.5, 0.8), Vector2(-0.5, 0.8)], c, s, col, false, lw * 0.6)
		"counter":
			ci.draw_arc(c, s * 0.65, -PI * 0.1, PI * 1.4, 24, col, lw, true)
			_poly(ci, [Vector2(0.45, -0.6), Vector2(0.95, -0.3), Vector2(0.45, 0.1)], c, s, col)
			_star(ci, c, s * 0.3, 4, Color(1, 1, 1))
		"blastjump":
			_star(ci, c + Vector2(0, 0.55) * s, s * 0.45, 8, Color(1, 0.55, 0.15), 0.5)
			_poly(ci, [Vector2(0, -0.9), Vector2(0.4, -0.3), Vector2(-0.4, -0.3)], c, s, col)
			_l(ci, Vector2(0, -0.3), Vector2(0, 0.2), c, s, col, lw)
		"blade":
			_poly(ci, [Vector2(-0.8, 0.8), Vector2(0.7, -0.7), Vector2(0.85, -0.85), Vector2(0.75, -0.6), Vector2(-0.65, 0.85)], c, s, Color(1, 1, 1))
			_l(ci, Vector2(-0.85, 0.45), Vector2(-0.45, 0.85), c, s, col, lw * 1.3)
		"split":
			ci.draw_circle(c + Vector2(-0.5, 0) * s, s * 0.22, col)
			for k in 3:
				_l(ci, Vector2(-0.3, 0), Vector2(0.85, -0.6 + k * 0.6), c, s, Color(col.r, col.g, col.b, 0.7), lw * 0.7)
				ci.draw_circle(c + Vector2(0.85, -0.6 + k * 0.6) * s, s * 0.12, col)
		"rocket":
			_poly(ci, [Vector2(0.9, 0), Vector2(0.4, -0.3), Vector2(-0.5, -0.3), Vector2(-0.5, 0.3), Vector2(0.4, 0.3)], c, s, col)
			_poly(ci, [Vector2(-0.5, -0.3), Vector2(-0.8, -0.6), Vector2(-0.8, 0.6), Vector2(-0.5, 0.3)], c, s, col.darkened(0.3))
			_poly(ci, [Vector2(-0.8, -0.2), Vector2(-1.0, 0), Vector2(-0.8, 0.2)], c, s, Color(1, 0.6, 0.2))
		"wave":
			var pts := PackedVector2Array()
			for i in 25:
				var x := -0.95 + i * 0.079
				pts.append(c + Vector2(x, sin(x * 7.0) * 0.45) * s)
			ci.draw_polyline(pts, col, lw, true)
		"burst":
			_star(ci, c, s * 0.85, 6, col, 0.35)
			ci.draw_circle(c, s * 0.25, Color(1, 1, 1))
		"bolt":
			_poly(ci, [Vector2(0.2, -0.95), Vector2(-0.5, 0.1), Vector2(-0.05, 0.1), Vector2(-0.25, 0.95), Vector2(0.5, -0.15), Vector2(0.05, -0.15)], c, s, col)
		"iron":
			for k in 3:
				_poly(ci, [Vector2(-0.8 + k * 0.1, -0.3 + k * 0.35), Vector2(0.8 - k * 0.1, -0.3 + k * 0.35), Vector2(0.7 - k * 0.1, -0.05 + k * 0.35), Vector2(-0.7 + k * 0.1, -0.05 + k * 0.35)], c, s, col.darkened(k * 0.15))
			_poly(ci, [Vector2(0.4, -0.9), Vector2(0.95, -0.6), Vector2(0.45, -0.4)], c, s, Color(1, 1, 1))
		"target":
			ci.draw_arc(c, s * 0.8, 0, TAU, 28, col, lw, true)
			ci.draw_arc(c, s * 0.45, 0, TAU, 24, col, lw, true)
			ci.draw_circle(c, s * 0.15, Color(1, 1, 1))
		"jet":
			ci.draw_rect(Rect2(c + Vector2(-0.6, -0.7) * s, Vector2(0.5, 1.1) * s), col)
			ci.draw_rect(Rect2(c + Vector2(0.1, -0.7) * s, Vector2(0.5, 1.1) * s), col)
			_poly(ci, [Vector2(-0.55, 0.4), Vector2(-0.35, 0.95), Vector2(-0.15, 0.4)], c, s, Color(1, 0.6, 0.2))
			_poly(ci, [Vector2(0.15, 0.4), Vector2(0.35, 0.95), Vector2(0.55, 0.4)], c, s, Color(1, 0.6, 0.2))
		"hole":
			for k in 4:
				ci.draw_arc(c, s * (0.85 - k * 0.18), k * 0.8, k * 0.8 + PI * 1.3, 20, Color(col.r, col.g, col.b, 0.4 + k * 0.15), lw * 0.8, true)
			ci.draw_circle(c, s * 0.22, Color(0, 0, 0))
		"minigun":
			for k in 3:
				ci.draw_rect(Rect2(c + Vector2(-0.6, -0.4 + k * 0.28) * s, Vector2(1.4, 0.2) * s), col.darkened(k * 0.1))
			ci.draw_rect(Rect2(c + Vector2(-0.9, -0.5) * s, Vector2(0.4, 1.0) * s), dk)
		"scope":
			ci.draw_arc(c, s * 0.75, 0, TAU, 28, col, lw, true)
			_l(ci, Vector2(-0.95, 0), Vector2(-0.25, 0), c, s, col, lw * 0.6)
			_l(ci, Vector2(0.25, 0), Vector2(0.95, 0), c, s, col, lw * 0.6)
			_l(ci, Vector2(0, -0.95), Vector2(0, -0.25), c, s, col, lw * 0.6)
			_l(ci, Vector2(0, 0.25), Vector2(0, 0.95), c, s, col, lw * 0.6)
			ci.draw_circle(c, s * 0.08, Color(1, 0.2, 0.2))
		"turret":
			ci.draw_rect(Rect2(c + Vector2(-0.7, 0.3) * s, Vector2(1.4, 0.5) * s), dk.lightened(0.2))
			ci.draw_circle(c + Vector2(0, 0.2) * s, s * 0.42, col)
			ci.draw_rect(Rect2(c + Vector2(0, -0.05) * s, Vector2(0.95, 0.22) * s), col)
		"orbit":
			ci.draw_circle(c, s * 0.25, col)
			ci.draw_arc(c, s * 0.7, 0, TAU, 28, Color(col.r, col.g, col.b, 0.4), lw * 0.5, true)
			for k in 3:
				ci.draw_circle(c + Vector2.from_angle(k * TAU / 3) * s * 0.7, s * 0.15, Color(1, 1, 1))
		"cross":
			ci.draw_rect(Rect2(c + Vector2(-0.2, -0.9) * s, Vector2(0.4, 1.8) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.65, -0.45) * s, Vector2(1.3, 0.4) * s), col)
		"rain":
			for k in 5:
				var x := -0.8 + k * 0.4
				_l(ci, Vector2(x + 0.15, -0.9 + (k % 2) * 0.3), Vector2(x - 0.05, -0.2 + (k % 2) * 0.3), c, s, col, lw * 0.7)
			ci.draw_rect(Rect2(c + Vector2(-0.95, 0.6) * s, Vector2(1.9, 0.2) * s), dk)
		"laser":
			_l(ci, Vector2(-0.95, 0.4), Vector2(0.95, -0.4), c, s, Color(col.r, col.g, col.b, 0.5), lw * 2.2)
			_l(ci, Vector2(-0.95, 0.4), Vector2(0.95, -0.4), c, s, Color(1, 1, 1), lw * 0.7)
		"flame":
			_poly(ci, [Vector2(0, -0.95), Vector2(0.55, -0.1), Vector2(0.5, 0.5), Vector2(0, 0.85), Vector2(-0.5, 0.5), Vector2(-0.55, -0.1), Vector2(-0.2, -0.4)], c, s, Color(1, 0.35, 0.15))
			_poly(ci, [Vector2(0, -0.3), Vector2(0.3, 0.3), Vector2(0, 0.7), Vector2(-0.3, 0.3)], c, s, Color(1, 0.85, 0.3))
		"chaos":
			for k in 5:
				var a := k * TAU / 5.0 + 0.4
				_l(ci, Vector2.ZERO, Vector2.from_angle(a) * (0.5 + 0.4 * (k % 2)), c, s, Color.from_hsv(k / 5.0, 0.8, 1.0), lw)
			ci.draw_circle(c, s * 0.2, Color(1, 1, 1))
		"grenade":
			ci.draw_circle(c + Vector2(0, 0.15) * s, s * 0.6, col.darkened(0.2))
			ci.draw_rect(Rect2(c + Vector2(-0.2, -0.65) * s, Vector2(0.4, 0.25) * s), dk)
			ci.draw_arc(c + Vector2(0.35, -0.6) * s, s * 0.2, 0, TAU, 12, col, lw * 0.6, true)
			_l(ci, Vector2(-0.5, 0.15), Vector2(0.5, 0.15), c, s, dk, lw * 0.5)
		"magnet":
			ci.draw_arc(c + Vector2(0, -0.1) * s, s * 0.5, 0, PI, 20, col, lw * 2.2)
			ci.draw_rect(Rect2(c + Vector2(-0.72, -0.8) * s, Vector2(0.44, 0.7) * s), col)
			ci.draw_rect(Rect2(c + Vector2(0.28, -0.8) * s, Vector2(0.44, 0.7) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.72, -0.8) * s, Vector2(0.44, 0.25) * s), Color(1, 1, 1))
			ci.draw_rect(Rect2(c + Vector2(0.28, -0.8) * s, Vector2(0.44, 0.25) * s), Color(1, 1, 1))
		"star":
			_star(ci, c, s * 0.9, 5, col, 0.45)
			_star(ci, c, s * 0.45, 5, Color(1, 1, 1), 0.45)
		"sun":
			ci.draw_circle(c, s * 0.45, col)
			for k in 10:
				var d := Vector2.from_angle(k * TAU / 10)
				_l(ci, d * 0.6, d * 0.92, c, s, col, lw * 0.8)
		"blades":
			for k in 6:
				var a := k * TAU / 6
				_poly(ci, [Vector2.from_angle(a) * 0.15, Vector2.from_angle(a + 0.35) * 0.9, Vector2.from_angle(a + 0.6) * 0.55], c, s, Color(1, 1, 1) if k % 2 == 0 else col)
		"titan":
			_poly(ci, [Vector2(-0.6, 0.9), Vector2(-0.7, -0.2), Vector2(-0.35, -0.7), Vector2(0.35, -0.7), Vector2(0.7, -0.2), Vector2(0.6, 0.9)], c, s, col)
			ci.draw_rect(Rect2(c + Vector2(-0.4, -0.35) * s, Vector2(0.8, 0.25) * s), dk)
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.3) * s, Vector2(0.15, 0.15) * s), Color(1, 1, 1))
			ci.draw_rect(Rect2(c + Vector2(0.15, -0.3) * s, Vector2(0.15, 0.15) * s), Color(1, 1, 1))
		"phoenix":
			_poly(ci, [Vector2(0, -0.2), Vector2(-0.95, -0.75), Vector2(-0.6, 0.1), Vector2(0, 0.85), Vector2(0.6, 0.1), Vector2(0.95, -0.75)], c, s, Color(1, 0.45, 0.15))
			_poly(ci, [Vector2(0, -0.1), Vector2(-0.5, -0.4), Vector2(0, 0.55), Vector2(0.5, -0.4)], c, s, Color(1, 0.85, 0.3))
			ci.draw_circle(c + Vector2(0, -0.35) * s, s * 0.15, Color(1, 0.9, 0.5))
		"back":
			_poly(ci, [Vector2(0.15, -0.35), Vector2(0.95, 0), Vector2(0.15, 0.35)], c, s, col)
			_poly(ci, [Vector2(-0.15, -0.35), Vector2(-0.95, 0), Vector2(-0.15, 0.35)], c, s, col.darkened(0.25))
			ci.draw_circle(c, s * 0.16, Color(1, 1, 1))
		"nails":
			for k in 3:
				var x := -0.55 + k * 0.55
				_poly(ci, [Vector2(x - 0.12, -0.2), Vector2(x, 0.85), Vector2(x + 0.12, -0.2)], c, s, Color(0.88, 0.9, 0.92))
				ci.draw_rect(Rect2(c + Vector2(x - 0.22, -0.4) * s, Vector2(0.44, 0.2) * s), col)
		"float":
			ci.draw_circle(c + Vector2(0, 0.1) * s, s * 0.42, col)
			for k in 3:
				_l(ci, Vector2(-0.4 + k * 0.4, -0.45), Vector2(-0.4 + k * 0.4, -0.9), c, s, col.lightened(0.4), lw * 0.7)
			_poly(ci, [Vector2(-0.25, -0.55), Vector2(0, -0.85), Vector2(0.25, -0.55)], c, s, Color(1, 1, 1))
		"grow":
			ci.draw_circle(c + Vector2(-0.6, 0.35) * s, s * 0.14, col.darkened(0.2))
			ci.draw_circle(c + Vector2(-0.2, 0.15) * s, s * 0.24, col.darkened(0.1))
			ci.draw_circle(c + Vector2(0.35, -0.2) * s, s * 0.45, col)
			ci.draw_circle(c + Vector2(0.25, -0.32) * s, s * 0.12, Color(1, 1, 1, 0.8))
		"head":
			ci.draw_circle(c + Vector2(0, 0.2) * s, s * 0.6, col.darkened(0.15))
			ci.draw_arc(c + Vector2(0, -0.35) * s, s * 0.32, 0, TAU, 24, Color(1, 0.9, 0.3), lw)
			_l(ci, Vector2(0, -0.8), Vector2(0, 0.1), c, s, Color(1, 0.9, 0.3), lw * 0.7)
			_l(ci, Vector2(-0.45, -0.35), Vector2(0.45, -0.35), c, s, Color(1, 0.9, 0.3), lw * 0.7)
		"stomp":
			_poly(ci, [Vector2(-0.5, -0.9), Vector2(0.5, -0.9), Vector2(0.5, -0.2), Vector2(-0.5, -0.2)], c, s, col)
			_poly(ci, [Vector2(-0.25, -0.1), Vector2(0, 0.25), Vector2(0.25, -0.1)], c, s, Color(1, 1, 1))
			ci.draw_rect(Rect2(c + Vector2(-0.8, 0.45) * s, Vector2(1.6, 0.35) * s), col.darkened(0.45))
		"cup":
			ci.draw_rect(Rect2(c + Vector2(-0.5, -0.2) * s, Vector2(0.85, 0.85) * s), col)
			ci.draw_arc(c + Vector2(0.45, 0.2) * s, s * 0.22, -PI / 2, PI / 2, 12, col, lw)
			for k in 2:
				_l(ci, Vector2(-0.25 + k * 0.35, -0.35), Vector2(-0.15 + k * 0.35, -0.8), c, s, col.lightened(0.5), lw * 0.6)
		"calm":
			ci.draw_circle(c, s * 0.5, col)
			ci.draw_arc(c, s * 0.8, 0, TAU, 32, col.lightened(0.3), lw * 0.6)
			ci.draw_circle(c, s * 0.18, Color(1, 1, 1))
		"pandash":
			ci.draw_circle(c + Vector2(-0.2, 0.15) * s, s * 0.45, col)
			_l(ci, Vector2(0.15, -0.15), Vector2(0.85, -0.8), c, s, col.darkened(0.3), lw * 1.2)
			for k in 3:
				_l(ci, Vector2(-0.95, -0.3 + k * 0.3), Vector2(-0.7, -0.3 + k * 0.3), c, s, Color(1, 1, 1, 0.8), lw * 0.6)
		_:
			_star(ci, c, s * 0.8, 4, col)
