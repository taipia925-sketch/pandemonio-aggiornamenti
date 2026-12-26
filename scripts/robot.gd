extends RefCounted
## Il robottino dipinto, montato a pezzi (testa, busto, gambe, braccio, cannone) e animato a mano.
## Lo usano il personaggio in gioco, la scelta personaggi, il riepilogo e i ritratti dell'interfaccia.
## Coordinate locali: (0,0) = centro del corpo, piedi a y = +32 (come la capsula di collisione).

const HEAD_W := 44.0      # larghezza della testa a schermo
const TORSO_W := 30.0
const LEG_H := 23.0
const ARM_W := 19.0
const GUN_W := 38.0
const NECK_Y := -10.0
const HIP_Y := 9.0
const FEET_Y := 32.0
const TINT := 0.42        # quanto il colore del giocatore tinge la corazza bianca

## Il colore della corazza per un giocatore.
static func armor(col: Color) -> Color:
	return Color(1, 1, 1).lerp(col, TINT).lightened(0.08)

static func _xf(ci: CanvasItem, base: Transform2D, pos: Vector2, ang: float, s: Vector2, pivot: Vector2) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(ang, s, 0.0, pos) * Transform2D(0.0, -pivot))

## Disegna il robot. o = opzioni:
##  shape, col, facing (+1/-1), walk, lean, sq (Vector2), aim (Vector2), recoil, on_floor, vx, vy,
##  mood ("", "happy", "angry", "hurt", "dead"), blink (bool), a (alfa), flash (bool), t (tempo), gun (bool)
static func draw(ci: CanvasItem, at: Vector2, sc: float, o: Dictionary) -> void:
	var shape: String = o.get("shape", "tri")
	var col: Color = o.get("col", Color(1, 0.3, 0.6))
	var facing: float = o.get("facing", 1.0)
	var walk: float = o.get("walk", 0.0)
	var lean: float = o.get("lean", 0.0)
	var sq: Vector2 = o.get("sq", Vector2.ONE)
	var aim: Vector2 = o.get("aim", Vector2(facing, 0))
	var a: float = o.get("a", 1.0)
	var flash: bool = o.get("flash", false)
	var on_floor: bool = o.get("on_floor", true)
	var vx: float = o.get("vx", 0.0)
	var vy: float = o.get("vy", 0.0)
	var tt: float = o.get("t", 0.0)
	var am := armor(col)
	am.a = a
	if flash:
		am = Color(3, 3, 3, a)
	var back_m := Color(am.r * 0.72, am.g * 0.72, am.b * 0.78, a)
	var pivot := Vector2(0, FEET_Y)
	var base := Transform2D(0.0, at) * Transform2D(0.0, Vector2.ONE * sc, 0.0, Vector2.ZERO) \
		* Transform2D(lean, Vector2(facing * sq.x, sq.y), 0.0, pivot) * Transform2D(0.0, -pivot)
	var spd := clampf(absf(vx) / 560.0, 0.0, 1.0)
	var bob := -absf(sin(walk)) * 2.2 * spd if on_floor else 0.0
	# --- gambe (dietro il busto)
	var leg: Texture2D = Tex.t("leg")
	var ls := LEG_H / leg.get_height()
	var la := [0.0, 0.0]
	if on_floor:
		la = [sin(walk) * 0.55 * spd, -sin(walk) * 0.55 * spd]
	else:
		var k := clampf(vy / 900.0, -1.0, 1.0)
		la = [-0.45 + k * 0.2, 0.35 - k * 0.15]
	var lpiv := Vector2(leg.get_width() * 0.42, leg.get_height() * 0.05)
	_xf(ci, base, Vector2(-5, HIP_Y + bob * 0.3), la[1], Vector2(ls, ls), lpiv)
	ci.draw_texture(leg, Vector2.ZERO, back_m)
	_xf(ci, base, Vector2(5, HIP_Y + bob * 0.3), la[0], Vector2(ls, ls), lpiv)
	ci.draw_texture(leg, Vector2.ZERO, am)
	# --- braccio dietro
	var arm: Texture2D = Tex.t("arm")
	var as_ := ARM_W / arm.get_width()
	var swing := 0.7 + (sin(walk + PI) * 0.5 * spd if on_floor else -0.6)
	_xf(ci, base, Vector2(-6, -4 + bob), swing, Vector2(as_, as_), Vector2(arm.get_width() * 0.12, arm.get_height() * 0.18))
	ci.draw_texture(arm, Vector2.ZERO, back_m)
	# --- busto
	var torso: Texture2D = Tex.t("torso")
	var ts := TORSO_W / torso.get_width()
	_xf(ci, base, Vector2(0, 2 + bob), 0.0, Vector2(ts, ts), torso.get_size() / 2)
	ci.draw_texture(torso, Vector2.ZERO, am)
	# --- testa
	var hn: String = Tex.head(shape)
	var head: Texture2D = Tex.t(hn)
	var hm: Dictionary = Tex.m(hn)
	var hs := HEAD_W / 337.0
	var hb: float = hm.get("bottom", head.get_height())
	var tilt := sin(tt * 2.2) * 0.03 + (aim.y * 0.12 * facing if o.has("aim") else 0.0)
	var hpos := Vector2(1, NECK_Y + 3 + bob * 1.3)
	var hpiv := Vector2(head.get_width() * 0.5, hb)
	_xf(ci, base, hpos, tilt, Vector2(hs, hs), hpiv)
	ci.draw_texture(head, Vector2.ZERO, am)
	# faccia sullo schermo (stessa trasformazione della testa)
	var scr: Array = hm.get("screen", [head.get_width() * 0.5, head.get_height() * 0.35, head.get_width() * 0.9, head.get_height() * 0.8])
	var sr := Rect2(Vector2(scr[0], scr[1]), Vector2(scr[2] - scr[0], scr[3] - scr[1]))
	_face(ci, sr, col, o, a)
	# --- cannone e mano (davanti, ruota con la mira; non segue lo specchio del corpo)
	if o.get("gun", true):
		var gun: Texture2D = Tex.t("gun")
		var gs := GUN_W / gun.get_width()
		var hand: Vector2 = o.get("hand", Vector2(0, -2) + aim * 22.0)
		var flip := aim.x < -0.01
		var kick: float = -o.get("recoil", 0.0) * 8.0
		var grip := Vector2(gun.get_width() * 0.27, gun.get_height() * 0.62)
		var g := Transform2D(0.0, at) * Transform2D(0.0, Vector2.ONE * sc, 0.0, Vector2.ZERO) \
			* Transform2D(aim.angle(), Vector2(gs, gs * (-1.0 if flip else 1.0)), 0.0, hand + aim * kick)
		ci.draw_set_transform_matrix(g * Transform2D(0.0, -grip))
		ci.draw_texture(gun, Vector2.ZERO, am)
		ci.draw_set_transform_matrix(g)
		# pugno sull'impugnatura
		var fist := Vector2(gun.get_width() * 0.02, gun.get_height() * 0.06) / 1.0
		ci.draw_circle(fist, 52.0, Color(0.08, 0.08, 0.1, a))
		ci.draw_circle(fist + Vector2(-4, -6), 42.0, Color(0.34, 0.35, 0.38, a))
		ci.draw_circle(fist + Vector2(-10, -14), 18.0, Color(0.55, 0.56, 0.6, a))
		# bocca del cannone che si illumina col colore del giocatore
		var mz := col.lightened(0.45)
		mz.a = a * (0.55 + o.get("recoil", 0.0) * 0.45)
		ci.draw_circle(Vector2(gun.get_width() * 0.73, -gun.get_height() * 0.22), 26.0, mz)
	ci.draw_set_transform(Vector2.ZERO)

