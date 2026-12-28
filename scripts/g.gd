extends Node
## Stato globale: versione, impostazioni, tempo di gioco (fermo immagine e rallentatore).

const VERSION := "7.0.1"

var font_ui: Font
var font_title: Font
var settings := {"vol_master": 0.8, "vol_music": 0.7, "vol_sfx": 0.9, "shake": 1.0, "flash": true, "rumble": true, "deadzone": 0.18, "fullscreen": true, "numbers": false, "v": 18,
	"phones": OS.has_feature("android"), "phone_code": "", "ricettario": ""}

# Tempo della simulazione
var hitstop := 0.0        # secondi reali di fermo immagine rimasti
var slow_t := 0.0         # secondi reali di rallentatore rimasti
var slow_scale := 1.0
var ts := 1.0             # scala attuale (si avvicina dolcemente)
var sim_time := 0.0
var real_time := 0.0

var space: PhysicsDirectSpaceState2D
var fx: Node2D            # effetti normali (fumo, bossoli, detriti, numeri)
var fx_add: Node2D        # effetti luminosi (scintille, lampi, anelli)
var cam: Node             # camera con scosse
var hud: Control
var dbg := {"unstuck": 0, "cards_taken": {}, "combos_seen": {}, "errors": 0}

func _ready() -> void:
	font_ui = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	font_title = load("res://assets/fonts/Bungee-Regular.ttf")
	_make_buses()
	load_settings()
	print("Pandemonio v", VERSION)
	process_mode = Node.PROCESS_MODE_ALWAYS

func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK:
		for k in settings.keys():
			settings[k] = c.get_value("settings", k, settings[k])
		# dalla 1.8 si gioca a schermo intero (prima partiva in finestra): lo si imposta una volta sola
		if int(c.get_value("settings", "v", 0)) < 18:
			settings.fullscreen = true
			settings.v = 18
			save_settings()
	apply_window()
	apply_audio()

func apply_audio() -> void:
	for pair in [["Master", "vol_master"], ["Music", "vol_music"], ["SFX", "vol_sfx"]]:
		var bi := AudioServer.get_bus_index(pair[0])
		if bi < 0:
			continue
		var v: float = settings[pair[1]]
		AudioServer.set_bus_mute(bi, v <= 0.001)
		AudioServer.set_bus_volume_db(bi, linear_to_db(maxf(v, 0.001)) + (-5.0 if pair[0] == "Master" else 0.0))

func save_settings() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		return   # le prove automatiche non toccano le impostazioni del giocatore
	var c := ConfigFile.new()
	for k in settings.keys():
		c.set_value("settings", k, settings[k])
	c.save("user://settings.cfg")

func apply_window() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().size() > 0:
		return
	if settings.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	elif DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)

func freeze(d: float) -> void:
	hitstop = maxf(hitstop, d)

func slowmo(scale: float, dur: float) -> void:
	if slow_t <= 0.0 or scale <= slow_scale:
		slow_scale = scale
	slow_t = maxf(slow_t, dur)

func reset_time() -> void:
	hitstop = 0.0; slow_t = 0.0; slow_scale = 1.0; ts = 1.0

## Avanza il tempo reale e restituisce il passo della simulazione (0 durante il fermo immagine).
func advance(real_dt: float) -> float:
	real_time += real_dt
	if hitstop > 0.0:
		hitstop -= real_dt
		return 0.0
	var target := 1.0
	if slow_t > 0.0:
		slow_t -= real_dt
		target = slow_scale
	# entra di colpo nel rallentatore, ne esce dolcemente
	if target < ts:
		ts = target
	else:
		ts = minf(target, ts + real_dt * 4.0)
	var dt := real_dt * ts
	sim_time += dt
	return dt

func flash_on() -> bool:
	return settings.flash

func _make_buses() -> void:
	for n in ["Music", "SFX"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, n)
			AudioServer.set_bus_send(i, "Master")
	if AudioServer.get_bus_effect_count(0) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, lim)
