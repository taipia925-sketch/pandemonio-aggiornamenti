extends Node
## Aggiornamento automatico: legge aggiornamento.json nel repository GitHub delle versioni, scarica lo zip in background
## e, quando si è nella scelta giocatori, sostituisce l'eseguibile e riavvia il gioco.
## Funziona da qualunque rete: basta una connessione a internet. Senza rete non fa nulla.
## Su Android scarica la nuova APK e apre la schermata di installazione del telefono (Android chiede sempre
## una conferma: basta toccare "Installa"). Se la si chiude, si riapre toccando l'avviso in basso.

const REPO := "taipia925-sketch/pandemonio-aggiornamenti"
const MANIFEST := "https://raw.githubusercontent.com/%s/main/aggiornamento.json"

var status := ""          # testo mostrato nel menu
var ready_ver := ""       # versione scaricata e pronta da installare
var zip_path := ""
var applying := false
var apk_path := ""        # Android: APK scaricata, pronta da installare
var fake_android := OS.get_environment("PANDEMONIO_FAKE_ANDROID") != ""   # solo per le prove sul computer
var http: HTTPRequest
var downloading := false  # scaricamento in corso: il menu mostra la barra
var dl_speed := 0.0       # byte al secondo, media mobile
var _dl_last := 0
var _dl_t := 0.0
var info_url := ""
var last_log := ""        # ultimo esito, mostrato in piccolo nel menu sul telefono
var checking := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cleanup_old()
	if not OS.has_feature("template") and OS.get_environment("PANDEMONIO_UPDATE_URL") == "":
		return   # nell'editor non si aggiorna
	if OS.get_cmdline_user_args().size() > 0 and OS.get_environment("PANDEMONIO_UPDATE_URL") == "":
		return   # prove automatiche
	if REPO.begins_with("OWNER/") and OS.get_environment("PANDEMONIO_UPDATE_URL") == "":
		return
	http = HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	info_url = OS.get_environment("PANDEMONIO_UPDATE_URL")
	if info_url == "":
		info_url = MANIFEST % REPO
	_check()
	# se il gioco resta aperto, ricontrolla ogni 10 minuti (prima si controllava solo all'avvio)
	var t := Timer.new()
	t.wait_time = 600.0
	t.autostart = true
	t.timeout.connect(func():
		if (OS.has_feature("android") or fake_android) and ready_ver == "" and not downloading and not checking and apk_url == "":
			_check())
	add_child(t)

func _check() -> void:
	checking = true
	if not http.request_completed.is_connected(_on_info):
		http.request_completed.connect(_on_info)
	http.download_file = ""
	http.timeout = 20.0
	if http.request(info_url, ["User-Agent: Pandemonio-updater", "Cache-Control: no-cache"]) != OK:
		checking = false

## Avanzamento dello scaricamento: x = byte scaricati, y = totale (0 se il server non lo dice).
func progress() -> Vector2:
	if http == null or not downloading:
		return Vector2.ZERO
	if apk_url != "":
		return Vector2(apk_off + maxi(0, http.get_downloaded_bytes()), apk_total)
	return Vector2(http.get_downloaded_bytes(), maxi(0, http.get_body_size()))

## Secondi che mancano, stimati dalla velocità media (-1 se ancora non si sa).
func eta() -> float:
	var p := progress()
	if p.y <= 0.0 or dl_speed < 1000.0:
		return -1.0
	return (p.y - p.x) / dl_speed

func _process(dt: float) -> void:
	if not downloading or http == null:
		return
	_dl_t += dt
	if _dl_t >= 0.5:
		var now := int(progress().x)
		var sp := maxf(0.0, float(now - _dl_last)) / _dl_t
		dl_speed = sp if dl_speed <= 0.0 else lerpf(dl_speed, sp, 0.3)
		_dl_last = now
		_dl_t = 0.0

func _start_dl() -> void:
	downloading = true
	dl_speed = 0.0
	_dl_last = int(progress().x)
	_dl_t = 0.0

func _exe() -> String:
	return OS.get_executable_path()

static func newer(a: String, b: String) -> bool:
	## true se la versione a è più recente di b ("0.1.10" > "0.1.9")
	var pa := a.trim_prefix("v").split(".")
	var pb := b.trim_prefix("v").split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false

