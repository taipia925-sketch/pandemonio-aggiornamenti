extends RefCounted
## Le carte di Pandemonio e le 12 combo segrete.
## Le carte si concatenano da sole, senza regole speciali:
##  - gli effetti del colpo (esplosione, veleno, gelo, fulmine, gas, fuoco, vortice, frammenti) partono a OGNI impatto:
##    quando colpisci, sul muro e a ogni rimbalzo; e li porta ogni pallino, scheggia e frammento;
##  - tutto ciò che spara (torretta, corona, spine, pioggia, specchio) spara i TUOI colpi con i tuoi effetti;
##  - le esplosioni delle carte (mine, granate, salto bomba, supernova, fenice) portano anche loro i tuoi effetti.
## Ogni carta cambia le statistiche del personaggio ("+" somma, "*" moltiplica, "=" imposta) e/o
## accende un effetto speciale (statistiche-interruttore come "explode", "mines", "laser"...).

const RARITY_NAMES := ["COMUNE", "RARA", "EPICA", "LEGGENDARIA"]
const RARITY_COLORS := [Color(0.82, 0.84, 0.9), Color(0.3, 0.68, 1.0), Color(0.78, 0.4, 1.0), Color(1.0, 0.76, 0.2)]
const RARITY_WEIGHTS := [62.0, 27.0, 9.0, 2.0]

## Statistiche di partenza (valori del documento di progetto).
const BASE := {
	"max_hp": 100.0, "run": 300.0, "jump_v": 770.0, "djump_v": 680.0, "air_jumps": 1.0, "grav": 1.0,
	"dash": 0.0, "dash_cd": 2.0, "dash_v": 950.0, "dash_t": 0.15,
	"mag": 3.0, "dmg": 55.0, "fire_cd": 0.45, "reload": 1.8, "bullet_v": 850.0, "bgrav": 800.0, "br": 5.0,
	"spread": 0.0, "pellets": 1.0, "burst": 0.0, "bounces": 0.0, "homing": 0.0, "knock": 1.0, "recoil": 1.0,
	"life": 3.0, "parry_cd": 4.0, "parry_t": 0.3, "shield_r": 30.0,
	"armor": 0.0, "lifesteal": 0.0, "regen": 0.0, "crit": 0.0, "kb_resist": 1.0,
	# effetti speciali (0 = spento)
	"dash_ghost": 0.0, "wall_split": 0.0, "last_shot": 0.0, "adren": 0.0,
	"explode": 0.0, "poison": 0.0, "slow": 0.0, "pierce_walls": 0.0, "boomerang": 0.0, "mines": 0.0,
	"mirror": 0.0, "counter": 0.0, "blast_jump": 0.0, "dash_blade": 0.0, "elastic": 0.0, "accel": 0.0,
	"wave": 0.0, "frag": 0.0, "chain": 0.0, "smart_bounce": 0.0, "jetpack": 0.0,
	"well": 0.0, "turret": 0.0, "blink": 0.0, "orbs": 0.0, "second_life": 0.0, "rain": 0.0, "laser": 0.0,
	"rage": 0.0, "grenade": 0.0, "repel": 0.0, "chaos": 0.0, "nova": 0.0, "phoenix": 0.0, "sight": 0.0,
	"gas": 0.0, "fire": 0.0, "corona": 0.0, "heal_reload": 0.0, "spikes": 0.0, "loot": 0.0,
}

## Eventi e gli effetti che scatenano (chiavi di S).
const TRIG := {
	"parry": ["turret", "nova", "counter", "corona"],
	"reload": ["mines", "grenade", "heal_reload"],
	"jump": ["blast_jump"],
	"hurt": ["spikes", "adren"],
}
const EV_NAME := {"parry": "Quando pari", "reload": "Quando ricarichi", "jump": "Quando salti in aria",
	"hurt": "Quando ti colpiscono"}

## L'evento che fa scattare la carta ("" se non è una carta "QUANDO...").
static func trig_of(id: String) -> String:
	var c := by_id(id)
	if c.is_empty():
		return ""
	for ev in TRIG:
		for k in TRIG[ev]:
			if (c[4] as Dictionary).has(k):
				return ev
	return ""

