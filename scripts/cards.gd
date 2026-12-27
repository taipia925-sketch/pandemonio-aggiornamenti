extends RefCounted
## Le carte di Pandemonio e le 12 combo segrete.
## Le carte si concatenano da sole, senza regole speciali:
##  - gli effetti del colpo (esplosione, veleno, gelo, fulmine, gas, fuoco, vortice, frammenti) partono a OGNI impatto:
##    quando colpisci, sul muro e a ogni rimbalzo; e li porta ogni pallino, scheggia e frammento;
##  - tutto ciò che spara (torretta, corona, spine, pioggia, specchio) spara i TUOI colpi con i tuoi effetti;
##  - le esplosioni delle carte (mine, granate, salto bomba, supernova, fenice) portano anche loro i tuoi effetti.
## Ogni carta cambia le statistiche del personaggio ("+" somma, "*" moltiplica, "=" imposta) e/o
## accende un effetto speciale (statistiche-interruttore come "explode", "mines", "laser"...).

# Niente rarità: ogni carta è piccola, quasi sempre con un difetto, e tutte si sommano.
# Il terzo campo è solo la FAMIGLIA (colore della carta): colpi, corpo, parata, effetti.
const KIND_NAMES := ["COLPI", "CORPO", "PARATA", "EFFETTO"]
const KIND_COLORS := [Color(0.95, 0.32, 0.22), Color(0.36, 0.78, 0.32), Color(1.0, 0.78, 0.2), Color(0.66, 0.42, 0.95)]
const RARITY_NAMES := KIND_NAMES       # nomi vecchi tenuti per compatibilità
const RARITY_COLORS := KIND_COLORS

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

