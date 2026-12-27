extends Node2D
## Fondali piatti dei 5 mondi: una tinta unita per mondo con poche grandi forme tenui che si muovono piano.
## Niente illustrazioni né particelle: il campo resta pulito e si vedono solo omini, colpi e terreno.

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
	mid.queue_redraw()

# ------------------------------------------------------------------ fondale a tinta unita

## [fondo, forme tenui]
const BG := {
	-1: [Color(0.98, 0.78, 0.42), Color(1.0, 0.86, 0.55)],
	0: [Color(0.93, 0.47, 0.27), Color(0.98, 0.56, 0.34)],
	1: [Color(0.56, 0.78, 0.93), Color(0.66, 0.85, 0.97)],
	2: [Color(0.62, 0.8, 0.42), Color(0.7, 0.86, 0.5)],
	3: [Color(0.95, 0.68, 0.72), Color(0.99, 0.77, 0.8)],
	4: [Color(0.42, 0.78, 0.76), Color(0.52, 0.85, 0.82)],
}

func _col(k: int) -> Color:
	var a: Array = BG[world if BG.has(world) else -1]
	return a[k]

func _draw() -> void:
	draw_rect(Rect2(-800, -600, 3200, 2100), _col(0))

func _draw_far() -> void:
	pass

## Poche grandi forme tonde appena più chiare, che scivolano lente: danno profondità senza disturbare.
func _draw_mid() -> void:
	var r := _rng(7)
	var c := _col(1)
	for k in 7:
		var p := Vector2(r.randf_range(-100, 1700), r.randf_range(-50, 950))
		p += Vector2(sin(t * 0.07 + k) * 60.0, cos(t * 0.05 + k * 1.7) * 40.0)
		mid.draw_circle(p, r.randf_range(140, 340), Color(c.r, c.g, c.b, 0.55))

func _rng(k: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 31 + k
	return r

func _draw_lights() -> void:
	pass

func _draw_anim() -> void:
	pass
