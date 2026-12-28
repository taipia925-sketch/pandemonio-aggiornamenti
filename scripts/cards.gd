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
	# carte della 4.0
	"back": 0.0, "nails": 0.0, "grow": 0.0, "head": 0.0, "stomp": 0.0, "dash_reload": 0.0, "crust": 0.0,
	"calm": 0.0, "parry_dash": 0.0,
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
	["doppia_fetta", "Doppia Fetta", 0, "back", {"back": ["+", 1], "dmg": ["*", 0.9]}, "Ogni colpo parte anche all'indietro"],
	["caricatore", "Cesto di Polpette", 0, "mag", {"mag": ["+", 2], "reload": ["*", 1.2]}, ""],
	["mani_svelte", "Mani da Pizzaiolo", 0, "hand", {"reload": ["*", 0.65], "dmg": ["*", 0.9]}, ""],
	["chiodi", "Chiodi di Garofano", 0, "nails", {"nails": ["+", 1], "dmg": ["*", 0.9]}, "Dove il colpo tocca il terreno resta un chiodo per 4 s"],
	["gomma", "Gnocco di Gomma", 0, "bounce", {"bounces": ["+", 2], "dmg": ["*", 0.9]}, "I colpi rimbalzano"],
	["cannone", "Polpettone", 0, "ball", {"br": ["*", 1.6], "dmg": ["+", 22], "bullet_v": ["*", 0.85], "fire_cd": ["*", 1.1]}, ""],
	["spintone", "Mattarello", 0, "fist", {"knock": ["*", 2.0], "dmg": ["*", 1.1], "reload": ["*", 1.15]}, "I colpi spingono forte"],
	["volanti", "Gnocchi Volanti", 0, "float", {"bgrav": ["*", -0.7], "dmg": ["*", 1.1]}, "I colpi salgono invece di cadere"],
	["lievito", "Pasta Lievitata", 0, "grow", {"grow": ["+", 1], "bullet_v": ["*", 0.9]}, "Più vola, più il colpo diventa grande e forte"],
	["schegge", "Cracker", 0, "shards", {"wall_split": ["+", 2], "dmg": ["*", 1.05]}, "Sul muro il colpo si sbriciola in 2 schegge"],
	["rinculo", "Starnuto al Pepe", 0, "recoil", {"recoil": ["*", 2.0], "dmg": ["*", 1.3]}, "Sparare ti spinge indietro"],
	["ultimo", "Ultima Fetta", 0, "last", {"last_shot": ["+", 1], "reload": ["*", 1.1]}, "L'ultimo colpo del caricatore fa danno doppio"],
	["mira_fissa", "Spaghetto Teso", 0, "line", {"bgrav": ["*", 0.0], "bullet_v": ["*", 1.1], "dmg": ["*", 0.92]}, "I colpi vanno dritti"],
	["testa", "Oliva in Fronte", 0, "head", {"head": ["+", 1]}, "Colpo in testa: danno doppio"],
	["pallettoni", "Chicchi di Mais", 0, "shotgun", {"pellets": ["+", 2], "spread": ["+", 0.2], "dmg": ["*", 0.55], "bullet_v": ["*", 0.9]}, "Spari 3 chicchi a ventaglio"],
	["cercatore", "Naso da Tartufo", 0, "eye", {"homing": ["+", 1.4], "bullet_v": ["*", 0.8], "dmg": ["*", 0.9]}, "I colpi annusano il nemico"],
	["spettro", "Brodo Trasparente", 0, "ghost2", {"pierce_walls": ["+", 1], "dmg": ["*", 0.75]}, "I colpi passano i muri"],
	["boomerang", "Banana Boomerang", 0, "boomerang", {"boomerang": ["+", 1], "dmg": ["*", 1.25]}, "I colpi tornano indietro"],
	["elastico", "Mozzarella Filante", 0, "bounce2", {"bounces": ["+", 1], "elastic": ["+", 1], "dmg": ["*", 0.9]}, "Ogni rimbalzo: +20% danno"],
	["accelera", "Pop-corn Turbo", 0, "rocket", {"accel": ["+", 1], "dmg": ["*", 1.2]}, "I colpi partono piano e accelerano"],
	["frammenti", "Melagrana", 0, "split", {"frag": ["+", 3], "dmg": ["*", 0.95]}, "All'impatto il colpo sparge 3 chicchi"],
	["zigzag", "Spaghetto Mosso", 0, "wave", {"wave": ["+", 1], "dmg": ["*", 1.15]}, "I colpi vanno a zig-zag"],
	["mitragliatrice", "Frullatore", 0, "minigun", {"mag": ["+", 4], "fire_cd": ["*", 0.55], "dmg": ["*", 0.68], "spread": ["+", 0.04], "reload": ["*", 1.1]}, ""],
	["cecchino", "Spiedino Lungo", 0, "scope", {"dmg": ["*", 1.45], "bullet_v": ["*", 1.5], "fire_cd": ["*", 1.35], "mag": ["+", -1], "sight": ["+", 1]}, "Mirino"],
	["laser", "Raggio Microonde", 0, "laser", {"laser": ["+", 1], "dmg": ["*", 0.7], "fire_cd": ["*", 1.5]}, "Raggi istantanei"],
	# ------------------------------------------------------------------ CORPO
	["cuore", "Cuore di Panettone", 1, "heart", {"max_hp": ["+", 30], "run": ["*", 0.95]}, ""],
	["molle", "Molle di Gelatina", 1, "stomp", {"jump_v": ["*", 1.12], "stomp": ["+", 40]}, "Atterrare su un nemico: 40 danni e rimbalzi"],
	["triplo", "Ali di Pollo", 1, "wing", {"air_jumps": ["+", 1], "jump_v": ["*", 0.94]}, ""],
	["razzi", "Pattini al Burro", 1, "boot", {"run": ["*", 1.18], "kb_resist": ["*", 1.2]}, ""],
	["espresso", "Espresso Ricarica", 1, "cup", {"dash": ["+", 1], "dash_reload": ["+", 1], "max_hp": ["+", -10]}, "Sblocca lo scatto (L3): scattare ricarica l'arma"],
	["corazza", "Crosta di Pane", 1, "armor", {"crust": ["+", 1], "run": ["*", 0.94]}, "Il primo colpo di ogni duello non ti fa niente"],
	["cerotto", "Camomilla", 1, "calm", {"calm": ["+", 1]}, "Fermo per mezzo secondo: il colpo dopo fa +60% e va più veloce"],
	["adrenalina", "Caffè Doppio", 1, "pulse", {"adren": ["+", 1], "max_hp": ["+", -10]}, "Quando ti colpiscono: più veloce per 3 s"],
	["colosso", "Anguria Gigante", 1, "titan", {"max_hp": ["+", 45], "dmg": ["*", 1.1], "run": ["*", 0.82], "jump_v": ["*", 0.92], "kb_resist": ["*", 0.6]}, "Grossa e lenta"],
	["jetpack", "Fagioli Propulsori", 1, "jet", {"jetpack": ["+", 0.5], "max_hp": ["+", -10]}, "Tieni premuto Salto in aria per volare"],
	["seconda_vita", "Avanzi Riscaldati", 1, "cross", {"second_life": ["+", 1], "max_hp": ["+", -25]}, "Una volta per round torni in campo col 25%"],
	["sanguisuga", "Sugo di Vampiro", 1, "fang", {"lifesteal": ["+", 0.3], "max_hp": ["+", -15]}, "Ogni colpo a segno ti cura del 30% del danno"],
	["scatto_lampo", "Scatto al Peperoncino", 1, "dash", {"dash": ["+", 1], "max_hp": ["+", -10]}, "Sblocca lo scatto (premi la levetta sinistra, L3)"],
	["fantasma", "Budino Fantasma", 1, "ghost", {"dash": ["+", 1], "dash_ghost": ["+", 1], "max_hp": ["+", -15]}, "Sblocca lo scatto (L3): mentre scatti non ti colpiscono"],
	["scatto_lama", "Affettatrice", 1, "blade", {"dash": ["+", 1], "dash_blade": ["+", 35]}, "Sblocca lo scatto (L3): affetta chi attraversi, 35 danni"],
	["teletrasporto", "Spaghetto Quantico", 1, "portal", {"dash": ["+", 1], "blink": ["+", 220], "dash_cd": ["*", 1.3], "max_hp": ["+", -10]}, "Sblocca lo scatto (L3): ti teletrasporta"],
	# ------------------------------------------------------------------ PARATA
	["scudo_pronto", "Coperchio Rapido", 2, "shield", {"parry_cd": ["*", 0.65]}, ""],
	["padella_volante", "Padella Volante", 2, "pandash", {"parry_dash": ["+", 1], "parry_cd": ["*", 0.9]}, "Quando pari: balzi dove miri"],
	["scudo_largo", "Padella Larga", 2, "shield_big", {"shield_r": ["*", 1.4], "parry_t": ["+", 0.12]}, ""],
	["contrattacco", "Contro-Polpetta", 2, "counter", {"counter": ["+", 1]}, "Quando pari: ricarichi e i prossimi 3 colpi fanno +50%"],
	["specchio", "Padella a Specchio", 2, "mirror", {"mirror": ["+", 1], "parry_cd": ["*", 1.15]}, "La parata rimanda i colpi"],
	["corona", "Corona di Ciambelle", 2, "burst", {"corona": ["+", 1], "parry_cd": ["*", 1.1]}, "Quando pari: spari 8 colpi tutt'intorno"],
	["supernova", "Esplosione di Panna", 2, "sun", {"nova": ["+", 1], "parry_cd": ["*", 1.3]}, "Quando pari: esplodi e respingi tutto"],
	["orbite", "Olive in Orbita", 2, "orbit", {"orbs": ["+", 2], "run": ["*", 0.95]}, "2 olive ti girano intorno e bloccano i colpi"],
	# ------------------------------------------------------------------ EFFETTI
	["esplosivo", "Fagiolo Esplosivo", 3, "boom", {"explode": ["+", 60], "fire_cd": ["*", 1.15], "dmg": ["*", 0.9]}, "I colpi esplodono"],
	["veleno", "Uovo Marcio", 3, "drop", {"poison": ["+", 20], "dmg": ["*", 0.92]}, "Avvelena: 20 danni in 3 s"],
	["gelo", "Ghiacciolo", 3, "snow", {"slow": ["+", 1.8], "dmg": ["*", 1.05]}, "Chi colpisci rallenta"],
	["fulmine", "Limone Elettrico", 3, "bolt", {"chain": ["+", 12]}, "Fulmina chi è vicino al colpo: 12 danni"],
	["scia_fuoco", "Salsa Piccante", 3, "flame", {"fire": ["+", 1], "dmg": ["*", 0.9]}, "Dove arriva il colpo il terreno brucia"],
	["buco_nero", "Mulinello di Spaghetti", 3, "hole", {"well": ["+", 1], "fire_cd": ["*", 1.25]}, "L'impatto apre un mulinello che risucchia"],
	["ira", "Pomodoro Arrabbiato", 3, "flame", {"rage": ["+", 1]}, "Sotto metà vita: più danno e più cadenza"],
	["mine", "Patate Mina", 3, "mine", {"mines": ["+", 1], "reload": ["*", 1.1]}, "Quando ricarichi: lasci una patata mina"],
	["granate", "Uova Granata", 3, "grenade", {"grenade": ["+", 1], "reload": ["*", 1.15]}, "Quando ricarichi: lanci un uovo che esplode"],
	["salto_bomba", "Salto Fagiolo", 3, "blastjump", {"blast_jump": ["+", 1], "max_hp": ["+", -15]}, "Quando salti in aria: esplodi sotto di te"],
	["spine", "Castagna Spinosa", 3, "shards", {"spikes": ["+", 1]}, "Quando ti colpiscono: spari 5 colpi intorno"],
]