func _on_info(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	checking = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_log("controllo aggiornamenti non riuscito (risultato %d, codice %d)" % [result, code])
		return   # offline o nessuna versione pubblicata: si gioca normalmente
	var j = JSON.parse_string(body.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY or not j.has("versione"):
		return
	var ver: String = str(j.versione).trim_prefix("v")
	if not newer(ver, G.VERSION):
		_log("nessun aggiornamento: ultima %s, installata %s" % [ver, G.VERSION])
		return
	_log("trovato aggiornamento %s (installata %s)" % [ver, G.VERSION])
	var key := "linux"
	if OS.get_name() == "Windows":
		key = "windows"
	elif OS.has_feature("android") or fake_android:
		key = "android"
	var url: String = str(j.get(key, ""))
	if url == "":
		return
	DirAccess.make_dir_recursive_absolute("user://update")
	if key == "android":
		_get_apk(url, ver, int(j.get("android_size", 0)), str(j.get("android_sha256", "")))
		return
	status = "Scarico l'aggiornamento %s…" % ver
	zip_path = ProjectSettings.globalize_path("user://update/update.zip")
	http.request_completed.disconnect(_on_info)
	http.request_completed.connect(_on_zip.bind(ver))
	http.timeout = 600.0
	http.download_file = zip_path
	_start_dl()
	http.request(url, ["User-Agent: Pandemonio-updater"])

func _on_zip(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray, ver: String) -> void:
	downloading = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		status = ""
		return
	ready_ver = ver
	status = "Aggiornamento %s pronto: si installa ora" % ver

# ------------------------------------------------------------------ Android
## L'APK si scarica a pezzi da 4 MB (richieste "Range"): se il gioco viene chiuso o messo in secondo piano,
## alla volta dopo riprende da dove era rimasto invece di ricominciare da zero.
const CHUNK := 4 * 1048576
var apk_url := ""
var apk_ver := ""
var apk_total := 0        # byte totali (dal manifesto o dal server)
var apk_sha := ""         # sha256 atteso (dal manifesto), vuoto se non c'è
var apk_off := 0          # byte già scritti nel file .part
var fails := 0
var bad_sha := 0          # quante volte il file intero è arrivato rovinato
var wait_perm := false    # aperte le impostazioni "installa app sconosciute": al ritorno si riprova

func _apk_file(ver: String) -> String:
	return "user://update/Pandemonio_%s.apk" % ver

func _flen(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0
	var n := f.get_length()
	f.close()
	return n

func _get_apk(url: String, ver: String, total := 0, sha := "") -> void:
	apk_url = url
	apk_ver = ver
	apk_total = total
	apk_sha = sha.to_lower()
	var dest := _apk_file(ver)
	var n := _flen(dest)
	if n > 1000000 and (total <= 0 or n == total):
		_log("APK %s già scaricata (%d byte)" % [ver, n])
		_apk_ready(ver)
		return
	if n > 0:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dest))
	if http.request_completed.is_connected(_on_info):
		http.request_completed.disconnect(_on_info)
	if not http.request_completed.is_connected(_on_chunk):
		http.request_completed.connect(_on_chunk)
	http.timeout = 120.0
	http.download_file = ""
	apk_off = _flen(dest + ".part")
	if total > 0 and apk_off > total:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dest + ".part"))
		apk_off = 0
	_log("scarico APK %s da byte %d" % [ver, apk_off])
	status = ("Riprendo lo scaricamento dell'aggiornamento %s…" if apk_off > 0 else "Scarico l'aggiornamento %s…") % ver
	_start_dl()
	_next_chunk()

func _next_chunk() -> void:
	if apk_total > 0 and apk_off >= apk_total:
		_apk_done()
		return
	var end := apk_off + CHUNK - 1
	if apk_total > 0:
		end = mini(end, apk_total - 1)
	var err := http.request(apk_url, ["User-Agent: Pandemonio-updater", "Range: bytes=%d-%d" % [apk_off, end]])
	if err != OK:
		_chunk_fail("richiesta non partita (%d)" % err)

