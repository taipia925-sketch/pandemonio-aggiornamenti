extends Node
## Telefoni come controller: il gioco ospita una piccola pagina web (HTTP) e un server WebSocket sulla rete locale.
## Chi apre l'indirizzo dal browser del telefono (Android o iPhone, nessuna app da installare), inserisce il codice
## e il nome, e diventa un joystick virtuale (vedi Pads.virt) identico a un joystick standard per il gioco.
## Nessun servizio su internet: tutto passa dal Wi-Fi locale (o dall'hotspot del telefono che ospita il gioco).
##
## Rete separata dal gioco: questo nodo traduce i messaggi in tasti e assi di Pads e basta.

const PROTO := 1
const PORT_FIRST := 8080
const PORT_LAST := 8098
const MAX_PHONES := 4
const HELD_TIMEOUT := 0.6      # nessun messaggio per tanto tempo con tasti premuti: si rilascia tutto
const DEAD_TIMEOUT := 6.0      # nessun messaggio per tanto tempo: connessione morta
const LOST_GRACE := 1.5        # dopo tanto tempo scollegato il gioco va in "joystick scollegato"
const FORGET_AFTER := 900.0    # una sessione scollegata da 15 minuti si dimentica

signal changed

var enabled := false
var running := false
var port := 0
var code := ""
var addresses: Array = []      # indirizzi IPv4 locali, il primo è quello da mostrare
var last_error := ""
var ip_override := ""          # solo per le prove automatiche
var http := TCPServer.new()
var wss := TCPServer.new()
var http_conns: Array = []     # {"tcp", "buf", "t"}
var pending: Array = []        # websocket non ancora presentati: {"ws", "t"}
var sessions := {}             # id client -> sessione
var bad_tries := {}            # ip -> {"n", "until"}
var files := {}                # percorso -> [byte, tipo]
var clock := 0.0
var _st_t := 0.0
var _ip_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100   # prima del gioco: gli input arrivano prima del passo fisico
	Pads.virt_rumble.connect(_on_rumble)
	_load_files()
	code = str(G.settings.get("phone_code", ""))
	if code.length() != 4:
		new_code()
	var args := OS.get_cmdline_user_args()
	var want: bool = G.settings.get("phones", OS.has_feature("android"))
	var tests := args.size() > 0
	if tests:
		want = args.has("--phones")
		for a in args:
			if a.begins_with("--phone-code="):
				code = a.get_slice("=", 1)
			if a.begins_with("--phone-ip="):
				ip_override = a.get_slice("=", 1)
	if want:
		set_enabled(true)

func new_code() -> void:
	code = "%04d" % randi_range(1000, 9999)
	G.settings["phone_code"] = code
	G.save_settings()
	changed.emit()

func set_enabled(on: bool) -> void:
	enabled = on
	if on and not running:
		start()
	elif not on and running:
		stop()

func url() -> String:
	if addresses.is_empty() or port == 0:
		return ""
	return "http://%s:%d" % [addresses[0], port]

func qr_text() -> String:
	return url() + "/?c=" + code

# ------------------------------------------------------------------ avvio e arresto

func start() -> bool:
	stop()
	clock = Time.get_ticks_msec() / 1000.0
	last_error = ""
	var p := PORT_FIRST if port == 0 else port
	var tried := 0
	while tried < 10:
		if http.listen(p, "*") == OK:
			if wss.listen(p + 1, "*") == OK:
				port = p
				running = true
				_refresh_ip()
				changed.emit()
				return true
			http.stop()
		p += 2
		if p > PORT_LAST:
			p = PORT_FIRST
		tried += 1
	last_error = "Non riesco ad aprire la porta di rete"
	running = false
	changed.emit()
	return false

func stop() -> void:
	for c in http_conns:
		c.tcp.disconnect_from_host()
	http_conns.clear()
	for pw in pending:
		pw.ws.close()
	pending.clear()
	for s in sessions.values():
		if s.ws != null:
			s.ws.close(1001, "server")
			s.ws = null
		_offline(s)
	http.stop()
	wss.stop()
	running = false
	changed.emit()

## Ritorno dall'app in pausa (Android): se il sistema ha chiuso le connessioni si riapre sulla stessa porta e
## con lo stesso codice, così i telefoni si ricollegano da soli.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and enabled:
		# l'app era in pausa: i messaggi arrivati nel frattempo non vanno contati come silenzio
		clock = Time.get_ticks_msec() / 1000.0
		for se in sessions.values():
			se.rx_t = clock
		if not running or not http.is_listening() or not wss.is_listening():
			start()
		_refresh_ip()