# [id, nome, rarità, icona, modifiche, descrizione dell'effetto speciale]
const LIST := [
	# ------------------------------------------------------------------ COMUNI (26)
	["canna_lunga", "Canna Lunga", 0, "barrel", {"bullet_v": ["*", 1.3]}, ""],
	["caricatore", "Caricatore Gigante", 0, "mag", {"mag": ["+", 3], "reload": ["*", 1.2]}, ""],
	["mani_svelte", "Mani Svelte", 0, "hand", {"reload": ["*", 0.55]}, ""],
	["grilletto", "Grilletto Nervoso", 0, "trigger", {"fire_cd": ["*", 0.7], "dmg": ["*", 0.9]}, ""],
	["cuore", "Cuore di Latta", 0, "heart", {"max_hp": ["+", 40]}, ""],
	["molle", "Molle", 0, "spring", {"jump_v": ["*", 1.17], "djump_v": ["*", 1.17], "run": ["*", 1.06]}, ""],
	["triplo", "Triplo Salto", 0, "wing", {"air_jumps": ["+", 1], "djump_v": ["*", 1.06], "dash_cd": ["*", 0.9]}, ""],
	["razzi", "Scarpe a Razzo", 0, "boot", {"run": ["*", 1.18]}, ""],
	["scatto_lampo", "Scatto Lampo", 0, "dash", {"dash": ["+", 1], "dash_cd": ["*", 0.75]}, "Sblocca lo scatto (tasto B)"],
	["gomma", "Gomma", 0, "bounce", {"bounces": ["+", 2], "dmg": ["*", 1.1]}, "I colpi rimbalzano sui muri"],
	["cannone", "Palla di Cannone", 0, "ball", {"br": ["*", 1.9], "dmg": ["+", 30], "bullet_v": ["*", 0.75], "knock": ["*", 1.5]}, ""],
	["scudo_pronto", "Scudo Pronto", 0, "shield", {"parry_cd": ["*", 0.6]}, ""],
	["scudo_largo", "Scudo Largo", 0, "shield_big", {"shield_r": ["*", 1.5], "parry_t": ["+", 0.12], "parry_cd": ["*", 0.85]}, ""],
	["spintone", "Spintone", 0, "fist", {"knock": ["*", 2.6], "dmg": ["*", 1.22]}, "I colpi scaraventano lontano"],
	["piuma", "Piuma", 0, "feather", {"grav": ["*", 0.75], "dash_cd": ["*", 0.85]}, "Cadi più piano"],
	["piombo", "Piombo", 0, "anvil", {"bgrav": ["*", 1.6], "dmg": ["*", 1.35], "knock": ["*", 1.3]}, ""],
	["fuoco_lento", "Fuoco Lento", 0, "hourglass", {"fire_cd": ["*", 1.45], "dmg": ["*", 1.45]}, ""],
	["corazza", "Corazza", 0, "armor", {"armor": ["+", 0.15], "run": ["*", 0.92]}, ""],
	["cerotto", "Cerotto", 0, "plus", {"regen": ["+", 10]}, "Se non ti colpiscono per 2 s ti curi"],
	["fantasma", "Scatto Fantasma", 0, "ghost", {"dash": ["+", 1], "dash_ghost": ["+", 1], "dash_t": ["*", 1.2]}, "Sblocca lo scatto (B): durante lo scatto nessun colpo ti tocca"],
	["schegge", "Schegge", 0, "shards", {"wall_split": ["+", 3]}, "Sul muro il colpo si spacca in 3 schegge"],
	["rinculo", "Rinculo Forte", 0, "recoil", {"recoil": ["*", 3.0], "dmg": ["*", 1.3]}, "Sparare ti spinge: usalo per volare"],
	["ultimo", "Ultimo Colpo", 0, "last", {"last_shot": ["+", 1]}, "L'ultimo colpo del caricatore fa danno x3 e va più veloce"],
	["mira_fissa", "Mira Fissa", 0, "line", {"bgrav": ["*", 0.0], "bullet_v": ["*", 1.1]}, "I colpi vanno dritti, senza cadere"],
	["fortuna", "Quadrifoglio", 0, "clover", {"crit": ["+", 0.3]}, "Un colpo su 3 è critico: danno x2"],
	["adrenalina", "Adrenalina", 0, "pulse", {"adren": ["+", 1]}, "Quando ti colpiscono: +30% velocità e cadenza per 3 s"],
	["cura_ricarica", "Ricarica Curativa", 0, "plus", {"heal_reload": ["+", 1]}, "Quando ricarichi: +15 vita"],
	# ------------------------------------------------------------------ RARE (22)
	["pallettoni", "Pallettoni", 1, "shotgun", {"pellets": ["+", 3], "spread": ["+", 0.22], "dmg": ["*", 0.46], "bullet_v": ["*", 0.9]}, "Spari 4 colpi a ventaglio"],
	["cercatore", "Cercatore", 1, "eye", {"homing": ["+", 2.0]}, "I colpi inseguono il nemico"],
	["esplosivo", "Esplosivo", 1, "boom", {"explode": ["+", 85], "fire_cd": ["*", 1.1]}, "I colpi esplodono e rompono il terreno"],
	["veleno", "Veleno", 1, "drop", {"poison": ["+", 40]}, "Avvelena: 40 danni in 3 s"],
	["gelo", "Gelo", 1, "snow", {"slow": ["+", 2.0]}, "Chi colpisci rallenta del 40% per 2 s"],
	["sanguisuga", "Sanguisuga", 1, "fang", {"lifesteal": ["+", 0.45]}, ""],
	["spettro", "Spettro", 1, "ghost2", {"pierce_walls": ["+", 1], "bullet_v": ["*", 1.15]}, "I colpi attraversano i muri"],
	["boomerang", "Boomerang", 1, "boomerang", {"boomerang": ["+", 1], "dmg": ["*", 1.25]}, "I colpi tornano indietro"],
	["mine", "Mine", 1, "mine", {"mines": ["+", 1]}, "Quando ricarichi: lasci una mina con i tuoi effetti"],
	["specchio", "Specchio", 1, "mirror", {"mirror": ["+", 1]}, "La parata rimanda i colpi triplicati, con i tuoi effetti"],
	["contrattacco", "Contrattacco", 1, "counter", {"counter": ["+", 1]}, "Quando pari: caricatore pieno e 3 colpi x1,5"],
	["salto_bomba", "Salto Bomba", 1, "blastjump", {"blast_jump": ["+", 1]}, "Quando salti in aria: esplodi sotto di te"],
	["scatto_lama", "Scatto Tagliente", 1, "blade", {"dash": ["+", 1], "dash_blade": ["+", 60], "dash_cd": ["*", 0.8]}, "Sblocca lo scatto (B): taglia chi attraversi, 60 danni"],
	["elastico", "Elastico", 1, "bounce2", {"bounces": ["+", 2], "elastic": ["+", 1]}, "Ogni rimbalzo: +20% danno"],
	["accelera", "Proiettile Turbo", 1, "rocket", {"accel": ["+", 1], "dmg": ["*", 1.35]}, "I colpi partono lenti e accelerano"],
	["frammenti", "Frammentazione", 1, "split", {"frag": ["+", 3], "dmg": ["*", 0.9]}, "All'impatto il colpo si divide in 3"],
	["fulmine", "Fulmine", 1, "bolt", {"chain": ["+", 18]}, "L'impatto fulmina chi è vicino: 18 danni"],
	["ferro", "Pelle di Ferro", 1, "iron", {"max_hp": ["+", 50], "kb_resist": ["*", 0.5], "run": ["*", 0.95]}, ""],
	["rimbalzo_furbo", "Rimbalzo Furbo", 1, "target", {"bounces": ["+", 1], "smart_bounce": ["+", 1], "dmg": ["*", 0.85]}, "Dopo il rimbalzo il colpo punta il nemico"],
	["raffica", "Raffica", 1, "burst", {"burst": ["+", 2], "dmg": ["*", 0.45]}, "Ogni colpo è una raffica di 3"],
	["jetpack", "Jetpack", 1, "jet", {"jetpack": ["+", 0.8]}, "Tieni premuto Salto in aria per volare"],
	["gas", "Bolla di Gas", 1, "drop", {"gas": ["+", 1]}, "Dove arriva il colpo lascia una nube tossica"],
	["scia_fuoco", "Colpi Incendiari", 1, "flame", {"fire": ["+", 1]}, "Dove arriva il colpo il terreno prende fuoco"],
	["spine", "Spine", 1, "shards", {"spikes": ["+", 1]}, "Quando ti colpiscono: spari 5 dei tuoi colpi intorno"],
	# ------------------------------------------------------------------ EPICHE (13)
	["buco_nero", "Buco Nero", 2, "hole", {"well": ["+", 1]}, "L'impatto apre un vortice che risucchia tutto"],
	["mitragliatrice", "Mitragliatrice", 2, "minigun", {"mag": ["=", 24], "fire_cd": ["*", 0.3], "dmg": ["*", 0.38], "spread": ["+", 0.06], "reload": ["*", 1.3]}, ""],
	["cecchino", "Cecchino", 2, "scope", {"dmg": ["*", 1.8], "bullet_v": ["*", 2.2], "mag": ["=", 1], "reload": ["*", 0.9], "bgrav": ["*", 0.0], "sight": ["+", 1]}, "Mirino laser"],
	["torretta", "Torretta", 2, "turret", {"turret": ["+", 1]}, "Quando pari: una torretta spara i tuoi colpi per 5 s"],
	["teletrasporto", "Teletrasporto", 2, "portal", {"dash": ["+", 1], "blink": ["+", 290]}, "Sblocca lo scatto (B): ti teletrasporta, anche oltre i muri"],
	["orbite", "Satelliti", 2, "orbit", {"orbs": ["+", 3]}, "3 sfere ti girano intorno: bloccano i colpi e feriscono"],
	["seconda_vita", "Seconda Vita", 2, "cross", {"second_life": ["+", 1]}, "Una volta per round torni in vita col 30%"],
	["pioggia", "Pioggia", 2, "rain", {"rain": ["+", 1]}, "Ogni 3 spari uno dei tuoi colpi cade dal cielo sul nemico"],
	["laser", "Raggio", 2, "laser", {"laser": ["+", 1], "dmg": ["*", 0.7], "fire_cd": ["*", 1.6]}, "Spari raggi istantanei che rimbalzano"],
	["ira", "Ira", 2, "flame", {"rage": ["+", 1]}, "Sotto il 50% di vita: danno x1,6 e cadenza +50%"],
	["caos", "Caos Rimbalzante", 2, "chaos", {"bounces": ["+", 8], "life": ["+", 2.0], "dmg": ["*", 0.8]}, "8 rimbalzi in più"],
	["granate", "Granate", 2, "grenade", {"grenade": ["+", 1]}, "Quando ricarichi: lanci una granata con i tuoi effetti"],
	["magnete", "Repulsore", 2, "magnet", {"repel": ["+", 1]}, "I colpi nemici vicini vengono deviati"],
	["corona", "Corona di Colpi", 2, "burst", {"corona": ["+", 1], "parry_cd": ["*", 0.85]}, "Quando pari: spari 8 dei tuoi colpi tutt'intorno"],
	# ------------------------------------------------------------------ LEGGENDARIE (5)
	["supernova", "Supernova", 3, "sun", {"nova": ["+", 1], "parry_cd": ["*", 0.8], "shield_r": ["*", 1.1]}, "Quando pari: esplodi, 70 danni e respingi tutto"],
	["mille_lame", "Mille Lame", 3, "blades", {"pellets": ["+", 3], "homing": ["+", 2.0], "dmg": ["*", 0.25], "spread": ["+", 0.5], "bullet_v": ["*", 0.8], "mag": ["+", 2]}, "4 lame a ricerca per colpo"],
	["colosso", "Colosso d'Acciaio", 3, "titan", {"max_hp": ["+", 60], "dmg": ["*", 1.2], "br": ["*", 1.4], "run": ["*", 0.78], "jump_v": ["*", 0.88], "kb_resist": ["*", 0.3]}, ""],
	["fenice", "Fenice", 3, "phoenix", {"phoenix": ["+", 1]}, "Quando muori esplodi e rinasci col 40% (1 volta per round)"],
]

