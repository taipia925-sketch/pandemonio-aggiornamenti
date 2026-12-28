extends Node
## Dispositivi di gioco: qualsiasi joystick (riconosciuto da SDL oppure configurato a mano)
## e tastiera+mouse. Ogni dispositivo ha un id: >= 0 joystick, KB (-1) tastiera e mouse.

const KB := -1
const ACTS := ["jump", "shoot", "parry", "dash", "reload", "start", "ok", "back", "left", "right", "up", "down", "alt", "enter", "chr"]

signal device_connected(dev: int)
signal device_lost(dev: int)

# Mappatura standard SDL (Xbox, PlayStation, Switch Pro, 8BitDo, Logitech... tutti i "gamepad" riconosciuti).
# ["b", indice] = tasto, ["a", asse, segno, riposo] = asse oltre metà corsa.
const STD := {
	# i tasti scelti dal giocatore (nomi per posizione: A = sotto / Croce, B = destra / Cerchio,
	# X = sinistra / Quadrato, Y = sopra / Triangolo):
	#   levetta sinistra e frecce = muoversi · levetta destra = mirare
	#   Quadrato e R2 = sparare · Cerchio e L2 = parare · Croce, R1 e L1 = saltare
	"jump": [["b", JOY_BUTTON_A], ["b", JOY_BUTTON_RIGHT_SHOULDER], ["b", JOY_BUTTON_LEFT_SHOULDER]],
	"shoot": [["b", JOY_BUTTON_X], ["a", JOY_AXIS_TRIGGER_RIGHT, 1, 0.0]],
	"parry": [["b", JOY_BUTTON_B], ["a", JOY_AXIS_TRIGGER_LEFT, 1, 0.0]],
	"dash": [["b", JOY_BUTTON_LEFT_STICK]],  # solo con le carte dello scatto: si preme la levetta sinistra (L3)
	"reload": [],                           # nessun tasto: la ricarica è automatica
	"start": [["b", JOY_BUTTON_START]],
	"ok": [["b", JOY_BUTTON_A]],
	"back": [["b", JOY_BUTTON_B], ["b", JOY_BUTTON_BACK]],
	"alt": [["b", JOY_BUTTON_Y]],
	"chr": [["b", JOY_BUTTON_X]],          # solo nei menu: cambia personaggio (in partita X spara)
	"dpad": [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN],
	"move": [JOY_AXIS_LEFT_X, 1, JOY_AXIS_LEFT_Y, 1],
	"aim": [JOY_AXIS_RIGHT_X, 1, JOY_AXIS_RIGHT_Y, 1],
}

var custom := {}          # guid -> mappatura personalizzata (stesso formato di STD)
var test_pads := {}       # solo per i test automatici: dev -> {"name": String, "known": bool}
## Joystick virtuali (telefoni collegati via browser, vedi phones.gd): dev -> {"name", "b": {tasto: true}, "ax": {asse: valore}, "on": bool}
## Usano gli stessi numeri di tasti e assi dei joystick standard, quindi per il gioco sono joystick come gli altri.
const VIRT_BASE := 100
var virt := {}
var st := {}              # dev -> stato del fotogramma
var raw_latch := {}       # dev -> {tasto grezzo: true} premuti dall'ultimo poll
var kb_latch := {}        # tasto/mouse -> true premuti dall'ultimo poll
var capture_dev := -999
var raw_any := {}
var swallow := {}         # dev -> true: ignora i tasti finché non vengono rilasciati         # dev -> true se ha premuto un tasto qualsiasi nell'ultimo passo   # durante la configurazione i tasti di quel dispositivo non comandano il gioco

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_custom()
	Input.joy_connection_changed.connect(_on_joy)
	for d in Input.get_connected_joypads():
		_apply_raw(d)

func _on_joy(dev: int, connected: bool) -> void:
	if connected and not usable(dev):
		return
	if connected:
		_apply_raw(dev)
		device_connected.emit(dev)
	else:
		st.erase(dev)
		device_lost.emit(dev)

func _input(e: InputEvent) -> void:
	# il cursore si vede solo quando si usa il mouse: col joystick sparisce
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() > 2.0:
		if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif (e is InputEventJoypadButton and e.pressed) or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not OS.has_feature("android"):
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if e is InputEventJoypadButton and e.pressed:
		if not raw_latch.has(e.device):
			raw_latch[e.device] = {}
		raw_latch[e.device][e.button_index] = true
	elif e is InputEventKey and e.pressed and not e.echo:
		kb_latch[e.physical_keycode] = true
	elif e is InputEventMouseButton and e.pressed:
		kb_latch[-e.button_index] = true

