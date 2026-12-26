extends Node2D
## Proiettili: fisici (leggera parabola), scia luminosa, urto contro terreno, scudi, personaggi e bersagli.

const GRAV := 520.0
const R := 7.0
var list: Array[Dictionary] = []
var main: Node

func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

func fire(owner_: Node, pos: Vector2, vel: Vector2, dmg: float) -> void:
	list.append({"pos": pos, "prev": pos, "vel": vel, "owner": owner_, "dmg": dmg, "col": owner_.col,
		"life": 2.5, "trail": [pos], "reflected": false, "perfect": false, "age": 0.0})

func clear() -> void:
	list.clear()

func step(dt: float) -> void:
	var space := get_world_2d().direct_space_state
	var i := list.size() - 1
	while i >= 0:
		var b: Dictionary = list[i]
		b.prev = b.pos
		b.age += dt
		b.life -= dt
		b.vel.y += GRAV * dt
		var from: Vector2 = b.pos
		var to: Vector2 = from + b.vel * dt
		var dead: bool = b.life <= 0.0
		# 1) scudi di parata e personaggi
		if not dead:
			for p in main.players:
				if not p.alive or p == b.owner:
					continue
				var c: Vector2 = p.center()
				if p.parry_t > 0.0 and _seg_dist(from, to, c) < p.SHIELD_R + R:
					if p.try_parry(b):
						to = b.pos
						break
				if _seg_dist(from, to, c) < 26.0 + R:
					p.hurt(b.dmg, b.vel.normalized(), b.owner, b.col)
					main.on_hit(b.owner, p)
					dead = true
					break
		# 2) bersagli di allenamento
		if not dead:
			for t in main.targets_node.list:
				if t.dead > 0.0:
					continue
				if _seg_dist(from, to, t.pos) < t.r + R:
					main.hit_target(t, b)
					dead = true
					break
		# 3) terreno
		if not dead:
			var q := PhysicsRayQueryParameters2D.create(from, to, 1)
			var hit := space.intersect_ray(q)
			if hit:
				dead = true
				var n: Vector2 = hit.normal
				G.fx_add.spark(hit.position, n, 9, b.col, 520.0, 0.9)
				G.fx_add.flash(hit.position, 26.0, Color(b.col.r, b.col.g, b.col.b, 0.8), 0.07)
				G.fx.smoke(hit.position + n * 6.0, 1)
				Sfx.play("wall_hit", -10.0)
				to = hit.position
		b.pos = to
		var tr: Array = b.trail
		tr.append(to)
		if tr.size() > 9:
			tr.pop_front()
		if dead or not Rect2(-200, -200, 2000, 1300).has_point(to):
			list.remove_at(i)
		i -= 1

static func _seg_dist(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var f := Engine.get_physics_interpolation_fraction()
	for b in list:
		var pos: Vector2 = (b.prev as Vector2).lerp(b.pos, f)
		var c: Color = b.col
		var tr: Array = b.trail
		var big := 1.35 if b.perfect else 1.0
		# scia che si assottiglia
		for k in range(1, tr.size()):
			var t := float(k) / tr.size()
			var cc := Color(c.r, c.g, c.b, t * 0.55)
			draw_line(tr[k - 1], tr[k] if k < tr.size() - 1 else pos, cc, (2.0 + 9.0 * t) * big, true)
		draw_circle(pos, 16.0 * big, Color(c.r, c.g, c.b, 0.22))
		draw_circle(pos, R * big, Color(c.r, c.g, c.b, 0.95))
		draw_circle(pos, R * 0.55 * big, Color(1, 1, 1, 1))
		if b.perfect:
			draw_arc(pos, 20.0, 0, TAU, 20, Color(1, 1, 1, 0.6), 2.0, true)
