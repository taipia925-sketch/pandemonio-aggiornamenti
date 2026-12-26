extends Node
## Stato globale: versione, impostazioni, tempo di gioco (fermo immagine e rallentatore).

const VERSION := "0.1.0"
const PHASE := "Fase 1 · Sensazione"

var font_ui: Font
var font_title: Font
var settings := {"shake": 1.0, "flash": true, "rumble": true, "deadzone": 0.18, "fullscreen": false}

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

func _ready() -> void:
	font_ui = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	font_title = load("res://assets/fonts/Bungee-Regular.ttf")
	load_settings()
	print("Pandemonio v", VERSION)
	process_mode = Node.PROCESS_MODE_ALWAYS

func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK:
		for k in settings.keys():
			settings[k] = c.get_value("settings", k, settings[k])
	apply_window()

func save_settings() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		return   # le prove automatiche non toccano le impostazioni del giocatore
	var c := ConfigFile.new()
	for k in settings.keys():
		c.set_value("settings", k, settings[k])
	c.save("user://settings.cfg")

func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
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