# Combo segrete: [id, nome, carta A, carta B, descrizione]
const COMBOS := [
	["flipper", "Flipper Atomico", "gomma", "esplosivo", "Esplosioni a ogni rimbalzo grandi il doppio"],
	["sciame", "Sciame", "cercatore", "pallettoni", "Pallettoni a ricerca tripla"],
	["zero", "Zero Assoluto", "veleno", "gelo", "Il bersaglio si congela"],
	["poltergeist", "Poltergeist", "spettro", "cercatore", "Attraversa muri e nemici"],
	["yoyo", "Yo-yo", "boomerang", "elastico", "Il boomerang torna 3 volte"],
	["campo", "Campo Minato", "mine", "esplosivo", "Mine giganti, fino a 5"],
	["quantica", "Lama Quantica", "teletrasporto", "scatto_lama", "Il teletrasporto taglia: 60 danni"],
	["vampiro", "Vampiro Rotante", "sanguisuga", "mitragliatrice", "Furto di vita +25% e cura"],
	["tempesta", "Tempesta", "fulmine", "gomma", "Fulmini a ogni rimbalzo, danno doppio"],
	["oltre", "Oltre il Muro", "cecchino", "spettro", "Cecchino che vede e passa i muri"],
	["razzo", "Razzo Umano", "jetpack", "salto_bomba", "Il jetpack lascia esplosioni"],
	["fortezza", "Fortezza", "cuore", "corazza", "Difesa +15% e nessuna spinta"],
]

