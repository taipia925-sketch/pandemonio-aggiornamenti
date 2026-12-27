extends RefCounted
## Le 70 mappe: 5 mondi × 14. Ogni mappa è simmetrica (stessa possibilità per tutti) e nasce da uno di
## 7 schemi di base in 2 varianti, con gli elementi interattivi del suo mondo.

const SIZE := Vector2(1600, 900)
const FLOOR := 840.0

const WORLDS := [
	{"id": "fonderia", "name": "Fonderia", "end": "LA COLATA", "end_desc": "la lava sale!",
		"feats": ["conveyor", "crusher", "vent", "mover"], "pit": "lava",
		"maps": ["Altoforno", "Colata Rossa", "Crogiolo", "Forgia Nera", "La Pressa", "Nastro 7", "Scorie",
			"Fusione", "Incudine", "Camino", "Tempra", "Lingotto", "Fornace", "Getto Rovente"]},
	{"id": "ghiacciaio", "name": "Ghiacciaio", "end": "LA BUFERA", "end_desc": "la tormenta chiude i lati!",
		"feats": ["icicle", "wind", "crumble", "pad"], "pit": "spikes",
		"maps": ["Crepaccio", "Lastra", "Grotta Blu", "Stalattiti", "Vetta", "Brina", "Ghiaccio Nero",
			"Valanga", "Cristallo", "Tormenta", "Morena", "Iceberg", "Polo", "Seracco"]},
	{"id": "giungla", "name": "Giungla al neon", "end": "SPORE TOSSICHE", "end_desc": "la nube si stringe!",
		"feats": ["pad", "portal", "mover", "vine"], "pit": "acid",
		"maps": ["Sottobosco", "Liana Viola", "Spore", "Fungaia", "Canopia", "Radici", "Palude Fluo",
			"Orchidea", "Serra", "Liane", "Bioluce", "Tempio", "Felci", "Nido"]},
	{"id": "stazione", "name": "Stazione orbitale", "end": "CEDIMENTO", "end_desc": "la stazione va in pezzi!",
		"feats": ["lowg", "portal", "laser", "mover"], "pit": "void",
		"maps": ["Hangar", "Modulo A", "Attracco", "Anello", "Serra Zero", "Reattore", "Ponte Comando",
			"Camera Stagna", "Orbita Bassa", "Pannelli", "Laboratorio", "Cargo", "Antenna", "Gravità Zero"]},
	{"id": "citta", "name": "Città sommersa", "end": "LA MAREA", "end_desc": "l'acqua sale!",
		"feats": ["current", "bubbles", "debris", "water"], "pit": "water",
		"maps": ["Piazza Annegata", "Campanile", "Acquedotto", "Metrò Allagato", "Faro", "Porto", "Mercato",
			"Cattedrale", "Canali", "Teatro", "Biblioteca", "Banchina", "Torre d'Orologio", "Abisso"]},
]

const ARCH_NAMES := ["Arena", "Torri", "Fossa", "Scale", "Gabbia", "Ponti", "Collina"]

static func count() -> int:
	return WORLDS.size() * 14

static func mirror_r(r: Rect2) -> Rect2:
	return Rect2(SIZE.x - r.end.x, r.position.y, r.size.x, r.size.y)

static func mirror_v(p: Vector2) -> Vector2:
	return Vector2(SIZE.x - p.x, p.y)

static func rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

