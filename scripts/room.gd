extends Node2D
## Stanza grigia della fase 1: terreno a poligoni (pronto per diventare distruttibile nelle fasi successive).

const SIZE := Vector2(1600, 900)
var polys: Array[PackedVector2Array] = []
var spawns := [Vector2(330, 780), Vector2(1270, 780)]
var target_spots := [Vector2(800, 560), Vector2(520, 400), Vector2(1080, 400), Vector2(1330, 780), Vector2(800, 230), Vector2(320, 600)]

func _ready() -> void:
	var rects := [
		Rect2(0, 840, 1600, 60),       # pavimento
		Rect2(0, 0, 1600, 40),         # soffitto
		Rect2(0, 0, 40, 900),          # muro sinistro
		Rect2(1560, 0, 40, 900),       # muro destro
		Rect2(200, 680, 240, 28),
		Rect2(1160, 680, 240, 28),
		Rect2(660, 650, 280, 28),      # centro
		Rect2(420, 480, 200, 28),
		Rect2(980, 480, 200, 28),
		Rect2(690, 310, 220, 28),
		Rect2(140, 290, 40, 250),      # colonne per il salto a muro
		Rect2(1420, 290, 40, 250),
	]
	for r in rects:
		polys.append(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
	# due rampe agli angoli
	polys.append(PackedVector2Array([Vector2(40, 840), Vector2(40, 760), Vector2(160, 840)]))
	polys.append(PackedVector2Array([Vector2(1560, 840), Vector2(1440, 840), Vector2(1560, 760)]))
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for p in polys:
		var c := CollisionPolygon2D.new()
		c.polygon = p
		body.add_child(c)

func _draw() -> void:
	# fondale: griglia di misura, come una stanza di prova
	draw_rect(Rect2(-2000, -2000, SIZE.x + 4000, SIZE.y + 4000), Color(0.115, 0.115, 0.135))
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.15, 0.15, 0.175))
	var x := 0.0
	while x <= SIZE.x:
		var major := int(x) % 200 == 0
		draw_line(Vector2(x, 0), Vector2(x, SIZE.y), Color(1, 1, 1, 0.05 if major else 0.022), 2.0 if major else 1.0)
		x += 50.0
	var y := 0.0
	while y <= SIZE.y:
		var major := int(y) % 200 == 0
		draw_line(Vector2(0, y), Vector2(SIZE.x, y), Color(1, 1, 1, 0.05 if major else 0.022), 2.0 if major else 1.0)
		y += 50.0
	for p in polys:
		draw_colored_polygon(p, Color(0.30, 0.30, 0.34))
		# bordo superiore chiaro e contorno scuro: si capisce subito dove si appoggia
		for i in p.size():
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			var n := (b - a).orthogonal().normalized()
			var top := n.y < -0.5   # lato rivolto verso l'alto
			draw_line(a, b, Color(0.62, 0.62, 0.68) if top else Color(0.08, 0.08, 0.1), 4.0 if top else 3.0, true)