# [id, nome, famiglia, icona, modifiche, descrizione dell'effetto speciale]
# Famiglie: 0 colpi · 1 corpo · 2 parata · 3 effetto. Tutte valgono uguale: la forza viene dal sommarle.
const LIST := [
	# ------------------------------------------------------------------ COLPI
	["canna_lunga", "Grissino Lungo", 0, "barrel", {"bullet_v": ["*", 1.35], "fire_cd": ["*", 1.1]}, ""],
	["caricatore", "Cesto di Polpette", 0, "mag", {"mag": ["+", 2], "reload": ["*", 1.2]}, ""],
	["mani_svelte", "Mani da Pizzaiolo", 0, "hand", {"reload": ["*", 0.65], "dmg": ["*", 0.9]}, ""],
	["grilletto", "Peperoncino Nervoso", 0, "trigger", {"fire_cd": ["*", 0.72], "dmg": ["*", 0.85]}, ""],
	["gomma", "Gnocco di Gomma", 0, "bounce", {"bounces": ["+", 2], "dmg": ["*", 0.9]}, "I colpi rimbalzano"],
	["cannone", "Polpettone", 0, "ball", {"br": ["*", 1.6], "dmg": ["+", 22], "bullet_v": ["*", 0.85], "fire_cd": ["*", 1.1]}, ""],
	["spintone", "Mattarello", 0, "fist", {"knock": ["*", 2.0], "dmg": ["*", 1.1], "reload": ["*", 1.15]}, "I colpi spingono forte"],
	["piombo", "Gnocchi Pesanti", 0, "anvil", {"bgrav": ["*", 1.6], "dmg": ["*", 1.3], "bullet_v": ["*", 0.9]}, ""],
	["fuoco_lento", "Cottura Lenta", 0, "hourglass", {"fire_cd": ["*", 1.4], "dmg": ["*", 1.33]}, ""],
	["schegge", "Cracker", 0, "shards", {"wall_split": ["+", 2], "dmg": ["*", 1.05]}, "Sul muro il colpo si sbriciola in 2 schegge"],
	["rinculo", "Starnuto al Pepe", 0, "recoil", {"recoil": ["*", 2.0], "dmg": ["*", 1.3]}, "Sparare ti spinge indietro"],
	["ultimo", "Ultima Fetta", 0, "last", {"last_shot": ["+", 1], "reload": ["*", 1.1]}, "L'ultimo colpo del caricatore fa danno doppio"],
	["mira_fissa", "Spaghetto Teso", 0, "line", {"bgrav": ["*", 0.0], "bullet_v": ["*", 1.1], "dmg": ["*", 0.92]}, "I colpi vanno dritti"],
	["fortuna", "Biscotto della Fortuna", 0, "clover", {"crit": ["+", 0.25]}, "Colpo critico: danno doppio"],
	["pallettoni", "Chicchi di Mais", 0, "shotgun", {"pellets": ["+", 2], "spread": ["+", 0.2], "dmg": ["*", 0.55], "bullet_v": ["*", 0.9]}, "Spari 3 chicchi a ventaglio"],
	["cercatore", "Naso da Tartufo", 0, "eye", {"homing": ["+", 1.4], "bullet_v": ["*", 0.8], "dmg": ["*", 0.9]}, "I colpi annusano il nemico"],
	["spettro", "Brodo Trasparente", 0, "ghost2", {"pierce_walls": ["+", 1], "dmg": ["*", 0.75]}, "I colpi passano i muri"],
	["boomerang", "Banana Boomerang", 0, "boomerang", {"boomerang": ["+", 1], "dmg": ["*", 1.25]}, "I colpi tornano indietro"],
	["elastico", "Mozzarella Filante", 0, "bounce2", {"bounces": ["+", 1], "elastic": ["+", 1], "dmg": ["*", 0.9]}, "Ogni rimbalzo: +20% danno"],
	["accelera", "Pop-corn Turbo", 0, "rocket", {"accel": ["+", 1], "dmg": ["*", 1.2]}, "I colpi partono piano e accelerano"],
	["frammenti", "Melagrana", 0, "split", {"frag": ["+", 3], "dmg": ["*", 0.95]}, "All'impatto il colpo sparge 3 chicchi"],
	["rimbalzo_furbo", "Polpetta Furba", 0, "target", {"bounces": ["+", 1], "smart_bounce": ["+", 1], "dmg": ["*", 0.85]}, "Dopo il rimbalzo punta il nemico"],
	["raffica", "Raffica di Piselli", 0, "burst", {"burst": ["+", 1], "dmg": ["*", 0.6], "reload": ["*", 1.1]}, "Ogni colpo è una raffica"],
	["mitragliatrice", "Frullatore", 0, "minigun", {"mag": ["+", 4], "fire_cd": ["*", 0.55], "dmg": ["*", 0.68], "spread": ["+", 0.04], "reload": ["*", 1.1]}, ""],
	["cecchino", "Spiedino Lungo", 0, "scope", {"dmg": ["*", 1.45], "bullet_v": ["*", 1.5], "fire_cd": ["*", 1.35], "mag": ["+", -1], "sight": ["+", 1]}, "Mirino"],
	["laser", "Raggio Microonde", 0, "laser", {"laser": ["+", 1], "dmg": ["*", 0.7], "fire_cd": ["*", 1.5]}, "Raggi istantanei"],
	["caos", "Rimbalzo Pazzo", 0, "chaos", {"bounces": ["+", 4], "life": ["+", 1.5], "dmg": ["*", 1.05]}, ""],
	["mille_lame", "Forchettine", 0, "blades", {"pellets": ["+", 1], "homing": ["+", 0.8], "dmg": ["*", 0.68], "spread": ["+", 0.25]}, "2 forchettine che annusano il nemico"],
	# ------------------------------------------------------------------ CORPO
	["cuore", "Cuore di Panettone", 1, "heart", {"max_hp": ["+", 30], "run": ["*", 0.95]}, ""],
	["molle", "Molle di Gelatina", 1, "spring", {"jump_v": ["*", 1.15], "djump_v": ["*", 1.15], "run": ["*", 1.05]}, ""],
	["triplo", "Ali di Pollo", 1, "wing", {"air_jumps": ["+", 1], "jump_v": ["*", 0.94]}, ""],
	["razzi", "Pattini al Burro", 1, "boot", {"run": ["*", 1.18], "kb_resist": ["*", 1.2]}, ""],
	["piuma", "Zucchero Filato", 1, "feather", {"grav": ["*", 0.8], "max_hp": ["+", -10]}, "Cadi più piano"],
	["corazza", "Crosta di Pane", 1, "armor", {"armor": ["+", 0.12], "run": ["*", 0.92]}, ""],
	["cerotto", "Camomilla", 1, "plus", {"regen": ["+", 6]}, "Se non ti colpiscono per 2 s ti curi"],
	["adrenalina", "Caffè Doppio", 1, "pulse", {"adren": ["+", 1], "max_hp": ["+", -10]}, "Quando ti colpiscono: più veloce per 3 s"],
	["ferro", "Grana Stagionato", 1, "iron", {"max_hp": ["+", 40], "run": ["*", 0.9], "jump_v": ["*", 0.96]}, ""],
	["colosso", "Anguria Gigante", 1, "titan", {"max_hp": ["+", 45], "dmg": ["*", 1.1], "run": ["*", 0.82], "jump_v": ["*", 0.92], "kb_resist": ["*", 0.6]}, "Grossa e lenta"],
	["jetpack", "Fagioli Propulsori", 1, "jet", {"jetpack": ["+", 0.5], "max_hp": ["+", -10]}, "Tieni premuto Salto in aria per volare"],
	["seconda_vita", "Avanzi Riscaldati", 1, "cross", {"second_life": ["+", 1], "max_hp": ["+", -25]}, "Una volta per round torni in campo col 25%"],
	["fenice", "Risotto Risorto", 1, "phoenix", {"phoenix": ["+", 1], "max_hp": ["+", -30]}, "Quando muori esplodi e torni col 30% (1 volta per round)"],
	["sanguisuga", "Sugo di Vampiro", 1, "fang", {"lifesteal": ["+", 0.2], "max_hp": ["+", -15]}, ""],
	["scatto_lampo", "Scatto al Peperoncino", 1, "dash", {"dash": ["+", 1], "max_hp": ["+", -10]}, "Sblocca lo scatto (tasto B)"],
	["fantasma", "Budino Fantasma", 1, "ghost", {"dash": ["+", 1], "dash_ghost": ["+", 1], "max_hp": ["+", -15]}, "Sblocca lo scatto (B): mentre scatti non ti colpiscono"],
	["scatto_lama", "Affettatrice", 1, "blade", {"dash": ["+", 1], "dash_blade": ["+", 35]}, "Sblocca lo scatto (B): affetta chi attraversi, 35 danni"],
	["teletrasporto", "Spaghetto Quantico", 1, "portal", {"dash": ["+", 1], "blink": ["+", 220], "dash_cd": ["*", 1.3], "max_hp": ["+", -10]}, "Sblocca lo scatto (B): ti teletrasporta"],
	# ------------------------------------------------------------------ PARATA
	["scudo_pronto", "Coperchio Rapido", 2, "shield", {"parry_cd": ["*", 0.65]}, ""],
	["scudo_largo", "Padella Larga", 2, "shield_big", {"shield_r": ["*", 1.4], "parry_t": ["+", 0.12]}, ""],
	["contrattacco", "Contro-Polpetta", 2, "counter", {"counter": ["+", 1]}, "Quando pari: ricarichi e i prossimi 3 colpi fanno +50%"],
	["specchio", "Padella a Specchio", 2, "mirror", {"mirror": ["+", 1], "parry_cd": ["*", 1.15]}, "La parata rimanda i colpi"],
	["torretta", "Tostapane Torretta", 2, "turret", {"turret": ["+", 1], "parry_cd": ["*", 1.1]}, "Quando pari: un tostapane spara per te per 5 s"],
	["corona", "Corona di Ciambelle", 2, "burst", {"corona": ["+", 1], "parry_cd": ["*", 1.1]}, "Quando pari: spari 8 colpi tutt'intorno"],
	["supernova", "Esplosione di Panna", 2, "sun", {"nova": ["+", 1], "parry_cd": ["*", 1.3]}, "Quando pari: esplodi e respingi tutto"],
	["magnete", "Calamita da Frigo", 2, "magnet", {"repel": ["+", 1], "dmg": ["*", 0.9]}, "Devia i colpi nemici vicini"],
	["orbite", "Olive in Orbita", 2, "orbit", {"orbs": ["+", 2], "run": ["*", 0.95]}, "2 olive ti girano intorno e bloccano i colpi"],
	# ------------------------------------------------------------------ EFFETTI
	["esplosivo", "Fagiolo Esplosivo", 3, "boom", {"explode": ["+", 60], "fire_cd": ["*", 1.15], "dmg": ["*", 0.9]}, "I colpi esplodono"],
	["veleno", "Uovo Marcio", 3, "drop", {"poison": ["+", 20], "dmg": ["*", 0.92]}, "Avvelena: 20 danni in 3 s"],
	["gelo", "Ghiacciolo", 3, "snow", {"slow": ["+", 1.8], "dmg": ["*", 1.05]}, "Chi colpisci rallenta"],
	["fulmine", "Limone Elettrico", 3, "bolt", {"chain": ["+", 12]}, "Fulmina chi è vicino al colpo: 12 danni"],
	["gas", "Cavolo Puzzolente", 3, "drop", {"gas": ["+", 1], "dmg": ["*", 0.9]}, "Dove arriva il colpo lascia una puzza tossica"],
	["scia_fuoco", "Salsa Piccante", 3, "flame", {"fire": ["+", 1], "dmg": ["*", 0.9]}, "Dove arriva il colpo il terreno brucia"],
	["buco_nero", "Mulinello di Spaghetti", 3, "hole", {"well": ["+", 1], "fire_cd": ["*", 1.25]}, "L'impatto apre un mulinello che risucchia"],
	["ira", "Pomodoro Arrabbiato", 3, "flame", {"rage": ["+", 1]}, "Sotto metà vita: più danno e più cadenza"],
	["pioggia", "Pioggia di Polpette", 3, "rain", {"rain": ["+", 1], "fire_cd": ["*", 1.1]}, "Ogni tanto una polpetta cade dal cielo sul nemico"],
	["mine", "Patate Mina", 3, "mine", {"mines": ["+", 1], "reload": ["*", 1.1]}, "Quando ricarichi: lasci una patata mina"],
	["granate", "Uova Granata", 3, "grenade", {"grenade": ["+", 1], "reload": ["*", 1.15]}, "Quando ricarichi: lanci un uovo che esplode"],
	["salto_bomba", "Salto Fagiolo", 3, "blastjump", {"blast_jump": ["+", 1], "max_hp": ["+", -15]}, "Quando salti in aria: esplodi sotto di te"],
	["spine", "Castagna Spinosa", 3, "shards", {"spikes": ["+", 1]}, "Quando ti colpiscono: spari 5 colpi intorno"],
	["cura_ricarica", "Brodino", 3, "plus", {"heal_reload": ["+", 1], "reload": ["*", 1.1]}, "Quando ricarichi: +15 vita"],
]

