extends Node2D
## Fondali dei 5 mondi: il dipinto del mondo (assets/art/bg) con un po' di profondità, luci che pulsano
## e particelle d'atmosfera (braci, neve, lucciole, stelle, bolle).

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
	anim.modulate = Color(1, 1, 1, 0.45)     # atmosfera discreta: non deve sembrare un colpo
	lights.modulate = Color(1, 1, 1, 0.5)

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

## Il fondale è disegnato in uno spazio da 1600×900 e scalato sull'arena (più piccola).
const ROOM_K := 0.7

func update_parallax(cam_pos: Vector2) -> void:
	scale = Vector2(ROOM_K, ROOM_K)
	var off := cam_pos / ROOM_K - SIZE * 0.5
	far.position = off * 0.82
	mid.position = off * 0.25
	lights.position = off * 0.25

func _process(d: float) -> void:
	t += d
	anim.queue_redraw()
	if world == 0 or world == 2 or world == 3:
		lights.queue_redraw()

# ------------------------------------------------------------------ fondale dipinto

func _draw() -> void:
	draw_rect(Rect2(-800, -600, 3200, 2100), Color(0.02, 0.02, 0.03))

## L'immagine del mondo, un po' più grande dello schermo: si sposta piano con la camera (profondità).
func _draw_far() -> void:
	var tx: Texture2D = Tex.bg(world)
	if tx == null:
		return
	var w := 2300.0
	var h := w * tx.get_height() / tx.get_width()
	var r := Rect2(Vector2(800 - w / 2, 430 - h / 2), Vector2(w, h))
	var mod := Color(0.86, 0.86, 0.9) if world >= 0 else Color(0.8, 0.8, 0.85)
	far.draw_texture_rect(tx, r, false, mod)
	# velo del colore del mondo: il dipinto diventa uno sfondo calmo, senza dettagli che confondono colpi e personaggi
	far.draw_rect(r, VEIL[world] if VEIL.has(world) else Color(0.2, 0.2, 0.24, 0.6))

const VEIL := {
	0: Color(0.42, 0.2, 0.14, 0.62), 1: Color(0.5, 0.66, 0.8, 0.6), 2: Color(0.2, 0.16, 0.3, 0.62),
	3: Color(0.2, 0.24, 0.34, 0.6), 4: Color(0.14, 0.32, 0.36, 0.62),
}

func _draw_mid() -> void:
	pass

func _rng(k: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 31 + k
	return r

# ------------------------------------------------------------------ luci (additive)

func _glow(ci: CanvasItem, p: Vector2, rad: float, c: Color) -> void:
	for k in 5:
		var f := 1.0 - k / 5.0
		ci.draw_circle(p, rad * f, Color(c.r, c.g, c.b, c.a * 0.22))

func _draw_lights() -> void:
	var ci := lights
	match world:
		0:
			var fl := 0.85 + 0.15 * sin(t * 9.0)
			_glow(ci, Vector2(800, 1000), 700.0, Color(1.0, 0.35, 0.08, 0.35 * fl))
		1:
			_glow(ci, Vector2(800, 80), 500.0, Color(0.4, 1.0, 0.8, 0.08 + 0.04 * sin(t * 0.7)))
		2:
			var r := _rng(5)
			for k in 10:
				var p := Vector2(r.randf_range(0, 1600), r.randf_range(100, 880))
				var c: Color = [Color(1.0, 0.3, 0.85), Color(0.3, 1.0, 0.7), Color(0.3, 0.6, 1.0)][k % 3]
				_glow(ci, p, r.randf_range(70, 150) * (0.9 + 0.1 * sin(t * 2.0 + k)), Color(c.r, c.g, c.b, 0.16))
		3:
			_glow(ci, Vector2(800, 1100), 800.0, Color(0.2, 0.5, 1.0, 0.1))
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
			# pesci in banco
			for k in 9:
				var fp := Vector2(fposmod(t * 60.0 + k * 30.0, 2200.0) - 300.0, 240.0 + sin(t + k) * 20.0 + (k % 3) * 25.0)
				ci.draw_colored_polygon(PackedVector2Array([fp, fp + Vector2(-16, -6), fp + Vector2(-16, 6)]), Color(0.03, 0.15, 0.2, 0.8))
				ci.draw_colored_polygon(PackedVector2Array([fp + Vector2(-14, 0), fp + Vector2(-22, -5), fp + Vector2(-22, 5)]), Color(0.03, 0.15, 0.2, 0.8))
