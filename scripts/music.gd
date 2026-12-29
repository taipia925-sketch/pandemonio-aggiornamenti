extends Node
## Musica: un brano stereo completo per il menu e uno per ogni mondo (tools/musica/brani.py).
## Ogni brano ha intro, drop, pausa, salita e secondo drop; l'intro suona una volta, poi il giro riparte dal primo
## drop (LOOP_AT, in secondi) senza stacchi. Durante il colpo finale la musica si ferma e poi riparte.

## inizio del giro di ogni brano (secondi), scritto da tools/musica/brani.py
const LOOP_AT := {
	"menu": 15.483877551020408, "stazione": 12.8, "fonderia": 13.714285714285714,
	"ghiacciaio": 13.913038548752834, "giungla": 11.034489795918367, "citta": 15.483877551020408,
}

var player: AudioStreamPlayer
var cur := ""
var intensity := 0.0
var stop_t := 0.0
var duck := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.bus = "Music"
	add_child(player)

func play(id: String) -> void:
	if id == cur and player.playing:
		return
	cur = id
	var path := "res://assets/music/%s.ogg" % id
	if not ResourceLoader.exists(path):
		player.stop()
		return
	var s: AudioStreamOggVorbis = load(path)
	s.loop = true
	s.loop_offset = float(LOOP_AT.get(id, 0.0))
	player.stream = s
	player.play(0.0)
	duck = 1.0
	_apply()

## Rimasta per compatibilità: il brano ha già la sua dinamica (pausa e salita), l'intensità non cambia più gli strati.
func set_intensity(v: float) -> void:
	intensity = v

func stop_for(d: float) -> void:
	stop_t = d
	player.stream_paused = true

func _process(dt: float) -> void:
	if stop_t > 0.0:
		stop_t -= dt
		if stop_t <= 0.0:
			player.stream_paused = false
			duck = 0.0
		return
	if duck < 1.0:
		duck = minf(1.0, duck + dt * 0.8)
		_apply()

func _apply() -> void:
	player.volume_db = linear_to_db(maxf(0.0005, duck)) - 3.0
