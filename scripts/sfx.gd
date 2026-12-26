extends Node
## Suoni: una piccola orchestra di AudioStreamPlayer riutilizzati, con variazione di intonazione.
## Tutti i file di assets/sfx vengono caricati da soli; il volume segue il bus "SFX".

var streams := {}
var pool: Array[AudioStreamPlayer] = []
var next := 0
var recent := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f in ResourceLoader.list_directory("res://assets/sfx"):
		if f.ends_with(".wav"):
			streams[f.get_basename()] = load("res://assets/sfx/" + f)
	for i in 32:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		pool.append(p)

func play(n: String, db := 0.0, pitch := 1.0, var_ := 0.06) -> void:
	if not streams.has(n):
		return
	# lo stesso suono non si accumula più di 3 volte nello stesso istante
	var now := Time.get_ticks_msec()
	var r: Array = recent.get(n, [])
	r = r.filter(func(t): return now - t < 45)
	if r.size() >= 3:
		return
	r.append(now)
	recent[n] = r
	var p := pool[next]
	next = (next + 1) % pool.size()
	p.stream = streams[n]
	p.volume_db = db
	p.pitch_scale = maxf(0.05, pitch * (1.0 + randf_range(-var_, var_)) * clampf(G.ts * 0.6 + 0.4, 0.4, 1.0))
	p.play()