## Costruisce i dati di una mappa. world = 0..4, idx = 0..13
static func build(world: int, idx: int) -> Dictionary:
	var W: Dictionary = WORLDS[world]
	var arch := idx % 7
	var v := idx / 7
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("pandemonio-%d-%d" % [world, idx])
	var L := {"solids": [], "plats": [], "blocks": [], "barrels": [], "hills": [], "spawn_plat": Vector2.ZERO,
		"floor_segs": [], "pit": Rect2(), "block_spots": [], "barrel_spots": [], "center_solids": [], "center_plats": []}
	# pavimento a pezzi (così può crollare nella stazione) e sagoma
	var floor_full := [Rect2(40, FLOOR, 380, 60), Rect2(420, FLOOR, 380, 60)]
	match arch:
		0:  # Arena
			L.floor_segs = floor_full
			L.plats = [Rect2(190, 690, 230, 20), Rect2(430, 540, 190, 20)]
			L.center_plats = [Rect2(680, 385, 240, 20)]
			L.spawn_plat = Vector2(305, 650)
			L.block_spots = [Rect2(560, 780, 60, 60)]
			L.barrel_spots = [Vector2(470, 812)]
			if v == 1:
				L.center_solids = [Rect2(730, 770, 140, 70)]
				L.solids = [Rect2(140, 300, 36, 230)]
				L.plats.append(Rect2(230, 380, 150, 20))
				L.block_spots = [Rect2(600, 780, 60, 60), Rect2(600, 720, 60, 60)]
		1:  # Torri
			L.floor_segs = floor_full
			L.solids = [Rect2(300, 600 if v == 0 else 530, 120, 240 if v == 0 else 310)]
			L.center_plats = [Rect2(600, 450 if v == 0 else 400, 400, 20)]
			L.plats = [Rect2(80, 420 if v == 0 else 340, 160, 20), Rect2(470, 700, 130, 20)]
			if v == 1:
				L.center_plats.append(Rect2(720, 250, 160, 20))
			L.spawn_plat = Vector2(360, 560 if v == 0 else 490)
			L.block_spots = [Rect2(640, 780, 60, 60), Rect2(700, 780, 60, 60)]
			L.barrel_spots = [Vector2(120, 812)]
		2:  # Fossa
			L.floor_segs = [Rect2(40, FLOOR, 260, 60), Rect2(300, FLOOR, 260, 60)]
			L.pit = Rect2(560, 860, 480, 40)
			L.center_plats = [Rect2(700, 650, 200, 20)]
			L.plats = [Rect2(370, 520, 160, 20), Rect2(150, 380, 160, 20)]
			if v == 1:
				L.center_solids = [Rect2(735, 470, 130, 40)]
				L.plats.append(Rect2(560, 380, 120, 20))
				L.center_plats = [Rect2(690, 680, 220, 20)]
			L.spawn_plat = Vector2(450, 480)
			L.block_spots = [Rect2(470, 780, 60, 60)]
			L.barrel_spots = [Vector2(230, 352)]
		3:  # Scale
			L.floor_segs = floor_full
			if v == 0:
				L.plats = [Rect2(150, 710, 150, 20), Rect2(320, 590, 150, 20), Rect2(490, 470, 150, 20)]
				L.center_plats = [Rect2(710, 350, 180, 20)]
				L.center_solids = [Rect2(745, 790, 110, 50)]
				L.spawn_plat = Vector2(395, 550)
			else:
				L.plats = [Rect2(80, 470, 150, 20), Rect2(250, 590, 150, 20), Rect2(420, 710, 150, 20)]
				L.center_plats = [Rect2(650, 560, 300, 20), Rect2(720, 330, 160, 20)]
				L.spawn_plat = Vector2(325, 550)
			L.block_spots = [Rect2(600, 780, 60, 60)]
			L.barrel_spots = [Vector2(110, 812)]
		4:  # Gabbia
			L.floor_segs = floor_full
			L.center_solids = [Rect2(620, 520, 360, 28)]
			L.solids = [Rect2(620, 548, 28, 120)]
			L.plats = [Rect2(160, 650, 200, 20), Rect2(260, 420, 180, 20)]
			L.center_plats = [Rect2(730, 330, 140, 20)]
			if v == 1:
				L.solids.append(Rect2(470, 230, 30, 200))
				L.center_plats = [Rect2(700, 260, 200, 20)]
			L.spawn_plat = Vector2(260, 610)
			L.block_spots = [Rect2(520, 780, 60, 60)]
			L.barrel_spots = [Vector2(760, 812)]
		5:  # Ponti
			L.floor_segs = [Rect2(40, FLOOR, 300, 60)]
			L.pit = Rect2(340, 860, 920, 40)
			L.plats = [Rect2(340, 720, 300, 20), Rect2(430, 460, 180, 20)]
			L.center_plats = [Rect2(690, 600, 220, 20), Rect2(720, 300, 160, 20)]
			if v == 1:
				L.solids = [Rect2(600, 740, 40, 160)]
				L.plats.append(Rect2(110, 560, 150, 20))
			L.spawn_plat = Vector2(490, 680)
			L.block_spots = [Rect2(260, 780, 60, 60)]
			L.barrel_spots = [Vector2(520, 432)]
		6:  # Collina
			L.floor_segs = floor_full
			if v == 0:
				L.hills = [PackedVector2Array([Vector2(470, FLOOR), Vector2(800, 690), Vector2(1130, FLOOR)])]
				L.plats = [Rect2(150, 650, 200, 20), Rect2(420, 480, 170, 20)]
				L.center_plats = [Rect2(720, 410, 160, 20)]
				L.spawn_plat = Vector2(250, 610)
			else:
				L.hills = [PackedVector2Array([Vector2(250, FLOOR), Vector2(420, 735), Vector2(590, FLOOR)]),
					PackedVector2Array([Vector2(1010, FLOOR), Vector2(1180, 735), Vector2(1350, FLOOR)])]
				L.center_plats = [Rect2(690, 590, 220, 20), Rect2(720, 340, 160, 20)]
				L.plats = [Rect2(110, 520, 170, 20), Rect2(400, 440, 150, 20)]
				L.spawn_plat = Vector2(195, 480)
			L.block_spots = [Rect2(620, 780, 60, 60)] if v == 0 else [Rect2(700, 780, 60, 60)]
			L.barrel_spots = [Vector2(110, 812)]

	var m := {"name": W.maps[idx], "world": world, "idx": idx, "arch": ARCH_NAMES[arch],
		"solids": [], "plats": [], "blocks": [], "barrels": [], "spawns": [], "pit": {}, "feats": [], "targets": []}
	# muri e soffitto
	for r in [Rect2(0, 0, SIZE.x, 40), Rect2(0, 0, 40, SIZE.y), Rect2(SIZE.x - 40, 0, 40, SIZE.y)]:
		m.solids.append({"poly": rect_poly(r), "rect": r, "kind": "wall"})
	var floor_list := []
	for r in L.floor_segs:
		floor_list.append(r); floor_list.append(mirror_r(r))
	for r in floor_list:
		m.solids.append({"poly": rect_poly(r), "rect": r, "kind": "floor"})
	for r in L.solids:
		for rr in [r, mirror_r(r)]:
			m.solids.append({"poly": rect_poly(rr), "rect": rr, "kind": "solid"})
	for r in L.center_solids:
		m.solids.append({"poly": rect_poly(r), "rect": r, "kind": "solid"})
	for h in L.hills:
		var mirrored := PackedVector2Array()
		for p in h: mirrored.append(mirror_v(p))
		m.solids.append({"poly": h, "rect": _bounds(h), "kind": "hill"})
		if not _same(h, mirrored):
			mirrored.reverse()
			m.solids.append({"poly": mirrored, "rect": _bounds(mirrored), "kind": "hill"})
	for r in L.plats:
		m.plats.append(r); m.plats.append(mirror_r(r))
	for r in L.center_plats:
		m.plats.append(r)
	# pozzo con il pericolo del mondo
	if L.pit.size.x > 0.0:
		var k: String = W.pit
		m.pit = {"rect": Rect2(L.pit.position.x, FLOOR - (30 if k != "void" else -200), L.pit.size.x, SIZE.y - FLOOR + 60), "kind": k}
		if k == "void":
			m.pit.rect = Rect2(L.pit.position.x, SIZE.y + 40, L.pit.size.x, 100)
		if k == "water":
			m.pit.rect = Rect2(L.pit.position.x, FLOOR - 160, L.pit.size.x, SIZE.y - FLOOR + 200)
		# sotto il pozzo un fondo, così niente cade fuori (tranne il vuoto della stazione)
		if k != "void":
			var bottom := Rect2(L.pit.position.x, SIZE.y - 10, L.pit.size.x, 10)
			m.solids.append({"poly": rect_poly(bottom), "rect": bottom, "kind": "floor"})
	# punti di partenza: pavimento ai lati + piattaforme
	var sx := 190.0
	var floor_y := FLOOR - 40.0
	m.spawns = [Vector2(sx, floor_y), mirror_v(Vector2(sx, floor_y)), L.spawn_plat, mirror_v(L.spawn_plat)]
	# blocchi distruttibili e barili
	var nb := 1 + rng.randi() % 2 if L.block_spots.size() > 0 else 0
	for i in mini(nb, L.block_spots.size()):
		var r: Rect2 = L.block_spots[i]
		m.blocks.append(r); m.blocks.append(mirror_r(r))
	if v == 1 or idx % 3 == 0:
		for p in L.barrel_spots:
			m.barrels.append(p); m.barrels.append(mirror_v(p))
	# elementi interattivi del mondo: ognuno compare in molte mappe
	var F: Array = W.feats
	var chosen := [F[idx % F.size()], F[(idx * 3 + 1) % F.size()]]
	if chosen[0] == chosen[1]:
		chosen[1] = F[(idx + 2) % F.size()]
	for f in chosen:
		_place(m, f, L, rng)
	if world == 1:
		m.feats.append({"k": "ice"})
	if world == 4 and not chosen.has("water"):
		_place(m, "water", L, rng)
	return m

