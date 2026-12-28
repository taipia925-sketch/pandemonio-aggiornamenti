extends Control
## Interfaccia disegnata: titolo, menu, scelta personaggi, impostazioni, scelta delle carte, punteggi,
## fine del mondo, riepilogo della partita, pausa, configurazione comandi.

const PlayerS := preload("res://scripts/player.gd")
const Cards := preload("res://scripts/cards.gd")
const Art := preload("res://scripts/cardart.gd")
const Maps := preload("res://scripts/maps.gd")
const Robot := preload("res://scripts/robot.gd")
var main: Node
var flash_a := 0.0
var t := 0.0

const LABELS := {"jump": "Salto", "shoot": "Spara", "parry": "Parata", "dash": "Scatto", "reload": "Ricarica", "start": "Pausa"}

func screen_flash(a: float) -> void:
	flash_a = maxf(flash_a, a)

var trans := 0.0              # dissolvenza tra le schermate
var last_state := ""
const TRANS_FROM := {"title": 1, "menu": 1, "options": 1, "lobby": 1, "match_end": 1, "cards": 1, "round_end": 1}

func _process(d: float) -> void:
	t += d
	flash_a = maxf(0.0, flash_a - d * 2.5)
	if main and main.state != last_state:
		# niente dissolvenza per pausa, scollegamento e configurazione: lì serve vedere subito
		if TRANS_FROM.has(last_state) and not main.state in ["pause", "lost", "wizard", "setup"]:
			trans = 1.0
		last_state = main.state
	trans = maxf(0.0, trans - d * 4.0)
	queue_redraw()

# ------------------------------------------------------------------ testo

func txt(s: String, p: Vector2, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_CENTER, title := false, outline := 0) -> float:
	var f: Font = G.font_title if title else G.font_ui
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := p.x
	if align == HORIZONTAL_ALIGNMENT_CENTER: x -= w / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT: x -= w
	if outline > 0:
		draw_string_outline(f, Vector2(x, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0.16, 0.07, 0.04, c.a))
	draw_string(f, Vector2(x, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
	return w

func panel(r: Rect2, c := Color(0.2, 0.1, 0.07, 0.88), border := Color(1, 1, 1, 0.08), rad := 14) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(rad)
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.anti_aliasing = true
	draw_style_box(sb, r)

# ------------------------------------------------------------------ icone dei tasti

## Disegna l'icona del tasto per l'azione nello stile del dispositivo; restituisce la larghezza.
func glyph(p: Vector2, act: String, st: String, sz := 30.0) -> float:
	var face := {
		"xbox": {"jump": ["A", Color(0.36, 0.78, 0.3)], "dash": ["B", Color(0.9, 0.25, 0.25)], "reload": ["Y", Color(0.95, 0.8, 0.2)], "chr": ["X", Color(0.25, 0.5, 0.95)], "alt": ["Y", Color(0.95, 0.8, 0.2)], "ok": ["A", Color(0.36, 0.78, 0.3)], "back": ["B", Color(0.9, 0.25, 0.25)]},
		"nin": {"jump": ["B", Color(0.85, 0.85, 0.85)], "dash": ["A", Color(0.85, 0.85, 0.85)], "reload": ["X", Color(0.85, 0.85, 0.85)], "chr": ["Y", Color(0.85, 0.85, 0.85)], "alt": ["X", Color(0.85, 0.85, 0.85)], "ok": ["B", Color(0.85, 0.85, 0.85)], "back": ["A", Color(0.85, 0.85, 0.85)]},
	}
	var shoulder := {
		"xbox": {"shoot": "RT", "parry": "LT", "start": "MENU"},
		"ps": {"shoot": "R2", "parry": "L2", "start": "OPTIONS"},
		"nin": {"shoot": "ZR", "parry": "ZL", "start": "+"},
	}
	var kb := {"jump": "Spazio", "shoot": "Clic sx", "parry": "Clic dx", "dash": "Shift", "reload": "R", "chr": "R", "start": "Esc", "ok": "Invio", "back": "Esc", "alt": "Tab", "enter": "Invio"}
	if st == "phone":
		shoulder["phone"] = {"shoot": "R", "parry": "L", "start": "START"}
		if act in ["jump", "dash", "reload", "alt", "ok", "back", "chr"]:
			st = "xbox"
	var r := sz * 0.5
	var c := p + Vector2(r, -r * 0.65)
	if st == "ps" and act in ["jump", "dash", "reload", "alt", "ok", "back", "chr"]:
		draw_circle(c, r, Color(0.1, 0.1, 0.13))
		draw_arc(c, r, 0, TAU, 24, Color(1, 1, 1, 0.25), 1.5, true)
		var k := r * 0.42
		match act:
			"jump", "ok":
				var cc := Color(0.5, 0.7, 1.0)
				draw_line(c + Vector2(-k, -k), c + Vector2(k, k), cc, 2.5, true)
				draw_line(c + Vector2(-k, k), c + Vector2(k, -k), cc, 2.5, true)
			"dash", "back":
				draw_arc(c, k, 0, TAU, 20, Color(1, 0.4, 0.45), 2.5, true)
			"chr":
				draw_rect(Rect2(c - Vector2(k, k), Vector2(k, k) * 2), Color(1, 0.55, 0.85), false, 2.5)
			"alt", "reload":
				draw_polyline(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, k * 0.8), c + Vector2(-k, k * 0.8), c + Vector2(0, -k)]), Color(0.4, 0.95, 0.75), 2.5, true)
		return sz
	if face.has(st) and face[st].has(act):
		var fc: Array = face[st][act]
		draw_circle(c, r, Color(0.1, 0.1, 0.13))
		draw_arc(c, r, 0, TAU, 24, Color(fc[1].r, fc[1].g, fc[1].b, 0.8), 2.0, true)
		txt(fc[0], c + Vector2(0, r * 0.38), int(sz * 0.6), fc[1])
		return sz
	var label := ""
	if st == "kb":
		label = kb.get(act, act)
	elif shoulder.has(st) and shoulder[st].has(act):
		label = shoulder[st][act]
	else:
		label = LABELS.get(act, act).to_upper()
		if st == "gen":
			label = "[" + label + "]"
		elif shoulder.get(st, {}).is_empty():
			pass
	var fs := int(sz * 0.5)
	var w: float = G.font_ui.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + sz * 0.6
	panel(Rect2(p + Vector2(0, -sz * 1.15), Vector2(w, sz)), Color(0.1, 0.1, 0.13), Color(1, 1, 1, 0.3), int(sz * 0.25))
	txt(label, p + Vector2(w / 2, -sz * 0.47), fs, Color(1, 1, 1, 0.95))
	return w

func hint_row(p: Vector2, dev: int, acts: Array, sz := 28.0, a := 1.0) -> void:
	var st := Pads.style(dev)
	var x := p.x
	for act in acts:
		x += glyph(Vector2(x, p.y), act, st, sz) + 8.0
		x += txt(LABELS.get(act, act), Vector2(x, p.y - sz * 0.32), int(sz * 0.62), Color(1, 1, 1, 0.85 * a), HORIZONTAL_ALIGNMENT_LEFT) + 26.0

func hint_width(dev: int, acts: Array, sz := 28.0) -> float:
	# stima per centrare la riga
	return acts.size() * (sz * 2.6 + 70.0)


func _title(p: Vector2, size: int) -> void:
	var lg: Texture2D = Tex.t("logo")
	var w := size * 6.6
	var h := w * lg.get_height() / lg.get_width()
	var bob := sin(t * 2.0) * 4.0
	var c := Vector2(p.x, p.y - size * 0.32 + bob)
	draw_texture_rect(lg, Rect2(c - Vector2(w, h) / 2, Vector2(w, h)), false)

func _char_preview(c: Vector2, shape: String, col: Color, sc: float) -> void:
	var bob := sin(t * 3.0) * 3.0
	var glow := col; glow.a = 0.18
	draw_circle(c + Vector2(0, 10) * sc, 46.0 * sc, glow)
	Robot.draw(self, c + Vector2(0, bob), sc * 1.25, {"shape": shape, "col": col, "facing": 1.0, "t": t,
		"blink": fmod(t, 3.2) < 0.12, "aim": Vector2(1, -0.15).normalized(), "on_floor": true, "mood": "happy" if fmod(t, 6.0) < 1.0 else ""})