# Etichette per descrivere le modifiche: [testo, formato, più basso è meglio]
const LABEL := {
	"max_hp": ["Vita", "int", false], "run": ["Velocità", "pct", false], "jump_v": ["Salto", "pct", false],
	"air_jumps": ["Salti in aria", "int", false], "grav": ["Gravità", "pct", true], "dash_cd": ["Ricarica scatto", "pct", true],
	"mag": ["Colpi", "int", false], "dmg": ["Danno", "pct", false], "fire_cd": ["Cadenza", "rate", false],
	"reload": ["Tempo di ricarica", "pct", true], "bullet_v": ["Velocità colpi", "pct", false], "bgrav": ["Caduta colpi", "pct", true],
	"br": ["Grandezza colpi", "pct", false], "bounces": ["Rimbalzi", "int", false], "knock": ["Spinta colpi", "pct", false],
	"recoil": ["Rinculo", "pct", false], "parry_cd": ["Ricarica parata", "pct", true], "parry_t": ["Durata parata", "sec", false],
	"shield_r": ["Grandezza scudo", "pct", false], "armor": ["Difesa", "addpct", false], "lifesteal": ["Furto di vita", "addpct", false],
	"regen": ["Cura", "hps", false], "crit": ["Critico", "addpct", false], "kb_resist": ["Spinta subita", "pct", true],
	"life": ["Durata colpi", "sec", false], "dash_t": ["Durata scatto", "pct", false],
}

