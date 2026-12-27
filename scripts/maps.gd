extends RefCounted
## Le 10 arene: 5 mondi × 2, ognuna progettata a mano attorno a un'idea di gioco (tools/arene.py).
## Alcune sono simmetriche, altre no: lati diversi ma con vantaggi e rischi bilanciati (vedi tools/arene.py).

const SIZE := Vector2(1120, 600)
const FLOOR := 520.0

const WORLDS := [
	{"id": "fonderia", "name": "Il Forno", "end": "LA COLATA", "end_desc": "la lava sale!",
		"feats": ["conveyor", "crusher", "vent", "mover"], "pit": "lava"},
	{"id": "ghiacciaio", "name": "Il Frigorifero", "end": "LA BUFERA", "end_desc": "la tormenta chiude i lati!",
		"feats": ["icicle", "wind", "crumble", "pad"], "pit": "spikes"},
	{"id": "giungla", "name": "L'Orto", "end": "SPORE TOSSICHE", "end_desc": "la nube si stringe!",
		"feats": ["pad", "portal", "mover", "vine"], "pit": "acid"},
	{"id": "stazione", "name": "La Tavola", "end": "CEDIMENTO", "end_desc": "la stazione va in pezzi!",
		"feats": ["lowg", "portal", "laser", "mover"], "pit": "void"},
	{"id": "citta", "name": "Il Lavello", "end": "LA MAREA", "end_desc": "l'acqua sale!",
		"feats": ["current", "bubbles", "debris", "water"], "pit": "water"},
]