func _refresh_ip() -> void:
	if ip_override != "":
		if addresses != [ip_override]:
			addresses = [ip_override]
			changed.emit()
		return
	var best: Array = []
	var other: Array = []
	for itf in IP.get_local_interfaces():
		var nm: String = str(itf.get("name", "")).to_lower()
		for a in itf.get("addresses", []):
			var ad := str(a)
			if not _private_v4(ad):
				continue
			if nm.begins_with("docker") or nm.begins_with("veth") or nm.begins_with("br-") or nm.begins_with("rmnet") or nm.begins_with("tun"):
				continue
			if nm.begins_with("wlan") or nm.begins_with("swlan") or nm.begins_with("ap") or nm.begins_with("wl") or nm.contains("wi-fi") or nm.begins_with("eth") or nm.begins_with("en"):
				best.append(ad)
			else:
				other.append(ad)
	# l'hotspot del telefono (192.168.x.1 su swlan/ap) va bene come le altre reti
	best.append_array(other)
	if best.is_empty():
		for a in IP.get_local_addresses():
			if _private_v4(str(a)):
				best.append(str(a))
	if best != addresses:
		addresses = best
		changed.emit()

static func _private_v4(a: String) -> bool:
	if a.contains(":"):
		return false
	var p := a.split(".")
	if p.size() != 4:
		return false
	var x := int(p[0]); var y := int(p[1])
	return x == 10 or (x == 192 and y == 168) or (x == 172 and y >= 16 and y <= 31)

# ------------------------------------------------------------------ file della pagina

func _load_files() -> void:
	var list := {
		"/": ["res://web/controller.html", "text/html; charset=utf-8"],
		"/manifest.webmanifest": ["res://web/manifest.webmanifest", "application/manifest+json"],
		"/icon.png": ["res://web/icon192.bin", "image/png"],
		"/nosleep.mp4": ["res://web/nosleep.bin", "video/mp4"],
	}
	for k in list.keys():
		var f := FileAccess.open(list[k][0], FileAccess.READ)
		if f == null:
			push_warning("phones: manca " + list[k][0])
			continue
		var b := f.get_buffer(f.get_length())
		if k == "/":
			b = b.get_string_from_utf8().replace("__PROTO__", str(PROTO)).replace("__VERSION__", G.VERSION).to_utf8_buffer()
		files[k] = [b, list[k][1]]

# ------------------------------------------------------------------ ciclo

func _physics_process(_dt: float) -> void:
	if not running:
		return
	# orologio reale: i tempi di rete non devono dipendere dal rallentatore del gioco né dai fotogrammi
	var now := Time.get_ticks_msec() / 1000.0
	var dt := now - clock if clock > 0.0 else 0.0
	clock = now
	_http_step()
	_ws_accept()
	_ws_step(dt)
	_st_t -= dt
	if _st_t <= 0.0:
		_st_t = 0.5
		_send_status()
	_ip_t -= dt
	if _ip_t <= 0.0:
		_ip_t = 5.0
		_refresh_ip()

func _http_step() -> void:
	while http.is_connection_available():
		var t := http.take_connection()
		if http_conns.size() > 24:
			t.disconnect_from_host()
			continue
		http_conns.append({"tcp": t, "buf": PackedByteArray(), "t": clock})
	for c in http_conns.duplicate():
		var tcp: StreamPeerTCP = c.tcp
		tcp.poll()
		if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED or clock - c.t > 5.0:
			tcp.disconnect_from_host()
			http_conns.erase(c)
			continue
		var n := tcp.get_available_bytes()
		if n > 0:
			var r := tcp.get_partial_data(n)
			if r[0] == OK:
				c.buf.append_array(r[1])
		if c.buf.size() > 8192:
			_reply(tcp, 413, "text/plain", "troppo grande".to_utf8_buffer())
			http_conns.erase(c)
			continue
		var s: String = c.buf.get_string_from_ascii()
		if s.contains("\r\n\r\n"):
			var line := s.get_slice("\r\n", 0)
			var parts := line.split(" ")
			var path := parts[1] if parts.size() > 1 else "/"
			path = path.get_slice("?", 0)
			if parts[0] != "GET" and parts[0] != "HEAD":
				_reply(tcp, 405, "text/plain", "metodo".to_utf8_buffer())
			elif files.has(path):
				_reply(tcp, 200, files[path][1], files[path][0] if parts[0] == "GET" else PackedByteArray())
			elif path == "/ping":
				_reply(tcp, 200, "text/plain", ("pandemonio " + G.VERSION).to_utf8_buffer())
			else:
				_reply(tcp, 404, "text/plain", "non trovato".to_utf8_buffer())
			http_conns.erase(c)

