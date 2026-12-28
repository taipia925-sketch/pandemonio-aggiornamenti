extends RefCounted
## Le 50 carte di Pandemonio (set della versione 7).
## Ogni carta: nome, effetto in una riga, vantaggi (verde) e svantaggi (rosso) scritti per esteso.
## Le carte si sommano da sole: nessuna combinazione viene annunciata.
## Regole generali (dal documento di progetto):
##  1. «Colpo a segno» e «Colpo subito» scattano solo con i proiettili sparati (anche quelli rimandati
##     con la parata o sparati dal fantasma di Déjà Vu), mai con bombe, spine, torrette, fuoco o raggi.
##  2. Prima i secondi (+), poi le percentuali (×).
##  3. Ogni sparo costa 1 munizione, anche con più proiettili; ogni sparo fa ripartire la ricarica.
##  4. Gli effetti dei proiettili seguono il tuo danno; parata, salti e bombe fanno danni fissi.
##  5. Più vita = personaggio più grosso; più danno = proiettile più grosso; più velocità = scia più lunga.
##  6. Rarità: peso nella pescata comune 10, non comune 5, rara 3. Le 5 carte offerte sono diverse fra loro.

## Famiglie (colore della testata della carta).
const KIND_NAMES := ["NUMERI", "PROIETTILI", "COLPO A SEGNO", "QUANDO PARI", "COLPO SUBITO", "ALTRI MOMENTI"]
const KIND_COLORS := [Color(0.95, 0.62, 0.18), Color(0.95, 0.32, 0.22), Color(0.36, 0.72, 0.95),
	Color(1.0, 0.8, 0.2), Color(0.66, 0.42, 0.95), Color(0.36, 0.78, 0.32)]
const RARITY_NAMES := KIND_NAMES       # nomi vecchi tenuti per compatibilità
const RARITY_COLORS := KIND_COLORS
const RAR_NAMES := ["Comune", "Non comune", "Rara"]
const RAR_WEIGHT := [10, 5, 3]

## 1 personaggio (unità di misura delle carte) = altezza di un personaggio in unità del mondo.
const CH := 45.0

## Statistiche di partenza. Le chiavi delle versioni vecchie restano a 0: il codice che le legge non fa niente.
const BASE := {
	"max_hp": 100.0, "run": 300.0, "jump_v": 770.0, "djump_v": 680.0, "air_jumps": 1.0, "grav": 1.0,
	"dash": 0.0, "dash_cd": 2.0, "dash_v": 950.0, "dash_t": 0.15,
	"mag": 3.0, "dmg": 55.0, "fire_cd": 0.45, "reload": 1.8, "bullet_v": 850.0, "bgrav": 800.0, "br": 5.0,
	"spread": 0.0, "pellets": 1.0, "burst": 0.0, "bounces": 0.0, "homing": 0.0, "knock": 1.0, "recoil": 1.0,
	"life": 3.0, "parry_cd": 4.0, "parry_t": 0.3, "shield_r": 30.0, "size": 1.0,
	"armor": 0.0, "lifesteal": 0.0, "regen": 0.0, "crit": 0.0, "kb_resist": 1.0,
	# --- set della versione 7 (0 = spento; il numero è quante copie della carta hai)
	"fan": 0.0, "side": 0.0, "boom2": 0.0, "ray": 0.0, "twin": 0.0, "ambush": 0.0, "minefield": 0.0,
	"comet": 0.0, "finale": 0.0, "wrap": 0.0, "echo": 0.0, "magnet": 0.0, "harpoon": 0.0, "fridge": 0.0,
	"thief": 0.0, "heart": 0.0, "streak": 0.0, "faro": 0.0, "ram": 0.0, "hot": 0.0, "guard": 0.0,
	"swap": 0.0, "mutiny": 0.0, "freeze_all": 0.0, "tag": 0.0, "interest": 0.0, "spikes2": 0.0,
	"eye": 0.0, "reflex": 0.0, "last_stand": 0.0, "stomp2": 0.0, "bombs": 0.0, "toss": 0.0, "mule": 0.0,
	"orbit2": 0.0, "trophy": 0.0, "weight": 0.0, "gift": 0.0,
	# --- versioni vecchie (spente)
	"dash_ghost": 0.0, "wall_split": 0.0, "last_shot": 0.0, "adren": 0.0,
	"explode": 0.0, "poison": 0.0, "slow": 0.0, "pierce_walls": 0.0, "boomerang": 0.0, "mines": 0.0,
	"mirror": 0.0, "counter": 0.0, "blast_jump": 0.0, "dash_blade": 0.0, "elastic": 0.0, "accel": 0.0,
	"wave": 0.0, "frag": 0.0, "chain": 0.0, "smart_bounce": 0.0, "jetpack": 0.0,
	"well": 0.0, "turret": 0.0, "blink": 0.0, "orbs": 0.0, "second_life": 0.0, "rain": 0.0, "laser": 0.0,
	"rage": 0.0, "grenade": 0.0, "repel": 0.0, "chaos": 0.0, "nova": 0.0, "phoenix": 0.0, "sight": 0.0,
	"gas": 0.0, "fire": 0.0, "corona": 0.0, "heal_reload": 0.0, "spikes": 0.0, "loot": 0.0,
	"back": 0.0, "nails": 0.0, "grow": 0.0, "head": 0.0, "stomp": 0.0, "dash_reload": 0.0, "crust": 0.0,
	"calm": 0.0, "parry_dash": 0.0,
}