# Combo segrete: [id, nome, carta A, carta B, descrizione]
const COMBOS := [
	["flipper", "Flipper di Gnocchi", "gomma", "esplosivo", "Esplosioni a ogni rimbalzo grandi il doppio"],
	["valanga", "Palla di Neve", "lievito", "gelo", "Il colpo cresciuto del tutto congela"],
	["zero", "Frittata Surgelata", "veleno", "gelo", "Il bersaglio si congela"],
	["poltergeist", "Minestra Fantasma", "spettro", "cercatore", "Attraversa muri e nemici"],
	["yoyo", "Banana Yo-yo", "boomerang", "elastico", "Il boomerang torna 3 volte"],
	["pogo", "Salto del Fagiolo Matto", "molle", "salto_bomba", "Atterrare su un nemico lo fa esplodere"],
	["quantica", "Affettato Quantico", "teletrasporto", "scatto_lama", "Il teletrasporto taglia: 60 danni"],
	["testa_spiedo", "Oliva allo Spiedo", "cecchino", "testa", "Il colpo in testa del cecchino elimina subito"],
	["tempesta", "Temporale al Limone", "fulmine", "gomma", "Fulmini a ogni rimbalzo, danno doppio"],
	["oltre", "Spiedino Passamuro", "cecchino", "spettro", "Cecchino che vede e passa i muri"],
	["razzo", "Razzo di Fagioli", "jetpack", "salto_bomba", "Il jetpack lascia esplosioni"],
	["fortezza", "Castello di Panettone", "cuore", "corazza", "La crosta si riforma ogni 6 s"],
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
	if cb.has("testa_spiedo"):
		s.head += 8.0
	if cb.has("oltre"):
		s.dmg /= 0.8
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
	# rendimenti decrescenti per le carte che sommate rompono il gioco
	s.fire_cd = maxf(s.fire_cd, 0.07)
	s.bullet_v = clampf(s.bullet_v, 300.0, 2800.0)
	s.run = clampf(s.run, 180.0, 520.0)
	s.jump_v = clampf(s.jump_v, 560.0, 1000.0)
	s.lifesteal = minf(s.lifesteal, 0.6)
	s.crust = minf(s.crust, 3.0)
	s.calm = minf(s.calm, 3.0)
	s.grow = minf(s.grow, 3.0)
	s.back = minf(s.back, 3.0)
	s.explode = minf(s.explode, 170.0)
	s.homing = minf(s.homing, 6.0)
	s.parry_cd = maxf(s.parry_cd, 1.2)
	s.dash_cd = maxf(s.dash_cd, 0.6)
	s.chain = minf(s.chain, 40.0)
	s.poison = minf(s.poison, 70.0)
	return s

# Famiglie di carte che si concatenano: un EFFETTO (cosa fa il colpo) + un MOLTIPLICATORE (dove/quante volte succede).
const PAYLOAD := {"esplosivo": "esplode", "fulmine": "fulmina chi è vicino", "veleno": "avvelena", "gelo": "rallenta",
	"buco_nero": "apre un vortice", "scia_fuoco": "incendia il terreno",
	"frammenti": "si spacca in frammenti"}
# [carta, frase con %s = effetto]
const CARRIER := {
	"gomma": "%s a ogni rimbalzo", "elastico": "%s a ogni rimbalzo",
	"pallettoni": "ogni pallino %s",
	"mitragliatrice": "ogni proiettile %s", "schegge": "anche ogni scheggia %s", "frammenti": "anche ogni frammento %s",
	"corona": "ogni colpo della corona %s", "spine": "ogni colpo delle spine %s",
	"specchio": "ogni colpo che rimandi %s",
	"mine": "la mina %s", "granate": "la granata %s", "salto_bomba": "il salto bomba %s",
	"supernova": "la supernova %s", "doppia_fetta": "anche il colpo all'indietro %s", "lievito": "il colpo cresciuto %s",
}
# le esplosioni delle carte non "esplodono" di nuovo
const EXPLODERS := ["mine", "granate", "salto_bomba", "supernova"]

# Carte che presa due volte non darebbero niente di più (o peggiorerebbero l'arma).
const NO_STACK := ["laser", "spettro", "mira_fissa", "fantasma", "volanti", "espresso"]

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
## Le 5 carte da scegliere.
##  - almeno 3 famiglie diverse (niente offerte tutte uguali);
##  - le doppie escono, ma meno (una su quattro passa): sommarle resta una scelta, non un obbligo;
##  - rimonta: chi è indietro di 2 round o più trova sempre una carta che gli completa una combo segreta
##    (se ne ha una a portata), così ha una scelta forte senza ricevere danni o vita gratis.
static func offer(rng: RandomNumberGenerator, owned: Array, n := 5, comeback := 0.0, behind := 0) -> Array:
	var out := []
	if behind >= 2:
		var close := []
		for c in COMBOS:
			var a: bool = owned.has(c[2]); var b: bool = owned.has(c[3])
			if a != b:
				close.append(c[3] if a else c[2])
		if not close.is_empty():
			out.append(close[rng.randi() % close.size()])
	var guard := 0
	while out.size() < n and guard < 800:
		guard += 1
		var id: String = LIST[rng.randi() % LIST.size()][0]
		if out.has(id):
			continue
		if owned.has(id) and (id in NO_STACK or rng.randf() < 0.25):
			continue
		# varietà: la quarta e la quinta carta devono portare una famiglia che manca, se ne mancano
		if out.size() >= n - 2 and guard < 600:
			var fams := {}
			for o in out: fams[by_id(o)[2]] = true
			if fams.size() < 3 and fams.has(by_id(id)[2]):
				continue
		out.append(id)
	# la carta di rimonta non sta sempre nello stesso posto
	if behind >= 2 and out.size() > 1:
		var j := rng.randi() % out.size()
		var t0 = out[0]; out[0] = out[j]; out[j] = t0
	return out
