extends Node2D
## Fondali dei 5 mondi: l'illustrazione dipinta del mondo (fonderia, ghiacciaio, giungla al neon, stazione orbitale, città sommersa) lontana e un po'
## attenuata, con una velatura del colore del mondo, così il terreno (contornato e più scuro) resta leggibile.
## Davanti, poche particelle d'atmosfera lente (braci, fiocchi, spore luminose, polvere di stelle, bolle).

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
	for i in 40:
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
	-1: [Color(0.16, 0.06, 0.05), Color(0.25, 0.1, 0.07)],
	0: [Color(0.2, 0.06, 0.03), Color(0.35, 0.12, 0.05)],    # fonderia: rosso brace
	1: [Color(0.06, 0.1, 0.22), Color(0.12, 0.2, 0.35)],     # ghiacciaio: blu notte
	2: [Color(0.04, 0.1, 0.14), Color(0.1, 0.2, 0.22)],      # giungla al neon: verde-blu scuro
	3: [Color(0.03, 0.04, 0.1), Color(0.08, 0.1, 0.2)],      # stazione orbitale: spazio
	4: [Color(0.02, 0.12, 0.16), Color(0.05, 0.22, 0.26)],   # città sommersa: abisso
}

func _col(k: int) -> Color:
	var a: Array = BG[world if BG.has(world) else -1]
	return a[k]

func _draw() -> void:
	draw_rect(Rect2(-800, -600, 3200, 2100), _col(0))

func _draw_far() -> void:
	var tx: Texture2D = Tex.bg(world)
	var r := Rect2(Vector2(-120, -70), SIZE + Vector2(240, 140))
	if tx != null:
		far.draw_texture_rect(tx, r, false, Color(0.82, 0.82, 0.85))
	# velatura del mondo e fondo un po' più scuro: il campo di gioco si stacca dal fondale
	var c := _col(0)
	far.draw_rect(r, Color(c.r, c.g, c.b, 0.16))
	far.draw_rect(Rect2(r.position.x, SIZE.y * 0.55, r.size.x, SIZE.y * 0.6), Color(0, 0, 0, 0.12))

func _draw_mid() -> void:
	pass

func _rng(k: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 31 + k
	return r

func _draw_lights() -> void:
	pass

## Particelle d'atmosfera del mondo: poche, lente, tenui (non devono sembrare colpi).
func _draw_anim() -> void:
	for p in parts:
		var ph: float = p.ph
		var sc: float = p.s
		var pos: Vector2 = p.p
		match world:
			0:  # braci che salgono
				var y := fposmod(pos.y - t * 40.0 * sc, 1100.0) - 100.0
				var x := pos.x + sin(t * 1.3 + ph) * 18.0
				anim.draw_circle(Vector2(x, y), 3.0 * sc, Color(1.0, 0.6, 0.2, 0.8))
			1:  # fiocchi che scendono
				var y1 := fposmod(pos.y + t * 30.0 * sc, 1100.0) - 100.0
				var x1 := pos.x + sin(t * 0.8 + ph) * 30.0
				anim.draw_circle(Vector2(x1, y1), 3.5 * sc, Color(1, 1, 1, 0.9))
			2:  # spore luminose al neon che fluttuano
				var q := pos + Vector2(sin(t * 0.4 + ph) * 50.0, cos(t * 0.5 + ph) * 30.0)
				var sc2: Color = Color(0.35, 1.0, 0.9) if int(ph * 10.0) % 2 == 0 else Color(1.0, 0.4, 0.95)
				anim.draw_circle(q, 5.0 * sc, Color(sc2.r, sc2.g, sc2.b, 0.18))
				anim.draw_circle(q, 2.2 * sc, Color(sc2.r, sc2.g, sc2.b, 0.85))
			3:  # polvere di stelle e scintille che scorrono lente nello spazio
				var x3 := fposmod(pos.x - t * 25.0 * sc, 1800.0) - 100.0
				var tw := 0.5 + 0.5 * sin(t * 3.0 + ph * 7.0)
				anim.draw_line(Vector2(x3, pos.y), Vector2(x3 + 10.0 * sc, pos.y), Color(0.7, 0.85, 1.0, 0.35 * tw), 1.5)
				anim.draw_circle(Vector2(x3, pos.y), 1.8 * sc, Color(0.85, 0.95, 1.0, 0.6 + 0.3 * tw))
			4:  # bolle che salgono
				var y4 := fposmod(pos.y - t * 35.0 * sc, 1100.0) - 100.0
				var x4 := pos.x + sin(t * 1.1 + ph) * 12.0
				anim.draw_arc(Vector2(x4, y4), 6.0 * sc, 0, TAU, 16, Color(1, 1, 1, 0.8), 2.0)