## Eventi «Quando…» (per la CPU e per le prove).
const TRIG := {
	"parry": ["faro", "ram", "hot", "guard", "swap", "mutiny", "freeze_all", "tag", "interest"],
	"hit": ["magnet", "harpoon", "fridge", "thief", "weight", "streak"],
	"hurt": ["spikes2", "eye", "reflex"],
}
const EV_NAME := {"parry": "Quando pari", "hit": "Colpo a segno", "hurt": "Colpo subito"}

# Rarità
const C := 0
const NC := 1
const R := 2

# [id, nome, famiglia, icona, modifiche, effetto, rarità, vantaggi, svantaggi]
const LIST := [
	# ------------------------------------------------------------------ NUMERI
	["supersonico", "Supersonico", 0, "rocket", {"bullet_v": ["*", 2.5], "reload": ["+", 0.25]}, "", C,
		["Velocità del proiettile +150%"], ["Tempo di ricarica +0,25 s"]],
	["tutto_niente", "Tutto o Niente", 0, "burst", {"dmg": ["*", 2.0], "max_hp": ["*", 0.5]}, "", NC,
		["Danno +100%"], ["Vita −50%"]],
	["armadio", "Armadio", 0, "armor", {"max_hp": ["*", 1.8], "run": ["*", 0.75], "reload": ["+", 0.5]}, "", C,
		["Vita +80%"], ["Velocità di movimento −25%", "Tempo di ricarica +0,5 s"]],
	["mani_svelte", "Mani Svelte", 0, "hand", {"reload": ["*", 0.4]}, "", NC,
		["Tempo di ricarica −60%"], []],
	["grilletto", "Grilletto Facile", 0, "trigger", {"fire_cd": ["*", 0.5], "mag": ["+", 2], "reload": ["+", 0.25]}, "", C,
		["Velocità di sparo +100%", "Munizioni +2"], ["Tempo di ricarica +0,25 s"]],
	["idrante", "Idrante", 0, "minigun", {"fire_cd": ["*", 0.25], "mag": ["+", 10], "dmg": ["*", 0.55], "reload": ["+", 0.5]}, "", NC,
		["Velocità di sparo +300%", "Munizioni +10"], ["Danno −45%", "Tempo di ricarica +0,5 s"]],
	["ventaglio", "Ventaglio", 0, "shotgun", {"fan": ["+", 4], "dmg": ["*", 0.6], "reload": ["+", 0.25]}, "", NC,
		["Proiettili per sparo +4"], ["Danno −40%", "Tempo di ricarica +0,25 s"]],
	["doppietta", "Doppietta", 0, "barrel", {"side": ["+", 1], "reload": ["+", 0.5]}, "", C,
		["Proiettili per sparo +1"], ["Tempo di ricarica +0,5 s"]],
	["colpo_secco", "Colpo Secco", 0, "scope", {"dmg": ["*", 2.5], "bullet_v": ["*", 1.5], "mag": ["+", -2], "reload": ["+", 0.25]}, "", C,
		["Danno +150%", "Velocità del proiettile +50%"], ["Munizioni −2", "Tempo di ricarica +0,25 s"]],
	["palla_cannone", "Palla di Cannone", 0, "ball", {"dmg": ["*", 1.9], "br": ["*", 3.0], "bullet_v": ["*", 0.5]}, "", C,
		["Danno +90%", "Grandezza del proiettile +200%"], ["Velocità del proiettile −50%"]],
	["argento_vivo", "Argento Vivo", 0, "boot", {"run": ["*", 1.4], "air_jumps": ["+", 2]}, "", C,
		["Velocità di movimento +40%", "Salti in aria +2"], []],
	["sesto_senso", "Sesto Senso", 0, "eye", {"parry_cd": ["*", 0.65], "max_hp": ["*", 1.3]}, "", C,
		["Attesa della parata −35%", "Vita +30%"], []],
	["muro_gomma", "Muro di Gomma", 0, "shield_big", {"parry_t": ["+", 0.5], "parry_cd": ["+", 0.5]}, "", NC,
		["Durata della parata +0,5 s"], ["Attesa della parata +0,5 s"]],
	["flipper", "Flipper", 0, "bounce", {"bounces": ["+", 4], "reload": ["+", 0.25]}, "", C,
		["Rimbalzi +4"], ["Tempo di ricarica +0,25 s"]],
	["toccata", "Toccata e Fuga", 0, "dash", {"reload": ["*", 0.5], "run": ["*", 1.3], "mag": ["+", -1]}, "", C,
		["Tempo di ricarica −50%", "Velocità di movimento +30%"], ["Munizioni −1"]],
	# ------------------------------------------------------------------ PROIETTILI
	["boomerang", "Boomerang", 1, "boomerang", {"boom2": ["+", 1], "reload": ["+", 0.25]},
		"I proiettili trapassano i nemici e, se colpiscono, tornano nel caricatore", NC,
		[], ["Tempo di ricarica +0,25 s"]],
	["dritto", "Dritto al Punto", 1, "laser", {"ray": ["+", 1], "reload": ["+", 0.25]},
		"Spari un raggio laser istantaneo", R, [], ["Tempo di ricarica +0,25 s"]],
	["gemelli", "Gemelli", 1, "split", {"twin": ["+", 1], "bounces": ["+", 2], "reload": ["+", 0.25]},
		"Al primo rimbalzo i proiettili si sdoppiano", NC, ["Rimbalzi +2"], ["Tempo di ricarica +0,25 s"]],
	["agguato", "Agguato", 1, "hourglass", {"ambush": ["+", 1], "reload": ["+", 0.25]},
		"I proiettili si fermano a mezz'aria, poi puntano il nemico più vicino", NC, [], ["Tempo di ricarica +0,25 s"]],
	["campo_minato", "Campo Minato", 1, "mine", {"minefield": ["+", 1], "reload": ["+", 0.25]},
		"I proiettili restano piantati nei muri ed esplodono se un nemico si avvicina", NC, [], ["Tempo di ricarica +0,25 s"]],
	["cometa", "Cometa", 1, "star", {"comet": ["+", 1], "reload": ["+", 0.25]},
		"I proiettili lasciano una scia di fuoco", NC, [], ["Tempo di ricarica +0,25 s"]],
	["gran_finale", "Gran Finale", 1, "last", {"finale": ["+", 1], "reload": ["+", 0.25]},
		"L'ultimo colpo del caricatore è gigante: danno +150%", C, [], ["Tempo di ricarica +0,25 s"]],
	["giro_mondo", "Giro del Mondo", 1, "portal", {"wrap": ["+", 1], "bullet_v": ["*", 1.5], "reload": ["+", 0.25]},
		"I proiettili escono da un lato dello schermo e rientrano dall'altro", NC,
		["Velocità del proiettile +50%"], ["Tempo di ricarica +0,25 s"]],
	["deja_vu", "Déjà Vu", 1, "ghost", {"echo": ["+", 1], "reload": ["+", 0.25]},
		"1 s dopo ogni sparo, un fantasma spara di nuovo da dov'eri", R, [], ["Tempo di ricarica +0,25 s"]],
	# ------------------------------------------------------------------ COLPO A SEGNO
	["calamita", "Calamita", 2, "magnet", {"magnet": ["+", 1], "reload": ["+", 0.25]},
		"Colpo a segno: per 3 s i tuoi proiettili curvano verso quel nemico", C, [], ["Tempo di ricarica +0,25 s"]],
	["arpione", "Arpione", 2, "line", {"harpoon": ["+", 1], "max_hp": ["*", 1.3], "reload": ["+", 0.25]},
		"Colpo a segno: tiri il nemico verso di te", C, ["Vita +30%"], ["Tempo di ricarica +0,25 s"]],
	["consegna", "Consegna a Domicilio", 2, "anvil", {"fridge": ["+", 1], "reload": ["+", 0.25]},
		"Colpo a segno: 1 s dopo, in quel punto cade un frigorifero", R, [], ["Tempo di ricarica +0,25 s"]],
	["manolesta", "Manolesta", 2, "mag", {"thief": ["+", 1]},
		"Colpo a segno: rubi 1 munizione al nemico", NC, [], []],
	["zavorra", "Zavorra", 2, "drop", {"weight": ["+", 1], "bullet_v": ["*", 1.4], "reload": ["+", 0.25]},
		"Colpo a segno: per 2 s il nemico non può saltare e cade più veloce", C, ["Velocità del proiettile +40%"], ["Tempo di ricarica +0,25 s"]],
	["filotto", "Filotto", 2, "target", {"streak": ["+", 1], "bullet_v": ["*", 1.5]},
		"Colpi a segno di fila: danno +50% ogni volta. Se sbagli, si azzera", NC, ["Velocità del proiettile +50%"], []],
	# ------------------------------------------------------------------ QUANDO PARI
	["faro", "Faro", 3, "sun", {"faro": ["+", 1], "parry_cd": ["+", 0.5]},
		"Quando pari: 2 raggi laser fanno un giro intorno a te", NC, [], ["Attesa della parata +0,5 s"]],
	["ariete", "Ariete", 3, "fist", {"ram": ["+", 1], "parry_cd": ["+", 0.5]},
		"Quando pari: scatti dove miri e travolgi chi trovi", C, [], ["Attesa della parata +0,5 s"]],
	["rovente", "Rovente", 3, "flame", {"hot": ["+", 1], "max_hp": ["*", 1.3], "parry_cd": ["+", 0.5]},
		"Quando pari: per 2 s bruci chi ti sta vicino", C, ["Vita +30%"], ["Attesa della parata +0,5 s"]],
	["guardia", "Guardia del Corpo", 3, "turret", {"guard": ["+", 1], "max_hp": ["*", 1.3], "parry_cd": ["+", 0.5]},
		"Quando pari: lasci una torretta che spara 3 colpi", NC, ["Vita +30%"], ["Attesa della parata +0,5 s"]],
	["scambio", "Scambio di Persona", 3, "mirror", {"swap": ["+", 1], "max_hp": ["*", 1.3], "parry_cd": ["+", 0.5]},
		"Quando pari: ti scambi di posto con il nemico più vicino", R, ["Vita +30%"], ["Attesa della parata +0,5 s"]],
	["ammutinamento", "Ammutinamento", 3, "chaos", {"mutiny": ["+", 1], "parry_cd": ["+", 0.5]},
		"Quando pari: tutti i proiettili in volo diventano tuoi e puntano il nemico più vicino", R, [], ["Attesa della parata +0,5 s"]],
	["fermi_tutti", "Fermi Tutti!", 3, "calm", {"freeze_all": ["+", 1], "parry_cd": ["+", 0.5]},
		"Quando pari: nemici e proiettili nemici al rallentatore per 1,5 s", R, [], ["Attesa della parata +0,5 s"]],
	["ce_lhai", "Ce l'Hai!", 3, "boom", {"tag": ["+", 1], "parry_cd": ["+", 0.5]},
		"Quando pari: metti una bomba al nemico più vicino. Si passa toccandosi, esplode dopo 3 s", R, [], ["Attesa della parata +0,5 s"]],
	["interessi", "Con gli Interessi", 3, "counter", {"interest": ["+", 1], "max_hp": ["*", 1.3], "parry_cd": ["+", 0.5]},
		"I proiettili che pari tornano indietro triplicati", NC, ["Vita +30%"], ["Attesa della parata +0,5 s"]],
	# ------------------------------------------------------------------ COLPO SUBITO
	["riccio", "Riccio", 4, "shards", {"spikes2": ["+", 1], "max_hp": ["*", 1.3]},
		"Colpo subito: 8 proiettili partono tutt'intorno a te", C, ["Vita +30%"], []],
	["occhio", "Occhio per Occhio", 4, "fang", {"eye": ["+", 1]},
		"Colpo subito: il tuo prossimo colpo fa danno +100%", NC, [], []],
	["riflesso", "Riflesso Condizionato", 4, "shield", {"reflex": ["+", 1], "parry_cd": ["+", 1.0]},
		"Se la parata è pronta, para da sola il primo proiettile che ti arriva addosso", R, [], ["Attesa della parata +1 s"]],
	["ultima_spiaggia", "Ultima Spiaggia", 4, "pulse", {"last_stand": ["+", 1]},
		"Vita sotto metà: velocità di sparo +100% e munizioni infinite", C, [], []],
	# ------------------------------------------------------------------ ALTRI MOMENTI
	["pestone", "Pestone", 5, "stomp", {"stomp2": ["+", 1], "max_hp": ["*", 1.3]},
		"Quando atterri: onda a terra, 30 danni", C, ["Vita +30%"], []],
	["attenti_sotto", "Attenti Sotto!", 5, "grenade", {"bombs": ["+", 1], "air_jumps": ["+", 1]},
		"Ogni salto in aria sgancia una bomba", NC, ["Salti in aria +1"], []],
	["usa_getta", "Usa e Getta", 5, "iron", {"toss": ["+", 1], "reload": ["+", 0.25]},
		"Caricatore vuoto: lanci la pistola, che esplode", C, [], ["Tempo di ricarica +0,25 s"]],
	["calcio_mulo", "Calcio di Mulo", 5, "recoil", {"mule": ["+", 1], "dmg": ["*", 1.35]},
		"Ogni sparo ti lancia dalla parte opposta", NC, ["Danno +35%"], []],
	["girotondo", "Girotondo", 5, "orbit", {"orbit2": ["+", 1], "mag": ["+", 2]},
		"Le munizioni ti girano intorno: 30 danni a chi le tocca", NC, ["Munizioni +2"], []],
	["ultimo_regalo", "Ultimo Regalo", 5, "blastjump", {"gift": ["+", 1], "max_hp": ["*", 1.3]},
		"Quando vieni eliminato esplodi: 80 danni intorno a te", C, ["Vita +30%"], []],
	["tascabile", "Tascabile", 5, "feather", {"size": ["*", 0.5], "run": ["*", 1.2], "max_hp": ["*", 0.75]},
		"Sei grande la metà", C, ["Grandezza del personaggio −50%", "Velocità di movimento +20%"], ["Vita −25%"]],
]

