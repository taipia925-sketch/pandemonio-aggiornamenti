extends RefCounted
## Le 70 mappe: 5 mondi × 14. Ogni mappa è simmetrica (stessa possibilità per tutti) e nasce da uno di
## 7 schemi di base in 2 varianti, con gli elementi interattivi del suo mondo.

const SIZE := Vector2(1120, 600)
const FLOOR := 520.0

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

## Gli schemi delle mappe, in caselle da 40 px (arena 28 × 15 caselle, sotto c'è il vuoto).
## "s" x,y,l,a = blocco a sinistra (con il gemello a destra) · "c" y,l,a = blocco al centro
## "p" [x,y,...] = sagoma a sinistra (con la gemella) · "pc" [x,y,...] = sagoma al centro (già simmetrica)
const T := 40.0
const BOX := 56.0
const LAYOUTS := [
	["Due Rocce", [["s", 1, 11, 8, 6], ["b", 7, 11], ["c", 7, 8, 1], ["s", 3, 5, 3, 1]]],
	["Ponte", [["c", 11, 20, 2], ["b", 8, 11], ["s", 2, 7, 4, 1], ["c", 6, 2, 5]]],
	["Torri", [["s", 3, 8, 3, 9], ["c", 12, 8, 1], ["s", 9, 5, 3, 1], ["c", 3, 4, 1]]],
	["Scalini", [["s", 0, 12, 5, 5], ["s", 5, 10, 3, 1], ["s", 8, 8, 3, 1], ["c", 6, 6, 1], ["c", 12, 6, 1]]],
	["Conca", [["p", [0, 10, 9, 13, 9, 17, 0, 17]], ["c", 13, 10, 4], ["s", 3, 5, 3, 1], ["c", 7, 4, 1]]],
	["Arco", [["s", 7, 8, 6, 2], ["s", 1, 12, 6, 5], ["c", 4, 4, 1], ["c", 13, 6, 1]]],
	["Pilastro", [["c", 7, 2, 10], ["s", 1, 11, 9, 6], ["s", 5, 7, 3, 1]]],
	["Gradoni", [["s", 0, 12, 3, 5], ["s", 3, 10, 3, 7], ["s", 6, 8, 3, 9], ["c", 5, 4, 1]]],
	["Sospesi", [["s", 2, 10, 3, 3], ["s", 8, 6, 3, 3], ["c", 10, 4, 2], ["s", 1, 4, 2, 1]]],
	["Fossa", [["s", 0, 10, 10, 7], ["b", 7, 10], ["c", 12, 4, 1], ["s", 4, 5, 3, 1]]],
	["Muro", [["c", 13, 28, 4], ["b", 6, 13], ["c", 8, 1, 5], ["s", 4, 9, 4, 1], ["c", 5, 6, 1]]],
	["Gabbia", [["c", 13, 22, 4], ["b", 5, 13], ["c", 5, 10, 1], ["s", 8, 6, 1, 4], ["s", 2, 9, 3, 1]]],
	["Collina", [["b", 4, 12], ["pc", [8, 17, 8, 14, 14, 10, 20, 14, 20, 17]], ["s", 1, 12, 5, 5], ["s", 3, 7, 4, 1]]],
	["Scogli", [["p", [0, 12, 3, 11, 7, 12, 8, 17, 0, 17]], ["s", 10, 9, 2, 2], ["c", 5, 6, 1], ["s", 2, 6, 2, 1]]],
	["Doppio Piano", [["c", 12, 24, 1], ["b", 6, 12], ["c", 7, 12, 1], ["s", 1, 7, 4, 1]]],
	["Cubi", [["s", 1, 12, 3, 5], ["s", 5, 13, 2, 4], ["s", 9, 10, 2, 2], ["s", 12, 13, 2, 4], ["c", 6, 2, 2]]],
	["Ponte Rotto", [["s", 0, 11, 12, 1], ["s", 4, 12, 2, 5], ["c", 6, 8, 1], ["s", 2, 6, 3, 1]]],
	["Imbuto", [["p", [0, 5, 11, 10, 11, 11, 0, 6]], ["s", 0, 13, 6, 4], ["c", 14, 6, 3], ["c", 4, 4, 1]]],
	["Torre", [["c", 8, 6, 9], ["b", 6, 12], ["s", 1, 12, 7, 5], ["s", 4, 6, 3, 1], ["c", 4, 2, 1]]],
	["Gradini", [["s", 2, 13, 3, 4], ["s", 5, 11, 3, 1], ["s", 8, 9, 3, 1], ["s", 11, 7, 2, 1], ["c", 4, 4, 1]]],
	["Lastrone", [["c", 10, 18, 4], ["b", 8, 10], ["s", 2, 6, 4, 1], ["c", 5, 4, 1]]],
]

static func layout_of(world: int, idx: int) -> int:
	return (idx + world * 4) % LAYOUTS.size()