func _wizard(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.14, 0.06, 0.04, 0.82))
	var w: Dictionary = main.wiz
	if w.is_empty():
		return
	var steps: Array = main.WIZ_STEPS
	var k: int = mini(w.step, steps.size() - 1)
	txt("CONFIGURA IL JOYSTICK", Vector2(S.x / 2, 220), 56, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, true)
	txt(Pads.dev_name(w.dev), Vector2(S.x / 2, 275), 26, Color(1, 1, 1, 0.6))
	if w.get("summary", false):
		_wizard_summary(S, w)
		return
	var r := Rect2(Vector2(S.x / 2 - 520, 340), Vector2(1040, 260))
	panel(r)
	txt("%d / %d" % [k + 1, steps.size()], Vector2(S.x / 2, r.position.y + 60), 30, Color(1, 0.27, 0.66), HORIZONTAL_ALIGNMENT_CENTER, true)
	var a := 0.8 + 0.2 * sin(t * 6.0)
	txt(steps[k][2], Vector2(S.x / 2, r.position.y + 140), 40, Color(1, 1, 1, a))
	var cb: Array = w.get("cur_binds", [])
	if steps[k][0] == "btn" and not cb.is_empty():
		# tasti già scelti per questa azione, e il tempo per aggiungerne un altro
		var names := cb.map(func(b): return bind_name(b))
		txt("Scelti: " + "  +  ".join(names), Vector2(S.x / 2, r.position.y + 192), 30, Color(0.5, 1.0, 0.6), HORIZONTAL_ALIGNMENT_CENTER, true, 4)
		var left: float = (int(w.more_until) - int(main.wiz_ms)) / 1000.0
		var msg := "Un ALTRO tasto lo aggiunge · ripremine uno scelto per andare avanti"
		if int(w.more_until) > 0 and not w.need_release:
			msg += "  (da solo fra %.1f s)" % maxf(0.0, left)
			var kk := clampf(left * 1000.0 / float(main.WIZ_MORE_MS), 0.0, 1.0)
			draw_rect(Rect2(Vector2(r.position.x + 120, r.end.y - 22), Vector2((r.size.x - 240) * kk, 6)), Color(0.5, 1.0, 0.6, 0.8))
		txt(msg, Vector2(S.x / 2, r.position.y + 232), 21, Color(1, 1, 1, 0.6))
	elif w.need_release:
		txt("rilascia tutto…", Vector2(S.x / 2, r.position.y + 200), 24, Color(1, 1, 1, 0.5))
	elif steps[k][0] == "stick":
		txt("Niente levetta? Premi un tasto qualsiasi per saltare questo passo", Vector2(S.x / 2, r.position.y + 200), 22, Color(1, 1, 1, 0.5))
	else:
		txt("Tasto che non va? Muovi la levetta sinistra per saltare questo passo", Vector2(S.x / 2, r.position.y + 200), 22, Color(1, 1, 1, 0.5))
	var pw := 1040.0 / steps.size()
	for i in steps.size():
		var c := Color(1, 0.27, 0.66) if i < w.step else Color(1, 1, 1, 0.15)
		draw_rect(Rect2(Vector2(r.position.x + i * pw + 3, r.end.y + 24), Vector2(pw - 6, 8)), c)
	if str(w.get("warn", "")) != "" and main.wiz_ms < int(w.get("warn_until", 0)):
		txt(w.warn, Vector2(S.x / 2, r.position.y - 20), 28, Color(1, 0.45, 0.35), HORIZONTAL_ALIGNMENT_CENTER, true, 4)
	txt("Esc annulla · Tab salta il passo", Vector2(S.x / 2, r.end.y + 90), 22, Color(1, 1, 1, 0.45))
	# diagnosi: cosa sta leggendo il gioco dal joystick in questo momento
	var diag := "tasti premuti: " + (", ".join((w.get("btns", []) as Array).map(func(b): return str(b))) if not (w.get("btns", []) as Array).is_empty() else "nessuno")
	var cur: Array = w.get("cur", [])
	var parts := []
	for i in cur.size():
		if absf(float(cur[i])) > 0.02 or (w.rest as Array).size() > i and absf(float(w.rest[i])) > 0.02:
			parts.append("%d:%+.2f" % [i, float(cur[i])])
	diag += "   ·   assi: " + (" ".join(parts) if not parts.is_empty() else "tutti a zero")
	txt(diag, Vector2(S.x / 2, r.end.y + 135), 20, Color(0.6, 0.85, 1.0, 0.7))

## Nome leggibile di un'assegnazione grezza (numero del tasto o asse col verso).
func bind_name(b: Array) -> String:
	if b[0] == "b":
		return "tasto %d" % int(b[1])
	return "asse %d%s" % [int(b[1]), "+" if float(b[2]) > 0.0 else "−"]

func _wizard_summary(S: Vector2, w: Dictionary) -> void:
	var r := Rect2(Vector2(S.x / 2 - 560, 320), Vector2(1120, 470))
	panel(r)
	txt("RIEPILOGO", Vector2(S.x / 2, r.position.y + 56), 38, Color(1, 0.27, 0.66), HORIZONTAL_ALIGNMENT_CENTER, true)
	var y := r.position.y + 110
	for a in ["jump", "shoot", "parry", "dash", "start"]:
		var bs: Array = w.map.get(a, [])
		txt(str(LABELS.get(a, a)), Vector2(r.position.x + 300, y), 30, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, true, 4)
		var v := "  +  ".join(bs.map(func(b): return bind_name(b))) if not bs.is_empty() else "— nessuno —"
		txt(v, Vector2(r.position.x + 340, y), 30, Color(0.5, 1.0, 0.6) if not bs.is_empty() else Color(1, 0.5, 0.4), HORIZONTAL_ALIGNMENT_LEFT)
		y += 50
	txt("Premi SALTO per salvare  ·  SCATTO o PARATA per rifare tutto  ·  Esc annulla", Vector2(S.x / 2, r.end.y + 50), 26, Color(1, 1, 1, 0.75))

func _lost(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.14, 0.06, 0.04, 0.7))
	var p = main.lost_player
	if p == null:
		return
	if Pads.is_virtual(p.dev):
		txt("TELEFONO DI %s SCOLLEGATO" % main.pname_of(p).to_upper(), Vector2(S.x / 2, S.y / 2 - 30), 52, p.col, HORIZONTAL_ALIGNMENT_CENTER, true, 10)
		var dots := ".".repeat(1 + int(t * 2.0) % 3)
		txt("Si sta ricollegando" + dots + "  Se non succede, riapri la pagina sul telefono", Vector2(S.x / 2, S.y / 2 + 40), 28, Color(1, 1, 1, 0.85))
		txt("Oppure premi un tasto su un altro joystick o telefono per continuare con quello", Vector2(S.x / 2, S.y / 2 + 82), 24, Color(1, 1, 1, 0.6))
		return
	txt("JOYSTICK DI P%d SCOLLEGATO" % (p.idx + 1), Vector2(S.x / 2, S.y / 2 - 30), 52, p.col, HORIZONTAL_ALIGNMENT_CENTER, true, 10)
	txt("Ricollegalo, oppure premi un tasto su un altro joystick per continuare con quello", Vector2(S.x / 2, S.y / 2 + 40), 28, Color(1, 1, 1, 0.85))
	txt("(o Spazio / Invio sulla tastiera)", Vector2(S.x / 2, S.y / 2 + 82), 24, Color(1, 1, 1, 0.6))

# ------------------------------------------------------------------ disegno

var hit_rects: Array = []     # voci dell'ultimo elenco disegnato: servono al mouse

func _draw() -> void:
	var S := size
	hit_rects = []
	match main.state:
		"title": _title_screen(S)
		"menu": _menu(S)
		"options": _options(S)
		"lobby": _lobby(S)
		"setup": _lobby(S, true); _setup(S)
		"cards": _cards(S)
		"countdown", "play", "round_end": _play(S)
		"pause": _play(S); _pause(S)
		"wizard": _wizard(S)
		"lost": _play(S); _lost(S)
		"match_end": _match_end(S)
	if main.state == "round_end" and not main.point_fx.is_empty():
		_point_screen(S)
	_banners(S)
	if trans > 0.0:
		draw_rect(Rect2(Vector2.ZERO, S), Color(0.14, 0.06, 0.04, trans * trans * 0.85))
	var y := 60.0
	for to in main.toasts:
		var a := clampf(to.life * 2.0, 0.0, 1.0)
		var w: float = G.font_ui.get_string_size(to.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 40
		panel(Rect2(Vector2(S.x - w - 30, y), Vector2(w, 46)), Color(0.2, 0.1, 0.07, 0.9 * a))
		txt(to.t, Vector2(S.x - 30 - w / 2, y + 31), 24, Color(1, 1, 1, a))
		y += 56.0
	if flash_a > 0.0 and G.flash_on():
		draw_rect(Rect2(Vector2.ZERO, S), Color(1, 1, 1, flash_a * 0.6))
	if main.state in ["title", "menu", "options", "lobby"]:
		txt("v%s" % G.VERSION, Vector2(S.x - 24, S.y - 20), 18, Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_RIGHT)
		if not OS.has_feature("android"):
			txt("F11 schermo intero", Vector2(24, S.y - 20), 18, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_LEFT)
		if Phones.enabled and main.state in ["title", "menu"]:
			phone_panel(Rect2(Vector2(S.x - 560, S.y - 280), Vector2(530, 230)), false)
		if Upd.status != "":
			update_bar(S)

## Avviso di aggiornamento in basso; mentre scarica, una barra con percentuale, MB e tempo che manca.
func update_bar(S: Vector2) -> void:
	var pr: Vector2 = Upd.progress()
	var dl: bool = Upd.downloading
	var w2: float = maxf(G.font_ui.get_string_size(Upd.status, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 50, 620.0 if dl else 0.0)
	var h2 := 96.0 if dl else 54.0
	var top := S.y - 110.0
	panel(Rect2(Vector2(S.x / 2 - w2 / 2, top), Vector2(w2, h2)), Color(0.2, 0.1, 0.07, 0.92), Color(0.4, 1.0, 0.5, 0.7))
	txt(Upd.status, Vector2(S.x / 2, top + 36), 26, Color(0.6, 1.0, 0.7))
	if not dl:
		return
	var bar := Rect2(Vector2(S.x / 2 - w2 / 2 + 24, top + 50), Vector2(w2 - 48, 16))
	draw_rect(bar.grow(2), Color(0, 0, 0, 0.8))
	draw_rect(bar, Color(0.12, 0.2, 0.14))
	var info := "in attesa del server…"
	if pr.y > 0.0:
		var k := clampf(pr.x / pr.y, 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), Color(0.4, 1.0, 0.5))
		info = "%d%%  ·  %.1f / %.1f MB" % [int(k * 100.0), pr.x / 1048576.0, pr.y / 1048576.0]
		var e: float = Upd.eta()
		if e >= 0.0:
			info += "  ·  mancano circa %s" % (("%d s" % int(ceil(e))) if e < 90.0 else ("%d min" % int(ceil(e / 60.0))))
	elif pr.x > 0.0:
		# il server non dice il totale: barra che scorre e MB scaricati
		var t := fmod(Time.get_ticks_msec() / 1000.0 * 0.6, 1.0)
		draw_rect(Rect2(bar.position + Vector2(bar.size.x * t * 0.75, 0), Vector2(bar.size.x * 0.25, bar.size.y)), Color(0.4, 1.0, 0.5))
		info = "%.1f MB scaricati" % (pr.x / 1048576.0)
	txt(info, Vector2(S.x / 2, top + 88), 18, Color(0.85, 1.0, 0.9, 0.9))

func _banners(S: Vector2) -> void:
	var y := S.y * 0.36
	for b in main.banners:
		var k: float = b.life / b.max
		var age: float = b.max - b.life
		var pop := 1.0 + maxf(0.0, 0.25 - age) * 2.0
		var a := clampf(b.life * 3.0, 0.0, 1.0)
		var c: Color = b.c
		c.a = a
		var fs := int(84 * pop)
		var w: float = G.font_title.get_string_size(b.t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w > S.x - 120:
			fs = int(fs * (S.x - 120) / w)
		if b.get("combo", false):
			# combo scoperta: raggi dorati che girano e stelline che volano via
			var cc := Vector2(S.x / 2, y - fs * 0.3)
			var nr := 18
			for r in nr:
				var ang := age * 0.6 + r * TAU / nr
				var l1 := 900.0 * minf(1.0, age * 3.0)
				draw_colored_polygon(PackedVector2Array([cc, cc + Vector2.from_angle(ang - 0.06) * l1, cc + Vector2.from_angle(ang + 0.06) * l1]), Color(1, 0.85, 0.3, (0.16 if b.get("first", false) else 0.09) * a))
			for st in 14:
				var sa := st * 2.4
				var sd := 120.0 + age * (260.0 + st * 25.0)
				var sp := cc + Vector2.from_angle(sa) * Vector2(sd * 1.6, sd * 0.55)
				_star_at(sp, 9.0 + (st % 3) * 4.0, Color(1, 0.95, 0.55, a * clampf(1.6 - age * 0.6, 0.0, 1.0)))
		draw_rect(Rect2(Vector2(0, y - fs * 0.95), Vector2(S.x, fs * 1.25 + (44 if b.sub != "" else 0))), Color(0.14, 0.06, 0.04, 0.45 * a))
		txt(b.t, Vector2(S.x / 2, y), fs, c, HORIZONTAL_ALIGNMENT_CENTER, true, 12)
		if b.sub != "":
			txt(b.sub, Vector2(S.x / 2, y + 48), 30, Color(1, 1, 1, 0.9 * a), HORIZONTAL_ALIGNMENT_CENTER, false, 6)
		y += fs * 1.3 + 60
		var _u := k

func _star_at(c: Vector2, r: float, col: Color) -> void:
	var pp := PackedVector2Array()
	for i in 10:
		pp.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pp, col)

# ------------------------------------------------------------------ titolo e menu

func _title_screen(S: Vector2) -> void:
	_vignette(S, 0.45)
	_title(Vector2(S.x / 2, S.y * 0.36), 180)
	txt("cibo armato, carte e colpi in cinque mondi", Vector2(S.x / 2, S.y * 0.36 + 145), 34, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, false, 6)
	# la squadra degli 8 in fila, che saltella
	_parade(Vector2(S.x / 2, S.y * 0.69), 150.0, 1.35)
	var a := 0.6 + 0.4 * sin(t * 4.0)
	var pr := Rect2(Vector2(S.x / 2 - 330, S.y * 0.80 - 46), Vector2(660, 112))
	panel(pr, Color(0.2, 0.1, 0.07, 0.82), Color(1, 0.8, 0.3, 0.35 + 0.3 * a), 18)
	txt("PREMI UN TASTO", Vector2(S.x / 2, S.y * 0.80 + 8), 46, Color(1, 0.86, 0.4, a), HORIZONTAL_ALIGNMENT_CENTER, true, 10)
	txt(("qualsiasi joystick, telefono, oppure tastiera e mouse" if Phones.enabled else "qualsiasi joystick, oppure tastiera e mouse") if Pads.kb_player else "tocca lo schermo, oppure un tasto del joystick", Vector2(S.x / 2, S.y * 0.80 + 50), 24, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, false, 4)

## Bordo scuro e centro un po' velato: i menu restano leggibili sopra la partita dimostrativa.
func _vignette(S: Vector2, k: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.16, 0.07, 0.04, k))
	for i in 6:
		var m := 40.0 * i
		draw_rect(Rect2(Vector2(m, m), S - Vector2(m, m) * 2.0), Color(0, 0, 0, 0.06), false, 80.0)