static func count() -> int:
	return WORLDS.size() * N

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
## Generato da tools/arene.py: [nome, idea, elementi] per mondo. Vedi lì la legenda.
const ARENE := [
	[
		["Bocca del Forno", "asimmetrica: a sinistra il pavimento lungo e aperto, a destra il piano di cottura più alto con i getti di fuoco; in mezzo la brace, attraversata da una pala che crolla; la pala appesa in alto domina il centro", [["S", 0, 12, 11, 3], ["S", 15, 10, 13, 5], ["VENT", 19.5, 10, 0], ["VENT", 24, 10, 3.5], ["CRM", 11, 12, 4], ["S", 10, 6.5, 6, 0.5], ["S", 1, 7, 5, 0.5], ["S", 22, 5, 5, 0.5], ["K", 17, 8, 1, 2], ["BOMB", 8, 12], ["B", 3, 12], ["SP4", 1, 12, 26, 10, 6, 12, 21, 10]]],
		["Pressa della Pasta", "simmetrica e stretta: corridoio lungo dove le due presse battono proprio dove ci si scontra; passerelle sopra e un trampolino negli angoli per salire in alto", [["c", 12, 26, 3], ["s", 0, 9, 1, 3], ["s", 3, 8, 5, 0.5], ["c", 4.5, 5, 0.5], ["s", 1, 4, 4, 0.5], ["kc", 10.5, 1, 1.5], ["crush", 9.5], ["pad", 1, 12, 1150], ["b", 6, 12], ["sp", 3, 12, 5, 8]]],
	],
	[
		["Ripiani", "asimmetrica: a sinistra il cartone del latte (riparo alto) e il ripiano coi ghiaccioli, a destra lo sportello con le mensole a scala; il ponte di ghiaccio sul buco crolla", [["S", 1, 13, 11, 2], ["S", 15, 13, 12, 2], ["CRM", 12, 13, 3], ["S", 4.5, 10, 2, 3], ["S", 8, 9.5, 4.5, 0.5], ["S", 0, 3.5, 10, 0.5], ["ICE", 8.5], ["S", 19, 10, 7, 0.5], ["S", 21, 6.5, 6, 0.5], ["S", 22, 3, 5, 0.5], ["PAD", 16, 13, 1200], ["BOMB", 24, 10], ["B", 9, 13], ["SP4", 2, 13, 21, 10, 9.5, 9.5, 18, 13]]],
		["Freezer", "simmetrica, verticale: un grande cubetto di ghiaccio al centro da conquistare, ponti che crollano ai lati, stalattiti che cadono su chi sta sotto", [["s", 0, 12, 9, 3], ["c", 8, 6, 4], ["crm", 9, 12, 2], ["c", 2, 22, 1], ["s", 2, 7.5, 4, 0.5], ["ice", 9.5], ["icec"], ["pad", 0, 12, 1150], ["k", 6, 10.5, 1, 1.5], ["sp", 2, 12, 3, 7.5]]],
	],
	[
		["Orto Pensile", "asimmetrica: isola grande e bassa a sinistra, isolette alte a destra; una piattaforma va avanti e indietro, una sale e scende; il trampolino al centro porta alla zucca appesa", [["S", 0, 11, 7, 4], ["S", 10, 13, 6, 2], ["S", 20, 9, 6, 2], ["S", 3, 5, 4, 0.5], ["S", 12, 6, 4, 0.5], ["S", 24, 4, 4, 0.5], ["MOV", 7, 9, 3, 3, 0, 5], ["MOV", 16.5, 11, 3, 0, -4, 4], ["PAD", 11, 13, 1250], ["K", 22, 7.5, 1, 1.5], ["BOMB", 14, 13], ["SP4", 1, 11, 25, 9, 5, 11, 21, 9]]],
		["Fagiolo Magico", "verticale e asimmetrica: un gambo sottile con le foglie alternate come in una pianta vera; si sale a zig-zag, la cima è esposta da ogni lato", [["S", 0, 13, 9, 2], ["S", 19, 13, 9, 2], ["S", 13.5, 3, 1, 12], ["S", 13, 2.5, 2, 0.5], ["S", 9.5, 10, 4, 0.5], ["S", 14.5, 7, 4, 0.5], ["S", 9.5, 5.5, 4, 0.5], ["S", 2, 8, 4, 0.5], ["S", 21, 9, 4, 0.5], ["S", 23, 4.5, 4, 0.5], ["PAD", 6, 13, 1200], ["PAD", 20, 13, 1200], ["B", 2, 13], ["BOMB", 25, 13], ["SP4", 4, 13, 23, 13, 3, 8, 16, 7]]],
	],
	[
		["Tavola Imbandita", "sopra e sotto il tavolo; il lampadario appeso domina il centro, i portali sotto il tavolo portano agli angoli in alto", [["c", 13, 26, 2], ["c", 7, 20, 1], ["s", 5, 8, 1, 5], ["s", 0, 9, 3, 1], ["c", 2.5, 4, 0.5], ["s", 0, 4, 4, 1], ["bombc", 7], ["port", 9, 12, "l", 2, 3, "r", 0], ["B", 9, 7], ["K", 17, 5.5, 1, 1.5], ["sp", 2, 13, 1, 9]]],
		["Torta Nuziale", "verticale a piani: chi sale è più esposto; le candeline in cima sputano fiamme, i grissini ai lati crollano", [["c", 12, 20, 3], ["c", 9, 14, 3], ["c", 6, 8, 3], ["s", 0, 9, 3, 1], ["s", 1, 5, 4, 1], ["crm", 3, 9, 4], ["vent", 11.5, 6], ["kc", 4.5, 1, 1.5], ["sp", 4, 12, 1, 9]]],
	],
	[
		["Lavandino", "una vasca asimmetrica: a destra il rubinetto (colonna alta e beccuccio), a sinistra la pila di piatti; le bolle al centro sollevano, i piatti galleggiano", [["p", [1, 5, 2.2, 5, 4, 11.8, 14, 11.8, 14, 13, 3, 13]], ["S", 8, 3.5, 3.5, 0.5], ["S", 22, 0.5, 1, 5], ["S", 17, 4.5, 5, 0.5], ["LIFT", 14, 3, 11.8], ["MOV", 4, 7, 3, 3, 0, 6], ["MOV", 20, 8.5, 3, -3, 0, 6], ["K", 7, 10.3, 1, 1.5], ["B", 10, 11.8], ["BOMB", 24, 11.8], ["SP4", 6, 11.8, 21, 11.8, 1.1, 5, 25.9, 5]]],
		["Scolapiatti", "asimmetrica: a sinistra lo scolapiatti coi piatti in piedi (ripari sottili), a destra la tazza gigante; lo scarico in basso è un portale a senso unico che riporta in alto", [["S", 5, 10, 9, 1], ["S", 6.3, 7.5, 0.4, 2.5], ["S", 8.8, 7.5, 0.4, 2.5], ["S", 11.3, 7.5, 0.4, 2.5], ["S", 0, 13, 5, 2], ["S", 16, 13, 12, 2], ["S", 18, 9, 4, 4], ["S", 23, 6, 4, 0.5], ["S", 1, 5, 4, 0.5], ["S", 12, 4, 4, 0.5], ["PORT", 15, 14, "u", 2.5, 4.2, "r", 1], ["BOMB", 19.5, 9], ["PAD", 25, 13, 1200], ["SP4", 1, 13, 26.5, 13, 9.5, 10, 16, 13]]],
	],
]