static var _by_id := {}

static func by_id(id: String) -> Array:
	if _by_id.is_empty():
		for c in LIST:
			_by_id[c[0]] = c
	return _by_id.get(id, [])

static func count_by_rarity() -> Array:
	var n := [0, 0, 0, 0]
	for c in LIST:
		n[c[2]] += 1
	return n

## Righe di descrizione: [[testo, buono?], ...]
static func lines(c: Array) -> Array:
	var out := []
	var mods: Dictionary = c[4]
	for k in mods.keys():
		if not LABEL.has(k):
			continue
		var op: String = mods[k][0]
		var v: float = mods[k][1]
		var lab: Array = LABEL[k]
		var txt := ""
		var good := true
		match lab[1]:
			"int":
				if op == "=":
					txt = "%s: %d" % [lab[0], int(v)]
					good = v >= BASE[k]
				else:
					txt = "%s %+d" % [lab[0], int(v)]
					good = v > 0
			"pct":
				var p := (v - 1.0) * 100.0 if op == "*" else v / maxf(1.0, BASE[k]) * 100.0
				if op == "*" and v == 0.0:
					txt = "Niente " + String(lab[0]).to_lower()
					good = true
				else:
					txt = "%s %+d%%" % [lab[0], int(round(p))]
					good = (p < 0) if lab[2] else (p > 0)
			"rate":
				var r := (1.0 / v - 1.0) * 100.0
				txt = "%s %+d%%" % [lab[0], int(round(r))]
				good = r > 0
			"addpct":
				txt = "%s %+d%%" % [lab[0], int(round(v * 100))]
				good = v > 0
			"sec":
				txt = "%s %+.1f s" % [lab[0], v]
				good = v > 0
			"hps":
				txt = "%s %+d vita/s" % [lab[0], int(v)]
				good = v > 0
		if k == "dmg" and op == "+":
			txt = "Danno %+d" % int(v)
			good = v > 0
		out.append([txt, good])
	return out