## Scheda di un personaggio nel menu: piedistallo, nome e particolarità; entra con una dissolvenza.
func _showcase(r: Rect2, id: String, col: Color, age: float) -> void:
	var a := clampf(age * 3.0, 0.0, 1.0) * clampf((4.0 - age) * 3.0, 0.0, 1.0)
	panel(r, Color(0.2, 0.1, 0.07, 0.78 * a), Color(col.r, col.g, col.b, 0.6 * a), 18)
	var c := Vector2(r.get_center().x, r.position.y + 250)
	var glow := col; glow.a = 0.22 * a
	draw_circle(c + Vector2(0, -60), 110.0, glow)
	draw_set_transform(c + Vector2(0, 62), 0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 70.0, Color(0, 0, 0, 0.45 * a))
	draw_set_transform(Vector2.ZERO)
	var hop := absf(sin(t * 3.0)) * 10.0
	Robot.draw(self, c + Vector2(0, -hop), 2.6, {"shape": id, "col": col, "facing": 1.0, "t": t, "a": a,
		"aim": Vector2(1, -0.25).normalized(), "on_floor": true})
	txt(Robot.NAMES.get(id, id), Vector2(c.x, r.position.y + 360), 28, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, true, 6)
	txt(Robot.QUIRK.get(id, ""), Vector2(c.x, r.position.y + 394), 21, Color(col.r, col.g, col.b, a).lightened(0.3))

## Gli 8 personaggi in fila che saltellano a turno (titolo e menu).
func _parade(c: Vector2, gap: float, sc: float, ids: Array = []) -> void:
	if ids.is_empty():
		ids = main.SHAPES
	var n := ids.size()
	for i in n:
		var x := c.x + (i - (n - 1) * 0.5) * gap
		var ph := fmod(t * 1.6 + i * 0.37, 3.0)
		var hop := 0.0
		var sq := Vector2.ONE
		if ph < 0.45:
			var k := ph / 0.45
			hop = sin(k * PI) * 34.0
			sq = Vector2(0.9, 1.12) if k < 0.5 else Vector2(1.0, 1.0)
		elif ph < 0.6:
			sq = Vector2(1.15, 0.86)
		var p := Vector2(x, c.y - hop)
		draw_set_transform(Vector2(x, c.y + 32 * sc), 0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 26.0 * sc * (1.0 - hop / 90.0), Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO)
		var face := 1.0 if x < c.x else -1.0
		var aim := Vector2(face, -0.2).normalized()
		Robot.draw(self, p, sc, {"shape": ids[i], "col": main.COLORS[i % main.COLORS.size()], "facing": face, "t": t + i,
			"aim": aim, "on_floor": hop < 1.0, "sq": sq, "gun": false})

func _list(S: Vector2, top: float, items: Array, sel: int, w := 720.0, h := 62.0) -> void:
	for i in items.size():
		var y := top + i * h
		var on := i == sel
		var r := Rect2(Vector2(S.x / 2 - w / 2, y), Vector2(w, h - 10))
		hit_rects.append(r)
		var ty := y + (h - 10) / 2.0 + 10.0
		if on:
			# voce scelta: lava e oro come il logo, con una lieve pulsazione
			var pu := 0.5 + 0.5 * sin(t * 5.0)
			panel(r.grow(2.0 + pu * 2.0), Color(1, 0.45, 0.1, 0.10), Color(1, 0.6, 0.2, 0.25), 14)
			panel(r, Color(0.55, 0.16, 0.05, 0.82), Color(1, 0.78, 0.3, 0.95), 12)
			draw_rect(Rect2(r.position + Vector2(6, 4), Vector2(r.size.x - 12, r.size.y * 0.35)), Color(1, 0.85, 0.5, 0.10))
			var ax := r.position.x + 22 + sin(t * 8.0) * 4.0
			var my := y + (h - 10) / 2.0
			draw_colored_polygon(PackedVector2Array([Vector2(ax, my - 11), Vector2(ax + 15, my), Vector2(ax, my + 11)]), Color(1, 0.9, 0.55))
			draw_colored_polygon(PackedVector2Array([Vector2(r.end.x - ax + r.position.x, my - 11), Vector2(r.end.x - ax + r.position.x - 15, my), Vector2(r.end.x - ax + r.position.x, my + 11)]), Color(1, 0.9, 0.55))
		else:
			panel(r, Color(0.2, 0.1, 0.07, 0.78), Color(1, 0.75, 0.4, 0.14), 12)
		txt(items[i], Vector2(S.x / 2, ty), int(minf(30.0, h * 0.5)), Color(1, 0.97, 0.88) if on else Color(1, 1, 1, 0.7))

func _menu(S: Vector2) -> void:
	_vignette(S, 0.55)
	_title(Vector2(S.x / 2, 230), 130)
	# vetrina: due personaggi che cambiano ogni pochi secondi
	var k := int(t / 4.0)
	_showcase(Rect2(Vector2(S.x * 0.045, S.y * 0.33), Vector2(320, 420)), main.SHAPES[k % 8], main.COLORS[k % 6], fmod(t, 4.0))
	_showcase(Rect2(Vector2(S.x * 0.955 - 320, S.y * 0.33), Vector2(320, 420)), main.SHAPES[(k + 4) % 8], main.COLORS[(k + 3) % 6], fmod(t, 4.0))
	var labels := []
	for m in main.MENU: labels.append(m[1])
	_list(S, 380, labels, main.menu_i)
	var desc := {
		"duel": "Da 2 a 4 giocatori sullo stesso schermo, con o senza CPU",
		"cpu": "Tu contro uno, due o tre avversari del computer",
		"training": "Bersagli, tutte le carte da provare, nessuna fretta",
		"options": "Volumi, vibrazione, scosse, comandi",
		"quit": "Chiudi il gioco",
	}
	txt(desc[main.MENU[main.menu_i][0]], Vector2(S.x / 2, 380 + labels.size() * 62 + 40), 26, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, false, 4)
	_nav_hint(S, main.menu_dev)

func _nav_hint(S: Vector2, dev: int) -> void:
	var st := Pads.style(dev)
	var x := S.x / 2 - 220
	var y := S.y - 50
	x += glyph(Vector2(x, y), "ok", st, 30) + 10
	x += txt("Conferma", Vector2(x, y - 10), 24, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_LEFT) + 40
	x += glyph(Vector2(x, y), "back", st, 30) + 10
	txt("Indietro", Vector2(x, y - 10), 24, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_LEFT)

