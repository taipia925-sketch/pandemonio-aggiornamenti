extends Node
## Musica a strati: ogni brano ha tre strati della stessa lunghezza (base, ritmo, melodia) che suonano insieme.
## L'intensità alza o abbassa gli strati; durante il colpo finale la musica si ferma e poi riparte.

var layers: Array[AudioStreamPlayer] = []
var cur := ""
var intensity := 0.0
var target := 0.0
var stop_t := 0.0
var duck := 1.0
const LAYERS := ["base", "ritmo", "melodia"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		layers.append(p)

func play(id: String) -> void:
	if id == cur and layers[0].playing:
		return
	cur = id
	for i in 3:
		var path := "res://assets/music/%s_%s.ogg" % [id, LAYERS[i]]
		if not ResourceLoader.exists(path):
			layers[i].stop()
			continue
		var s: AudioStreamOggVorbis = load(path)
		s.loop = true
		layers[i].stream = s
	for p in layers:
		if p.stream:
			p.play(0.0)
	_apply()

func set_intensity(v: float) -> void:
	target = v

func stop_for(d: float) -> void:
	stop_t = d
	for p in layers:
		p.stream_paused = true

func _process(dt: float) -> void:
	if stop_t > 0.0:
		stop_t -= dt
		if stop_t <= 0.0:
			for p in layers:
				p.stream_paused = false
			duck = 0.0
		return
	duck = minf(1.0, duck + dt * 0.8)
	intensity = move_toward(intensity, target, dt * 0.5)
	_apply()

func _apply() -> void:
	var v := [1.0, clampf(0.45 + intensity, 0.0, 1.0), clampf(intensity * 1.6 - 0.3, 0.0, 1.0)]
	if cur == "menu":
		v = [1.0, 0.8, 0.6 + 0.4 * intensity]
	for i in 3:
		layers[i].volume_db = linear_to_db(maxf(0.0005, v[i] * duck)) - 3.0
