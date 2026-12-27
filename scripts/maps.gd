extends RefCounted
## Le 40 mappe: 5 mondi × 8, ognuna disegnata a mano attorno a un'idea diversa (tools/mappe2.py).
## Ogni mappa è simmetrica, così nessun lato è avvantaggiato.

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
## Generato da tools/mappe2.py: [nome, idea, elementi] per mondo.
const MAPS := [
	[
		["Margherita", "una grande pizza sospesa sopra la fossa del forno", [["s", 2, 12, 8, 5], ["c", 8, 14, 1], ["s", 0, 5, 4, 1], ["c", 4, 4, 1], ["k", 9, 7, 1, 1], ["b", 5, 12], ["pl", 0, 9, 2]]],
		["Diavola", "due fette inclinate che scivolano verso la fossa al centro", [["p", [0, 9, 12, 13, 12, 17, 0, 17]], ["c", 5, 4, 1], ["s", 4, 5, 4, 1], ["s", 8, 9, 2, 1], ["plc", 12, 6], ["k", 6, 9.5, 1, 1.5], ["b", 3, 10.2], ["pl", 1, 6, 2]]],
		["Pala", "un'unica lunga pala sul vuoto, con un riparo in mezzo", [["c", 10, 20, 1], ["c", 7, 2, 3], ["s", 1, 6, 4, 1], ["s", 7, 4, 3, 1], ["k", 7, 8, 1, 2], ["b", 10, 10], ["pl", 5, 13, 3], ["plc", 4, 4]]],
		["Forno a Legna", "si combatte dentro la cupola del forno o sopra il tetto", [["c", 12, 26, 5], ["pc", [6, 9, 7.5, 6, 10, 4, 14, 3.2, 18, 4, 20.5, 6, 22, 9, 21, 9, 19.6, 6.6, 17.6, 5, 14, 4.3, 10.4, 5, 8.4, 6.6, 7, 9]], ["b", 10, 12], ["s", 0, 7, 3, 1], ["k", 12, 10, 1, 2], ["pl", 2, 9, 3], ["plc", 1.8, 4]]],
		["Calzone", "una gobba enorme in mezzo: i colpi passano sopra la cresta", [["pc", [4, 17, 4, 13, 7, 10.6, 10, 9.3, 14, 8.8, 18, 9.3, 21, 10.6, 24, 13, 24, 17]], ["s", 0, 7, 3, 1], ["c", 4, 4, 1], ["b", 8, 10.3], ["pl", 0, 11, 3], ["plc", 6, 6], ["kc", 7.8, 2, 1]]],
		["Brace", "carboni ardenti sparsi nel vuoto: niente pavimento, solo salti", [["s", 2, 11, 3, 2], ["s", 7, 13, 2, 2], ["s", 9, 8, 2, 2], ["s", 4, 6, 2, 2], ["c", 11, 2, 2], ["c", 4, 2, 2], ["k", 5, 9.5, 1.5, 1.5], ["pl", 1, 7, 2], ["plc", 8, 3]]],
		["Focaccia", "un pavimento pieno di buchi in cui si può cadere", [["s", 0, 12, 5, 5], ["s", 7, 12, 4, 5], ["c", 12, 2, 5], ["s", 3, 8, 3, 1], ["c", 6, 6, 1], ["b", 2, 12], ["k", 8, 10, 2, 2], ["pl", 0, 8, 2]]],
		["Lievito", "una piramide di pasta al centro: chi tiene la cima comanda", [["s", 0, 13, 6, 4], ["c", 13, 12, 4], ["c", 10, 8, 3], ["c", 7, 4, 3], ["s", 1, 8, 3, 1], ["k", 4, 11, 1, 2], ["b", 1, 13], ["pl", 5.5, 10, 2.5]]],
	],
	[
		["Ripiano Alto", "tre ripiani sottili, con i buchi in punti diversi", [["s", 1, 13, 10, 1], ["s", 0, 9, 5, 1], ["c", 9, 10, 1], ["s", 3, 5, 6, 1], ["b", 3, 13], ["b", 10, 9], ["k", 6, 3, 1, 2], ["kc", 7, 1, 2]]],
		["Cassetto Verdure", "un cassetto aperto ai due lati: si passa dentro o sopra", [["c", 9, 16, 1], ["c", 13, 16, 1], ["s", 0, 11, 4, 1], ["s", 3, 5, 3, 1], ["b", 9, 13], ["k", 8, 11, 1, 2], ["b", 1, 11], ["plc", 5, 4]]],
		["Cubetti", "la vaschetta del ghiaccio: un pavimento a scomparti", [["c", 12, 22, 5], ["s", 6, 10, 1, 2], ["s", 10, 10, 1, 2], ["c", 10, 1, 2], ["s", 2, 6, 3, 1], ["c", 6, 4, 1], ["b", 4, 12], ["b", 8, 12], ["kc", 8, 2, 2], ["pl", 0, 9, 2]]],
		["Barattoli", "barattoli di altezze diverse con il coperchio che sporge", [["s", 2, 10, 2, 7], ["s", 1.5, 9.5, 3, 0.5], ["s", 6, 7, 2, 10], ["s", 5.5, 6.5, 3, 0.5], ["s", 10, 11, 2, 6], ["s", 9.5, 10.5, 3, 0.5], ["c", 4, 4, 1], ["pl", 3.5, 9, 2], ["b", 6, 6.5], ["k", 12, 8, 1, 1]]],
		["Sportello", "due muri appesi: si passa sotto o si salta sopra", [["c", 13, 24, 4], ["s", 9, 4, 1, 6], ["c", 8, 4, 1], ["s", 3, 9, 3, 1], ["b", 5, 13], ["b", 12, 13], ["kc", 11, 1, 2], ["pl", 6, 6, 2]]],
		["Freezer", "un soffitto basso e una colonna in mezzo: i colpi rimbalzano", [["c", 13, 22, 4], ["c", 4, 16, 1], ["c", 9, 2, 4], ["s", 3, 9, 3, 1], ["k", 6, 11, 1, 2], ["b", 3, 13], ["pl", 5, 8, 3]]],
		["Panetto di Burro", "un grosso panetto al centro e i bordi bassi ai lati", [["c", 8, 10, 6], ["s", 0, 12, 7, 5], ["s", 3, 7, 3, 1], ["c", 4, 2, 1], ["kc", 6, 2, 2], ["b", 2, 12], ["pl", 7, 10, 2]]],
		["Portauova", "un pavimento a onde come il portauova", [["p", [0, 11, 2, 13, 4, 11, 6, 13, 8, 11, 10, 13, 12, 11, 12, 17, 0, 17]], ["c", 11, 4, 6], ["c", 6, 6, 1], ["s", 3, 6, 2, 1], ["sp", 3.5, 11, 7.5, 11], ["b", 1.5, 13], ["pl", 5, 8, 3], ["kc", 9, 2, 2]]],
	],
	[
		["Lattughe", "colline morbide da una parte all'altra", [["p", [0, 12, 3, 10.5, 6, 11, 9, 12.5, 12, 11.5, 14, 11, 14, 17, 0, 17]], ["s", 4, 6, 3, 1], ["c", 4, 3, 1], ["b", 6, 11.2], ["k", 11, 10, 1.5, 1.5], ["pl", 8, 8, 3]]],
		["Carote", "punte di carota che spuntano dal terreno e ciuffi di foglie sospesi", [["c", 13, 26, 4], ["p", [4, 13, 5.5, 10.5, 7, 13]], ["p", [9, 13, 10, 11.5, 11, 13]], ["pc", [12.5, 13, 14, 9.5, 15.5, 13]], ["s", 3, 7, 3, 1], ["c", 5, 4, 1], ["k", 1, 11, 1, 2], ["b", 8, 13], ["pl", 7, 10, 3]]],
		["Spaventapasseri", "una grande croce in mezzo divide il campo", [["c", 13, 26, 4], ["c", 4, 2, 9], ["c", 6, 10, 1], ["s", 1, 9, 3, 1], ["b", 4, 13], ["k", 9, 11, 1, 2], ["pl", 5, 5, 3]]],
		["Zucca", "una zucca enorme al centro del campo", [["c", 13, 26, 4], ["pc", [10.5, 13, 9, 11.5, 9.5, 9.5, 11.5, 8.2, 16.5, 8.2, 18.5, 9.5, 19, 11.5, 17.5, 13]], ["s", 2, 7, 4, 1], ["c", 7, 1, 1], ["b", 5, 13], ["k", 1, 11, 1, 2], ["pl", 6, 10, 2]]],
		["Recinto", "una staccionata bassa da scavalcare e due rami sopra", [["c", 13, 26, 4], ["c", 10.5, 16, 0.5], ["s", 6, 11, 1, 2], ["s", 10, 11, 1, 2], ["s", 1, 7, 3, 1], ["c", 6, 4, 1], ["b", 2, 13], ["b", 8, 13], ["pl", 4, 9, 2]]],
		["Serra", "il tetto spiovente della serra: dentro al riparo o sopra a scivolare", [["c", 13, 22, 4], ["pc", [5, 8, 14, 3.5, 23, 8, 22, 8.6, 14, 4.4, 6, 8.6]], ["c", 10, 6, 1], ["s", 0, 9, 3, 1], ["b", 9, 13], ["k", 7, 11, 1, 2], ["pl", 1, 6, 3]]],
		["Fagiolo Magico", "una pianta di fagioli che sale: tutto si gioca in verticale", [["s", 0, 13, 6, 4], ["c", 13, 4, 4], ["s", 9, 10, 2, 1], ["c", 8, 3, 1], ["s", 9, 6, 2, 1], ["c", 3, 3, 1], ["s", 2, 8, 3, 1], ["k", 2, 11, 1, 2], ["b", 4, 13], ["pl", 6, 11, 2]]],
		["Zucchine", "zucchine giganti inclinate verso il centro", [["p", [0, 6, 1, 5.2, 10, 9.2, 9, 10]], ["s", 0, 13, 9, 4], ["c", 12, 4, 1], ["c", 5, 2, 1], ["b", 3, 13], ["k", 6, 11, 1, 2], ["plc", 9, 4]]],
	],
	[
		["Tovaglia", "il tavolo apparecchiato: sopra, sotto e sulle sedie", [["c", 8, 20, 1], ["s", 5, 9, 1, 8], ["s", 0, 11, 3, 1], ["s", 0, 8, 1, 3], ["k", 8, 6, 1, 2], ["b", 12, 8], ["pl", 7, 13, 5]]],
		["Torta a Piani", "una torta a tre piani con le candeline in cima", [["c", 12, 14, 5], ["c", 9, 10, 3], ["c", 6, 6, 3], ["s", 12, 4, 1, 2], ["s", 0, 10, 3, 1], ["k", 9.5, 7, 1, 2], ["b", 1, 10], ["pl", 4, 7, 3]]],
		["Candeline", "candele alte nel vuoto: si salta da una cima all'altra", [["s", 1, 10, 2, 7], ["s", 5, 8, 2, 9], ["s", 9, 11, 2, 6], ["c", 6, 2, 11], ["pl", 3, 9, 2], ["pl", 7, 10, 2], ["b", 1, 10]]],
		["Brindisi", "due bicchieri e una bottiglia in mezzo", [["c", 13, 26, 4], ["s", 3, 10, 1, 3], ["s", 8, 10, 1, 3], ["c", 9, 2, 4], ["c", 5, 4, 1], ["s", 4, 6, 3, 1], ["b", 1, 13], ["k", 5.5, 11, 1, 2], ["pl", 10, 7, 2]]],
		["Antipasto", "piattini disposti in cerchio attorno al centro", [["c", 3, 4, 1], ["s", 7, 5, 3, 1], ["s", 4, 9, 3, 1], ["s", 7, 13, 3, 1], ["c", 14, 4, 1], ["c", 9, 2, 1], ["k", 8, 4, 1, 1], ["b", 5, 9], ["plc", 11, 3]]],
		["Festoni", "due festoni appesi a V e una fossa sotto", [["p", [0, 4, 14, 9, 14, 9.8, 0, 4.8]], ["s", 0, 13, 10, 4], ["c", 12, 2, 1], ["b", 3, 13], ["k", 7, 11, 1, 2], ["pl", 4, 8, 3]]],
		["Tazzina", "una tazzina sul piattino in mezzo al vuoto", [["c", 12, 10, 1], ["s", 10, 8, 1, 4], ["s", 0, 10, 4, 1], ["s", 2, 6, 3, 1], ["c", 4, 4, 1], ["k", 12, 11, 1, 1], ["b", 1, 10], ["pl", 6, 9, 3]]],
		["Vassoio", "un vassoio largo sorretto da un solo piede", [["c", 10, 16, 1], ["c", 11, 2, 6], ["s", 0, 13, 5, 4], ["s", 1, 7, 3, 1], ["c", 6, 6, 1], ["b", 8, 10], ["k", 11, 8, 1, 2], ["pl", 1, 10.5, 3]]],
	],
	[
		["Lavandino", "una vasca a scodella: si scivola verso il fondo", [["p", [1, 6, 2.2, 6, 4, 11.8, 14, 11.8, 14, 13, 3, 13]], ["c", 6, 4, 1], ["b", 8, 11.8], ["k", 12, 10.3, 1.5, 1.5], ["pl", 5, 8, 3], ["plc", 3.5, 4]]],
		["Tappo", "la vasca con lo scarico aperto in mezzo", [["p", [1, 6, 2.2, 6, 4, 11.8, 12.8, 11.8, 12.8, 13, 3, 13]], ["s", 6, 8, 2, 1], ["c", 5, 3, 1], ["b", 9, 11.8], ["k", 5, 10.3, 1, 1.5], ["plc", 9, 3]]],
		["Scolapiatti", "piatti in piedi sulla griglia: ripari sottili da scavalcare", [["c", 10, 16, 1], ["s", 7, 7.5, 0.5, 2.5], ["s", 10, 7.5, 0.5, 2.5], ["c", 7.5, 0.5, 2.5], ["s", 0, 13, 5, 4], ["s", 1, 6, 3, 1], ["b", 8, 10], ["k", 3, 11, 1, 2], ["plc", 4, 4]]],
		["Rubinetto", "un grosso rubinetto appeso al centro", [["c", 13, 24, 4], ["c", 0, 2, 4], ["c", 4, 8, 1], ["s", 5, 9, 3, 1], ["s", 0, 6, 2, 1], ["b", 3, 13], ["k", 9, 11, 1, 2], ["pl", 9, 7, 2]]],
		["Pentolone", "una pentola larga e bassa: dentro ci si ripara", [["c", 13, 24, 4], ["s", 8, 10, 1, 3], ["s", 2, 7, 3, 1], ["s", 7, 5, 2, 1], ["c", 4, 2, 1], ["k", 11, 11, 1, 2], ["b", 4, 13], ["plc", 7.5, 4]]],
		["Piatti Sporchi", "piatti inclinati uno sull'altro", [["p", [1, 8, 9, 10, 9, 11, 1, 9]], ["p", [5, 12, 13, 14, 13, 15, 5, 13]], ["c", 5, 4, 1], ["k", 3, 7.5, 1, 1], ["pl", 0, 12, 3], ["plc", 9, 4]]],
		["Spugna", "una spugna piena di fessure in cui si può cadere", [["s", 4, 9, 4, 5], ["s", 10, 9, 3, 5], ["s", 1, 5, 3, 1], ["c", 4, 4, 1], ["s", 0, 12, 2, 1], ["sp", 6, 9, 11.5, 9], ["b", 5, 9], ["k", 8, 9, 2, 1], ["pl", 4, 2.5, 3]]],
		["Bolle", "bolle tonde di grandezze diverse sospese nel vuoto", [["p", [6.48, 11.61, 5.61, 12.48, 4.39, 12.48, 3.52, 11.61, 3.52, 10.39, 4.39, 9.52, 5.61, 9.52, 6.48, 10.39]], ["p", [10.7, 7.5, 10, 8.2, 9, 8.2, 8.3, 7.5, 8.3, 6.5, 9, 5.8, 10, 5.8, 10.7, 6.5]], ["pc", [16.03, 12.34, 14.84, 13.53, 13.16, 13.53, 11.97, 12.34, 11.97, 10.66, 13.16, 9.47, 14.84, 9.47, 16.03, 10.66]], ["pc", [14.92, 3.88, 14.38, 4.42, 13.62, 4.42, 13.08, 3.88, 13.08, 3.12, 13.62, 2.58, 14.38, 2.58, 14.92, 3.12]], ["p", [3.83, 5.34, 3.34, 5.83, 2.66, 5.83, 2.17, 5.34, 2.17, 4.66, 2.66, 4.17, 3.34, 4.17, 3.83, 4.66]], ["sp", 5, 9.55, 9.5, 5.8], ["pl", 0, 9, 2], ["kc", 7, 1, 1], ["k", 7, 12, 1, 1]]],
	],
]

const N := 8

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
	var lay: Array = MAPS[world][idx]
	var m := {"name": lay[0], "idea": lay[1], "world": world, "idx": idx, "arch": lay[0],
		"solids": [], "plats": [], "blocks": [], "barrels": [], "spawns": [], "pit": {}, "feats": [], "targets": [], "boxes": []}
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
			"pl":
				var r := Rect2(e[1] * T, e[2] * T, e[3] * T, 14.0)
				m.plats.append(r); m.plats.append(mirror_r(r))
			"plc":
				m.plats.append(Rect2(SIZE.x / 2.0 - e[2] * T / 2.0, e[1] * T, e[2] * T, 14.0))
			"b":
				# cassa fisica: si appoggia sulla superficie della casella indicata (e la gemella a destra)
				var c := Vector2(e[1] * T + T / 2.0, e[2] * T - BOX / 2.0)
				m.boxes.append(c); m.boxes.append(mirror_v(c))
	m.spawns = find_spawns(m)
	for e in lay[2]:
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