func _options(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.16, 0.07, 0.04, 0.6))
	txt("OPZIONI", Vector2(S.x / 2, 150), 72, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, true, 10)
	var labels := []
	for it in main.option_items(false): labels.append(it[1])
	_list(S, 210, labels, main.menu_i, 760, 60)
	txt("Sinistra / destra per cambiare i valori", Vector2(S.x / 2, 210 + labels.size() * 60 + 30), 22, Color(1, 1, 1, 0.55))
	_nav_hint(S, main.menu_dev)

# ------------------------------------------------------------------ scelta personaggi

func _lobby(S: Vector2, dim := false) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.16, 0.07, 0.04, 0.45))
	var mode_name := {"duel": "DUELLO LOCALE", "cpu": "CONTRO LA CPU", "training": "ALLENAMENTO"}
	txt(mode_name[main.mode], Vector2(S.x / 2, 110), 64, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, true, 10)
	var sub := "Scegli personaggio e colore, poi premi START"
	if main.mode == "duel":
		sub = "Ogni giocatore preme un tasto sul suo joystick per entrare (fino a 4)"
	txt(sub, Vector2(S.x / 2, 160), 26, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER, false, 4)
	var n_slots := 4 if main.mode != "cpu" else 1
	var cw := 420.0
	var gap := 26.0
	var total := n_slots * cw + (n_slots - 1) * gap
	var shown := 0
	for i in 4:
		if main.mode == "cpu" and i > 0 and main.slots[i] == null:
			continue
		if shown >= n_slots:
			break
		var x0 := S.x / 2 - total / 2 + shown * (cw + gap)
		shown += 1
		var r := Rect2(Vector2(x0, 200), Vector2(cw, 300))
		var sl = main.slots[i]
		if sl == null:
			panel(r, Color(0.2, 0.1, 0.07, 0.7), Color(1, 1, 1, 0.12 + 0.06 * sin(t * 4.0 + i)))
			txt("P%d" % (i + 1), Vector2(r.get_center().x, r.position.y + 80), 56, Color(1, 1, 1, 0.25), HORIZONTAL_ALIGNMENT_CENTER, true)
			txt("Premi un tasto", Vector2(r.get_center().x, r.position.y + 150), 30, Color(1, 1, 1, 0.9))
			if Pads.kb_player:
				txt("joystick, oppure Spazio", Vector2(r.get_center().x, r.position.y + 188), 22, Color(1, 1, 1, 0.55))
				txt("con tastiera e mouse", Vector2(r.get_center().x, r.position.y + 214), 22, Color(1, 1, 1, 0.55))
			else:
				txt("con un joystick", Vector2(r.get_center().x, r.position.y + 188), 22, Color(1, 1, 1, 0.55))
				txt("o un telefono col codice", Vector2(r.get_center().x, r.position.y + 214), 22, Color(1, 1, 1, 0.55))
			if Phones.enabled:
				txt("o collega un telefono", Vector2(r.get_center().x, r.position.y + 248), 22, Color(0.55, 0.85, 1.0, 0.8))
			continue
		var col: Color = main.COLORS[sl.color]
		panel(r, Color(0.2, 0.1, 0.07, 0.86), Color(col.r, col.g, col.b, 0.85))
		txt("P%d" % (i + 1), Vector2(r.position.x + 24, r.position.y + 58), 46, col, HORIZONTAL_ALIGNMENT_LEFT, true)
		var dn: String = Pads.dev_name(sl.dev)
		if dn.length() > 22: dn = dn.substr(0, 21) + "…"
		if Pads.is_virtual(sl.dev):
			# telefono: nome scelto, stato della connessione e "pronto"
			var ps: Dictionary = Phones.session_of_dev(sl.dev)
			var online: bool = ps.get("online", false)
			txt(dn, Vector2(r.position.x + 110, r.position.y + 56), 30, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_LEFT, true, 4)
			var dot := Color(0.35, 0.95, 0.45) if online else Color(1.0, 0.75, 0.2, 0.5 + 0.5 * sin(t * 8.0))
			draw_circle(Vector2(r.position.x + 32, r.position.y + 86), 7, dot)
			txt("telefono collegato" if online else "ricollegamento…", Vector2(r.position.x + 46, r.position.y + 93), 18, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_LEFT)
			if not dim:
				var rd: bool = ps.get("ready", false)
				var rr := Rect2(Vector2(r.position.x + 24, r.position.y + 106), Vector2(150, 30))
				panel(rr, Color(0.15, 0.55, 0.25, 0.9) if rd else Color(0.12, 0.11, 0.16, 0.9), Color(1, 1, 1, 0.25), 8)
				txt("PRONTO" if rd else "non pronto", rr.get_center() + Vector2(0, 7), 18, Color(1, 1, 1, 0.95 if rd else 0.6), HORIZONTAL_ALIGNMENT_CENTER, rd)
		else:
			txt(dn, Vector2(r.position.x + 24, r.position.y + 92), 19, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_LEFT)
		_char_preview(Vector2(r.end.x - 75, r.position.y + 95), main.SHAPES[sl.shape], col, 1.0)
		txt(main.SHAPE_NAMES[main.SHAPES[sl.shape]], Vector2(r.get_center().x, r.position.y + 172), 30, Color(1, 1, 1, 0.95))
		txt(Robot.QUIRK.get(main.SHAPES[sl.shape], ""), Vector2(r.get_center().x, r.position.y + 198), 19, Color(1, 1, 1, 0.6))
		# tutti gli 8 personaggi, quello scelto evidenziato
		var n: int = main.SHAPES.size()
		var pw8 := minf(42.0, (r.size.x - 40.0) / n)
		var cx0 := r.get_center().x - pw8 * n * 0.5
		for k in n:
			var cr := Rect2(Vector2(cx0 + k * pw8 + 2, r.position.y + 210), Vector2(pw8 - 4, pw8 + 4))
			var on: bool = k == sl.shape
			if on:
				draw_rect(cr.grow(2), Color(col.r, col.g, col.b, 0.9), false, 3.0)
			Robot.portrait(self, cr.get_center(), pw8 - 8, main.SHAPES[k], col, "", 1.0 if on else 0.4)
		var st := Pads.style(sl.dev)
		# suggerimenti tasti: misurati e centrati, così non escono mai dal riquadro
		var y0 := r.end.y - 22
		var hints := [["chr", "personaggio"], ["alt", "colore"], ["back", "tieni: esci"]]
		var tw := 0.0
		for hh in hints:
			tw += 32.0 + G.font_ui.get_string_size(hh[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 12.0
		var x := r.get_center().x - (tw - 12.0) / 2.0
		for hh in hints:
			x += glyph(Vector2(x, y0 + 6), hh[0], st, 24) + 6
			x += txt(hh[1], Vector2(x, y0 - 2), 18, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_LEFT) + 12
	if main.humans() > 0 and not dim:
		var a := 0.75 + 0.25 * sin(t * 5.0)
		var m := "Premi START (o Invio) per continuare"
		if main.mode == "training":
			m = "Premi START (o Invio) per entrare nel poligono"
		txt(m, Vector2(S.x / 2, 560), 32, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, true, 8)
		txt("Intanto prova i comandi qui sotto!" if not Phones.enabled else "Intanto prova i comandi qui sotto! Con i telefoni basta premere PRONTO", Vector2(S.x / 2, 600), 22, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, false, 4)
	if Phones.enabled and not dim and main.mode != "cpu":
		phone_panel(Rect2(Vector2(S.x - 560, S.y - 290), Vector2(530, 250)), true)

func _setup(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.14, 0.06, 0.04, 0.72))
	var items: Array = main.setup_items()
	var h := 120.0 + items.size() * 64.0 + 70
	var r := Rect2(Vector2(S.x / 2 - 460, S.y / 2 - h / 2), Vector2(920, h))
	panel(r)
	txt("LA PARTITA", Vector2(S.x / 2, r.position.y + 72), 52, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, true)
	var labels := []
	for it in items: labels.append(it[1])
	_list(S, r.position.y + 110, labels, main.setup_i, 800, 64)
	txt("Sinistra / destra: cambia · START: inizia · Indietro: personaggi", Vector2(S.x / 2, r.end.y - 26), 21, Color(1, 1, 1, 0.55))
	if main.conf.world >= 0:
		var W: Dictionary = Maps.WORLDS[main.conf.world]
		txt("Fine del mondo: " + W.end + " — " + W.end_desc, Vector2(S.x / 2, r.end.y + 40), 24, Color(1, 0.6, 0.5, 0.9), HORIZONTAL_ALIGNMENT_CENTER, false, 4)
		var ai: int = int(main.conf.get("arena", -1))
		if ai >= 0:
			txt(Maps.ARENE[main.conf.world][ai][1], Vector2(S.x / 2, r.end.y + 76), 22, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER, false, 4)

# ------------------------------------------------------------------ carte

## Disegna una carta come un'etichetta da cucina: fondo crema, testata del colore della famiglia,
## illustrazione a cartone, vantaggi in verde e difetti in rosso.
const CARD_INK := Color(0.2, 0.11, 0.08)
const CARD_CREAM := Color(1.0, 0.96, 0.86)
func card(r: Rect2, id: String, sel: bool, a := 1.0, small := false, owned: Array = []) -> void:
	var c: Array = Cards.by_id(id)
	if c.is_empty():
		return
	var kind: int = c[2]
	var kc: Color = Cards.KIND_COLORS[kind]
	var ink := Color(CARD_INK.r, CARD_INK.g, CARD_INK.b, a)
	if sel:
		for k in 3:
			panel(r.grow(8 + k * 8 + 3 * sin(t * 6.0)), Color(1.0, 0.85, 0.3, 0.1 * a), Color(0, 0, 0, 0), 34)
	# ombra, carta, testata
	panel(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.35 * a), Color(0, 0, 0, 0), 26)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(CARD_CREAM.r, CARD_CREAM.g, CARD_CREAM.b, a)
	sb.set_corner_radius_all(26)
	sb.border_color = ink
	sb.set_border_width_all(5)
	sb.anti_aliasing = true
	draw_style_box(sb, r)
	var head_h := 34.0 if not small else 0.0
	if not small:
		var hb := StyleBoxFlat.new()
		hb.bg_color = Color(kc.r, kc.g, kc.b, a)
		hb.corner_radius_top_left = 22; hb.corner_radius_top_right = 22
		hb.anti_aliasing = true
		draw_style_box(hb, Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, head_h)))
		txt(Cards.KIND_NAMES[kind], Vector2(r.get_center().x, r.position.y + 31), 20, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, true, 4)
	# illustrazione con cornice arrotondata
	var art: Texture2D = Tex.card(id)
	var aw := r.size.x * (0.8 if not small else 0.84)
	var ar := Rect2(Vector2(r.get_center().x - aw / 2, r.position.y + head_h + (14 if not small else 10)), Vector2(aw, aw))
	if art != null:
		draw_texture_rect(art, ar, false, Color(1, 1, 1, a))
	else:
		Art.draw_icon(self, c[3], ar.get_center(), aw * 0.3, kc)
	panel(ar.grow(2), Color(0, 0, 0, 0), ink, 16)
	var cut := StyleBoxFlat.new()       # angoli della cornice: coprono gli spigoli dell'immagine
	cut.bg_color = Color(0, 0, 0, 0)
	cut.set_corner_radius_all(22)
	cut.border_color = Color(CARD_CREAM.r, CARD_CREAM.g, CARD_CREAM.b, a)
	cut.set_border_width_all(6)
	cut.anti_aliasing = true
	draw_style_box(cut, ar.grow(6))
	panel(ar.grow(1), Color(0, 0, 0, 0), ink, 16)
	var fs := 20 if small else 30
	var name_y := ar.end.y + (24 if small else 40)
	var nm: String = c[1]
	var f: Font = G.font_title
	var maxw := r.size.x - 34
	var nw := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if nw > maxw:
		fs = int(fs * maxw / nw)
	txt(nm, Vector2(r.get_center().x, name_y), fs, ink, HORIZONTAL_ALIGNMENT_CENTER, true)
	if small:
		return
	draw_line(Vector2(r.position.x + 28, name_y + 14), Vector2(r.end.x - 28, name_y + 14), Color(kc.r, kc.g, kc.b, 0.8 * a), 3.0)
	var y := name_y + 44
	for ln in Cards.lines(c):
		var lfs := 22
		var lw := G.font_title.get_string_size(ln[0], HORIZONTAL_ALIGNMENT_LEFT, -1, lfs).x
		if lw > maxw:
			lfs = int(lfs * maxw / lw)
		txt(ln[0], Vector2(r.get_center().x, y), lfs, (Color(0.12, 0.55, 0.18, a) if ln[1] else Color(0.85, 0.2, 0.12, a)), HORIZONTAL_ALIGNMENT_CENTER, true)
		y += 28
	if c[5] != "":
		y += 4
		var body: String = c[5]
		# "Quando pari: ..." -> l'evento in evidenza, come un'etichetta
		if body.begins_with("Quando") and body.find(":") > 0:
			var head := body.substr(0, body.find(":")).to_upper()
			body = body.substr(body.find(":") + 1).strip_edges()
			body = body.substr(0, 1).to_upper() + body.substr(1)
			txt(head, Vector2(r.get_center().x, y), mini(19, int(19 * maxw / maxf(1.0, G.font_title.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x))), Color(0.85, 0.42, 0.05, a), HORIZONTAL_ALIGNMENT_CENTER, true)
			y += 25
		for part in _wrap(body, 21, maxw):
			txt(part, Vector2(r.get_center().x, y), 21, Color(0.35, 0.22, 0.15, a), HORIZONTAL_ALIGNMENT_CENTER)
			y += 26
	# combinazioni con le carte già prese
	var syn: Array = Cards.synergies(id, owned)
	if not syn.is_empty():
		var rows := []
		for sline in syn:
			rows.append_array(_wrap_t("✦ " + sline, 17, r.size.x - 24))
		var hh := rows.size() * 22.0 + 12.0
		var sr := Rect2(Vector2(r.position.x + 4, r.end.y + 8), Vector2(r.size.x - 8, hh))
		var pa := 0.75 + 0.25 * sin(t * 6.0)
		panel(sr, Color(1.0, 0.85, 0.3, 0.95 * a), Color(CARD_INK.r, CARD_INK.g, CARD_INK.b, pa * a), 12)
		var yy := sr.position.y + 23
		for row in rows:
			txt(row, Vector2(r.get_center().x, yy), 17, ink, HORIZONTAL_ALIGNMENT_CENTER, true)
			yy += 22