# ---------------------------------------------------------------- dispositivi

## Sul telefono il tocco fa da mouse e Android mostra come "joystick" anche pezzi del telefono stesso
## (tasti del volume, sensore d'impronta, touchpad...). Lì giocano solo i joystick veri e i telefoni col codice.
var kb_player := not OS.has_feature("android")
const INTERNAL := ["gpio", "keys", "fingerprint", "uinput", "touch", "fpc", "goodix", "power", "volume", "headset",
	"sensor", "qwerty", "hall", "pmic", "stylus", "pen", "mouse", "trackpad", "keyboard", "ir remote", "virtual"]
const PADWORDS := ["pad", "controller", "joystick", "joy", "game", "xbox", "ps3", "ps4", "ps5", "dual", "sony", "nintendo",
	"switch", "8bitdo", "shanwan", "gamesir", "ipega", "flydigi", "logitech", "nacon", "razer", "hori", "powera", "mocute",
	"stadia", "luna", "moga", "kishi", "backbone", "steelseries", "nvidia", "wireless", "usb", "bluetooth"]

## Questo joystick va usato? Su Android si scartano i dispositivi interni del telefono.
func usable(dev: int) -> bool:
	if not OS.has_feature("android") or test_pads.has(dev) or virt.has(dev):
		return true
	return name_ok(Input.get_joy_name(dev), Input.is_joy_known(dev) or custom.has(Input.get_joy_guid(dev)))

## Il nome è quello di un joystick vero (e non di un pezzo del telefono)?
static func name_ok(name: String, known: bool) -> bool:
	var n := name.to_lower()
	for k in INTERNAL:
		if n.contains(k):
			return false
	if known:
		return true
	for k in PADWORDS:
		if n.contains(k):
			return true
	return false

func connected() -> Array:
	var out: Array = Input.get_connected_joypads().filter(usable)
	for d in virt.keys():
		if virt[d].on:
			out.append(d)
	for d in test_pads.keys():
		if not out.has(d):
			out.append(d)
	return out

func is_connected_dev(dev: int) -> bool:
	return dev == KB or connected().has(dev)

func guid(dev: int) -> String:
	if test_pads.has(dev):
		return "test-" + test_pads[dev].name
	if virt.has(dev):
		return "virtuale"
	return Input.get_joy_guid(dev)

func dev_name(dev: int) -> String:
	if dev == KB:
		return "Tastiera e mouse"
	if test_pads.has(dev):
		return test_pads[dev].name
	if virt.has(dev):
		return virt[dev].name
	var n := Input.get_joy_name(dev)
	return n if n != "" else "Joystick %d" % (dev + 1)

func is_known(dev: int) -> bool:
	if dev == KB:
		return true
	if test_pads.has(dev):
		return test_pads[dev].known
	if virt.has(dev):
		return true
	return Input.is_joy_known(dev)

## Il dispositivo si può usare: riconosciuto, oppure configurato a mano.
func is_ready(dev: int) -> bool:
	return is_known(dev) or custom.has(guid(dev))

## Stile delle icone: "ps", "xbox", "nin", "gen" (generico) o "kb".
func style(dev: int) -> String:
	if dev == KB:
		return "kb"
	if virt.has(dev):
		return "phone"
	var n := dev_name(dev).to_lower()
	for k in ["ps3", "ps4", "ps5", "dualsense", "dualshock", "playstation", "sony", "ps vita"]:
		if n.contains(k):
			return "ps"
	for k in ["nintendo", "switch", "joy-con", "pro controller"]:
		if n.contains(k):
			return "nin"
	if is_known(dev) and not custom.has(guid(dev)):
		return "xbox"
	return "gen"

func is_virtual(dev: int) -> bool:
	return virt.has(dev)

## Telefoni: i tasti sullo schermo hanno la loro scritta (X = RICARICA), quindi X non spara.
var PHONE_MAP := {}

func map_of(dev: int) -> Dictionary:
	if virt.has(dev):
		if PHONE_MAP.is_empty():
			PHONE_MAP = STD.duplicate(true)
			PHONE_MAP.shoot = [["a", JOY_AXIS_TRIGGER_RIGHT, 1, 0.0], ["b", JOY_BUTTON_RIGHT_SHOULDER], ["b", JOY_BUTTON_X]]
		return PHONE_MAP
	var g := guid(dev)
	if custom.has(g):
		return custom[g]
	return STD

# ---------------------------------------------------------------- lettura

## Una freccia della croce: un numero di tasto, oppure un'assegnazione ["b", ...] / ["a", ...] dalla configurazione.
func _dp_on(dev: int, x, lat: Dictionary) -> bool:
	if x is Array:
		return _bind_on(dev, x, lat)
	return _btn(dev, int(x))

