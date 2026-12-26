extends Node
## Suoni: una piccola orchestra di AudioStreamPlayer riutilizzati, con variazione di intonazione.

var streams := {}
var pool: Array[AudioStreamPlayer] = []
var next := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_bus_volume_db(0, -5.0)
	# limitatore sul bus principale: niente distorsione quando succede di tutto
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)
	for n in ["shot", "empty", "reload_out", "reload_in", "jump", "jump2", "land", "walljump", "dash", "hit",
			"wall_hit", "parry", "reflect", "perfect", "death", "shell", "ui_move", "ui_ok", "ui_back", "join", "spawn", "target"]:
		streams[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 24:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)

func play(n: String, db := 0.0, pitch := 1.0, var_ := 0.06) -> void:
	if not streams.has(n):
		return
	var p := pool[next]
	next = (next + 1) % pool.size()
	p.stream = streams[n]
	p.volume_db = db
	p.pitch_scale = maxf(0.05, pitch * (1.0 + randf_range(-var_, var_)) * clampf(G.ts * 0.6 + 0.4, 0.4, 1.0))
	p.play()