## Sfondo della scelta delle carte: l'arena dipinta (pietra, catene, bracieri), scura, con una vignetta
## così le carte risaltano.
func _tablecloth(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.06, 0.03, 0.03))
	var tx: Texture2D = Tex.bg(-1)
	if tx != null:
		var sc := maxf(S.x / tx.get_width(), S.y / tx.get_height()) * (1.04 + 0.02 * sin(t * 0.3))
		var sz := tx.get_size() * sc
		draw_texture_rect(tx, Rect2((S - sz) / 2.0, sz), false, Color(0.55, 0.5, 0.5))
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.05, 0.01, 0.01, 0.35))
	for k in 6:
		var m := 40.0 + k * 40.0
		draw_rect(Rect2(Vector2.ZERO, Vector2(S.x, m)), Color(0, 0, 0, 0.06))
		draw_rect(Rect2(Vector2(0, S.y - m), Vector2(S.x, m)), Color(0, 0, 0, 0.06))

func _wrap_t(s: String, fs: int, w: float) -> Array:
	var out := []
	var cur := ""
	for word in s.split(" "):
		var test := word if cur == "" else cur + " " + word
		if G.font_title.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w and cur != "":
			out.append(cur); cur = word
		else:
			cur = test
	if cur != "": out.append(cur)
	return out

func _wrap(s: String, fs: int, w: float) -> Array:
	var out := []
	var cur := ""
	for word in s.split(" "):
		var test := word if cur == "" else cur + " " + word
		if G.font_ui.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w and cur != "":
			out.append(cur); cur = word
		else:
			cur = test
	if cur != "": out.append(cur)
	return out