func _reply(tcp: StreamPeerTCP, status: int, ctype: String, body: PackedByteArray) -> void:
	var reason: String = {200: "OK", 404: "Not Found", 405: "Method Not Allowed", 413: "Too Large"}.get(status, "OK")
	var h := "HTTP/1.1 %d %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\nX-WS-Port: %d\r\n\r\n" % [status, reason, ctype, body.size(), port + 1]
	tcp.set_no_delay(true)
	tcp.put_data(h.to_utf8_buffer())
	if body.size() > 0:
		tcp.put_data(body)
	tcp.disconnect_from_host()

func _ws_accept() -> void:
	while wss.is_connection_available():
		var t := wss.take_connection()
		t.set_no_delay(true)
		if pending.size() > 16:
			t.disconnect_from_host()
			continue
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = 16384
		ws.outbound_buffer_size = 16384
		var ae := ws.accept_stream(t)
		if ae != OK:
			continue
		pending.append({"ws": ws, "t": clock, "ip": t.get_connected_host()})

func _ws_step(_dt: float) -> void:
	# connessioni appena aperte: aspettano il messaggio di presentazione
	for pw in pending.duplicate():
		var ws: WebSocketPeer = pw.ws
		ws.poll()
		var stt := ws.get_ready_state()
		if stt == WebSocketPeer.STATE_CLOSED or clock - pw.t > 8.0:
			ws.close()
			pending.erase(pw)
			continue
		while stt == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
			var m = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if typeof(m) == TYPE_DICTIONARY and m.get("t", "") == "hello":
				pending.erase(pw)
				_hello(ws, m, pw.ip)
				break
	for s in sessions.values():
		var ws: WebSocketPeer = s.ws
		if ws == null:
			if not s.online and clock - s.off_t > LOST_GRACE and not s.lost_sent:
				s.lost_sent = true
				Pads.virt_lost(s.dev)
			continue
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			s.ws = null
			_offline(s)
			continue
		var got := false
		while ws.get_available_packet_count() > 0:
			got = true
			var m = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if typeof(m) == TYPE_DICTIONARY:
				_message(s, m)
		if got:
			s.rx_t = clock
		elif s.held and clock - s.rx_t > HELD_TIMEOUT:
			Pads.virt_release(s.dev)    # il telefono tace: nessun tasto deve restare premuto
			s.held = false
		if clock - s.rx_t > DEAD_TIMEOUT:
			ws.close(4000, "timeout")
			s.ws = null
			_offline(s)
	# sessioni dimenticate
	for id in sessions.keys():
		var s: Dictionary = sessions[id]
		if not s.online and clock - s.off_t > FORGET_AFTER:
			Pads.virt_remove(s.dev)
			sessions.erase(id)
			changed.emit()

func _offline(s: Dictionary) -> void:
	if s.online:
		s.online = false
		s.off_t = clock
		s.lost_sent = false
		s.held = false
		s.ready = false
		Pads.virt_release(s.dev)
		changed.emit()

func _send(ws: WebSocketPeer, d: Dictionary) -> void:
	if ws != null and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(d))