func _on_chunk(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or (code != 206 and code != 200):
		_chunk_fail("rete (risultato %d, codice %d)" % [result, code])
		return
	var part := ProjectSettings.globalize_path(_apk_file(apk_ver) + ".part")
	if code == 200:
		# il server ha ignorato "Range" e ha mandato tutto il file
		if apk_off != 0:
			_log("il server ha mandato il file intero: riparto da zero")
		var fw := FileAccess.open(part, FileAccess.WRITE)
		if fw == null:
			_chunk_fail("non riesco a scrivere il file")
			return
		fw.store_buffer(body)
		fw.close()
		apk_off = body.size()
		if apk_total <= 0:
			apk_total = apk_off
	else:
		for h in headers:
			if h.to_lower().begins_with("content-range:") and h.contains("/"):
				var t := int(h.get_slice("/", 1).strip_edges())
				if t > 0:
					apk_total = t
		var fa := FileAccess.open(part, FileAccess.READ_WRITE if FileAccess.file_exists(part) else FileAccess.WRITE)
		if fa == null:
			_chunk_fail("non riesco a scrivere il file")
			return
		fa.seek(apk_off)
		fa.store_buffer(body)
		fa.close()
		apk_off += body.size()
	fails = 0
	if apk_total > 0 and apk_off >= apk_total:
		_apk_done()
	else:
		_next_chunk()

func _chunk_fail(why: String) -> void:
	fails += 1
	_log("pezzo non scaricato: %s (tentativo %d)" % [why, fails])
	var wait := 3.0 if fails <= 5 else 60.0
	status = "Scaricamento dell'aggiornamento %s interrotto (%s): riprovo tra %d s" % [apk_ver, why, int(wait)]
	get_tree().create_timer(wait, true).timeout.connect(func():
		status = "Riprendo lo scaricamento dell'aggiornamento %s…" % apk_ver
		_next_chunk())

func _sha256(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		ctx.update(f.get_buffer(1048576))
	f.close()
	return ctx.finish().hex_encode()

func _apk_done() -> void:
	downloading = false
	var dest := _apk_file(apk_ver)
	var part := ProjectSettings.globalize_path(dest + ".part")
	if apk_sha != "":
		var got := _sha256(part)
		if got != apk_sha:
			_log("APK rovinata: sha %s invece di %s" % [got.left(16), apk_sha.left(16)])
			DirAccess.remove_absolute(part)
			apk_off = 0
			bad_sha += 1
			if bad_sha >= 3:
				# tre volte rovinato: si smette e si riprova al prossimo controllo (10 min o al riavvio)
				status = "Aggiornamento %s: il file arriva rovinato, riprovo più tardi" % apk_ver
				apk_url = ""
				bad_sha = 0
				return
			status = "Aggiornamento %s scaricato rovinato: lo riscarico" % apk_ver
			_start_dl()
			get_tree().create_timer(3.0, true).timeout.connect(_next_chunk)
			return
	DirAccess.rename_absolute(part, ProjectSettings.globalize_path(dest))
	_log("APK %s scaricata e controllata (%d byte)" % [apk_ver, _flen(dest)])
	_apk_ready(apk_ver)

func _apk_ready(ver: String) -> void:
	apk_path = ProjectSettings.globalize_path(_apk_file(ver))
	ready_ver = ver
	status = "Aggiornamento %s pronto: si apre l'installazione" % ver

## 1 = Android permette a Pandemonio di installare app, 0 = no, -1 = non si sa (si prova comunque).
func _can_install() -> int:
	if not Engine.has_singleton("AndroidRuntime"):
		return -1
	var act = Engine.get_singleton("AndroidRuntime").getActivity()
	if act == null:
		return -1
	var pm = act.getPackageManager()
	if pm == null:
		return -1
	var r = pm.canRequestPackageInstalls()
	if typeof(r) != TYPE_BOOL:
		return -1
	return 1 if r else 0

## Apre la pagina di Android "Installa app sconosciute" già sulla voce di Pandemonio.
func _open_perm_settings() -> bool:
	if not Engine.has_singleton("AndroidRuntime"):
		return false
	var act = Engine.get_singleton("AndroidRuntime").getActivity()
	if act == null:
		return false
	var Intent = JavaClassWrapper.wrap("android.content.Intent")
	if Intent == null:
		return false
	var it = Intent.parseUri("package:%s#Intent;action=android.settings.MANAGE_UNKNOWN_APP_SOURCES;launchFlags=0x10000000;end" % act.getPackageName(), 0)
	if it == null:
		return false
	act.startActivity(it)
	return true

## Apre la schermata "Installa" di Android con l'APK scaricata.
func _install_apk() -> bool:
	if apk_path == "" or not FileAccess.file_exists(apk_path):
		return _fail("file scaricato non trovato")
	var err := OK
	if fake_android:
		print("PROVA: aprirei l'installazione di ", apk_path, " (", FileAccess.get_file_as_bytes(apk_path).size(), " byte)")
	else:
		var perm := _can_install()
		_log("permesso di installare app: %d" % perm)
		if perm == 0:
			wait_perm = true
			if _open_perm_settings():
				status = "Attiva \"Consenti da questa fonte\" per Pandemonio e torna qui: l'installazione parte da sola"
				return true
			status = "Aggiornamento %s: attiva \"Installa app sconosciute\" per Pandemonio nelle impostazioni, poi tocca qui" % ready_ver
			return false
		err = OS.shell_open(apk_path)
	status = "Aggiornamento %s: tocca qui per installarlo" % ready_ver
	if err != OK:
		_log("apertura dell'installazione non riuscita: %d" % err)
		status = "Aggiornamento %s: non riesco ad aprire l'installazione (tocca per riprovare)" % ready_ver
	return err == OK

func _notification(what: int) -> void:
	# tornati nel gioco dalle impostazioni o dalla schermata di installazione chiusa
	if what == NOTIFICATION_APPLICATION_RESUMED and apk_path != "" and wait_perm:
		if _can_install() == 1:
			wait_perm = false
			_install_apk()

## Registro degli aggiornamenti (user://update/registro.txt), utile per capire cosa è andato storto.
func _log(m: String) -> void:
	var line := "%s  %s" % [Time.get_datetime_string_from_system(), m]
	last_log = "%s  %s" % [Time.get_time_string_from_system().left(5), m]
	print("[aggiornamento] ", line)
	DirAccess.make_dir_recursive_absolute("user://update")
	var p := "user://update/registro.txt"
	var old := FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""
	var lines := (old + line + "\n").split("\n", false)
	if lines.size() > 200:
		lines = lines.slice(lines.size() - 200)
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(lines) + "\n")
		f.close()

## Android: l'avviso in basso è stato toccato (l'installazione era stata chiusa).
func retry_install() -> void:
	if apk_path != "":
		_install_apk()

## Chiamato dal menu quando si può riavviare senza interrompere una partita.
func apply() -> bool:
	if ready_ver == "" or applying:
		return false
	if apk_path != "":
		return _install_apk()
	applying = true
	var exe := _exe()
	var dir := exe.get_base_dir()
	var zr := ZIPReader.new()
	if zr.open(zip_path) != OK:
		return _fail("archivio danneggiato")
	var inner := ""
	for f in zr.get_files():
		if f.get_file() == exe.get_file():
			inner = f
	if inner == "":
		return _fail("eseguibile non trovato nell'archivio")
	var data := zr.read_file(inner)
	zr.close()
	var new_path := dir.path_join(exe.get_file().get_basename() + ".new." + exe.get_extension())
	var old_path := dir.path_join(exe.get_file().get_basename() + ".old." + exe.get_extension())
	var fa := FileAccess.open(new_path, FileAccess.WRITE)
	if fa == null:
		return _fail("la cartella del gioco non è scrivibile: spostala su Desktop o Documenti")
	fa.store_buffer(data)
	fa.close()
	if FileAccess.file_exists(old_path):
		DirAccess.remove_absolute(old_path)
	# un eseguibile in uso si può rinominare (anche su Windows), non sovrascrivere
	if DirAccess.rename_absolute(exe, old_path) != OK:
		DirAccess.remove_absolute(new_path)
		return _fail("non riesco a sostituire il gioco")
	if DirAccess.rename_absolute(new_path, exe) != OK:
		DirAccess.rename_absolute(old_path, exe)
		return _fail("non riesco a sostituire il gioco")
	if OS.get_name() != "Windows":
		OS.execute("chmod", ["+x", exe])
	DirAccess.remove_absolute(zip_path)
	OS.create_process(exe, OS.get_cmdline_args())
	get_tree().quit()
	return true

func _fail(why: String) -> bool:
	status = "Aggiornamento non riuscito: " + why
	applying = false
	ready_ver = ""
	return false

func _cleanup_old() -> void:
	# APK di versioni già installate (o vecchie): via
	var fl := DirAccess.get_files_at("user://update") if DirAccess.dir_exists_absolute("user://update") else PackedStringArray()
	for f in fl:
		if f.begins_with("Pandemonio_") and (f.ends_with(".apk") or f.ends_with(".part")):
			var v := f.trim_prefix("Pandemonio_").get_slice(".apk", 0)
			if not newer(v, G.VERSION):   # un .part di una versione nuova resta: si riprende da lì
				DirAccess.remove_absolute(ProjectSettings.globalize_path("user://update/" + f))
	var exe := _exe()
	var old_path := exe.get_base_dir().path_join(exe.get_file().get_basename() + ".old." + exe.get_extension())
	if FileAccess.file_exists(old_path):
		DirAccess.remove_absolute(old_path)
