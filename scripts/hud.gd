extends Control
## Interfaccia disegnata: punteggio, suggerimenti con le icone giuste per il controller,
## scelta giocatori, pausa, configurazione comandi, lampo a schermo.

const PlayerS := preload("res://scripts/player.gd")
var main: Node
var flash_a := 0.0
var t := 0.0

const LABELS := {"jump": "Salto", "shoot": "Spara", "parry": "Parata", "dash": "Scatto", "reload": "Ricarica", "start": "Pausa"}

func screen_flash(a: float) -> void:
	flash_a = maxf(flash_a, a)

func _process(d: float) -> void:
	t += d
	flash_a = maxf(0.0, flash_a - d * 2.5)
	queue_redraw()

# ------------------------------------------------------------------ testo

func txt(s: String, p: Vector2, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_CENTER, title := false, outline := 0) -> float:
	var f: Font = G.font_title if title else G.font_ui
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := p.x
	if align == HORIZONTAL_ALIGNMENT_CENTER: x -= w / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT: x -= w
	if outline > 0:
		draw_string_outline(f, Vector2(x, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0.03, 0.02, 0.05, c.a))
	draw_string(f, Vector2(x, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
	return w

func panel(r: Rect2, c := Color(0.06, 0.05, 0.09, 0.88), border := Color(1, 1, 1, 0.08), rad := 14) -> void:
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
		"xbox": {"jump": ["A", Color(0.36, 0.78, 0.3)], "dash": ["B", Color(0.9, 0.25, 0.25)], "reload": ["X", Color(0.25, 0.5, 0.95)], "alt": ["Y", Color(0.95, 0.8, 0.2)], "ok": ["A", Color(0.36, 0.78, 0.3)], "back": ["B", Color(0.9, 0.25, 0.25)]},
		"nin": {"jump": ["B", Color(0.85, 0.85, 0.85)], "dash": ["A", Color(0.85, 0.85, 0.85)], "reload": ["Y", Color(0.85, 0.85, 0.85)], "alt": ["X", Color(0.85, 0.85, 0.85)], "ok": ["B", Color(0.85, 0.85, 0.85)], "back": ["A", Color(0.85, 0.85, 0.85)]},
	}
	var shoulder := {
		"xbox": {"shoot": "RT", "parry": "LT", "start": "MENU"},
		"ps": {"shoot": "R2", "parry": "L2", "start": "OPTIONS"},
		"nin": {"shoot": "ZR", "parry": "ZL", "start": "+"},
	}
	var kb := {"jump": "Spazio", "shoot": "Clic sx", "parry": "Clic dx", "dash": "Shift", "reload": "R", "start": "Esc", "ok": "Invio", "back": "Esc", "alt": "Tab", "enter": "Invio"}
	var r := sz * 0.5
	var c := p + Vector2(r, -r * 0.65)
	if st == "ps" and act in ["jump", "dash", "reload", "alt", "ok", "back"]:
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
			"reload":
				draw_rect(Rect2(c - Vector2(k, k), Vector2(k, k) * 2), Color(1, 0.55, 0.85), false, 2.5)
			"alt":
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

# ------------------------------------------------------------------ disegno

func _draw() -> void:
	var S := size
	match main.state:
		"lobby": _lobby(S)
		"play": _play(S)
		"pause": _play(S); _pause(S)
		"wizard": _wizard(S)
		"lost": _play(S); _lost(S)
	# avvisi
	var y := 60.0
	for to in main.toasts:
		var a := clampf(to.life * 2.0, 0.0, 1.0)
		var w: float = G.font_ui.get_string_size(to.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 40
		panel(Rect2(Vector2(S.x - w - 30, y), Vector2(w, 46)), Color(0.06, 0.05, 0.09, 0.9 * a))
		txt(to.t, Vector2(S.x - 30 - w / 2, y + 31), 24, Color(1, 1, 1, a))
		y += 56.0
	if flash_a > 0.0 and G.flash_on():
		draw_rect(Rect2(Vector2.ZERO, S), Color(1, 1, 1, flash_a * 0.6))
	txt("v%s · %s" % [G.VERSION, G.PHASE], Vector2(S.x - 24, S.y - 20), 18, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_RIGHT)

func _title(p: Vector2, size: int) -> void:
	var s := "PANDEMONIO"
	var w: float = G.font_title.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := p.x - w / 2.0
	draw_string_outline(G.font_title, Vector2(x, p.y + 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 18, Color(0, 0, 0, 0.5))
	# lettere colorate dal rosa al ciano, leggera onda
	for i in s.length():
		var ch := s.substr(i, 1)
		var cw: float = G.font_title.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var k := float(i) / (s.length() - 1)
		var c := Color(1.0, 0.27, 0.66).lerp(Color(0.2, 0.82, 1.0), k)
		var yy := p.y + sin(t * 3.0 + i * 0.6) * 5.0
		draw_string_outline(G.font_title, Vector2(x, yy), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 10, Color(0.05, 0.03, 0.08))
		draw_string(G.font_title, Vector2(x, yy), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
		x += cw

func _lobby(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.04, 0.03, 0.06, 0.45))
	_title(Vector2(S.x / 2, 190), 120)
	txt("Fase 1 · stanza grigia: movimento, sparo, parata, scatto", Vector2(S.x / 2, 250), 28, Color(1, 1, 1, 0.75))
	var n := 0
	for i in 2:
		var cx := S.x * (0.27 if i == 0 else 0.73)
		var r := Rect2(Vector2(cx - 270, 330), Vector2(540, 330))
		var sl = main.slots[i]
		if sl == null:
			panel(r, Color(0.06, 0.05, 0.09, 0.7), Color(1, 1, 1, 0.12 + 0.06 * sin(t * 4.0)))
			txt("P%d" % (i + 1), Vector2(cx, r.position.y + 70), 52, Color(1, 1, 1, 0.3), HORIZONTAL_ALIGNMENT_CENTER, true)
			txt("Premi un tasto sul joystick", Vector2(cx, r.position.y + 150), 30, Color(1, 1, 1, 0.9))
			txt("oppure Spazio / clic per tastiera e mouse", Vector2(cx, r.position.y + 192), 24, Color(1, 1, 1, 0.6))
			txt("Qualsiasi joystick: quelli non riconosciuti", Vector2(cx, r.position.y + 262), 21, Color(1, 1, 1, 0.45))
			txt("si configurano in pochi secondi", Vector2(cx, r.position.y + 290), 21, Color(1, 1, 1, 0.45))
			continue
		n += 1
		var col: Color = main.COLORS[sl.color]
		panel(r, Color(0.06, 0.05, 0.09, 0.85), Color(col.r, col.g, col.b, 0.8))
		txt("P%d" % (i + 1), Vector2(r.position.x + 30, r.position.y + 62), 48, col, HORIZONTAL_ALIGNMENT_LEFT, true)
		txt(Pads.dev_name(sl.dev), Vector2(r.position.x + 30, r.position.y + 100), 22, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_LEFT)
		_char_preview(Vector2(r.end.x - 110, r.position.y + 110), main.SHAPES[sl.shape], col, 2.0)
		txt("Forma: " + main.SHAPE_NAMES[main.SHAPES[sl.shape]], Vector2(r.position.x + 30, r.position.y + 160), 26, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_LEFT)
		var st := Pads.style(sl.dev)
		var y0 := r.position.y + 215
		if sl.dev == Pads.KB:
			txt("A / D forma · W / S colore · Esc esci", Vector2(r.position.x + 30, y0), 22, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_LEFT)
		else:
			txt("Sinistra / destra: forma · su / giù: colore", Vector2(r.position.x + 30, y0), 22, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_LEFT)
			var x := r.position.x + 30
			x += glyph(Vector2(x, y0 + 46), "back", st, 28) + 8
			x += txt("esci", Vector2(x, y0 + 37), 22, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_LEFT) + 24
			x += glyph(Vector2(x, y0 + 46), "alt", st, 28) + 8
			txt("configura tasti", Vector2(x, y0 + 37), 22, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_LEFT)
		txt("Prova i comandi qui sotto!", Vector2(r.position.x + 30, r.end.y - 22), 20, Color(col.r, col.g, col.b, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	if n > 0:
		var a := 0.75 + 0.25 * sin(t * 5.0)
		var m := "ALLENAMENTO con bersagli" if n == 1 else "DUELLO 1 contro 1"
		txt(m, Vector2(S.x / 2, 720), 34, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, true, 8)
		txt("Premi START / OPTIONS / + (o Invio) per iniziare", Vector2(S.x / 2, 770), 28, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, false, 6)
	txt("F11 schermo intero", Vector2(24, S.y - 20), 18, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_LEFT)
	if Upd.status != "":
		var w: float = G.font_ui.get_string_size(Upd.status, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 50
		panel(Rect2(Vector2(S.x / 2 - w / 2, S.y - 110), Vector2(w, 54)), Color(0.06, 0.05, 0.09, 0.92), Color(0.4, 1.0, 0.5, 0.7))
		txt(Upd.status, Vector2(S.x / 2, S.y - 74), 26, Color(0.6, 1.0, 0.7))

func _char_preview(c: Vector2, shape: String, col: Color, sc: float) -> void:
	var body := PlayerS.base_shape(shape)
	var bob := sin(t * 3.0) * 3.0
	var pts := PackedVector2Array()
	for p in body: pts.append(c + p * sc + Vector2(0, bob))
	var halo := col; halo.a = 0.25
	var cl := pts.duplicate(); cl.append(pts[0])
	draw_polyline(cl, halo, 14.0, true)
	draw_colored_polygon(pts, col.darkened(0.3))
	var hi := Geometry2D.offset_polygon(pts, -8.0)
	if hi.size() > 0:
		var top := PackedVector2Array()
		for p in hi[0]: top.append(p + Vector2(-3, -5))
		draw_colored_polygon(top, col)
	draw_polyline(cl, col.lightened(0.45), 5.0, true)
	var sy := 4.0 if shape == "tri" else -6.0
	var sw := (30.0 if shape != "tri" else 24.0) * sc
	var sh := (20.0 if shape != "tri" else 17.0) * sc
	var sr := Rect2(c + Vector2(0, sy * sc + bob) - Vector2(sw, sh) * 0.5, Vector2(sw, sh))
	panel(sr, Color(0.05, 0.05, 0.08), Color(0, 0, 0, 0.8), 10)
	var ec := col.lightened(0.55)
	var blink := fmod(t, 3.2) < 0.12
	for sgn in [-1.0, 1.0]:
		var e := sr.get_center() + Vector2(sgn * sw * 0.22, 0)
		if blink:
			draw_line(e + Vector2(-6, 0), e + Vector2(6, 0), ec, 4.0, true)
		else:
			draw_rect(Rect2(e - Vector2(6, 9), Vector2(12, 18)), ec)

func _play(S: Vector2) -> void:
	if main.mode == "duel":
		var cx := S.x / 2
		panel(Rect2(Vector2(cx - 190, 18), Vector2(380, 70)), Color(0.05, 0.04, 0.08, 0.8))
		for i in main.players.size():
			var p = main.players[i]
			var x := cx + (-95 if i == 0 else 95)
			txt(str(p.score), Vector2(x, 74), 52, p.col, HORIZONTAL_ALIGNMENT_CENTER, true, 8)
			txt("P%d" % (i + 1), Vector2(x + (-80 if i == 0 else 80), 64), 24, Color(p.col.r, p.col.g, p.col.b, 0.8))
		txt("–", Vector2(cx, 70), 40, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_CENTER, true)
	else:
		panel(Rect2(Vector2(S.x / 2 - 230, 18), Vector2(460, 70)), Color(0.05, 0.04, 0.08, 0.8))
		txt("ALLENAMENTO · bersagli: %d" % main.targets_hit, Vector2(S.x / 2, 64), 30, Color(1, 0.85, 0.3), HORIZONTAL_ALIGNMENT_CENTER, true)
	# suggerimenti comandi in alto a sinistra (sempre in allenamento, i primi secondi in duello)
	var show: bool = main.mode == "training" or main.play_time < 10.0
	if show:
		var a := 1.0 if main.mode == "training" else clampf((10.0 - main.play_time) / 2.0, 0.0, 1.0)
		var y0 := 24.0
		for p in main.players:
			panel(Rect2(Vector2(16, y0), Vector2(470, 96)), Color(0.05, 0.04, 0.08, 0.72 * a), Color(p.col.r, p.col.g, p.col.b, 0.35 * a), 10)
			txt("P%d" % (p.idx + 1), Vector2(34, y0 + 58), 26, Color(p.col.r, p.col.g, p.col.b, a), HORIZONTAL_ALIGNMENT_LEFT, true)
			hint_row(Vector2(88, y0 + 40), p.dev, ["jump", "shoot", "parry"], 25.0, a)
			hint_row(Vector2(88, y0 + 84), p.dev, ["dash", "reload", "start"], 25.0, a)
			y0 += 106.0

func _pause(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.02, 0.01, 0.04, 0.6))
	var items: Array = main.menu_items()
	var h := 90.0 + items.size() * 58.0 + 60.0
	var r := Rect2(Vector2(S.x / 2 - 420, S.y / 2 - h / 2), Vector2(840, h))
	panel(r)
	txt("PAUSA", Vector2(S.x / 2, r.position.y + 68), 52, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in items.size():
		var y := r.position.y + 120 + i * 58.0
		var sel: bool = i == main.menu_i
		if sel:
			panel(Rect2(Vector2(r.position.x + 30, y - 4), Vector2(r.size.x - 60, 50)), Color(1, 0.27, 0.66, 0.25), Color(1, 0.27, 0.66, 0.9), 10)
		txt(items[i][1], Vector2(S.x / 2, y + 32), 28, Color(1, 1, 1, 1.0 if sel else 0.7))
	var st := Pads.style(main.pause_dev)
	txt("Su / giù: scegli · sinistra / destra: cambia · Salto: conferma · Pausa: riprendi", Vector2(S.x / 2, r.end.y - 22), 20, Color(1, 1, 1, 0.5))

func _wizard(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.02, 0.01, 0.04, 0.82))
	var w: Dictionary = main.wiz
	if w.is_empty():
		return
	var steps: Array = main.WIZ_STEPS
	var k: int = mini(w.step, steps.size() - 1)
	txt("CONFIGURA IL JOYSTICK", Vector2(S.x / 2, 220), 56, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, true)
	txt(Pads.dev_name(w.dev), Vector2(S.x / 2, 275), 26, Color(1, 1, 1, 0.6))
	var r := Rect2(Vector2(S.x / 2 - 520, 340), Vector2(1040, 260))
	panel(r)
	txt("%d / %d" % [k + 1, steps.size()], Vector2(S.x / 2, r.position.y + 60), 30, Color(1, 0.27, 0.66), HORIZONTAL_ALIGNMENT_CENTER, true)
	var a := 0.8 + 0.2 * sin(t * 6.0)
	txt(steps[k][2], Vector2(S.x / 2, r.position.y + 140), 40, Color(1, 1, 1, a))
	if w.need_release:
		txt("rilascia tutto…", Vector2(S.x / 2, r.position.y + 200), 24, Color(1, 1, 1, 0.5))
	elif steps[k][0] == "stick":
		txt("Niente levetta? Premi un tasto qualsiasi per saltare questo passo", Vector2(S.x / 2, r.position.y + 200), 22, Color(1, 1, 1, 0.5))
	var pw := 1040.0 / steps.size()
	for i in steps.size():
		var c := Color(1, 0.27, 0.66) if i < w.step else Color(1, 1, 1, 0.15)
		draw_rect(Rect2(Vector2(r.position.x + i * pw + 3, r.end.y + 24), Vector2(pw - 6, 8)), c)
	txt("Esc annulla · Tab salta il passo", Vector2(S.x / 2, r.end.y + 90), 22, Color(1, 1, 1, 0.45))

func _lost(S: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.02, 0.01, 0.04, 0.7))
	var p = main.lost_player
	if p == null:
		return
	txt("JOYSTICK DI P%d SCOLLEGATO" % (p.idx + 1), Vector2(S.x / 2, S.y / 2 - 30), 52, p.col, HORIZONTAL_ALIGNMENT_CENTER, true, 10)
	txt("Ricollegalo, oppure premi un tasto su un altro joystick per continuare con quello", Vector2(S.x / 2, S.y / 2 + 40), 28, Color(1, 1, 1, 0.85))
