extends Node
## Le immagini dipinte del gioco (assets/art): caricate una volta e condivise.
## Tex.t("plat_0") restituisce la texture, Tex.m("plat_0") le sue misure (assets/art/meta.json).

const DIR := "res://assets/art/"
var _cache := {}
var meta: Dictionary = {}
const HEADS := {"tri": "head_tv", "cube": "head_monitor", "capsule": "head_oblo", "hex": "head_esagono"}
const BG := ["fonderia", "ghiacciaio", "giungla", "stazione", "citta"]

func _ready() -> void:
	var f := FileAccess.open(DIR + "meta.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			meta = d

func t(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var path := DIR + name + ".png"
	if not ResourceLoader.exists(path):
		path = DIR + name + ".jpg"
	var tx: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_cache[name] = tx
	return tx

func m(name: String) -> Dictionary:
	return meta.get(name, {})

func card(id: String) -> Texture2D:
	return t("cards/" + id)

func bg(world: int) -> Texture2D:
	if world < 0 or world >= BG.size():
		return t("bg/arena")
	# in partita: la versione "da combattimento" (sfocata, scura, desaturata: tools/sfondi_gioco.py)
	var g := t("bg/" + BG[world] + "_gioco")
	return g if g != null else t("bg/" + BG[world])

func head(shape: String) -> String:
	return HEADS.get(shape, "head_tv")

## Disegna una texture dentro r mantenendo le proporzioni ("fit"), allineata in basso al centro.
static func draw_fit(ci: CanvasItem, tx: Texture2D, r: Rect2, mod := Color.WHITE, bottom := true) -> void:
	if tx == null:
		return
	var ts := tx.get_size()
	var s := minf(r.size.x / ts.x, r.size.y / ts.y)
	var sz := ts * s
	var p := Vector2(r.get_center().x - sz.x / 2, (r.end.y - sz.y) if bottom else (r.get_center().y - sz.y / 2))
	ci.draw_texture_rect(tx, Rect2(p, sz), false, mod)

## Disegna una texture centrata in c, larga w (altezza in proporzione), ruotata di ang.
static func draw_centered(ci: CanvasItem, tx: Texture2D, c: Vector2, w: float, ang := 0.0, mod := Color.WHITE, flip_y := false) -> void:
	if tx == null:
		return
	var ts := tx.get_size()
	var s := w / ts.x
	ci.draw_set_transform(c, ang, Vector2(s, s * (-1.0 if flip_y else 1.0)))
	ci.draw_texture(tx, -ts / 2, mod)
	ci.draw_set_transform(Vector2.ZERO)

## Riquadro a 9 pezzi: angoli fissi, bordi e centro ripetuti. m = margini nella texture (sx, su, dx, giù),
## s = scala texture → mondo.
static func nine(ci: CanvasItem, tx: Texture2D, r: Rect2, mg: Array, s: float, mod := Color.WHITE, tile := true) -> void:
	if tx == null or r.size.x < 1 or r.size.y < 1:
		return
	var sb := StyleBoxTexture.new()
	sb.texture = tx
	# margini non più grandi di metà del riquadro (in pixel della texture)
	var hw := r.size.x / s * 0.5
	var hh := r.size.y / s * 0.5
	sb.texture_margin_left = minf(mg[0], hw)
	sb.texture_margin_top = minf(mg[1], hh)
	sb.texture_margin_right = minf(mg[2], hw)
	sb.texture_margin_bottom = minf(mg[3], hh)
	if tile:
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.modulate_color = mod
	ci.draw_set_transform(r.position, 0.0, Vector2(s, s))
	ci.draw_style_box(sb, Rect2(Vector2.ZERO, r.size / s))
	ci.draw_set_transform(Vector2.ZERO)
