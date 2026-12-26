extends Node2D
## Bersagli dell'allenamento: si rompono in pezzi e ricompaiono.

var list: Array = []

func setup(spots: Array) -> void:
	list.clear()
	var i := 0
	for p in spots:
		list.append({"pos": p, "base": p, "prev": p, "r": 34.0, "hp": 60.0, "max": 60.0, "dead": 0.0, "flash": 0.0, "ph": i * 1.7, "move": i % 2 == 1})
		i += 1

func step(dt: float) -> void:
	for t in list:
		t.prev = t.pos
		t.flash = maxf(0.0, t.flash - dt * 6.0)
		if t.dead > 0.0:
			t.dead -= dt
			if t.dead <= 0.0:
				t.hp = t.max
				G.fx_add.ring(t.pos, 10.0, 60.0, Color(1, 0.85, 0.3), 0.35, 4.0, 0.8)
			continue
		t.ph += dt
		if t.move:
			t.pos = t.base + Vector2(sin(t.ph * 1.2) * 120.0, 0)

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var f := Engine.get_physics_interpolation_fraction()
	for t in list:
		if t.dead > 0.0:
			continue
		var p: Vector2 = (t.prev as Vector2).lerp(t.pos, f)
		var r: float = t.r
		var w := Color(1, 1, 1, t.flash)
		draw_line(p + Vector2(0, r), p + Vector2(0, r + 26), Color(0.35, 0.35, 0.4), 4.0)
		draw_circle(p, r + 4, Color(0.05, 0.05, 0.07))
		var cols := [Color(1, 0.85, 0.3), Color(0.12, 0.12, 0.15), Color(1, 0.85, 0.3), Color(0.12, 0.12, 0.15)]
		for k in 4:
			draw_circle(p, r * (1.0 - k * 0.24), cols[k].lerp(Color.WHITE, t.flash))
		draw_circle(p, r * 0.12, Color(1, 0.3, 0.3).lerp(Color.WHITE, t.flash))
		var k2: float = t.hp / t.max
		draw_arc(p, r + 9, -PI / 2, -PI / 2 + TAU * k2, 32, Color(1, 0.85, 0.3, 0.8), 3.0, true)
