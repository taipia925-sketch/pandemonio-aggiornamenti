extends Camera2D
## Camera: inquadra i giocatori, scosse direzionali (trauma), zoom sul colpo finale.

var trauma := 0.0
var shake_dir := Vector2.ZERO
var focus_pos := Vector2.ZERO
var focus_t := 0.0
var base_zoom := 0.75
var t := 0.0

func kick(dir: Vector2, amount: float) -> void:
	trauma = minf(1.0, trauma + amount)
	if dir != Vector2.ZERO:
		shake_dir = shake_dir.lerp(dir.normalized(), 0.7)

func focus(p: Vector2, dur: float) -> void:
	focus_pos = p
	focus_t = dur

func snap_to(p: Vector2, z: float) -> void:
	position = p
	base_zoom = z
	zoom = Vector2(z, z)
	reset_physics_interpolation()

func update_cam(real_dt: float, pts: Array, room_size: Vector2, view: Vector2) -> void:
	t += real_dt
	# la fascia in alto è occupata dai punteggi: la stanza intera deve stare sotto
	var hud_px := 125.0 if pts.size() > 0 else 0.0
	var target := room_size * 0.5
	var z := minf(view.x / room_size.x, (view.y - hud_px) / room_size.y)
	var zmin := z
	if pts.size() > 0:
		var r := Rect2(pts[0], Vector2.ZERO)
		for p in pts:
			r = r.expand(p)
		r = r.grow_individual(420, 320, 420, 260)
		target = r.get_center()
		var zmax := zmin            # come nel genere: si vede sempre tutta l'arena
		z = clampf(minf(view.x / r.size.x, (view.y - hud_px) / r.size.y), zmin, zmax)
	if focus_t > 0.0:
		focus_t -= real_dt
		target = target.lerp(focus_pos, 0.6)
		z = minf(z * 1.35, zmin * 1.7)
	base_zoom = lerpf(base_zoom, z, minf(1.0, real_dt * 3.0))
	# limiti: la camera non mostra oltre la stanza (se possibile)
	var half := view / base_zoom * 0.5
	if half.x * 2.0 < room_size.x:
		target.x = clampf(target.x, half.x, room_size.x - half.x)
	else:
		target.x = room_size.x * 0.5
	var top_pad := hud_px / base_zoom
	if half.y * 2.0 < room_size.y + top_pad:
		target.y = clampf(target.y, half.y - top_pad, room_size.y - half.y)
	else:
		target.y = room_size.y * 0.5 - top_pad * 0.5
	position = position.lerp(target, minf(1.0, real_dt * 6.0))
	zoom = Vector2(base_zoom, base_zoom)
	# scossa: soprattutto lungo la direzione del colpo, poi rumore
	var s: float = G.settings.shake
	var a := trauma * trauma * s
	var dir_off := shake_dir * sin(t * 55.0) * 26.0 * a
	var noise := Vector2(sin(t * 71.0 + 1.3), cos(t * 63.0 + 0.7)) * 10.0 * a
	offset = dir_off + noise
	rotation = sin(t * 47.0) * 0.012 * a
	trauma = maxf(0.0, trauma - real_dt * 1.8)