func _btn(dev: int, i: int) -> bool:
	if virt.has(dev):
		return virt[dev].b.has(i)
	return Input.is_joy_button_pressed(dev, i)

func _axis(dev: int, a: int) -> float:
	if virt.has(dev):
		return virt[dev].ax.get(a, 0.0)
	return Input.get_joy_axis(dev, a)

## Telefoni: aggiunge / aggiorna / toglie un joystick virtuale.
func virt_add(dev: int, nm: String) -> void:
	var was: bool = virt.has(dev) and virt[dev].on
	if not virt.has(dev):
		virt[dev] = {"name": nm, "b": {}, "ax": {}, "on": true}
	virt[dev].name = nm
	virt[dev].on = true
	if not was:
		_on_joy(dev, true)

func virt_set(dev: int, buttons: int, axes: Array) -> void:
	if not virt.has(dev):
		return
	var v: Dictionary = virt[dev]
	var nb := {}
	for i in 16:
		if buttons & (1 << i):
			nb[i] = true
			if not v.b.has(i):
				# premuto e rilasciato prima del passo successivo: conta comunque
				if not raw_latch.has(dev):
					raw_latch[dev] = {}
				raw_latch[dev][i] = true
	v.b = nb
	for i in mini(axes.size(), 6):
		v.ax[i] = clampf(float(axes[i]), -1.0, 1.0)

## Rilascia tutto (connessione persa o messaggi fermi): niente tasti bloccati.
func virt_release(dev: int) -> void:
	if virt.has(dev):
		virt[dev].b = {}
		virt[dev].ax = {}

func virt_lost(dev: int) -> void:
	if virt.has(dev) and virt[dev].on:
		virt_release(dev)
		virt[dev].on = false
		_on_joy(dev, false)

func virt_remove(dev: int) -> void:
	virt_lost(dev)
	virt.erase(dev)

func _bind_on(dev: int, b: Array, latched: Dictionary) -> bool:
	if b[0] == "b":
		return _btn(dev, b[1]) or latched.has(b[1])
	var v := _axis(dev, b[1]) - float(b[3])
	return v * float(b[2]) > 0.5

func _stick(dev: int, m: Array, dz: float) -> Vector2:
	var v := Vector2(_axis(dev, m[0]) * float(m[1]), _axis(dev, m[2]) * float(m[3]))
	var l := v.length()
	if l < dz:
		return Vector2.ZERO
	# zona morta radiale con riscalatura: niente salti di valore all'uscita dalla zona morta
	return v / l * minf(1.0, (l - dz) / (1.0 - dz - 0.05))

## Chiamato una volta per passo fisico, prima della simulazione.
func poll() -> void:
	var devs := connected()
	devs.append(KB)
	var dz: float = G.settings.deadzone
	for dev in devs:
		var s: Dictionary = st.get(dev, {"btn": {}, "prev": {}, "move": Vector2.ZERO, "aim": Vector2.ZERO, "aim_on": false})
		s.prev = s.btn
		var b := {}
		if dev == KB:
			_poll_kb(b, s)
		elif dev == capture_dev:
			for a in ACTS:
				b[a] = false
			s.move = Vector2.ZERO
			s.aim_on = false
		else:
			var m := map_of(dev)
			var lat: Dictionary = raw_latch.get(dev, {})
			for a in ACTS:
				var on := false
				if m.has(a):
					for bind in m[a]:
						if _bind_on(dev, bind, lat):
							on = true
							break
				b[a] = on
			var mv := _stick(dev, m.move, dz)
			if m.has("dpad") and (m.dpad as Array).size() == 4:
				var dp: Array = m.dpad
				if _dp_on(dev, dp[0], lat): mv.x = -1.0
				if _dp_on(dev, dp[1], lat): mv.x = 1.0
				if _dp_on(dev, dp[2], lat): mv.y = -1.0
				if _dp_on(dev, dp[3], lat): mv.y = 1.0
			s.move = mv
			var am := _stick(dev, m.aim, maxf(dz, 0.25))
			s.aim_on = am != Vector2.ZERO
			if s.aim_on:
				s.aim = am.normalized()
			b.left = b.get("left", false) or mv.x < -0.6
			b.right = b.get("right", false) or mv.x > 0.6
			b.up = b.get("up", false) or mv.y < -0.6
			b.down = b.get("down", false) or mv.y > 0.6
		s.btn = b
		s.press = {}
		for a in ACTS:
			s.press[a] = b.get(a, false) and not s.prev.get(a, false)
		# un tasto premuto e rilasciato tra due passi conta comunque
		if dev != KB and dev != capture_dev and raw_latch.has(dev):
			var m2 := map_of(dev)
			for a in ACTS:
				if m2.has(a):
					for bind in m2[a]:
						if bind[0] == "b" and raw_latch[dev].has(bind[1]):
							s.press[a] = true
		if swallow.has(dev):
			for a in ACTS:
				s.press[a] = false
			var any := false
			for a in ACTS:
				if b.get(a, false): any = true
			if not any:
				swallow.erase(dev)
		st[dev] = s
	raw_any = {}
	for d in raw_latch.keys():
		raw_any[d] = true
	if not kb_latch.is_empty():
		raw_any[KB] = true
	raw_latch.clear()
	kb_latch.clear()

