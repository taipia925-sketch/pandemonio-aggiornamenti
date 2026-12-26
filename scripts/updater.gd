extends Node
## Aggiornamento automatico: legge aggiornamento.json nel repository GitHub delle versioni, scarica lo zip in background
## e, quando si è nella scelta giocatori, sostituisce l'eseguibile e riavvia il gioco.
## Funziona da qualunque rete: basta una connessione a internet. Senza rete non fa nulla.

const REPO := "taipia925-sketch/pandemonio-aggiornamenti"
const MANIFEST := "https://raw.githubusercontent.com/%s/main/aggiornamento.json"

var status := ""          # testo mostrato nel menu
var ready_ver := ""       # versione scaricata e pronta da installare
var zip_path := ""
var applying := false
var http: HTTPRequest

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
	var url: String = str(j.get("windows" if OS.get_name() == "Windows" else "linux", ""))
	if url == "":
		return
	status = "Scarico l'aggiornamento %s…" % ver
	DirAccess.make_dir_recursive_absolute("user://update")
	zip_path = ProjectSettings.globalize_path("user://update/update.zip")
	http.request_completed.disconnect(_on_info)
	http.request_completed.connect(_on_zip.bind(ver))
	http.timeout = 600.0
	http.download_file = zip_path
	http.request(url, ["User-Agent: Pandemonio-updater"])

func _on_zip(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray, ver: String) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		status = ""
		return
	ready_ver = ver
	status = "Aggiornamento %s pronto: si installa ora" % ver

## Chiamato dal menu quando si può riavviare senza interrompere una partita.
func apply() -> bool:
	if ready_ver == "" or applying:
		return false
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
	var exe := _exe()
	var old_path := exe.get_base_dir().path_join(exe.get_file().get_basename() + ".old." + exe.get_extension())
	if FileAccess.file_exists(old_path):
		DirAccess.remove_absolute(old_path)