func _cards(S: Vector2) -> void:
	_tablecloth(S)
	var p = main.pick_p
	if p == null:
		return
	var who: String = main.pname_of(p)
	var head := "SCEGLI UN INGREDIENTE!"
	var wob := sin(t * 3.0) * 4.0
	txt(head, Vector2(S.x / 2, 112 + wob), 68, Color(1.0, 0.85, 0.25), HORIZONTAL_ALIGNMENT_CENTER, true, 14)
	var who_s := "TOCCA A " + who
	var ww: float = G.font_title.get_string_size(who_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var sub := "Tutti scelgono una carta prima di iniziare" if main.round_n == 0 else "Chi ha perso il round sceglie una carta"
	if main.training_pick: sub = "Allenamento: prova tutte le carte che vuoi"
	var sw: float = G.font_ui.get_string_size("  ·  " + sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var lx := S.x / 2 - (56 + ww + sw) / 2
	Robot.portrait(self, Vector2(lx + 22, 160), 44, p.shape, p.col, "angry")
	lx += 56
	lx += txt(who_s, Vector2(lx, 172), 28, p.col, HORIZONTAL_ALIGNMENT_LEFT, true, 6)
	txt("  ·  " + sub, Vector2(lx, 172), 24, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT, false, 4)
	var n: int = main.offer.size()
	var cw := 300.0
	var ch := 500.0
	var gap := 34.0
	var total := n * cw + (n - 1) * gap
	# il personaggio che sceglie, gigante, dietro le carte: entra dal basso e ondeggia piano
	var gin := clampf(main.pick_t / 0.4, 0.0, 1.0)
	var gy := S.y * 0.58 + (1.0 - (1.0 - pow(1.0 - gin, 3.0))) * 400.0 + sin(t * 1.6) * 8.0
	draw_circle(Vector2(S.x / 2, gy), 520.0, Color(p.col.r, p.col.g, p.col.b, 0.16 * gin))
	Robot.portrait(self, Vector2(S.x / 2, gy), 980.0, p.shape, p.col, "angry", 0.6 * gin)
	draw_set_transform(Vector2.ZERO)
	var mid := (n - 1) * 0.5
	for i in n:
		var appear := clampf((main.pick_t - i * 0.07) / 0.3, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - appear, 3.0)
		var sel: bool = i == main.pick_sel
		var x0 := S.x / 2 - total / 2 + i * (cw + gap)
		var y0 := 232.0 + (1.0 - e) * 300.0 - (22.0 if sel else 0.0)
		var a := e
		if main.pick_done >= 0.0:
			var k := clampf(main.pick_done / 0.5, 0.0, 1.0)
			if sel:
				y0 -= k * 40.0
			else:
				a *= 1.0 - k
				y0 += k * 120.0
		# ventaglio: le carte ai lati sono ruotate e un po' più in basso; quella scelta si raddrizza
		var off := i - mid
		var ang := 0.0 if sel else off * 0.06
		y0 += absf(off) * absf(off) * 14.0
		var r := Rect2(Vector2(-cw / 2, -ch / 2), Vector2(cw, ch))
		if sel and main.pick_done < 0.0:
			r = r.grow(6)
		draw_set_transform(Vector2(x0 + cw / 2, y0 + ch / 2), ang)
		card(r, main.offer[i], sel, a, false, p.cards)
		draw_set_transform(Vector2.ZERO)
	# carte già prese e combo vicine
	var owned: Array = p.cards
	if owned.size() > 0:
		txt("Le tue carte:", Vector2(S.x / 2 - 40 - owned.size() * 34, S.y - 120), 22, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
		for k in owned.size():
			var c: Array = Cards.by_id(owned[k])
			var cx := S.x / 2 - owned.size() * 34 + k * 68 + 34
			var rr := Rect2(Vector2(cx - 28, S.y - 160), Vector2(56, 56))
			var tx: Texture2D = Tex.card(owned[k])
			if tx != null:
				draw_texture_rect(tx, rr, false)
			else:
				draw_rect(rr, Cards.RARITY_COLORS[c[2]].darkened(0.45))
				Art.draw_icon(self, c[3], rr.get_center(), 20.0, Color(1, 0.97, 0.9))
			draw_rect(rr, Cards.RARITY_COLORS[c[2]], false, 3.0)
	# suggerimento combo: se la carta evidenziata completa una combo, una scintilla
	if main.pick_done < 0.0 and main.offer.size() > 0:
		var id: String = main.offer[main.pick_sel]
		for cb in Cards.COMBOS:
			if (owned.has(cb[2]) and cb[3] == id) or (owned.has(cb[3]) and cb[2] == id):
				var a2 := 0.7 + 0.3 * sin(t * 8.0)
				txt("✦ questa carta sblocca una COMBO SEGRETA ✦", Vector2(S.x / 2, 214), 26, Color(1, 0.85, 0.3, a2), HORIZONTAL_ALIGNMENT_CENTER, true, 6)
				break
	if p.ai == null:
		var st := Pads.style(p.dev)
		var x := S.x / 2 - 170
		txt("◀ ▶ scegli", Vector2(x, S.y - 40), 24, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
		x += 160
		x += glyph(Vector2(x, S.y - 32), "ok", st, 30) + 10
		txt("prendi", Vector2(x, S.y - 40), 24, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	else:
		txt("la CPU sta scegliendo…", Vector2(S.x / 2, S.y - 40), 24, Color(1, 1, 1, 0.6))

# ------------------------------------------------------------------ in partita

func _score_box(p: Node, r: Rect2, show_cards := true) -> void:
	# riquadro come nel riferimento: ritratto a sinistra, barra della vita, pallini dei round, carte
	panel(r, Color(0.2, 0.1, 0.07, 0.8), Color(p.col.r, p.col.g, p.col.b, 0.75), 10)
	var pr := Rect2(r.position + Vector2(8, 8), Vector2(r.size.y - 16, r.size.y - 16))
	panel(pr, Color(p.col.r * 0.25, p.col.g * 0.25, p.col.b * 0.25, 0.95), Color(p.col.r, p.col.g, p.col.b, 0.9), 8)
	var dead: bool = p.hp <= 0.0
	Robot.portrait(self, pr.get_center() + Vector2(0, 4), pr.size.x * 0.78, p.shape, p.col, "dead" if dead else ("hurt" if p.hurt_t > 0.0 else ""), 0.45 if dead else 1.0, fmod(t + p.idx, 3.3) < 0.12)
	var x0 := pr.end.x + 12
	var w := r.end.x - x0 - 12
	txt(main.pname_of(p), Vector2(x0, r.position.y + 30), 22, p.col, HORIZONTAL_ALIGNMENT_LEFT, true, 5)
	# vita
	var hb := Rect2(Vector2(x0, r.position.y + 40), Vector2(w, 12))
	draw_rect(hb.grow(2), Color(0, 0, 0, 0.8))
	var k := clampf(p.hp / maxf(1.0, p.max_hp), 0.0, 1.0)
	var hc := Color(0.35, 0.95, 0.4).lerp(Color(1.0, 0.3, 0.25), 1.0 - k)
	draw_rect(Rect2(hb.position, Vector2(w * k, hb.size.y)), hc)
	draw_rect(Rect2(hb.position, Vector2(w * k, 4)), Color(1, 1, 1, 0.3))
	# round vinti
	var need: int = main.conf.rounds
	if need > 9:
		txt("%d / %d" % [p.score, need], Vector2(r.end.x - 12, r.position.y + 30), 20, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_RIGHT)
		need = 0
	for j in need:
		var c := Vector2(r.end.x - 16 - (need - 1 - j) * 20, r.position.y + 22)
		var pts := PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8), c + Vector2(-8, 0)])
		if j < p.score:
			draw_colored_polygon(pts, p.col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)]), p.col.lightened(0.6))
		else:
			pts.append(pts[0])
			draw_polyline(pts, Color(p.col.r, p.col.g, p.col.b, 0.5), 2.0, true)
	# duelli vinti nel round in corso (al meglio di 3): pallini sul bordo basso del ritratto
	var dn: int = int(main.conf.get("duels", 1))
	if dn >= 2:
		for j in dn:
			var cd := Vector2(pr.get_center().x + (j - (dn - 1) * 0.5) * 20, pr.end.y - 2)
			draw_circle(cd, 8.0, Color(0, 0, 0, 0.85))
			if j < p.duel_w:
				draw_circle(cd, 6.0, p.col.lightened(0.5))
			else:
				draw_arc(cd, 5.0, 0, TAU, 14, Color(1, 1, 1, 0.45), 2.0, true)
	if not show_cards:
		return
	var x := x0
	var y := r.position.y + 58
	var grp := group_cards(p.cards)
	var n: int = grp.size()
	var cs := 38.0
	var max_n := int(w / (cs + 4))
	var shown := grp
	if n > max_n:
		max_n -= 1                       # spazio per il "+N"
		shown = grp.slice(n - max_n)     # le più recenti
	for g in shown:
		var c2: Array = Cards.by_id(g[0])
		var rr := Rect2(Vector2(x, y), Vector2(cs, cs))
		var tx: Texture2D = Tex.card(g[0])
		var rcol: Color = Cards.RARITY_COLORS[c2[2]]
		if tx != null:
			draw_texture_rect(tx, rr, false)
		else:
			draw_rect(rr, rcol.darkened(0.45))
			Art.draw_icon(self, c2[3], rr.get_center(), cs * 0.36, Color(1, 0.97, 0.9))
		draw_rect(rr, rcol, false, 3.0)
		if g[1] > 1:
			txt("x%d" % g[1], rr.end + Vector2(2, 0), 15, Color(1, 0.9, 0.4), HORIZONTAL_ALIGNMENT_RIGHT, true, 4)
		x += cs + 4
	if n > shown.size():
		txt("+%d" % (n - shown.size()), Vector2(r.end.x - 8, y + 22), 18, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)

## Schermata del punto: lo schermo si scurisce, al centro chi ha vinto (nel suo colore) e sotto i rombi di tutti;
## il rombo appena conquistato arriva grande e si incastra. Al meglio di 3 duelli: i duelli; a round vinto: i punti.
func _point_screen(S: Vector2) -> void:
	var pf: Dictionary = main.point_fx
	var age := (Time.get_ticks_msec() - int(pf.t0)) / 1000.0
	var w: Node = pf.w
	if w == null or not is_instance_valid(w):
		return
	var fade_in := clampf(age / 0.18, 0.0, 1.0)
	var rnd: bool = pf.round
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.02, 0.02, 0.04, 0.62 * fade_in))
	var cy := S.y * 0.40
	# fascia inclinata nel colore di chi vince: entra da sinistra e attraversa lo schermo
	var sl := clampf(age / 0.25, 0.0, 1.0)
	var bx := lerpf(-S.x, 0.0, 1.0 - pow(1.0 - sl, 3.0))
	var bh := 150.0
	var band := PackedVector2Array([Vector2(bx, cy - bh * 0.55 + 40), Vector2(bx + S.x + 80, cy - bh * 0.55 - 40),
		Vector2(bx + S.x + 80, cy + bh * 0.45 - 40), Vector2(bx, cy + bh * 0.45 + 40)])
	draw_colored_polygon(band, Color(w.col.r * 0.16 + 0.02, w.col.g * 0.16 + 0.02, w.col.b * 0.16 + 0.03, 0.92))
	var edge := PackedVector2Array([band[0], band[1]])
	draw_polyline(edge, Color(w.col.r, w.col.g, w.col.b, 0.9), 4.0, true)
	draw_polyline(PackedVector2Array([band[3], band[2]]), Color(w.col.r, w.col.g, w.col.b, 0.9), 4.0, true)
	# nome e cosa ha vinto
	var pop := 1.0 + maxf(0.0, 0.2 - age) * 1.5
	var title_s := int(84 * pop)
	txt(main.pname_of(w), Vector2(S.x / 2, cy), title_s, Color(w.col.r, w.col.g, w.col.b, fade_in), HORIZONTAL_ALIGNMENT_CENTER, true, 10)
	txt("VINCE IL ROUND" if rnd else "VINCE IL DUELLO", Vector2(S.x / 2, cy + 56), 34, Color(1, 1, 1, 0.85 * fade_in), HORIZONTAL_ALIGNMENT_CENTER, true, 6)
	# rombi: una riga per giocatore (chi ha vinto per primo e più grande)
	var ps: Array = main.players.duplicate()
	ps.erase(w)
	ps.push_front(w)
	var y := cy + 130.0
	for p in ps:
		var big: bool = p == w
		var need: int = int(main.conf.rounds) if rnd else int(main.conf.get("duels", 1))
		var have: int = int(p.score) if rnd else int(p.duel_w)
		if need > 9:
			txt("%s  %d / %d" % [main.pname_of(p), have, need], Vector2(S.x / 2, y + 14), 34 if big else 24, p.col, HORIZONTAL_ALIGNMENT_CENTER, true, 6)
			y += 58.0 if big else 42.0
			continue
		var r := 30.0 if big else 15.0
		var gap := r * 2.0 + (16.0 if big else 10.0)
		var x0 := S.x / 2 - (need - 1) * gap / 2.0
		for j in need:
			var c := Vector2(x0 + j * gap, y + r)
			var dia := func(rad: float) -> PackedVector2Array:
				return PackedVector2Array([c + Vector2(0, -rad), c + Vector2(rad, 0), c + Vector2(0, rad), c + Vector2(-rad, 0)])
			var fresh: bool = big and j == have - 1
			draw_colored_polygon(dia.call(r + 3.0), Color(0, 0, 0, 0.7 * fade_in))
			if j < have and not fresh:
				draw_colored_polygon(dia.call(r), Color(p.col.r, p.col.g, p.col.b, fade_in))
				draw_colored_polygon(dia.call(r * 0.45), Color(1, 1, 1, 0.35 * fade_in))
			else:
				var o: PackedVector2Array = dia.call(r)
				o.append(o[0])
				draw_polyline(o, Color(p.col.r, p.col.g, p.col.b, 0.5 * fade_in), 3.0 if big else 2.0, true)
			if fresh:
				# il rombo nuovo arriva da grande e si incastra, poi un lampo
				var k := clampf((age - 0.25) / 0.3, 0.0, 1.0)
				if age > 0.25:
					var e := 1.0 - pow(1.0 - k, 3.0)
					var rr := lerpf(r * 3.2, r, e)
					draw_colored_polygon(dia.call(rr), Color(p.col.r, p.col.g, p.col.b, minf(1.0, k * 2.0)))
					if k >= 1.0:
						draw_colored_polygon(dia.call(r * 0.45), Color(1, 1, 1, 0.35))
						var fl := clampf(1.0 - (age - 0.55) / 0.35, 0.0, 1.0)
						if fl > 0.0:
							var ring: PackedVector2Array = dia.call(r + (1.0 - fl) * 30.0)
							ring.append(ring[0])
							draw_polyline(ring, Color(1, 1, 1, fl), 4.0, true)
		y += r * 2.0 + (26.0 if big else 14.0)