func _hello(ws: WebSocketPeer, m: Dictionary, ip: String) -> void:
	var b: Dictionary = bad_tries.get(ip, {"n": 0, "until": 0.0})
	if clock < b.until:
		_send(ws, {"t": "err", "why": "wait", "s": int(ceil(b.until - clock))})
		ws.close(4003, "wait")
		return
	if int(m.get("v", 0)) != PROTO:
		_send(ws, {"t": "err", "why": "version"})
		ws.close(4002, "version")
		return
	if str(m.get("code", "")).strip_edges() != code:
		b.n += 1
		if b.n >= 5:
			b.until = clock + 15.0; b.n = 0
		bad_tries[ip] = b
		_send(ws, {"t": "err", "why": "code"})
		ws.close(4001, "code")
		return
	bad_tries.erase(ip)
	var id := str(m.get("id", "")).left(40)
	if id.length() < 6:
		id = "x" + str(randi())
	var nm := _clean_name(str(m.get("name", "")))
	var s: Dictionary = sessions.get(id, {})
	if s.is_empty():
		var used := []
		for o in sessions.values():
			used.append(o.dev)
		var online := 0
		for o in sessions.values():
			if o.online: online += 1
		if online >= MAX_PHONES:
			_send(ws, {"t": "err", "why": "full"})
			ws.close(4004, "full")
			return
		# posto libero: se tutti i 4 numeri sono di sessioni scollegate, si libera la più vecchia
		var dev := -1
		for k in MAX_PHONES:
			if not used.has(Pads.VIRT_BASE + k):
				dev = Pads.VIRT_BASE + k
				break
		if dev < 0:
			var old_id := ""
			for oid in sessions.keys():
				if not sessions[oid].online and (old_id == "" or sessions[oid].off_t < sessions[old_id].off_t):
					old_id = oid
			dev = sessions[old_id].dev
			Pads.virt_remove(dev)
			sessions.erase(old_id)
		s = {"id": id, "dev": dev, "ws": null, "online": false, "off_t": 0.0, "rx_t": clock, "lost_sent": false,
			"held": false, "ready": false, "seq": -1, "join": true}
		sessions[id] = s
	elif s.ws != null:
		# stesso telefono collegato due volte (pagina ricaricata, seconda scheda): vince l'ultima connessione
		_send(s.ws, {"t": "err", "why": "replaced"})
		s.ws.close(4005, "replaced")
	s.name = nm
	s.ws = ws
	s.online = true
	s.rx_t = clock
	s.seq = -1
	s.join = true
	Pads.virt_add(s.dev, nm)
	Pads.virt[s.dev]["join"] = true
	_send(ws, {"t": "welcome", "dev": s.dev, "name": nm, "ver": G.VERSION})
	changed.emit()
	_send_status()

func _clean_name(n: String) -> String:
	var out := ""
	for ch in n.strip_edges():
		if ch.unicode_at(0) >= 32 and not ch in ["<", ">", "\\", "\""]:
			out += ch
	out = out.strip_edges().left(12)
	if out == "":
		out = "Telefono"
	return out

func _message(s: Dictionary, m: Dictionary) -> void:
	match str(m.get("t", "")):
		"in":
			var seq := int(m.get("s", 0))
			# i messaggi arrivano in ordine (TCP); il numero serve solo a scartare doppioni dopo un ricollegamento
			if seq == s.seq:
				return
			s.seq = seq
			var ax: Array = m.get("a", [])
			Pads.virt_set(s.dev, int(m.get("b", 0)), ax)
			var any := int(m.get("b", 0)) != 0
			for v in ax:
				if absf(float(v)) > 0.05: any = true
			s.held = any
		"ping":
			_send(s.ws, {"t": "pong", "c": m.get("c", 0)})
		"ready":
			s.ready = bool(m.get("v", false))
			changed.emit()
			_send_status()
		"name":
			s.name = _clean_name(str(m.get("name", "")))
			Pads.virt_add(s.dev, s.name)
			changed.emit()
		"bye":
			# il giocatore esce davvero: niente attesa del ricollegamento
			s.ws.close(1000, "bye")
			s.ws = null
			_offline(s)
			s.lost_sent = true
			Pads.virt_remove(s.dev)
			sessions.erase(s.id)
			changed.emit()

func session_of_dev(dev: int) -> Dictionary:
	for s in sessions.values():
		if s.dev == dev:
			return s
	return {}

func is_ready_dev(dev: int) -> bool:
	return session_of_dev(dev).get("ready", false)

func clear_ready() -> void:
	for s in sessions.values():
		s.ready = false
	_send_status()

func online_count() -> int:
	var n := 0
	for s in sessions.values():
		if s.online: n += 1
	return n

## Il telefono mostra il numero del giocatore, il colore e cosa sta succedendo nel gioco.
func _send_status() -> void:
	var main = get_tree().current_scene
	if main == null or not ("slots" in main):
		return
	for s in sessions.values():
		if s.ws == null:
			continue
		var slot := 0
		var col := Color(0.6, 0.6, 0.65)
		for i in main.slots.size():
			var sl = main.slots[i]
			if sl != null and not sl.cpu and sl.dev == s.dev:
				slot = i + 1
				col = main.COLORS[sl.color]
		_send(s.ws, {"t": "st", "g": main.state, "p": slot, "c": "#" + col.to_html(false), "r": s.ready,
			"mode": main.mode, "full": slot == 0 and main.state == "lobby" and main.humans() >= main.max_humans()})

func _on_rumble(dev: int, strength: float, dur: float) -> void:
	var s := session_of_dev(dev)
	if not s.is_empty() and s.ws != null:
		_send(s.ws, {"t": "rumble", "s": snappedf(strength, 0.01), "d": int(dur * 1000.0)})