static func _poly_t(a: Array, mirror: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		var x: float = float(a[i]) * T
		out.append(Vector2(SIZE.x - x if mirror else x, float(a[i + 1]) * T))
	if mirror:
		out.reverse()
	return out

## Costruisce i dati di una mappa. world = 0..4, idx = 0..13
static func build(world: int, idx: int) -> Dictionary:
	var W: Dictionary = WORLDS[world]
	var li := layout_of(world, idx)
	var lay: Array = LAYOUTS[li]
	var m := {"name": W.maps[idx], "world": world, "idx": idx, "arch": lay[0],
		"solids": [], "plats": [], "blocks": [], "barrels": [], "spawns": [], "pit": {}, "feats": [], "targets": [], "boxes": []}
	for e in lay[1]:
		match e[0]:
			"s":
				var r := Rect2(e[1] * T, e[2] * T, e[3] * T, e[4] * T)
				for rr in [r, mirror_r(r)]:
					m.solids.append({"poly": rect_poly(rr), "rect": rr, "kind": "solid"})
			"c":
				var r := Rect2(SIZE.x / 2.0 - e[2] * T / 2.0, e[1] * T, e[2] * T, e[3] * T)
				m.solids.append({"poly": rect_poly(r), "rect": r, "kind": "solid"})
			"p":
				for mir in [false, true]:
					var pp := _poly_t(e[1], mir)
					m.solids.append({"poly": pp, "rect": _bounds(pp), "kind": "hill"})
			"pc":
				var pp := _poly_t(e[1], false)
				m.solids.append({"poly": pp, "rect": _bounds(pp), "kind": "hill"})
			"b":
				# cassa fisica: si appoggia sulla superficie della casella indicata (e la gemella a destra)
				var c := Vector2(e[1] * T + T / 2.0, e[2] * T - BOX / 2.0)
				m.boxes.append(c); m.boxes.append(mirror_v(c))
	m.spawns = find_spawns(m)
	# niente casse dove nasce qualcuno
	m.boxes = m.boxes.filter(func(c): return m.spawns.all(func(sp): return absf(sp.x - c.x) > 60.0 or absf(sp.y - c.y) > 80.0))
	return m

static func _solid_at(m: Dictionary, p: Vector2) -> bool:
	for s in m.solids:
		if (s.rect as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, s.poly):
			return true
	return false

## Punti di partenza: sopra i blocchi della metà sinistra (e i gemelli a destra), con spazio libero sopra.
static func find_spawns(m: Dictionary) -> Array:
	var found := []     # [punto, è il terreno più basso in quella colonna]
	for tx in [3, 2, 4, 5, 6, 1, 7, 8, 9, 10, 11, 12]:
		var x: float = (tx + 0.5) * T
		var tops := []
		var y := 8.0
		var inside := false
		while y < SIZE.y - 30.0:
			var sol := _solid_at(m, Vector2(x, y))
			if sol and not inside:
				tops.append(y)
			inside = sol
			y += 4.0
		for i in tops.size():
			var top: float = tops[i]
			if top < 120.0:
				continue
			var clear := true
			for dy in [12.0, 40.0, 80.0, 110.0]:
				for dx in [-18.0, 0.0, 18.0]:
					if _solid_at(m, Vector2(x + dx, top - dy)):
						clear = false
			if not _solid_at(m, Vector2(x - 18, top + 6)) or not _solid_at(m, Vector2(x + 18, top + 6)):
				clear = false
			if clear:
				found.append([Vector2(x, top - 34.0), i == tops.size() - 1])
	if found.is_empty():
		return [Vector2(160, 200), mirror_v(Vector2(160, 200)), Vector2(160, 200), mirror_v(Vector2(160, 200))]
	# come nel genere si parte a terra ai due lati; i giocatori 3 e 4 su un punto diverso
	var a: Vector2 = found[0][0]
	for f in found:
		if f[1]:
			a = f[0]
			break
	var b: Vector2 = a
	for f in found:
		if absf(f[0].y - a.y) > 60.0 or absf(f[0].x - a.x) > 150.0:
			b = f[0]
			break
	return [a, mirror_v(a), b, mirror_v(b)]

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
		"barrels": [], "spawns": [Vector2(220, FLOOR - 34), Vector2(SIZE.x - 220, FLOOR - 34), Vector2(560, 246), Vector2(300, FLOOR - 34)],
		"pit": {}, "feats": [],
		"targets": [Vector2(560, 200), Vector2(330, 260), Vector2(790, 260), Vector2(960, 470), Vector2(560, 90), Vector2(160, 360)]}
	var rects := [Rect2(40, FLOOR, SIZE.x - 80, 120), Rect2(200, 340, 200, 40), Rect2(SIZE.x - 400, 340, 200, 40), Rect2(460, 280, 200, 40)]
	for r in rects:
		m.solids.append({"poly": rect_poly(r), "rect": r, "kind": "floor" if r.position.y == FLOOR else "solid"})
	return m