## Statistiche dopo aver applicato le carte (nell'ordine in cui sono state prese).
static func compute(ids: Array) -> Dictionary:
	var s: Dictionary = BASE.duplicate()
	# prima i valori fissi ("="), poi bonus e moltiplicatori: così Mitragliatrice o Cecchino
	# non cancellano i caricatori presi prima
	for pass_ in 2:
		for id in ids:
			var c := by_id(id)
			if c.is_empty():
				continue
			var mods: Dictionary = c[4]
			for k in mods.keys():
				var op: String = mods[k][0]
				var v: float = mods[k][1]
				if (op == "=") != (pass_ == 0):
					continue
				match op:
					"+": s[k] += v
					"*": s[k] *= v
					"=": s[k] = v
	var cb := combos_of(ids)
	if cb.has("fortezza"):
		s.armor += 0.15; s.kb_resist = 0.0
	if cb.has("vampiro"):
		s.lifesteal += 0.25; s.regen += 3.0
	if cb.has("sciame"):
		s.homing *= 3.0
	if cb.has("oltre"):
		s.dmg /= 0.8
	if cb.has("campo"):
		s.mines += 1.0
	if cb.has("razzo"):
		s.jetpack *= 2.0
	# limiti per restare giocabile anche con le build più assurde
	s.fire_cd = maxf(s.fire_cd, 0.05)
	s.mag = clampf(roundf(s.mag), 1, 40)
	s.reload = clampf(s.reload, 0.35, 4.0)
	s.pellets = clampf(s.pellets, 1, 9)
	s.bounces = clampf(s.bounces, 0, 14)
	s.armor = clampf(s.armor, 0.0, 0.6)
	s.air_jumps = clampf(s.air_jumps, 0, 5)
	s.br = clampf(s.br, 2.5, 16.0)
	s.max_hp = maxf(s.max_hp, 30.0)
	s.dmg = maxf(s.dmg, 2.0)
	s.life = minf(s.life, 6.0)
	return s

# Famiglie di carte che si concatenano: un EFFETTO (cosa fa il colpo) + un MOLTIPLICATORE (dove/quante volte succede).
const PAYLOAD := {"esplosivo": "esplode", "fulmine": "fulmina chi è vicino", "veleno": "avvelena", "gelo": "rallenta",
	"buco_nero": "apre un vortice", "gas": "lascia una nube tossica", "scia_fuoco": "incendia il terreno",
	"frammenti": "si spacca in frammenti"}