# Combo segrete: [id, nome, carta A, carta B, descrizione]
const COMBOS := [
	["flipper", "Flipper di Gnocchi", "gomma", "esplosivo", "Esplosioni a ogni rimbalzo grandi il doppio"],
	["sciame", "Sciame di Mais", "cercatore", "pallettoni", "Pallettoni a ricerca tripla"],
	["zero", "Frittata Surgelata", "veleno", "gelo", "Il bersaglio si congela"],
	["poltergeist", "Minestra Fantasma", "spettro", "cercatore", "Attraversa muri e nemici"],
	["yoyo", "Banana Yo-yo", "boomerang", "elastico", "Il boomerang torna 3 volte"],
	["campo", "Campo di Patate", "mine", "esplosivo", "Mine giganti, fino a 5"],
	["quantica", "Affettato Quantico", "teletrasporto", "scatto_lama", "Il teletrasporto taglia: 60 danni"],
	["vampiro", "Frullato di Vampiro", "sanguisuga", "mitragliatrice", "Furto di vita +25% e cura"],
	["tempesta", "Temporale al Limone", "fulmine", "gomma", "Fulmini a ogni rimbalzo, danno doppio"],
	["oltre", "Spiedino Passamuro", "cecchino", "spettro", "Cecchino che vede e passa i muri"],
	["razzo", "Razzo di Fagioli", "jetpack", "salto_bomba", "Il jetpack lascia esplosioni"],
	["fortezza", "Castello di Panettone", "cuore", "corazza", "Difesa +15% e nessuna spinta"],
]

