extends RefCounted
## Le 60 arene: 5 mondi × 12, disegnate a griglia in tools/mappe.py e controllate da tools/arene.py
## (salti veri, portali, partenze per 4 giocatori). Si rigenerano con: python3 tools/arene.py --gd

const SIZE := Vector2(1120, 600)
const FLOOR := 520.0

const WORLDS := [
	{"id": "fonderia", "name": "La Fonderia", "end": "LA COLATA", "end_desc": "la lava sale!",
		"feats": ["conveyor", "crusher", "vent", "mover"], "pit": "lava"},
	{"id": "ghiacciaio", "name": "Il Ghiacciaio", "end": "LA BUFERA", "end_desc": "la tormenta chiude i lati!",
		"feats": ["icicle", "wind", "crumble", "pad"], "pit": "spikes"},
	{"id": "giungla", "name": "La Giungla al Neon", "end": "SPORE TOSSICHE", "end_desc": "la nube si stringe!",
		"feats": ["pad", "portal", "mover", "vine"], "pit": "acid"},
	{"id": "stazione", "name": "La Stazione Orbitale", "end": "CEDIMENTO", "end_desc": "la stazione va in pezzi!",
		"feats": ["lowg", "portal", "laser", "mover"], "pit": "void"},
	{"id": "citta", "name": "La Città Sommersa", "end": "LA MAREA", "end_desc": "l'acqua sale!",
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
		["Crogiolo", "il classico: pavimento largo, un blocco al centro come riparo, passerelle ai lati e una in alto", [["S", 12, 9, 4, 6], ["S", 2, 12, 10, 3], ["S", 16, 12, 10, 3], ["S", 10, 5, 8, 0.5], ["S", 3, 8, 5, 0.5], ["S", 20, 8, 5, 0.5], ["B", 9, 12], ["B", 18, 12], ["SP4", 3, 12, 24, 12, 6, 8, 21, 8]]],
		["Le Presse", "corridoio lungo: due presse battono dove ci si incrocia, sporgenze laterali e un muro che si rompe al centro", [["S", 0, 8, 5, 1], ["S", 23, 8, 5, 1], ["S", 0, 13, 28, 2], ["K", 13, 11, 2, 2], ["S", 2, 3, 4, 0.5], ["S", 22, 3, 4, 0.5], ["S", 11, 6, 6, 0.5], ["CRUSH", 7.5, 0], ["CRUSH", 20.5, 0], ["SP4", 1, 13, 26, 13, 2, 8, 25, 8]]],
		["Ponte Mobile", "asimmetrica: banchina bassa a sinistra, altopiano a destra; in mezzo la lava e una piattaforma che fa la spola", [["S", 18, 8, 1, 6], ["S", 19, 9, 9, 5], ["S", 0, 12, 11, 2], ["S", 12, 4, 4, 0.5], ["S", 20, 5, 5, 0.5], ["S", 3, 7, 5, 0.5], ["B", 7, 12], ["MOV", 11.5, 11, 3, 3, 0, 5], ["SP4", 1, 12, 25, 9, 5, 7, 22, 5]]],
		["La Cappa", "sotto la cappa: un tetto basso con un'apertura al centro, due colonne come ripari, chi sale sul tetto domina", [["S", 0, 2, 10, 1], ["S", 18, 2, 10, 1], ["S", 10, 10, 1, 5], ["S", 17, 10, 1, 5], ["S", 0, 13, 10, 2], ["S", 11, 13, 6, 2], ["S", 18, 13, 10, 2], ["S", 12, 5, 4, 0.5], ["S", 2, 7, 6, 0.5], ["S", 20, 7, 6, 0.5], ["B", 9, 13], ["B", 18, 13], ["SP4", 1, 13, 26, 13, 4, 7, 23, 7]]],
		["Gradinata", "asimmetrica: si sale a gradoni verso il balcone di destra, che ha una grotta sotto; a sinistra le passerelle compensano", [["S", 22, 6, 6, 3], ["S", 14, 8, 5, 7], ["S", 9, 10, 5, 5], ["S", 0, 12, 9, 3], ["S", 19, 12, 9, 3], ["K", 22, 5, 1, 1], ["S", 8, 3, 5, 0.5], ["S", 2, 7, 5, 0.5], ["B", 5, 12], ["SP4", 1, 12, 25, 6, 4, 7, 24, 12]]],
		["Torri", "due torri sospese con il cappello: sotto si passa, sopra si spara; al centro la lava con un'isoletta", [["S", 4, 4, 4, 1], ["S", 20, 4, 4, 1], ["S", 6, 5, 2, 4], ["S", 20, 5, 2, 4], ["S", 0, 12, 12, 2], ["S", 16, 12, 12, 2], ["S", 1, 7, 3, 0.5], ["S", 24, 7, 3, 0.5], ["S", 8, 8, 3, 0.5], ["S", 17, 8, 3, 0.5], ["S", 12, 10, 4, 0.5], ["BOMB", 10, 12], ["BOMB", 17, 12], ["SP4", 1, 12, 26, 12, 5, 4, 22, 4]]],
		["Colata", "niente pavimento: tre isole di ferro sulla lava, i getti di fiamma sulle isole basse, il ponte alto in mezzo", [["S", 1, 8, 4, 2], ["S", 23, 8, 4, 2], ["S", 6, 12, 7, 2], ["S", 15, 12, 7, 2], ["S", 9, 4, 10, 0.5], ["VENT", 11.5, 12, 0], ["VENT", 16.5, 12, 0], ["SP4", 6, 12, 21, 12, 2, 8, 25, 8]]],
		["Bunker", "pavimento piatto con muretti bassi e un muro centrale: si avanza di riparo in riparo", [["S", 13, 9, 2, 6], ["S", 8, 10, 1, 5], ["S", 19, 10, 1, 5], ["S", 0, 12, 8, 3], ["S", 9, 12, 4, 3], ["S", 15, 12, 4, 3], ["S", 20, 12, 8, 3], ["S", 9, 5, 4, 0.5], ["S", 15, 5, 4, 0.5], ["S", 1, 7, 5, 0.5], ["S", 22, 7, 5, 0.5], ["B", 5, 12], ["B", 22, 12], ["SP4", 1, 12, 26, 12, 3, 7, 24, 7]]],
		["Catene", "asimmetrica e sparsa: tante passerelle piccole a quote diverse sopra la lava, un carrello corre in basso", [["S", 0, 8, 5, 1], ["S", 0, 12, 4, 2], ["S", 21, 12, 7, 2], ["S", 3, 3, 4, 0.5], ["S", 19, 3, 5, 0.5], ["S", 10, 6, 5, 0.5], ["S", 23, 6, 5, 0.5], ["S", 6, 9, 5, 0.5], ["S", 16, 9, 5, 0.5], ["MOV", 4.5, 13, 3, 12, 0, 7], ["SP4", 1, 12, 25, 12, 12, 6, 21, 3]]],
		["Altoforno", "una fornace al centro con la stanza dentro: si entra dal basso, si combatte anche sul tetto", [["S", 10, 3, 8, 1], ["S", 10, 4, 1, 4], ["S", 17, 4, 1, 4], ["S", 0, 12, 28, 2], ["S", 1, 7, 5, 0.5], ["S", 22, 7, 5, 0.5], ["S", 12, 8, 4, 0.5], ["B", 8, 12], ["B", 19, 12], ["SP4", 1, 12, 26, 12, 2, 7, 25, 7]]],
		["Binari", "due piani lunghi uno sopra l'altro, collegati solo al centro; ripari che si rompono su entrambi", [["S", 0, 7, 12, 1], ["S", 16, 7, 12, 1], ["S", 0, 12, 28, 2], ["K", 9, 5, 1, 2], ["K", 18, 5, 1, 2], ["K", 13, 10, 2, 2], ["K", 8, 11, 1, 1], ["K", 19, 11, 1, 1], ["S", 4, 3, 5, 0.5], ["S", 19, 3, 5, 0.5], ["SP4", 1, 12, 26, 12, 2, 7, 25, 7]]],
		["Crollo", "asimmetrica: un ponte lungo che crolla sotto i piedi tra la scarpata alta e la banchina bassa", [["S", 0, 10, 7, 5], ["S", 21, 12, 7, 3], ["S", 12, 3, 6, 0.5], ["S", 1, 5, 4, 0.5], ["S", 16, 7, 5, 0.5], ["S", 23, 8, 5, 0.5], ["CRM", 8, 7, 5], ["CRM", 7, 11, 14], ["SP4", 2, 10, 25, 12, 3, 5, 18, 7]]],
	],
	[
		["Crepaccio", "due banchi di ghiaccio divisi da un crepaccio con un ponte che crolla; stalattiti sotto le sporgenze alte", [["S", 8, 2, 5, 1], ["S", 15, 2, 5, 1], ["S", 0, 12, 11, 3], ["S", 17, 12, 11, 3], ["S", 1, 7, 5, 0.5], ["S", 12, 7, 4, 0.5], ["S", 22, 7, 5, 0.5], ["CRM", 11, 12, 6], ["ICE", 10.5], ["ICE", 17.5], ["B", 8, 12], ["B", 19, 12], ["SP4", 1, 12, 26, 12, 2, 7, 25, 7]]],
		["Iceberg", "una piramide di ghiaccio al centro da conquistare; trampolini ai piedi e mensole ai lati", [["S", 12, 6, 4, 8], ["S", 10, 8, 2, 6], ["S", 16, 8, 2, 6], ["S", 8, 10, 2, 4], ["S", 18, 10, 2, 4], ["S", 0, 12, 8, 2], ["S", 20, 12, 8, 2], ["S", 3, 2, 4, 0.5], ["S", 21, 2, 4, 0.5], ["S", 2, 6, 5, 0.5], ["S", 21, 6, 5, 0.5], ["PAD", 7, 12, 1200], ["PAD", 20, 12, 1200], ["SP4", 1, 12, 26, 12, 3, 6, 24, 6]]],
		["Grotta", "dentro la grotta: soffitto chiuso con un'apertura al centro, stalattiti che cadono sulle mensole", [["S", 0, 0, 12, 2], ["S", 16, 0, 12, 2], ["S", 0, 12, 28, 2], ["K", 9, 11, 1, 1], ["K", 18, 11, 1, 1], ["S", 2, 7, 5, 0.5], ["S", 11, 7, 6, 0.5], ["S", 21, 7, 5, 0.5], ["ICE", 4.5], ["ICE", 23.5], ["SP4", 1, 12, 26, 12, 3, 7, 24, 7]]],
		["Lastre", "asimmetrica: lastre di ghiaccio sospese in diagonale tra due banchi, un ponte fragile in basso", [["S", 21, 9, 7, 6], ["S", 0, 12, 7, 3], ["S", 8, 3, 5, 0.5], ["S", 20, 3, 6, 0.5], ["S", 13, 6, 5, 0.5], ["S", 4, 7, 5, 0.5], ["S", 8, 10, 4, 0.5], ["CRM", 14, 11, 5], ["ICE", 10.5], ["ICE", 22.5], ["SP4", 1, 12, 24, 9, 15, 6, 10, 3]]],
		["Seracchi", "un campo di pilastri di ghiaccio di altezze diverse: ripari stretti, salti corti, una lastra in cima", [["S", 5, 8, 1, 6], ["S", 11, 8, 1, 6], ["S", 16, 8, 1, 6], ["S", 22, 8, 1, 6], ["S", 8, 9, 1, 5], ["S", 19, 9, 1, 5], ["S", 0, 12, 5, 2], ["S", 6, 12, 2, 2], ["S", 9, 12, 2, 2], ["S", 12, 12, 4, 2], ["S", 17, 12, 2, 2], ["S", 20, 12, 2, 2], ["S", 23, 12, 5, 2], ["S", 12, 4, 4, 0.5], ["S", 6, 5, 3, 0.5], ["S", 19, 5, 3, 0.5], ["SP4", 1, 12, 26, 12, 7, 5, 20, 5]]],
		["Valanga", "asimmetrica: un pendio a gradoni dall'alto a sinistra al basso a destra; i trampolini riportano su", [["S", 0, 5, 6, 10], ["S", 6, 8, 5, 7], ["S", 11, 10, 6, 5], ["S", 17, 12, 11, 3], ["K", 15, 9, 1, 1], ["S", 14, 4, 5, 0.5], ["S", 20, 7, 6, 0.5], ["ICE", 16.5], ["PAD", 12, 10, 1200], ["PAD", 19, 12, 1200], ["SP4", 2, 5, 25, 12, 8, 8, 22, 7]]],
		["Ponte di Neve", "un ponte lunghissimo in alto con un riparo al centro, sotto il pavimento con i trampolini", [["S", 9, 10, 1, 4], ["S", 18, 10, 1, 4], ["S", 0, 12, 9, 2], ["S", 10, 12, 8, 2], ["S", 19, 12, 9, 2], ["K", 13, 4, 2, 2], ["S", 0, 3, 4, 0.5], ["S", 24, 3, 4, 0.5], ["S", 5, 6, 18, 0.5], ["PAD", 4, 12, 1200], ["PAD", 23, 12, 1200], ["SP4", 1, 12, 26, 12, 1, 3, 26, 3]]],
		["Anfiteatro", "una conca a gradoni: chi sta in basso è al centro di tutto, chi sta sui bordi è scoperto dall'alto", [["S", 0, 6, 3, 9], ["S", 25, 6, 3, 9], ["S", 3, 8, 3, 7], ["S", 22, 8, 3, 7], ["S", 6, 10, 3, 5], ["S", 19, 10, 3, 5], ["S", 9, 12, 10, 3], ["S", 5, 3, 4, 0.5], ["S", 19, 3, 4, 0.5], ["S", 12, 6, 4, 0.5], ["BOMB", 4, 8], ["BOMB", 23, 8], ["SP4", 10, 12, 17, 12, 1, 6, 26, 6]]],
		["Spaccatura", "un muro di ghiaccio divide l'arena: si passa solo dalla finestra in mezzo o scavalcandolo in cima", [["S", 13, 2, 2, 5], ["S", 13, 10, 2, 4], ["S", 0, 12, 13, 2], ["S", 15, 12, 13, 2], ["S", 3, 4, 4, 0.5], ["S", 21, 4, 4, 0.5], ["S", 6, 8, 5, 0.5], ["S", 17, 8, 5, 0.5], ["B", 4, 12], ["B", 23, 12], ["SP4", 1, 12, 26, 12, 8, 8, 19, 8]]],
		["Terrazze", "terrazze sospese che scendono verso il centro, quella di mezzo è fragile; un pilastro al centro", [["S", 0, 4, 4, 1], ["S", 24, 4, 4, 1], ["S", 12, 9, 4, 6], ["S", 8, 10, 3, 1], ["S", 17, 10, 3, 1], ["S", 0, 14, 12, 1], ["S", 16, 14, 12, 1], ["CRM", 4, 7, 4], ["CRM", 20, 7, 4], ["SP4", 1, 14, 26, 14, 1, 4, 26, 4]]],
		["Igloo", "asimmetrica: due rifugi di ghiaccio sul pavimento, ci si spara dentro, fuori e dal tetto", [["S", 17, 6, 7, 1], ["S", 2, 7, 6, 1], ["S", 17, 7, 1, 1], ["S", 23, 7, 1, 1], ["S", 2, 8, 1, 1], ["S", 7, 8, 1, 1], ["S", 0, 12, 28, 3], ["S", 10, 3, 5, 0.5], ["S", 24, 4, 4, 0.5], ["ICE", 12.5], ["PAD", 15, 12, 1200], ["SP4", 1, 12, 26, 12, 4, 7, 20, 6]]],
		["Stalattiti", "asimmetrica: isole di ghiaccio sparse sotto due lastroni pieni di stalattiti", [["S", 5, 0, 6, 2], ["S", 18, 0, 6, 2], ["S", 19, 10, 9, 5], ["S", 0, 11, 6, 4], ["S", 9, 13, 6, 2], ["S", 23, 6, 4, 0.5], ["S", 1, 7, 4, 0.5], ["S", 13, 7, 5, 0.5], ["ICE", 7.5], ["ICE", 20.5], ["SP4", 2, 11, 25, 10, 11, 13, 15, 7]]],
	],
	[
		["Rovine", "asimmetrica: muri spezzati, un arco di pietra al centro, un trampolino che porta in alto", [["S", 10, 6, 6, 1], ["S", 10, 7, 1, 2], ["S", 15, 7, 1, 2], ["S", 5, 10, 1, 5], ["S", 20, 10, 2, 5], ["S", 0, 12, 5, 3], ["S", 6, 12, 11, 3], ["S", 19, 12, 1, 3], ["S", 22, 12, 6, 3], ["S", 4, 3, 5, 0.5], ["S", 18, 3, 5, 0.5], ["PAD", 16, 12, 1200], ["SP4", 1, 12, 25, 12, 12, 6, 20, 3]]],
		["Tempio", "una piramide a gradoni con la stanza segreta dentro; trampolini ai lati", [["S", 12, 4, 4, 4], ["S", 10, 6, 2, 2], ["S", 16, 6, 2, 2], ["S", 8, 8, 2, 1], ["S", 18, 8, 2, 1], ["S", 0, 12, 28, 2], ["S", 1, 7, 4, 0.5], ["S", 23, 7, 4, 0.5], ["PAD", 5, 12, 1200], ["PAD", 22, 12, 1200], ["SP4", 1, 12, 26, 12, 2, 7, 25, 7]]],
		["Isole", "asimmetrica: isole sospese a quote diverse, un ascensore di liane sale e scende in mezzo", [["S", 17, 9, 6, 2], ["S", 0, 10, 6, 2], ["S", 9, 12, 5, 2], ["S", 24, 12, 4, 2], ["S", 15, 3, 5, 0.5], ["S", 4, 5, 5, 0.5], ["S", 24, 7, 4, 0.5], ["MOV", 14.5, 11, 2, 0, -4, 5], ["SP4", 2, 10, 25, 12, 11, 12, 19, 9]]],
		["Cascata", "due pozzi nel pavimento: chi ci cade riappare sulla sporgenza alta dall'altra parte", [["S", 0, 4, 8, 1], ["S", 20, 4, 8, 1], ["S", 0, 12, 6, 3], ["S", 8, 12, 12, 3], ["S", 22, 12, 6, 3], ["S", 10, 7, 8, 0.5], ["S", 2, 8, 4, 0.5], ["S", 22, 8, 4, 0.5], ["B", 10, 12], ["B", 17, 12], ["PORT", 7, 13.8, "u", 26.5, 2.9, "l", 1], ["PORT", 21, 13.8, "u", 1.5, 2.9, "r", 1], ["SP4", 1, 12, 26, 12, 3, 4, 24, 4]]],
		["Liane", "verticale: passerelle alternate a scala dal basso fino in cima", [["S", 0, 13, 28, 2], ["S", 10, 3, 8, 0.5], ["S", 2, 5, 5, 0.5], ["S", 21, 5, 5, 0.5], ["S", 7, 7, 4, 0.5], ["S", 17, 7, 4, 0.5], ["S", 1, 9, 4, 0.5], ["S", 23, 9, 4, 0.5], ["BOMB", 10, 13], ["BOMB", 17, 13], ["SP4", 1, 13, 26, 13, 3, 5, 24, 5]]],
		["Radici", "due altopiani di radici ai lati, la piazza in basso con il trampolino al centro che lancia in alto", [["S", 0, 7, 8, 2], ["S", 20, 7, 8, 2], ["S", 9, 10, 1, 4], ["S", 18, 10, 1, 4], ["S", 0, 12, 9, 2], ["S", 10, 12, 8, 2], ["S", 19, 12, 9, 2], ["S", 1, 3, 5, 0.5], ["S", 22, 3, 5, 0.5], ["PAD", 13.5, 12, 1200], ["SP4", 1, 12, 26, 12, 1, 3, 26, 3]]],
		["Canopia", "le chiome alte coprono il pavimento: trampolini per salire, gradini a metà", [["S", 3, 4, 8, 1], ["S", 17, 4, 8, 1], ["S", 0, 12, 28, 2], ["S", 6, 8, 4, 0.5], ["S", 18, 8, 4, 0.5], ["PAD", 1, 12, 1200], ["PAD", 11, 12, 1200], ["PAD", 16, 12, 1200], ["PAD", 26, 12, 1200], ["SP4", 3, 12, 24, 12, 4, 4, 23, 4]]],
		["Altare", "l'altare al centro, alto e isolato da due fossi: va preso e tenuto", [["S", 10, 8, 8, 7], ["S", 0, 12, 7, 3], ["S", 21, 12, 7, 3], ["K", 13, 7, 2, 1], ["S", 1, 4, 5, 0.5], ["S", 22, 4, 5, 0.5], ["SP4", 1, 12, 26, 12, 2, 4, 25, 4]]],
		["Pozzo", "un pozzo al centro: chi ci cade esce sulla piattaforma più alta; muretti e passerelle ai lati", [["S", 4, 9, 1, 6], ["S", 23, 9, 1, 6], ["S", 0, 12, 4, 3], ["S", 5, 12, 8, 3], ["S", 15, 12, 8, 3], ["S", 24, 12, 4, 3], ["S", 10, 3, 8, 0.5], ["S", 6, 7, 4, 0.5], ["S", 18, 7, 4, 0.5], ["PORT", 14, 13.8, "u", 12, 1.9, "r", 1], ["SP4", 1, 12, 26, 12, 7, 7, 20, 7]]],
		["Dente di Sega", "asimmetrica: il terreno sale e scende a denti di sega, due passerelle sopra le conche", [["S", 23, 6, 5, 9], ["S", 14, 7, 5, 8], ["S", 5, 8, 5, 7], ["S", 19, 10, 4, 5], ["S", 10, 11, 4, 4], ["S", 0, 12, 5, 3], ["S", 9, 3, 5, 0.5], ["S", 19, 4, 4, 0.5], ["SP4", 1, 12, 25, 6, 7, 8, 16, 7]]],
		["Ponte di Pietra", "due scogliere e un ponte di pietra al centro; sotto, due isolette vicino al vuoto", [["S", 0, 8, 5, 7], ["S", 9, 8, 10, 1], ["S", 23, 8, 5, 7], ["S", 6, 13, 5, 2], ["S", 17, 13, 5, 2], ["K", 12, 7, 1, 1], ["K", 15, 7, 1, 1], ["S", 7, 3, 4, 0.5], ["S", 17, 3, 4, 0.5], ["SP4", 6, 13, 21, 13, 2, 8, 25, 8]]],
		["Labirinto", "asimmetrica: tre piani sfalsati con muri che si rompono; si gira attorno per sorprendere", [["S", 0, 4, 10, 1], ["S", 14, 4, 9, 1], ["S", 4, 8, 14, 1], ["S", 21, 8, 7, 1], ["S", 0, 12, 28, 2], ["K", 12, 5, 1, 3], ["K", 9, 9, 1, 3], ["BOMB", 16, 12], ["SP4", 1, 12, 25, 8, 5, 4, 19, 4]]],
	],
	[
		["Hangar", "molto aperta: pavimento lungo con pochi container come riparo, una passerella alta e un barile al centro", [["S", 8, 10, 2, 4], ["S", 18, 10, 2, 4], ["S", 0, 12, 8, 2], ["S", 10, 12, 8, 2], ["S", 20, 12, 8, 2], ["S", 4, 3, 6, 0.5], ["S", 18, 3, 6, 0.5], ["S", 11, 7, 6, 0.5], ["B", 12, 12], ["B", 15, 12], ["BOMB", 13.5, 12], ["SP4", 1, 12, 26, 12, 5, 3, 22, 3]]],
		["Anello", "un anello di metallo sospeso al centro: dentro si è coperti, sopra scoperti; banchine ai lati", [["S", 8, 4, 12, 1], ["S", 8, 5, 1, 2], ["S", 19, 5, 1, 2], ["S", 8, 10, 12, 1], ["S", 0, 12, 7, 3], ["S", 21, 12, 7, 3], ["S", 1, 4, 4, 0.5], ["S", 23, 4, 4, 0.5], ["SP4", 1, 12, 26, 12, 11, 10, 16, 10]]],
		["Moduli", "una griglia di moduli quadrati sospesi: salti corti, angoli ciechi, nessun posto sicuro", [["S", 2, 4, 2, 2], ["S", 7, 4, 2, 2], ["S", 12, 4, 4, 2], ["S", 19, 4, 2, 2], ["S", 24, 4, 2, 2], ["S", 4, 8, 2, 2], ["S", 10, 8, 2, 2], ["S", 16, 8, 2, 2], ["S", 22, 8, 2, 2], ["S", 0, 12, 4, 2], ["S", 24, 12, 4, 2], ["S", 7, 13, 14, 2], ["SP4", 1, 12, 26, 12, 7, 4, 20, 4]]],
		["Ponte di Comando", "due piani: i portali agli angoli del pavimento portano sul ponte, dalla parte opposta", [["S", 5, 6, 18, 1], ["S", 9, 10, 1, 4], ["S", 18, 10, 1, 4], ["S", 0, 12, 9, 2], ["S", 10, 12, 8, 2], ["S", 19, 12, 9, 2], ["K", 13, 5, 2, 1], ["port", 2, 11, "r", 24.5, 4.8, "l", 1], ["SP4", 5, 12, 22, 12, 8, 6, 19, 6]]],
		["Attracco", "asimmetrica: il molo lungo a sinistra, la banchina bassa a destra, un montacarichi e un portale di ritorno", [["S", 20, 7, 4, 2], ["S", 0, 9, 13, 2], ["S", 16, 12, 12, 2], ["S", 23, 3, 5, 0.5], ["S", 6, 4, 5, 0.5], ["MOV", 13, 12, 3, 0, -3, 4.5], ["PORT", 26.5, 10.9, "l", 1.5, 7.9, "r", 1], ["SP4", 2, 9, 18, 12, 8, 4, 21, 7]]],
		["Reattore", "il nucleo del reattore sospeso al centro, due montacarichi salgono dalle banchine", [["S", 12, 6, 4, 4], ["S", 0, 12, 8, 2], ["S", 20, 12, 8, 2], ["S", 4, 3, 5, 0.5], ["S", 19, 3, 5, 0.5], ["mov", 8, 11, 3, 0, -4, 5], ["SP4", 1, 12, 26, 12, 6, 3, 21, 3]]],
		["Corridoi", "asimmetrica: tre piani sfalsati, un portale porta dal piano terra all'ultimo piano", [["S", 10, 4, 18, 1], ["S", 0, 8, 18, 1], ["S", 0, 12, 28, 2], ["K", 20, 2, 1, 2], ["K", 13, 5, 1, 3], ["K", 8, 9, 1, 3], ["PORT", 1.5, 11, "l", 26.5, 3, "l", 1], ["SP4", 4, 12, 24, 12, 4, 8, 22, 4]]],
		["Antenna", "l'antenna al centro divide l'arena: si spara da sopra la gabbia o si gira dalle passerelle", [["S", 11, 3, 6, 1], ["S", 13, 4, 2, 10], ["S", 0, 12, 13, 2], ["S", 15, 12, 13, 2], ["S", 3, 7, 5, 0.5], ["S", 20, 7, 5, 0.5], ["S", 9, 8, 3, 0.5], ["S", 16, 8, 3, 0.5], ["B", 9, 12], ["B", 18, 12], ["SP4", 1, 12, 26, 12, 4, 7, 23, 7]]],
		["Pannelli", "asimmetrica: lunghi pannelli sottili sfalsati sopra il vuoto, tra due banchine", [["S", 0, 12, 7, 2], ["S", 15, 12, 13, 2], ["S", 2, 3, 9, 0.5], ["S", 14, 6, 11, 0.5], ["S", 7, 9, 8, 0.5], ["SP4", 2, 12, 25, 12, 10, 9, 19, 6]]],
		["Camera Stagna", "una camera chiusa con due porte basse: dentro si combatte stretti, fuori c'è un po' di respiro", [["S", 3, 0, 22, 2], ["S", 3, 2, 1, 7], ["S", 24, 2, 1, 7], ["S", 0, 12, 28, 2], ["S", 6, 5, 4, 0.5], ["S", 18, 5, 4, 0.5], ["S", 10, 8, 8, 0.5], ["SP4", 5, 12, 22, 12, 7, 5, 20, 5]]],
		["Satellite", "una croce di metallo sospesa al centro, pannelli e isolette agli angoli", [["S", 13, 3, 2, 9], ["S", 7, 7, 6, 1], ["S", 15, 7, 6, 1], ["S", 2, 13, 5, 2], ["S", 21, 13, 5, 2], ["S", 2, 4, 5, 0.5], ["S", 21, 4, 5, 0.5], ["S", 1, 9, 4, 0.5], ["S", 23, 9, 4, 0.5], ["SP4", 3, 13, 24, 13, 9, 7, 18, 7]]],
		["Cantiere", "asimmetrica: un'impalcatura a due piani a sinistra, la gru a destra con il montacarichi sotto il braccio", [["S", 17, 3, 4, 1], ["S", 17, 4, 2, 10], ["S", 0, 12, 17, 2], ["S", 19, 12, 2, 2], ["S", 24, 12, 4, 2], ["S", 6, 4, 8, 0.5], ["S", 2, 8, 7, 0.5], ["MOV", 21, 11, 2, 0, -4, 5], ["SP4", 5, 12, 26, 12, 3, 8, 19, 3]]],
	],
	[
		["Colonnato", "un lungo architrave sopra le colonne basse; le bolle ai lati riportano in alto", [["S", 3, 6, 22, 1], ["S", 4, 10, 1, 4], ["S", 8, 10, 1, 4], ["S", 12, 10, 1, 4], ["S", 15, 10, 1, 4], ["S", 19, 10, 1, 4], ["S", 23, 10, 1, 4], ["S", 0, 12, 4, 2], ["S", 5, 12, 3, 2], ["S", 9, 12, 3, 2], ["S", 13, 12, 2, 2], ["S", 16, 12, 3, 2], ["S", 20, 12, 3, 2], ["S", 24, 12, 4, 2], ["S", 6, 2, 4, 0.5], ["S", 18, 2, 4, 0.5], ["lift", 1.5, 3, 12], ["SP4", 6, 12, 21, 12, 4, 6, 23, 6]]],
		["Piscina", "una vasca profonda tra due bordi alti: la colonna di bolle al centro spara in alto", [["S", 0, 9, 6, 6], ["S", 22, 9, 6, 6], ["S", 6, 13, 16, 2], ["S", 1, 4, 4, 0.5], ["S", 23, 4, 4, 0.5], ["S", 8, 6, 4, 0.5], ["S", 16, 6, 4, 0.5], ["liftc", 2, 13], ["SP4", 1, 9, 26, 9, 2, 4, 25, 4]]],
		["Acquedotto", "l'acquedotto spezzato: due arcate alte ai lati, un gradino al centro per salire; sotto gli archi ci si ripara, ai bordi le bolle", [["S", 2, 5, 8, 1], ["S", 18, 5, 8, 1], ["S", 5, 6, 1, 3], ["S", 9, 6, 1, 3], ["S", 18, 6, 1, 3], ["S", 22, 6, 1, 3], ["S", 0, 12, 28, 2], ["S", 12, 8, 4, 0.5], ["lift", 1, 3, 12], ["SP4", 7, 12, 20, 12, 7, 5, 20, 5]]],
		["Statua", "la statua del tridente al centro con le braccia tese; mensole e bolle ai lati", [["S", 12, 3, 1, 11], ["S", 15, 3, 1, 11], ["S", 13, 4, 2, 10], ["S", 9, 6, 3, 1], ["S", 16, 6, 3, 1], ["S", 0, 12, 12, 2], ["S", 16, 12, 12, 2], ["S", 2, 8, 5, 0.5], ["S", 21, 8, 5, 0.5], ["lift", 7.5, 4, 12], ["SP4", 1, 12, 26, 12, 3, 8, 24, 8]]],
		["Agorà", "asimmetrica: la piazza aperta, il porticato a sinistra, la gradinata a destra e la fontana di bolle", [["S", 25, 6, 3, 8], ["S", 23, 8, 2, 6], ["S", 20, 10, 3, 4], ["S", 12, 11, 4, 3], ["S", 0, 12, 12, 2], ["S", 16, 12, 4, 2], ["S", 17, 3, 5, 0.5], ["S", 1, 6, 8, 0.5], ["LIFT", 14, 3, 11], ["SP4", 2, 12, 26, 6, 5, 6, 19, 3]]],
		["Relitto", "asimmetrica: il relitto di una nave sul fondale, con la stiva da attraversare e l'albero da scalare", [["S", 13, 2, 1, 6], ["S", 19, 5, 4, 3], ["S", 8, 7, 5, 1], ["S", 14, 7, 5, 1], ["S", 10, 11, 11, 2], ["S", 24, 12, 4, 3], ["S", 0, 13, 7, 2], ["LIFT", 5, 4, 13], ["SP4", 2, 13, 26, 12, 10, 7, 15, 11]]],
		["Templi Gemelli", "due templi con il tetto e la stanza dentro; tra i due una piattaforma sale e scende", [["S", 3, 4, 7, 1], ["S", 18, 4, 7, 1], ["S", 3, 5, 1, 4], ["S", 9, 5, 1, 4], ["S", 18, 5, 1, 4], ["S", 24, 5, 1, 4], ["S", 0, 12, 28, 2], ["S", 5, 8, 3, 0.5], ["S", 20, 8, 3, 0.5], ["movc", 9, 3, 0, -4, 5], ["SP4", 1, 12, 26, 12, 6, 4, 21, 4]]],
		["Cupola", "una cupola a gradini sospesi sopra la piazza: dentro si è coperti, sui gradini si sale", [["S", 10, 4, 8, 1], ["S", 8, 6, 2, 1], ["S", 18, 6, 2, 1], ["S", 5, 8, 3, 1], ["S", 20, 8, 3, 1], ["S", 0, 12, 28, 2], ["S", 1, 4, 4, 0.5], ["S", 23, 4, 4, 0.5], ["BOMB", 10, 12], ["BOMB", 17, 12], ["SP4", 1, 12, 26, 12, 1, 4, 26, 4]]],
		["Scogliera", "asimmetrica: la scogliera alta a sinistra, la spiaggia in basso con uno scoglio, la scogliera media a destra", [["S", 0, 5, 7, 10], ["S", 18, 9, 10, 6], ["S", 12, 10, 1, 5], ["S", 7, 13, 5, 2], ["S", 13, 13, 5, 2], ["S", 14, 4, 5, 0.5], ["S", 9, 8, 3, 0.5], ["LIFT", 8, 3, 13], ["SP4", 2, 5, 25, 9, 15, 13, 16, 4]]],
		["Faro", "asimmetrica: il faro a destra con il balcone, scogli e passerelle a sinistra, bolle accanto al faro", [["S", 20, 3, 4, 6], ["S", 17, 7, 3, 1], ["S", 1, 10, 2, 4], ["S", 0, 12, 1, 2], ["S", 3, 12, 25, 2], ["S", 8, 4, 5, 0.5], ["S", 3, 8, 5, 0.5], ["LIFT", 15.5, 3, 12], ["SP4", 4, 12, 26, 12, 21, 3, 5, 8]]],
		["Canali", "il pavimento è tagliato da canali: chi ci cade viene sparato su dalle bolle", [["S", 0, 12, 5, 3], ["S", 7, 12, 5, 3], ["S", 16, 12, 5, 3], ["S", 23, 12, 5, 3], ["S", 12, 3, 4, 0.5], ["S", 8, 5, 4, 0.5], ["S", 16, 5, 4, 0.5], ["S", 2, 8, 3, 0.5], ["S", 23, 8, 3, 0.5], ["B", 9, 12], ["B", 18, 12], ["lift", 6, 6, 15], ["liftc", 6, 15], ["SP4", 1, 12, 26, 12, 3, 8, 24, 8]]],
		["Abisso", "asimmetrica: isole sopra l'abisso; le bolle e un portale ripescano chi cade", [["S", 20, 7, 8, 2], ["S", 0, 9, 7, 2], ["S", 10, 12, 6, 2], ["S", 9, 4, 5, 0.5], ["S", 21, 12, 5, 0.5], ["LIFT", 17.5, 2, 15], ["PORT", 8.5, 13.6, "u", 9.3, 2.9, "r", 1], ["SP4", 2, 9, 25, 7, 12, 12, 23, 12]]],
	],
]


const N := 12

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
	# ogni coppia di portali ha il suo colore: entrata e uscita della stessa coppia si riconoscono
	var pi := 0
	for f in m.feats:
		if f.k == "portal":
			f.c = PORTAL_COLS[pi % PORTAL_COLS.size()]
			pi += 1
	return m

const PORTAL_COLS := [Color(1.0, 0.35, 0.9), Color(0.3, 1.0, 0.85), Color(1.0, 0.8, 0.25), Color(0.55, 0.6, 1.0)]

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