func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k) or kb_latch.has(k)

func _mouse(bi: MouseButton) -> bool:
	return Input.is_mouse_button_pressed(bi) or kb_latch.has(-bi)

func _poll_kb(b: Dictionary, s: Dictionary) -> void:
	var mx := 0.0
	if _key(KEY_A) or _key(KEY_LEFT): mx -= 1.0
	if _key(KEY_D) or _key(KEY_RIGHT): mx += 1.0
	var my := 0.0
	if _key(KEY_W) or _key(KEY_UP): my -= 1.0
	if _key(KEY_S) or _key(KEY_DOWN): my += 1.0
	s.move = Vector2(mx, my)
	b.jump = _key(KEY_SPACE)
	b.shoot = _mouse(MOUSE_BUTTON_LEFT)
	b.parry = _mouse(MOUSE_BUTTON_RIGHT)
	b.dash = _key(KEY_SHIFT)
	b.reload = false
	b.chr = _key(KEY_R)
	b.start = _key(KEY_ESCAPE)
	b.ok = _key(KEY_ENTER) or _key(KEY_KP_ENTER) or _key(KEY_SPACE)
	b.back = _key(KEY_ESCAPE) or _key(KEY_BACKSPACE)
	b.alt = _key(KEY_TAB)
	b.enter = _key(KEY_ENTER) or _key(KEY_KP_ENTER)
	b.left = mx < 0.0
	b.right = mx > 0.0
	b.up = my < 0.0
	b.down = my > 0.0
	s.aim_on = true   # la mira col mouse è calcolata dal giocatore

func get_state(dev: int) -> Dictionary:
	return st.get(dev, {"btn": {}, "press": {}, "prev": {}, "move": Vector2.ZERO, "aim": Vector2.ZERO, "aim_on": false})

func held(dev: int, a: String) -> bool:
	return get_state(dev).btn.get(a, false)

func pressed(dev: int, a: String) -> bool:
	return get_state(dev).get("press", {}).get(a, false)

## Qualsiasi tasto premuto su un joystick (anche non configurato): serve per entrare in partita.
func any_raw_press(dev: int) -> bool:
	return raw_any.has(dev)

signal virt_rumble(dev: int, strength: float, dur: float)

func rumble(dev: int, weak: float, strong: float, dur: float) -> void:
	if virt.has(dev):
		if G.settings.rumble:
			virt_rumble.emit(dev, maxf(weak, strong), dur)
		return
	if dev >= 0 and G.settings.rumble and not test_pads.has(dev):
		Input.start_joy_vibration(dev, clampf(weak, 0, 1), clampf(strong, 0, 1), dur)

# ---------------------------------------------------------------- salvataggio

func load_custom() -> void:
	var c := ConfigFile.new()
	if c.load("user://controller.cfg") == OK:
		for g in c.get_sections():
			custom[g] = c.get_value(g, "map", {})

func save_custom() -> void:
	var c := ConfigFile.new()
	for g in custom.keys():
		c.set_value(g, "map", custom[g])
	c.save("user://controller.cfg")

## Joystick configurato a mano: si legge il joystick "grezzo", senza la mappatura automatica.
## Se la mappatura automatica era sbagliata, alcuni tasti non arrivavano proprio al gioco: così arrivano tutti.
func raw_mode(dev: int) -> void:
	if test_pads.has(dev) or virt.has(dev) or dev < 0:
		return
	var g := guid(dev)
	if g != "":
		Input.remove_joy_mapping(g)

func _apply_raw(dev: int) -> void:
	var g := guid(dev)
	if custom.has(g) and bool((custom[g] as Dictionary).get("raw", false)):
		raw_mode(dev)

func set_custom(dev: int, m: Dictionary) -> void:
	custom[guid(dev)] = m
	save_custom()

func clear_custom(dev: int) -> void:
	custom.erase(guid(dev))
	save_custom()