# Etichette per descrivere le modifiche: [testo, formato, più basso è meglio]
const LABEL := {
	"max_hp": ["Vita", "int", false], "run": ["Velocità", "pct", false], "jump_v": ["Salto", "pct", false],
	"air_jumps": ["Salti in aria", "int", false], "grav": ["Gravità", "pct", true], "dash_cd": ["Ricarica scatto", "pct", true],
	"mag": ["Colpi", "int", false], "dmg": ["Danno", "pct", false], "fire_cd": ["Cadenza", "rate", false],
	"reload": ["Ricarica", "pct", true], "bullet_v": ["Velocità colpi", "pct", false], "bgrav": ["Caduta colpi", "pct", true],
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
	var n := [0, 0, 0, 0]   # per famiglia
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
const NO_STACK := ["laser", "spettro", "mira_fissa", "fantasma", "magnete"]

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

## 5 carte diverse da offrire, tutte con la stessa probabilità (niente rarità).
static func offer(rng: RandomNumberGenerator, owned: Array, n := 5, _comeback := 0.0) -> Array:
	var out := []
	var guard := 0
	while out.size() < n and guard < 500:
		guard += 1
		var id: String = LIST[rng.randi() % LIST.size()][0]
		if out.has(id):
			continue
		# le doppie escono spesso: è sommando le carte che si diventa forti
		if owned.has(id) and (id in NO_STACK or rng.randf() < 0.25):
			continue
		out.append(id)
	return out
