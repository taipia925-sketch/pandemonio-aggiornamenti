extends RefCounted
## I personaggi: 8 cibi presi dal roster (assets/art/food), ognuno con una posa speciale (<id>_alt).
## Lo usano il personaggio in gioco, la scelta personaggi, il riepilogo e i ritratti dell'interfaccia.
## Coordinate locali: (0,0) = centro del corpo, piedi a y = +32 (come prima, così il resto del gioco non cambia).

const FEET_Y := 32.0
const IDS := ["oliva", "broccolo", "uovo", "pomodoro", "wurstel", "patata", "fusillo", "raviolo"]
const NAMES := {"oliva": "L'Oliva Ascolana", "broccolo": "Il Broccolo", "uovo": "L'Uovo al Tegamino", "pomodoro": "Il Pomodoro",
	"wurstel": "Il Wurstel", "patata": "La Patata", "fusillo": "Il Fusillo", "raviolo": "Il Raviolo"}
const QUIRK := {"oliva": "Rimbalza storta", "broccolo": "Atterra di testa", "uovo": "Si spalma se cade dall'alto",
	"pomodoro": "Si schiaccia all'impatto", "wurstel": "Si piega a U", "patata": "Pesante e goffa",
	"fusillo": "Ruota nel doppio salto", "raviolo": "Plana piatto"}
## altezza a schermo (unità del personaggio) e colore della pelle (mani, schegge)
const H := {"oliva": 68.0, "broccolo": 68.0, "uovo": 64.0, "pomodoro": 64.0, "wurstel": 76.0, "patata": 72.0, "fusillo": 74.0, "raviolo": 62.0}
const TONE := {"oliva": Color(0.80, 0.52, 0.18), "broccolo": Color(0.45, 0.74, 0.30), "uovo": Color(0.98, 0.97, 0.93),
	"pomodoro": Color(0.90, 0.22, 0.15), "wurstel": Color(0.92, 0.42, 0.42), "patata": Color(0.80, 0.67, 0.36),
	"fusillo": Color(0.98, 0.80, 0.38), "raviolo": Color(0.97, 0.85, 0.50)}
const OUTL := Color(0.16, 0.09, 0.05)
# vecchie costanti usate altrove
const HEAD_W := 44.0
const TORSO_W := 30.0
const ARM_W := 19.0
const GUN_W := 30.0

static func armor(col: Color) -> Color:
	return Color(1, 1, 1).lerp(col, 0.3)

static func norm(shape: String) -> String:
	return shape if H.has(shape) else "oliva"

static func tex(shape: String, alt := false) -> Texture2D:
	shape = norm(shape)
	if alt:
		var t: Texture2D = Tex.t("food/" + shape + "_alt")
		if t != null:
			return t
	return Tex.t("food/" + shape)

static func tone(shape: String) -> Color:
	return TONE.get(norm(shape), Color(0.9, 0.7, 0.4))

## Larghezza a schermo del personaggio (unità).
static func width(shape: String) -> float:
	var t := tex(shape)
	return H[norm(shape)] * t.get_width() / t.get_height() if t else 50.0

