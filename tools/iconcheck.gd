extends Node2D
const Art := preload("res://scripts/cardart.gd")
const Cards := preload("res://scripts/cards.gd")
var i := 0
var icons := []
func _ready() -> void:
	for c in Cards.LIST:
		if not icons.has(c[3]): icons.append(c[3])
func _process(_d: float) -> void:
	if i >= icons.size():
		get_tree().quit(); return
	print("ICON ", icons[i])
	queue_redraw()
func _draw() -> void:
	if i < icons.size():
		for s in [9.0, 18.0, 60.0]:
			Art.draw_icon(self, icons[i], Vector2(100, 100), s, Color(1, 0.5, 0.5))
	i += 1