const N := 2

static func _poly_t(a: Array, mirror: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		var x: float = float(a[i]) * T
		out.append(Vector2(SIZE.x - x if mirror else x, float(a[i + 1]) * T))
	if mirror:
		out.reverse()
	return out

## Costruisce i dati di un'arena. world = 0..4, idx = 0..N-1
static func build(world: int, idx: int) -> Dictionary:
	var lay: Array = ARENE[world][idx]
	var m := {"name": lay[0], "idea": lay[1], "world": world, "idx": idx, "arch": lay[0],
		"solids": [], "plats": [], "blocks": [], "barrels": [], "spawns": [], "pit": {}, "feats": [], "targets": [], "boxes": []}
	var later := []
	for e in lay[2]:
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
			"k":
				var r := Rect2(e[1] * T, e[2] * T, e[3] * T, e[4] * T)
				m.blocks.append(r); m.blocks.append(mirror_r(r))
			"kc":
				m.blocks.append(Rect2(SIZE.x / 2.0 - e[2] * T / 2.0, e[1] * T, e[2] * T, e[3] * T))
			"b":
				var c := Vector2(e[1] * T + T / 2.0, e[2] * T - BOX / 2.0)
				m.boxes.append(c); m.boxes.append(mirror_v(c))
			"bomb":
				var c := Vector2((e[1] + 0.5) * T, e[2] * T - 28.0)
				m.barrels.append(c); m.barrels.append(mirror_v(c))
			"bombc":
				m.barrels.append(Vector2(SIZE.x / 2.0, e[1] * T - 28.0))
			"mov":
				var r := Rect2(e[1] * T, e[2] * T, e[3] * T, 14.0)
				var off := Vector2(e[4], e[5]) * T * 0.5
				# la piattaforma oscilla attorno al centro della corsa
				m.feats.append({"k": "mover", "rect": Rect2(r.position + off, r.size), "off": off, "period": float(e[6])})
				m.feats.append({"k": "mover", "rect": Rect2(mirror_r(r).position + Vector2(-off.x, off.y), r.size), "off": Vector2(-off.x, off.y), "period": float(e[6])})
			"movc":
				var off := Vector2(e[3], e[4]) * T * 0.5
				var r := Rect2(SIZE.x / 2.0 - e[2] * T / 2.0, e[1] * T, e[2] * T, 14.0)
				m.feats.append({"k": "mover", "rect": Rect2(r.position + off, r.size), "off": off, "period": float(e[5])})
			"crm":
				var r := Rect2(e[1] * T, e[2] * T, e[3] * T, 14.0)
				m.feats.append({"k": "crumble", "rect": r}); m.feats.append({"k": "crumble", "rect": mirror_r(r)})
			"crmc":
				m.feats.append({"k": "crumble", "rect": Rect2(SIZE.x / 2.0 - e[2] * T / 2.0, e[1] * T, e[2] * T, 14.0)})
			"pad":
				var p := Vector2((e[1] + 0.5) * T, e[2] * T)
				m.feats.append({"k": "pad", "pos": p, "power": float(e[3])})
				m.feats.append({"k": "pad", "pos": mirror_v(p), "power": float(e[3])})
			"vent":
				var p := Vector2(e[1] * T, e[2] * T)
				m.feats.append({"k": "vent", "pos": p, "h": 300.0, "ph": 0.0})
				m.feats.append({"k": "vent", "pos": mirror_v(p), "h": 300.0, "ph": 3.5})
			"liftc":
				m.feats.append({"k": "bubbles", "rect": Rect2(SIZE.x / 2.0 - 32.0, e[1] * T, 64.0, (e[2] - e[1]) * T)})
			"lift":
				for x in [e[1] * T, SIZE.x - e[1] * T]:
					m.feats.append({"k": "bubbles", "rect": Rect2(x - 32.0, e[2] * T, 64.0, (e[3] - e[2]) * T)})
			"port":
				var dirs := {"l": Vector2.LEFT, "r": Vector2.RIGHT, "u": Vector2.UP, "d": Vector2.DOWN}
				var a := Vector2(e[1], e[2]) * T
				var b := Vector2(e[4], e[5]) * T
				var one: bool = int(e[7]) == 1
				m.feats.append({"k": "portal", "a": a, "b": b, "da": dirs[e[3]], "db": dirs[e[6]], "one": one, "c": Color(1.0, 0.35, 0.9)})
				m.feats.append({"k": "portal", "a": mirror_v(a), "b": mirror_v(b), "da": dirs[e[3]] * Vector2(-1, 1), "db": dirs[e[6]] * Vector2(-1, 1), "one": one, "c": Color(0.3, 1.0, 0.85)})
			"crush", "ice", "icec", "CRUSH", "ICE":
				later.append(e)
			# pezzi singoli, senza gemello (arene asimmetriche)
			"S":
				var r := Rect2(e[1] * T, e[2] * T, e[3] * T, e[4] * T)
				m.solids.append({"poly": rect_poly(r), "rect": r, "kind": "solid"})
			"K":
				m.blocks.append(Rect2(e[1] * T, e[2] * T, e[3] * T, e[4] * T))
			"B":
				m.boxes.append(Vector2(e[1] * T + T / 2.0, e[2] * T - BOX / 2.0))
			"BOMB":
				m.barrels.append(Vector2((e[1] + 0.5) * T, e[2] * T - 28.0))
			"MOV":
				var r := Rect2(e[1] * T, e[2] * T, e[3] * T, 14.0)
				var off := Vector2(e[4], e[5]) * T * 0.5
				m.feats.append({"k": "mover", "rect": Rect2(r.position + off, r.size), "off": off, "period": float(e[6])})
			"CRM":
				m.feats.append({"k": "crumble", "rect": Rect2(e[1] * T, e[2] * T, e[3] * T, 14.0)})
			"PAD":
				m.feats.append({"k": "pad", "pos": Vector2((e[1] + 0.5) * T, e[2] * T), "power": float(e[3])})
			"VENT":
				m.feats.append({"k": "vent", "pos": Vector2(e[1] * T, e[2] * T), "h": 300.0, "ph": float(e[3])})
			"LIFT":
				m.feats.append({"k": "bubbles", "rect": Rect2(e[1] * T - 32.0, e[2] * T, 64.0, (e[3] - e[2]) * T)})
			"PORT":
				var dirs2 := {"l": Vector2.LEFT, "r": Vector2.RIGHT, "u": Vector2.UP, "d": Vector2.DOWN}
				m.feats.append({"k": "portal", "a": Vector2(e[1], e[2]) * T, "b": Vector2(e[4], e[5]) * T, "da": dirs2[e[3]], "db": dirs2[e[6]], "one": int(e[7]) == 1, "c": Color(1.0, 0.35, 0.9)})
	# elementi che dipendono dal terreno già costruito
	for e in later:
		match e[0]:
			"crush":
				for x in [e[1] * T, SIZE.x - e[1] * T]:
					var bot := surface_below(m, Vector2(x, 60.0))
					m.feats.append({"k": "crusher", "x": x, "top": 0.0, "bottom": bot, "w": 110.0, "ph": 0.0 if x < SIZE.x / 2.0 else 4.0})
			"CRUSH":
				var x1: float = e[1] * T
				m.feats.append({"k": "crusher", "x": x1, "top": 0.0, "bottom": surface_below(m, Vector2(x1, 60.0)), "w": 110.0, "ph": float(e[2])})
			"ice", "icec", "ICE":
				var xs := [SIZE.x / 2.0] if e[0] == "icec" else ([e[1] * T] if e[0] == "ICE" else [e[1] * T, SIZE.x - e[1] * T])
				for x in xs:
					var y := 0.0
					for r in _all_rects(m):
						if x >= r.position.x and x <= r.end.x and r.end.y < 300.0:
							y = maxf(y, r.end.y)
					m.feats.append({"k": "icicle", "pos": Vector2(x, y), "ph": 1.5 if x == SIZE.x / 2.0 else 0.0})
	m.spawns = find_spawns(m)
	for e in lay[2]:
		if e[0] == "SP4":
			m.spawns = []
			for q in 4:
				m.spawns.append(Vector2((e[1 + q * 2] + 0.5) * T, e[2 + q * 2] * T - 34.0))
		if e[0] == "sp":      # punti di partenza fissati a mano (superficie della casella)
			var a := Vector2((e[1] + 0.5) * T, e[2] * T - 34.0)
			var b := Vector2((e[3] + 0.5) * T, e[4] * T - 34.0)
			m.spawns = [a, mirror_v(a), b, mirror_v(b)]
	# niente casse dove nasce qualcuno
	m.boxes = m.boxes.filter(func(c): return m.spawns.all(func(sp): return absf(sp.x - c.x) > 60.0 or absf(sp.y - c.y) > 80.0))
	return m

static func _solid_at(m: Dictionary, p: Vector2) -> bool:
	for r in m.blocks:
		if (r as Rect2).grow(6.0).has_point(p):
			return true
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
## lobby = sala d'attesa: un solo bersaglio, al centro del campo libero sotto i riquadri dei giocatori.
static func training(lobby := false) -> Dictionary:
	var m := {"name": "Poligono", "world": -1, "idx": 0, "arch": "Allenamento", "solids": [], "plats": [], "blocks": [],
		"barrels": [], "spawns": [Vector2(220, FLOOR - 34), Vector2(SIZE.x - 220, FLOOR - 34), Vector2(560, 246), Vector2(300, FLOOR - 34)],
		"pit": {}, "feats": [],
		"targets": [Vector2(560, 200), Vector2(330, 260), Vector2(790, 260), Vector2(960, 470), Vector2(560, 90), Vector2(160, 360)]}
	if lobby:
		m.targets = [Vector2(560, 440)]
	var rects := [Rect2(40, FLOOR, SIZE.x - 80, 120), Rect2(200, 340, 200, 40), Rect2(SIZE.x - 400, 340, 200, 40), Rect2(460, 280, 200, 40)]
	for r in rects:
		m.solids.append({"poly": rect_poly(r), "rect": r, "kind": "floor" if r.position.y == FLOOR else "solid"})
	return m