## Disegna il personaggio. o = opzioni:
##  shape, col, facing (+1/-1), walk, lean, sq (Vector2), aim (Vector2), recoil, on_floor, vx, vy,
##  mood, blink, a (alfa), flash (bool), t (tempo), gun (bool), hand (Vector2), alt (bool: posa speciale),
##  rot (rotazione extra attorno al centro)
static func draw(ci: CanvasItem, at: Vector2, sc: float, o: Dictionary) -> void:
	var shape := norm(o.get("shape", "oliva"))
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
	var tt: float = o.get("t", 0.0)
	var alt: bool = o.get("alt", false)
	var rot: float = o.get("rot", 0.0)
	var mod := Color(1, 1, 1, a)
	if flash:
		mod = Color(3, 3, 3, a)
	var body := tex(shape, alt)
	var main_t := tex(shape)
	if body == null or main_t == null:
		return
	var px: float = H[shape] / main_t.get_height()      # unità per pixel (uguale per la posa speciale)
	var sz := body.get_size() * px
	var spd := clampf(absf(vx) / 310.0, 0.0, 1.0)
	var wad := 0.0
	var bob := 0.0
	if on_floor and not alt:
		wad = sin(walk) * 0.11 * spd
		bob = -absf(sin(walk)) * 3.0 * spd
	# respiro da fermo
	var br := 1.0 + sin(tt * 2.4) * 0.018 * (1.0 - spd)
	var feet := Vector2(0, FEET_Y)
	var mid := Vector2(0, FEET_Y - sz.y * 0.5)
	var base := Transform2D(0.0, at) * Transform2D(0.0, Vector2.ONE * sc, 0.0, Vector2.ZERO)
	var xf := base * Transform2D(lean + wad, Vector2(facing * sq.x / br, sq.y * br), 0.0, feet + Vector2(0, bob)) * Transform2D(0.0, -feet)
	if rot != 0.0:
		xf = xf * Transform2D(rot * facing, mid) * Transform2D(0.0, -mid)
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect(body, Rect2(Vector2(-sz.x * 0.5, FEET_Y - sz.y), sz), false, mod)
	# --- pistola e mano (davanti, ruotano con la mira; non seguono lo specchio del corpo)
	if o.get("gun", true):
		var hand: Vector2 = o.get("hand", Vector2(0, FEET_Y - H[shape] * 0.5 + 1.0) + aim * (width(shape) * 0.45 + 3.0))
		var kick: float = -o.get("recoil", 0.0) * 6.0
		var flip := -1.0 if aim.x < -0.01 else 1.0
		var g := base * Transform2D(aim.angle(), Vector2(1.0, flip), 0.0, hand + aim * kick)
		ci.draw_set_transform_matrix(g)
		_gun(ci, a, col, o.get("recoil", 0.0), flash)
		# manina
		var tc: Color = tone(shape)
		tc.a = a
		ci.draw_circle(Vector2(0, 2), 5.2, Color(OUTL.r, OUTL.g, OUTL.b, a))
		ci.draw_circle(Vector2(0, 2), 3.9, Color(3, 3, 3, a) if flash else tc)
	ci.draw_set_transform(Vector2.ZERO)

## Pistola grigia da cartone (origine = impugnatura, canna verso +x).
static func _gun(ci: CanvasItem, a: float, col: Color, recoil: float, flash: bool) -> void:
	var ol := Color(OUTL.r, OUTL.g, OUTL.b, a)
	var metal := Color(0.56, 0.58, 0.64, a) if not flash else Color(3, 3, 3, a)
	var dark := Color(0.36, 0.38, 0.44, a)
	var slide := PackedVector2Array([Vector2(-3, -7), Vector2(17, -7), Vector2(17, -1.5), Vector2(-3, -1.5)])
	var grip := PackedVector2Array([Vector2(-3, -2), Vector2(3.5, -2), Vector2(2, 7), Vector2(-4.5, 7)])
	for poly in [grip, slide]:
		var big := PackedVector2Array()
		var c := Vector2.ZERO
		for p in poly: c += p
		c /= poly.size()
		for p in poly: big.append(p + (p - c).normalized() * 1.6)
		ci.draw_colored_polygon(big, ol)
	ci.draw_colored_polygon(grip, dark)
	ci.draw_colored_polygon(slide, metal)
	ci.draw_line(Vector2(-1, -5.5), Vector2(14, -5.5), Color(1, 1, 1, 0.35 * a), 1.2)
	# bocca che si illumina col colore del giocatore
	var mz := col.lightened(0.4)
	mz.a = a * (0.5 + recoil * 0.5)
	ci.draw_circle(Vector2(18, -4.2), 2.6 + recoil * 2.0, mz)

## Il personaggio intero dentro un riquadro (ritratti nell'interfaccia). c = centro, w = larghezza.
static func portrait(ci: CanvasItem, c: Vector2, w: float, shape: String, col: Color, mood := "", a := 1.0, blink := false) -> void:
	var t := tex(shape, mood == "dead")
	if t == null:
		return
	var mod := Color(1, 1, 1, a)
	if mood == "dead":
		mod = Color(0.55, 0.55, 0.6, a)
	elif mood == "hurt":
		mod = Color(1.6, 1.3, 1.3, a)
	Tex.draw_fit(ci, t, Rect2(c - Vector2(w, w) * 0.55, Vector2(w, w) * 1.1), mod, false)