## Riquadro compatto in partita: ritratto piccolo, nome, punti (rombi) e duelli, ultime carte come icone.
func _score_pill(p: Node, r: Rect2, right: bool) -> void:
	var c: Color = p.col
	panel(r, Color(0.05, 0.05, 0.07, 0.6), Color(c.r, c.g, c.b, 0.55), 12)
	var dead: bool = p.hp <= 0.0
	var pr := Rect2(Vector2(r.end.x - r.size.y + 4 if right else r.position.x + 4, r.position.y + 4), Vector2(r.size.y - 8, r.size.y - 8))
	draw_rect(pr, Color(c.r * 0.3, c.g * 0.3, c.b * 0.3, 0.9))
	Robot.portrait(self, pr.get_center() + Vector2(0, 3), pr.size.x * 0.8, p.shape, c, "dead" if dead else ("hurt" if p.hurt_t > 0.0 else ""), 0.4 if dead else 1.0, fmod(t + p.idx, 3.3) < 0.12)
	var inner_l := r.position.x + (12.0 if right else r.size.y + 6.0)
	var inner_r := r.end.x - (r.size.y + 6.0 if right else 12.0)
	var al := HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	txt(main.pname_of(p), Vector2(inner_r if right else inner_l, r.position.y + 21), 17, c, al, true, 4)
	# punti: rombi pieni nel colore del giocatore
	var need: int = main.conf.rounds
	if need > 8:
		txt("%d / %d" % [p.score, need], Vector2(inner_l if right else inner_r, r.position.y + 21), 17, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_LEFT if right else HORIZONTAL_ALIGNMENT_RIGHT)
		need = 0
	for j in need:
		var off := j * 16.0 + 6.0
		var cc := Vector2(inner_l + off, r.position.y + 15) if right else Vector2(inner_r - off, r.position.y + 15)
		var pts := PackedVector2Array([cc + Vector2(0, -6), cc + Vector2(6, 0), cc + Vector2(0, 6), cc + Vector2(-6, 0)])
		if j < p.score:
			draw_colored_polygon(pts, c)
		else:
			pts.append(pts[0])
			draw_polyline(pts, Color(c.r, c.g, c.b, 0.45), 1.5, true)
	# duelli vinti nel round in corso: pallini piccoli
	var dn: int = int(main.conf.get("duels", 1))
	var y2 := r.position.y + 37.0
	var x2 := inner_l if not right else inner_r
	var dir := 1.0 if not right else -1.0
	if dn >= 2:
		for j in dn:
			var cd := Vector2(x2 + dir * (5.0 + j * 13.0), y2)
			if j < p.duel_w:
				draw_circle(cd, 4.5, c.lightened(0.4))
			else:
				draw_arc(cd, 4.0, 0, TAU, 12, Color(1, 1, 1, 0.4), 1.5, true)
		x2 += dir * (dn * 13.0 + 10.0)
	# ultime carte prese, piccole
	var grp := group_cards(p.cards)
	var cs := 18.0
	var room := int((inner_r - inner_l - absf(x2 - (inner_l if not right else inner_r))) / (cs + 3.0))
	var shown := grp.slice(maxi(0, grp.size() - room))
	for g in shown:
		var rr := Rect2(Vector2(x2 if not right else x2 - cs, y2 - cs / 2), Vector2(cs, cs))
		var tx: Texture2D = Tex.card(g[0])
		if tx != null:
			draw_texture_rect(tx, rr, false)
		else:
			draw_rect(rr, Color(0.3, 0.3, 0.3))
		draw_rect(rr, Color(0, 0, 0, 0.7), false, 1.5)
		x2 += dir * (cs + 3.0)

## Le carte raggruppate: [[id, quante], ...] nell'ordine in cui sono state prese (l'ultima presa conta).
static func group_cards(ids: Array) -> Array:
	var order := []
	var cnt := {}
	for id in ids:
		if cnt.has(id):
			order.erase(id)
		cnt[id] = cnt.get(id, 0) + 1
		order.append(id)
	var out := []
	for id in order:
		out.append([id, cnt[id]])
	return out

func _play(S: Vector2) -> void:
	if main.mode == "training":
		panel(Rect2(Vector2(S.x / 2 - 260, 18), Vector2(520, 70)), Color(0.2, 0.1, 0.07, 0.8))
		txt("ALLENAMENTO · bersagli: %d" % main.targets_hit, Vector2(S.x / 2, 64), 30, Color(1, 0.85, 0.3), HORIZONTAL_ALIGNMENT_CENTER, true)
		txt("Pausa → Prendi una carta, per provarle tutte", Vector2(S.x / 2, 112), 22, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, false, 4)
		var y0 := 24.0
		for p in main.players:
			panel(Rect2(Vector2(16, y0), Vector2(470, 96)), Color(0.2, 0.1, 0.07, 0.72), Color(p.col.r, p.col.g, p.col.b, 0.35), 10)
			txt("P%d" % (p.idx + 1), Vector2(34, y0 + 58), 26, p.col, HORIZONTAL_ALIGNMENT_LEFT, true)
			hint_row(Vector2(88, y0 + 40), p.dev, ["jump", "shoot", "parry"], 25.0)
			hint_row(Vector2(88, y0 + 84), p.dev, ["dash", "start"] if p.S.dash > 0.0 else ["start"], 25.0)
			y0 += 106.0
		return
	var ps: Array = main.players
	var n := ps.size()
	# in partita l'interfaccia sta negli angoli e non copre l'arena: la vita è solo sopra i personaggi.
	# P1 e P3 a sinistra, P2 e P4 a destra (uno sotto l'altro), ognuno nel suo colore.
	var pw := 300.0
	var pill_h := 50.0
	for i in n:
		var p = ps[i]
		var right := i % 2 == 1
		var row := i / 2
		var x := S.x - 16.0 - pw if right else 16.0
		_score_pill(p, Rect2(Vector2(x, 12.0 + row * (pill_h + 8.0)), Vector2(pw, pill_h)), right)
	# centro: round e, se attiva, il tempo prima della fine del mondo
	var W: Node = main.world
	var duels_on: bool = int(main.conf.get("duels", 1)) >= 2
	var info := "ROUND %d" % maxi(1, main.round_n)
	if duels_on:
		info += " · duello %d" % main.duel_n
	var cw := 260.0
	var cr := Rect2(Vector2(S.x / 2 - cw / 2, 12), Vector2(cw, 40))
	panel(cr, Color(0.05, 0.05, 0.07, 0.55), Color(1, 1, 1, 0.08), 12)
	txt(info, Vector2(cr.get_center().x, cr.position.y + 27), 18, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, true)
	if main.end_enabled:
		var left_t: float = W.end_t - W.t
		if W.end_on:
			var a := 0.6 + 0.4 * sin(t * 10.0)
			txt("FINE DEL MONDO", Vector2(cr.get_center().x, cr.end.y + 26), 20, Color(1, 0.35, 0.3, a), HORIZONTAL_ALIGNMENT_CENTER, true, 5)
		elif left_t <= 10.0:
			txt("%d" % ceili(maxf(0.0, left_t)), Vector2(cr.get_center().x, cr.end.y + 34), 34, Color(1, 0.55, 0.3), HORIZONTAL_ALIGNMENT_CENTER, true, 6)
	# suggerimenti per i primi secondi del primo round
	if main.round_n <= 1 and main.play_time < 8.0 and main.state == "play":
		var a2 := clampf((8.0 - main.play_time) / 2.0, 0.0, 1.0)
		var y0 := S.y - 70.0
		var k := 0
		for p in ps:
			if p.ai != null:
				continue
			var x0 := 20.0 + k * 700.0
			panel(Rect2(Vector2(x0, y0 - 46), Vector2(680, 60)), Color(0.2, 0.1, 0.07, 0.7 * a2), Color(p.col.r, p.col.g, p.col.b, 0.35 * a2), 10)
			hint_row(Vector2(x0 + 16, y0), p.dev, ["jump", "shoot", "parry", "dash"] if p.S.dash > 0.0 else ["jump", "shoot", "parry"], 22.0, a2)
			k += 1
	if main.state == "countdown":
		var n2 := ceili(main.timer / 0.5)
		var s := str(clampi(n2, 1, 3)) if main.timer < 1.5 else ""
		if s != "":
			var ph := fmod(main.timer, 0.5) / 0.5
			txt(s, Vector2(S.x / 2, S.y * 0.62), int(120 + ph * 60), Color(1, 1, 1, ph), HORIZONTAL_ALIGNMENT_CENTER, true, 12)