static func _bounds(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p: r = r.expand(q)
	return r

static func _same(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	var s1 := _bounds(a); var s2 := _bounds(b)
	return s1.position.is_equal_approx(s2.position) and s1.size.is_equal_approx(s2.size)

## Rettangoli pieni della mappa (muri, pavimenti, piattaforme) per piazzare gli elementi.
static func _all_rects(m: Dictionary) -> Array:
	var out := []
	for s in m.solids: out.append(s.rect)
	for r in m.plats: out.append(r)
	for r in m.blocks: out.append(r)
	return out

## Prima superficie sotto un punto (per stalattiti, laser, getti).
static func surface_below(m: Dictionary, p: Vector2) -> float:
	var best := SIZE.y
	for r in _all_rects(m):
		if p.x >= r.position.x and p.x <= r.end.x and r.position.y >= p.y and r.position.y < best:
			best = r.position.y
	return best

static func surface_above(m: Dictionary, p: Vector2) -> float:
	var best := 40.0
	for r in _all_rects(m):
		if p.x >= r.position.x and p.x <= r.end.x and r.end.y <= p.y and r.end.y > best:
			best = r.end.y
	return best

static func free_circle(m: Dictionary, c: Vector2, rad: float) -> bool:
	for r in _all_rects(m):
		if r.grow(rad).has_point(c):
			return false
	return true

static func _floor_x_ok(m: Dictionary, x: float) -> bool:
	for s in m.solids:
		if s.kind == "floor" and x > s.rect.position.x + 30 and x < s.rect.end.x - 30 and s.rect.position.y == FLOOR:
			return true
	return false

static func _place(m: Dictionary, f: String, L: Dictionary, rng: RandomNumberGenerator) -> void:
	match f:
		"conveyor":
			# nastri trasportatori sul pavimento: spingono verso il centro
			for s in m.solids.duplicate():
				if s.kind == "floor" and s.rect.position.y == FLOOR and s.rect.size.x > 200:
					var r: Rect2 = s.rect
					var sp := 170.0 if r.get_center().x < SIZE.x / 2 else -170.0
					if L.floor_segs.size() == 2 and (r.get_center().x < 420 or r.get_center().x > 1180):
						sp = -sp
					m.feats.append({"k": "conveyor", "rect": Rect2(r.position.x, r.position.y, r.size.x, 14), "speed": sp})
		"crusher":
			# presse sul pavimento, ai due lati
			for x in [560.0, SIZE.x - 560.0]:
				if not _floor_x_ok(m, x):
					x = 230.0 if x < 800 else SIZE.x - 230.0
				var top := surface_above(m, Vector2(x, FLOOR - 10))
				m.feats.append({"k": "crusher", "x": x, "top": top, "bottom": surface_below(m, Vector2(x, top + 10)), "w": 110.0, "ph": 0.0 if x < 800 else 4.0})
		"vent":
			for x in [470.0, SIZE.x - 470.0]:
				var y := surface_below(m, Vector2(x, 100))
				if y >= SIZE.y - 20:
					y = surface_below(m, Vector2(x, 500))
				m.feats.append({"k": "vent", "pos": Vector2(x, y), "h": 300.0, "ph": 0.0 if x < 800 else 3.5})
		"mover":
			# la piattaforma centrale più alta si muove avanti e indietro
			var best := -1
			for i in m.plats.size():
				var r: Rect2 = m.plats[i]
				if absf(r.get_center().x - SIZE.x / 2) < 5 and (best < 0 or r.position.y < m.plats[best].position.y):
					best = i
			if best >= 0:
				var r: Rect2 = m.plats[best]
				m.plats.remove_at(best)
				m.feats.append({"k": "mover", "rect": r, "off": Vector2(260, 0), "period": 6.0})
		"icicle":
			for x in [330.0, 800.0, SIZE.x - 330.0]:
				var y := surface_above(m, Vector2(x, 300)) if x != 800.0 else 40.0
				if x == 800.0:
					# sotto il soffitto, sopra la prima piattaforma
					y = 40.0
				m.feats.append({"k": "icicle", "pos": Vector2(x, y), "ph": rng.randf() * 4.0})
		"wind":
			m.feats.append({"k": "wind", "period": 7.0})
		"crumble":
			# alcune piattaforme sono di ghiaccio sottile: si rompono se ci stai sopra
			var n := 0
			for i in range(m.plats.size() - 1, -1, -1):
				var r: Rect2 = m.plats[i]
				if r.position.y < 600 and n < 2:
					m.plats.remove_at(i)
					m.feats.append({"k": "crumble", "rect": r})
					n += 1
		"pad":
			for x in [650.0, SIZE.x - 650.0]:
				var px = x
				if not _floor_x_ok(m, px):
					px = 120.0 if x < 800 else SIZE.x - 120.0
				m.feats.append({"k": "pad", "pos": Vector2(px, FLOOR), "power": 1430.0})
		"portal":
			var a := Vector2(105, 235)
			var b := Vector2(SIZE.x - 105, 690)
			for p in [a, b]:
				if not free_circle(m, p, 50.0):
					pass
			m.feats.append({"k": "portal", "a": a, "b": b, "c": Color(1.0, 0.35, 0.9)})
			m.feats.append({"k": "portal", "a": mirror_v(a), "b": mirror_v(b), "c": Color(0.3, 1.0, 0.85)})
		"vine":
			# liane: ci si aggrappa (scivolata lenta) e si salta via
			for x in [560.0, SIZE.x - 560.0]:
				var top := surface_above(m, Vector2(x, 600))
				m.feats.append({"k": "vine", "x": x, "top": top, "bottom": minf(top + 380.0, surface_below(m, Vector2(x, top + 10)) - 60.0)})
		"lowg":
			m.feats.append({"k": "lowg", "rect": Rect2(560, 40, 480, FLOOR - 40)})
		"laser":
			for x in [690.0, SIZE.x - 690.0]:
				var top := surface_above(m, Vector2(x, 500))
				var bot := surface_below(m, Vector2(x, top + 10))
				if bot - top > 120.0:
					m.feats.append({"k": "laser", "a": Vector2(x, top), "b": Vector2(x, bot), "ph": 0.0 if x < 800 else 4.0})
		"current":
			m.feats.append({"k": "current", "rect": Rect2(40, 140, 760, 150), "dir": Vector2(1, 0)})
			m.feats.append({"k": "current", "rect": Rect2(800, 140, 760, 150), "dir": Vector2(-1, 0)})
		"bubbles":
			for x in [480.0, SIZE.x - 480.0]:
				var bot := surface_below(m, Vector2(x, 300))
				if bot > SIZE.y - 20:
					bot = FLOOR
				m.feats.append({"k": "bubbles", "rect": Rect2(x - 40, bot - 520, 80, 520)})
		"debris":
			m.feats.append({"k": "debris", "period": 4.5})
		"water":
			m.feats.append({"k": "water", "level": FLOOR - 70.0})

## Stanza grigia dell'allenamento (con i bersagli).
static func training() -> Dictionary:
	var m := {"name": "Poligono", "world": -1, "idx": 0, "arch": "Allenamento", "solids": [], "plats": [], "blocks": [],
		"barrels": [Vector2(560, 812), Vector2(1040, 812)], "spawns": [Vector2(330, 780), Vector2(1270, 780), Vector2(800, 600), Vector2(520, 440)],
		"pit": {}, "feats": [],
		"targets": [Vector2(800, 560), Vector2(520, 400), Vector2(1080, 400), Vector2(1330, 780), Vector2(800, 230), Vector2(320, 600)]}
	var rects := [Rect2(0, 840, 1600, 60), Rect2(0, 0, 1600, 40), Rect2(0, 0, 40, 900), Rect2(1560, 0, 40, 900),
		Rect2(140, 290, 40, 250), Rect2(1420, 290, 40, 250)]
	for r in rects:
		m.solids.append({"poly": rect_poly(r), "rect": r, "kind": "floor" if r.position.y == 840 else "wall"})
	m.solids.append({"poly": PackedVector2Array([Vector2(40, 840), Vector2(40, 760), Vector2(160, 840)]), "rect": Rect2(40, 760, 120, 80), "kind": "hill"})
	m.solids.append({"poly": PackedVector2Array([Vector2(1560, 840), Vector2(1440, 840), Vector2(1560, 760)]), "rect": Rect2(1440, 760, 120, 80), "kind": "hill"})
	m.plats = [Rect2(200, 680, 240, 20), Rect2(1160, 680, 240, 20), Rect2(660, 650, 280, 20), Rect2(420, 480, 200, 20), Rect2(980, 480, 200, 20), Rect2(690, 310, 220, 20)]
	m.blocks = [Rect2(760, 780, 80, 60)]
	return m