## Niente combinazioni con nome: le carte si sommano da sole.
const COMBOS := []
const NO_STACK := []

static var _by_id := {}

static func by_id(id: String) -> Array:
	if _by_id.is_empty():
		for c in LIST:
			_by_id[c[0]] = c
	return _by_id.get(id, [])

static func count_by_rarity() -> Array:
	var n := [0, 0, 0]
	for c in LIST:
		n[c[6]] += 1
	return n

static func trig_of(id: String) -> String:
	var c := by_id(id)
	if c.is_empty():
		return ""
	for ev in TRIG:
		for k in TRIG[ev]:
			if (c[4] as Dictionary).has(k):
				return ev
	return ""

## Righe della carta: [[testo, buono?], ...]: prima i vantaggi (verde), poi gli svantaggi (rosso).
static func lines(c: Array) -> Array:
	var out := []
	for s in c[7]:
		out.append([s, true])
	for s in c[8]:
		out.append([s, false])
	return out

## Statistiche dopo aver applicato le carte: prima i valori fissi, poi i secondi e i numeri (+), poi le percentuali (×).
static func compute(ids: Array) -> Dictionary:
	var s: Dictionary = BASE.duplicate()
	for op_pass in ["=", "+", "*"]:
		for id in ids:
			var c := by_id(id)
			if c.is_empty():
				continue
			var mods: Dictionary = c[4]
			for k in mods.keys():
				var op: String = mods[k][0]
				if op != op_pass:
					continue
				var v: float = mods[k][1]
				match op:
					"+": s[k] += v
					"*": s[k] *= v
					"=": s[k] = v
	# --- limiti del documento
	s.max_hp = clampf(s.max_hp, 20.0, 500.0)
	s.reload = maxf(s.reload, 0.5)
	s.fire_cd = maxf(s.fire_cd, 1.0 / 18.0)
	s.parry_cd = maxf(s.parry_cd, 2.0)
	s.parry_t = minf(s.parry_t, 1.1)
	s.run = clampf(s.run, 120.0, BASE.run * 2.0)
	s.bullet_v = clampf(s.bullet_v, BASE.bullet_v * 0.35, BASE.bullet_v * 6.0)
	s.size = maxf(s.size, 0.4)
	s.pellets = clampf(1.0 + s.fan + s.side, 1.0, 12.0)
	s.bounces = clampf(s.bounces, 0.0, 12.0)
	s.mag = clampf(roundf(s.mag), 1.0, 30.0)
	s.air_jumps = clampf(s.air_jumps, 0.0, 6.0)
	s.br = clampf(s.br, 2.5, 30.0)
	s.dmg = maxf(s.dmg, 2.0)
	return s

## La pescata: 5 carte diverse fra loro, con il peso della rarità (comune 10, non comune 5, rara 3).
## Le carte che hai già possono uscire di nuovo.
static func offer(rng: RandomNumberGenerator, _owned: Array, n := 5, _comeback := 0.0, _behind := 0) -> Array:
	var out := []
	var pool := []
	for c in LIST:
		pool.append(c)
	while out.size() < n and not pool.is_empty():
		# niente rarità: ogni carta ha la stessa probabilità
		var i := rng.randi() % pool.size()
		out.append(pool[i][0])
		pool.remove_at(i)
	return out

static func _name(id: String) -> String:
	var c := by_id(id)
	return c[1] if not c.is_empty() else id

## Le carte non spiegano più le combinazioni: niente righe extra.
static func synergies(_id: String, _owned: Array) -> Array:
	return []

static func combos_of(_ids: Array) -> Array:
	return []

static func combo_info(_id: String) -> Array:
	return []