# [carta, frase con %s = effetto]
const CARRIER := {
	"gomma": "%s a ogni rimbalzo", "elastico": "%s a ogni rimbalzo", "caos": "%s a ogni rimbalzo",
	"rimbalzo_furbo": "%s anche al rimbalzo",
	"pallettoni": "ogni pallino %s", "mille_lame": "ogni lama %s", "raffica": "ogni colpo della raffica %s",
	"mitragliatrice": "ogni proiettile %s", "schegge": "anche ogni scheggia %s", "frammenti": "anche ogni frammento %s",
	"torretta": "ogni colpo della torretta %s", "corona": "ogni colpo della corona %s", "spine": "ogni colpo delle spine %s",
	"pioggia": "anche la pioggia %s", "specchio": "ogni colpo che rimandi %s",
	"mine": "la mina %s", "granate": "la granata %s", "salto_bomba": "il salto bomba %s",
	"supernova": "la supernova %s", "fenice": "l'esplosione della fenice %s",
}
# le esplosioni delle carte non "esplodono" di nuovo
const EXPLODERS := ["mine", "granate", "salto_bomba", "supernova", "fenice"]

# Carte che presa due volte non darebbero niente di più (o peggiorerebbero l'arma).
const NO_STACK := ["specchio", "seconda_vita", "fenice", "laser", "teletrasporto", "spettro", "mira_fissa",
	"fantasma", "ultimo", "buco_nero", "magnete", "ira", "pioggia", "mitragliatrice", "cecchino"]

static func _name(id: String) -> String:
	var c := by_id(id)
	return c[1] if not c.is_empty() else id

static func _chain(carrier: String, payload: String) -> String:
	if carrier == payload or (carrier in EXPLODERS and payload == "esplosivo"):
		return ""
	return CARRIER[carrier] % PAYLOAD[payload]

## Frasi brevi che spiegano come la carta proposta si concatena con quelle già prese.
static func synergies(id: String, owned: Array) -> Array:
	var out := []
	var n := owned.count(id)
	for o in owned:
		if o == id:
			continue
		var t := ""
		if PAYLOAD.has(id) and CARRIER.has(o):
			t = _chain(o, id)
		if t == "" and CARRIER.has(id) and PAYLOAD.has(o):
			t = _chain(id, o)
		if t != "":
			var line := "Con %s: %s" % [_name(o), t]
			if not out.has(line):
				out.append(line)
	for cb in COMBOS:
		if (cb[2] == id and owned.has(cb[3])) or (cb[3] == id and owned.has(cb[2])):
			out.push_front("COMBO SEGRETA: " + cb[1])
	if n > 0 and not id in NO_STACK:
		out.append("Doppia: l'effetto si somma (x%d)" % (n + 1))
	return out.slice(0, 2)

static func combos_of(ids: Array) -> Array:
	var out := []
	for c in COMBOS:
		if ids.has(c[2]) and ids.has(c[3]):
			out.append(c[0])
	return out

static func combo_info(id: String) -> Array:
	for c in COMBOS:
		if c[0] == id:
			return c
	return []

## 5 carte diverse da offrire, pesate per rarità; più rare se si sta perdendo di molto (rimonta).
static func offer(rng: RandomNumberGenerator, owned: Array, n := 5, comeback := 0.0) -> Array:
	var out := []
	var guard := 0
	while out.size() < n and guard < 500:
		guard += 1
		var w: Array = RARITY_WEIGHTS.duplicate()
		w[1] += comeback * 8.0; w[2] += comeback * 5.0; w[3] += comeback * 2.0
		var tot := 0.0
		for x in w: tot += x
		var r := rng.randf() * tot
		var rar := 0
		while rar < 3 and r > w[rar]:
			r -= w[rar]; rar += 1
		var pool := []
		for c in LIST:
			if c[2] == rar and not out.has(c[0]):
				pool.append(c[0])
		if pool.is_empty():
			continue
		var id: String = pool[rng.randi() % pool.size()]
		# carte doppie possibili ma meno probabili; quelle che non si sommano non tornano
		if owned.has(id) and (id in NO_STACK or rng.randf() < 0.35):
			continue
		out.append(id)
	return out
