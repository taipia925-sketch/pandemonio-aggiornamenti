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
	http.request_completed.connect(_on_info)
	var url := OS.get_environment("PANDEMONIO_UPDATE_URL")
	if url == "":
		url = MANIFEST % REPO
	http.request(url, ["User-Agent: Pandemonio-updater", "Cache-Control: no-cache"])

## Avanzamento dello scaricamento: x = byte scaricati, y = totale (0 se il server non lo dice).
func progress() -> Vector2:
	if http == null or not downloading:
		return Vector2.ZERO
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
		var now := http.get_downloaded_bytes()
		var sp := float(now - _dl_last) / _dl_t
		dl_speed = sp if dl_speed <= 0.0 else lerpf(dl_speed, sp, 0.3)
		_dl_last = now
		_dl_t = 0.0

func _start_dl() -> void:
	downloading = true
	dl_speed = 0.0
	_dl_last = 0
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
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return   # offline o nessuna versione pubblicata: si gioca normalmente
	var j = JSON.parse_string(body.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY or not j.has("versione"):
		return
	var ver: String = str(j.versione).trim_prefix("v")
	if not newer(ver, G.VERSION):
		return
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
		_get_apk(url, ver)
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
func _apk_file(ver: String) -> String:
	return "user://update/Pandemonio_%s.apk" % ver

func _get_apk(url: String, ver: String) -> void:
	var dest := _apk_file(ver)
	if FileAccess.file_exists(dest) and FileAccess.get_file_as_bytes(dest).size() > 1000000:
		_apk_ready(ver)      # già scaricata in una partita precedente
		return
	status = "Scarico l'aggiornamento %s…" % ver
	http.request_completed.disconnect(_on_info)
	http.request_completed.connect(_on_apk.bind(ver))
	http.timeout = 900.0
	http.download_file = ProjectSettings.globalize_path(dest + ".part")
	_start_dl()
	http.request(url, ["User-Agent: Pandemonio-updater"])

func _on_apk(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray, ver: String) -> void:
	downloading = false
	var part := _apk_file(ver) + ".part"
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(part))
		status = ""
		return
	DirAccess.rename_absolute(ProjectSettings.globalize_path(part), ProjectSettings.globalize_path(_apk_file(ver)))
	_apk_ready(ver)

func _apk_ready(ver: String) -> void:
	apk_path = ProjectSettings.globalize_path(_apk_file(ver))
	ready_ver = ver
	status = "Aggiornamento %s pronto: si apre l'installazione" % ver

## Apre la schermata "Installa" di Android con l'APK scaricata.
func _install_apk() -> bool:
	if apk_path == "" or not FileAccess.file_exists(apk_path):
		return _fail("file scaricato non trovato")
	var err := OK
	if fake_android:
		print("PROVA: aprirei l'installazione di ", apk_path, " (", FileAccess.get_file_as_bytes(apk_path).size(), " byte)")
	else:
		err = OS.shell_open(apk_path)
	status = "Aggiornamento %s: tocca qui per installarlo" % ready_ver
	if err != OK:
		status = "Aggiornamento %s: non riesco ad aprire l'installazione (tocca per riprovare)" % ready_ver
	return err == OK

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
	for f in DirAccess.get_files_at("user://update"):
		if f.begins_with("Pandemonio_") and (f.ends_with(".apk") or f.ends_with(".part")):
			var v := f.trim_prefix("Pandemonio_").get_slice(".apk", 0)
			if f.ends_with(".part") or not newer(v, G.VERSION):
				DirAccess.remove_absolute(ProjectSettings.globalize_path("user://update/" + f))
	var exe := _exe()
	var old_path := exe.get_base_dir().path_join(exe.get_file().get_basename() + ".old." + exe.get_extension())
	if FileAccess.file_exists(old_path):
		DirAccess.remove_absolute(old_path)