func _pause(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.14, 0.06, 0.04, 0.6))
	var items: Array = main.menu_items()
	var rh := minf(56.0, (S.y - 420.0) / items.size())    # righe più basse se le voci sono tante
	var h := 90.0 + items.size() * rh + 50.0
	var r := Rect2(Vector2(S.x / 2 - 420, maxf(10.0, (S.y - 230.0) / 2 - h / 2 + 10.0)), Vector2(840, h))
	panel(r)
	txt("PAUSA", Vector2(S.x / 2, r.position.y + 68), 52, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, true)
	var labels := []
	for it in items: labels.append(it[1])
	_list(S, r.position.y + 96, labels, main.menu_i, 760, rh)
	txt("Su / giù: scegli · sinistra / destra: cambia · A / Croce / R2 / clic: conferma · START: riprendi", Vector2(S.x / 2, r.end.y - 18), 19, Color(1, 1, 1, 0.55))
	# carte del giocatore in pausa
	var me = main._player_of_dev(main.pause_dev)
	if me != null and me.cards.size() > 0:
		# carte raggruppate (×N): prima si vedevano solo le prime, ripetute, e le ultime prese restavano fuori
		var gr := group_cards(me.cards)
		var cw := 104.0
		var maxn := int((S.x - 80) / (cw + 8))
		if gr.size() > maxn:
			gr = gr.slice(gr.size() - maxn)
		var x0 := S.x / 2 - gr.size() * (cw + 8) / 2
		var strip := Rect2(Vector2(minf(x0 - 20, S.x / 2 - 220), S.y - 206), Vector2(maxf(gr.size() * (cw + 8) + 32, 440), 202))
		panel(strip, Color(0.2, 0.1, 0.07, 0.88), Color(me.col.r, me.col.g, me.col.b, 0.6), 14)
		txt("Le carte di %s" % main.pname_of(me), Vector2(S.x / 2, S.y - 184), 20, Color(me.col.r, me.col.g, me.col.b).lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER, true)
		for k in gr.size():
			var rr := Rect2(Vector2(x0 + k * (cw + 8), S.y - 172), Vector2(cw, 164))
			card(rr, gr[k][0], false, 0.95, true)
			if gr[k][1] > 1:
				panel(Rect2(rr.end - Vector2(46, 34), Vector2(42, 30)), Color(0.2, 0.1, 0.07, 0.9), Color(1, 0.8, 0.3, 0.8), 8)
				txt("×%d" % gr[k][1], rr.end - Vector2(25, 12), 20, Color(1, 0.85, 0.35), HORIZONTAL_ALIGNMENT_CENTER, true)

# ------------------------------------------------------------------ fine partita

func _match_end(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.14, 0.06, 0.04, 0.78))
	var w = main.match_winner
	if w == null:
		return
	var k := clampf(main.state_t / 0.6, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	txt("%s VINCE!" % main.pname_of(w), Vector2(S.x / 2, 130 - (1.0 - e) * 80), 104, w.col, HORIZONTAL_ALIGNMENT_CENTER, true, 14)
	_char_preview(Vector2(S.x / 2, 300), w.shape, w.col, 1.5)
	# coriandoli
	for i in 40:
		var ph := fmod(t * 0.25 + i * 0.137, 1.0)
		var x := fmod(i * 197.3, S.x)
		var y := ph * S.y
		var c: Color = main.COLORS[i % main.COLORS.size()]
		draw_rect(Rect2(Vector2(x + sin(t * 2.0 + i) * 30, y), Vector2(10, 16)), Color(c.r, c.g, c.b, 0.7))
	# tabella
	var ps: Array = main.players.duplicate()
	ps.sort_custom(func(a, b): return a.score > b.score)
	var cols := ["", "Round", "Uccisioni", "Danni", "Mira", "Parate perfette", "Carte"]
	var cx := [0.0, 330.0, 470.0, 620.0, 760.0, 920.0, 1100.0]
	var tw := 1240.0
	var x0 := S.x / 2 - tw / 2
	var y0 := 460.0
	panel(Rect2(Vector2(x0 - 20, y0 - 50), Vector2(tw + 40, 70 + ps.size() * 64)), Color(0.2, 0.1, 0.07, 0.85))
	for j in cols.size():
		txt(cols[j], Vector2(x0 + cx[j], y0 - 12), 22, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	for i in ps.size():
		var p = ps[i]
		var y := y0 + 40 + i * 64
		if p == w:
			panel(Rect2(Vector2(x0 - 10, y - 38), Vector2(tw + 20, 56)), Color(p.col.r, p.col.g, p.col.b, 0.15), Color(p.col.r, p.col.g, p.col.b, 0.6), 10)
		txt(main.pname_of(p), Vector2(x0 + 10, y), 30, p.col, HORIZONTAL_ALIGNMENT_LEFT, true)
		var acc := 0
		if p.st_shots > 0: acc = mini(100, int(round(100.0 * p.st_hits / p.st_shots)))
		var vals := [str(p.score), str(p.st_kills), str(int(p.st_dmg)), "%d%%" % acc, str(p.st_perfect), str(p.cards.size())]
		for j in vals.size():
			txt(vals[j], Vector2(x0 + cx[j + 1], y), 28, Color(1, 1, 1, 0.92), HORIZONTAL_ALIGNMENT_LEFT)
	# premi speciali
	var awards := []
	var best_dmg = ps[0]; var best_par = ps[0]; var best_acc = ps[0]
	for p in ps:
		if p.st_dmg > best_dmg.st_dmg: best_dmg = p
		if p.st_perfect > best_par.st_perfect: best_par = p
		if p.st_shots > 0 and (best_acc.st_shots == 0 or float(p.st_hits) / p.st_shots > float(best_acc.st_hits) / maxf(1.0, best_acc.st_shots)): best_acc = p
	# un premio va solo a chi ha davvero fatto qualcosa (prima con tutti a zero vinceva sempre P1)
	if best_dmg.st_dmg > 0: awards.append(["Più danni", best_dmg])
	if best_par.st_perfect > 0: awards.append(["Muro vivente", best_par])
	if best_acc.st_hits > 0: awards.append(["Occhio di falco", best_acc])
	var ay := y0 + 70 + ps.size() * 64 + 20
	var ax := S.x / 2 - awards.size() * 200
	for aw in awards:
		panel(Rect2(Vector2(ax + 10, ay), Vector2(380, 56)), Color(0.2, 0.1, 0.07, 0.8), Color(aw[1].col.r, aw[1].col.g, aw[1].col.b, 0.5), 10)
		txt("%s: %s" % [aw[0], main.pname_of(aw[1])], Vector2(ax + 200, ay + 37), 24, Color(1, 0.9, 0.6))
		ax += 400
	if main.state_t > 1.2:
		var labels := ["Rivincita", "Cambia personaggi", "Menu principale"]
		var bw := 360.0
		var bx := S.x / 2 - (bw * 3 + 40) / 2
		for i in 3:
			var r := Rect2(Vector2(bx + i * (bw + 20), S.y - 120), Vector2(bw, 64))
			var on: bool = i == main.menu_i
			if on:
				panel(r, Color(1, 0.27, 0.66, 0.3), Color(1, 0.27, 0.66, 0.95), 12)
			else:
				panel(r, Color(0.2, 0.1, 0.07, 0.8), Color(1, 1, 1, 0.12), 12)
			txt(labels[i], r.get_center() + Vector2(0, 11), 30, Color(1, 1, 1, 1.0 if on else 0.7), HORIZONTAL_ALIGNMENT_CENTER, true)
		txt("sinistra / destra per scegliere", Vector2(S.x / 2, S.y - 28), 20, Color(1, 1, 1, 0.45))

# ------------------------------------------------------------------ telefoni come controller

var _qr_text := ""
var _qr: Array = []

## Riquadro "Gioca col telefono": QR, indirizzo e codice. Si vede in titolo, menu e lobby.
func phone_panel(r: Rect2, big: bool) -> void:
	panel(r, Color(0.2, 0.1, 0.07, 0.9), Color(0.45, 0.8, 1.0, 0.55), 16)
	var x := r.position.x + 18
	if not Phones.running:
		txt("TELEFONI COME CONTROLLER", Vector2(r.get_center().x, r.position.y + 44), 22, Color(0.55, 0.85, 1.0), HORIZONTAL_ALIGNMENT_CENTER, true)
		txt(Phones.last_error if Phones.last_error != "" else "Server spento", Vector2(r.get_center().x, r.position.y + 90), 20, Color(1, 0.6, 0.5))
		return
	if Phones.url() == "":
		txt("TELEFONI COME CONTROLLER", Vector2(r.get_center().x, r.position.y + 44), 22, Color(0.55, 0.85, 1.0), HORIZONTAL_ALIGNMENT_CENTER, true)
		txt("Nessuna rete Wi-Fi trovata.", Vector2(r.get_center().x, r.position.y + 96), 22, Color(1, 0.75, 0.5))
		txt("Collegati a un Wi-Fi oppure", Vector2(r.get_center().x, r.position.y + 130), 20, Color(1, 1, 1, 0.75))
		txt("attiva l'hotspot di questo telefono.", Vector2(r.get_center().x, r.position.y + 156), 20, Color(1, 1, 1, 0.75))
		return
	var qt := Phones.qr_text()
	if qt != _qr_text:
		_qr_text = qt
		_qr = preload("res://scripts/qr.gd").encode(qt, "M")
	var qs := r.size.y - 36.0
	var qr_r := Rect2(Vector2(x, r.position.y + 18), Vector2(qs, qs))
	draw_rect(qr_r, Color(1, 1, 1))
	if _qr.size() > 0:
		var n := _qr.size()
		var m := qs / float(n + 6)    # margine bianco di 3 moduli
		for yy in n:
			for xx in n:
				if _qr[yy][xx]:
					draw_rect(Rect2(qr_r.position + Vector2(xx + 3, yy + 3) * m, Vector2(m, m) + Vector2(0.6, 0.6)), Color(0, 0, 0))
	var tx := qr_r.end.x + 18
	var y := r.position.y + 40
	txt("GIOCA COL TELEFONO", Vector2(tx, y), 20, Color(0.55, 0.85, 1.0), HORIZONTAL_ALIGNMENT_LEFT, true)
	y += 30
	txt("Inquadra il QR, oppure apri:", Vector2(tx, y), 17, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	y += 28
	var u := Phones.url().trim_prefix("http://")
	txt(u, Vector2(tx, y), 22 if u.length() < 20 else 18, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_LEFT)
	y += 34
	txt("Codice", Vector2(tx, y), 17, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	txt(Phones.code, Vector2(tx + 62, y + 4), 34, Color(1, 0.86, 0.4), HORIZONTAL_ALIGNMENT_LEFT, true, 4)
	y += 34
	txt("Stessa rete Wi-Fi · niente app", Vector2(tx, y), 16, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	if big:
		y += 24
		txt("Telefoni collegati: %d / 4" % Phones.online_count(), Vector2(tx, y), 16, Color(0.6, 1.0, 0.7, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
