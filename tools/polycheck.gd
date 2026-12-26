extends SceneTree
func _init() -> void:
	var Maps = load("res://scripts/maps.gd")
	var bad := 0
	for w in 5:
		for i in 14:
			var m: Dictionary = Maps.build(w, i)
			for s in m.solids:
				var p: PackedVector2Array = s.poly
				if Geometry2D.triangulate_polygon(p).is_empty():
					bad += 1
					print("BAD ", w, " ", i, " ", m.name, " ", s.kind, " n=", p.size(), " ", p)
	print("bad ", bad)
	quit()