## Gli occhi sullo schermo nero della testa, nel colore del giocatore. r è nelle coordinate della texture.
static func _face(ci: CanvasItem, r: Rect2, col: Color, o: Dictionary, a: float) -> void:
	var ec := col.lightened(0.55)
	ec.a = a
	var glow := col
	glow.a = 0.22 * a
	ci.draw_rect(r.grow(-r.size.x * 0.08), glow)
	var mood: String = o.get("mood", "")
	var look: Vector2 = o.get("look", Vector2.ZERO) * r.size.x * 0.06
	var c := r.get_center() + look + Vector2(r.size.x * 0.02, -r.size.y * 0.04)
	var gap := r.size.x * 0.2
	var u := r.size.x * 0.07     # unità di "pixel" della faccia
	var lw := u * 1.15
	for sgn in [-1.0, 1.0]:
		var e := c + Vector2(sgn * gap, 0)
		match mood:
			"hurt", "dead":
				ci.draw_line(e + Vector2(-u * 1.6, -u * 1.6), e + Vector2(u * 1.6, u * 1.6), ec, lw)
				ci.draw_line(e + Vector2(-u * 1.6, u * 1.6), e + Vector2(u * 1.6, -u * 1.6), ec, lw)
			"happy":
				ci.draw_polyline(PackedVector2Array([e + Vector2(-u * 1.8, u * 0.9), e + Vector2(0, -u * 1.2), e + Vector2(u * 1.8, u * 0.9)]), ec, lw)
			"angry":
				ci.draw_rect(Rect2(e - Vector2(u * 1.3, u * 0.6), Vector2(u * 2.6, u * 2.2)), ec)
				ci.draw_line(e + Vector2(-u * 2.0, -u * (1.9 + sgn * 0.9)), e + Vector2(u * 2.0, -u * (1.9 - sgn * 0.9)), ec, lw)
			_:
				if o.get("blink", false):
					ci.draw_line(e + Vector2(-u * 1.5, 0), e + Vector2(u * 1.5, 0), ec, lw)
				else:
					ci.draw_rect(Rect2(e - Vector2(u * 1.2, u * 2.0), Vector2(u * 2.4, u * 4.0)), ec)
	if mood == "happy":
		ci.draw_polyline(PackedVector2Array([c + Vector2(-u * 1.5, u * 2.6), c + Vector2(0, u * 3.6), c + Vector2(u * 1.5, u * 2.6)]), ec, lw * 0.8)
	# riflesso del vetro
	ci.draw_line(r.position + Vector2(r.size.x * 0.18, r.size.y * 0.12), r.position + Vector2(r.size.x * 0.42, r.size.y * 0.12), Color(1, 1, 1, 0.18 * a), u * 0.8)

## Solo la testa con la faccia (ritratti nell'interfaccia). c = centro, w = larghezza.
static func portrait(ci: CanvasItem, c: Vector2, w: float, shape: String, col: Color, mood := "", a := 1.0, blink := false) -> void:
	var hn: String = Tex.head(shape)
	var head: Texture2D = Tex.t(hn)
	var hm: Dictionary = Tex.m(hn)
	var s := w / head.get_width()
	var am := armor(col)
	am.a = a
	var tr := Transform2D(0.0, Vector2(s, s), 0.0, c) * Transform2D(0.0, -head.get_size() / 2)
	ci.draw_set_transform_matrix(tr)
	ci.draw_texture(head, Vector2.ZERO, am)
	var scr: Array = hm.get("screen", [0, 0, 10, 10])
	_face(ci, Rect2(Vector2(scr[0], scr[1]), Vector2(scr[2] - scr[0], scr[3] - scr[1])), col, {"mood": mood, "blink": blink}, a)
	ci.draw_set_transform(Vector2.ZERO)
