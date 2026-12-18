extends Node
# Junta o estado de todo nó do grupo "persistente" num JSON só.

const VERSAO := 1
const AUTOSAVE_S := 30.0

var caminho := "user://save.json"
var automatico := false  # Principal liga; sem janela (testes) fica desligado
var _bloqueado := false  # save de versão mais nova: não sobrescrever
var _desde_o_ultimo := 0.0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		caminho = "user://save_teste_%d.json" % OS.get_process_id()  # nunca o save de verdade

func _process(dt: float) -> void:
	_desde_o_ultimo += dt
	if automatico and _desde_o_ultimo >= AUTOSAVE_S:
		salvar()

func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_WM_CLOSE_REQUEST and automatico:
		salvar()

func salvar() -> Error:
	_desde_o_ultimo = 0.0
	if _bloqueado:
		Eventos.aviso.emit("Save de outra versão: não vou sobrescrever")
		return ERR_UNAUTHORIZED
	var sistemas := {}
	for no in get_tree().get_nodes_in_group("persistente"):
		sistemas[String(no.id_save())] = no.salvar()
	# grava ao lado e só depois troca: se cair a luz no meio, o save antigo continua inteiro
	var tmp := caminho.get_basename() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		Eventos.aviso.emit("Não consegui salvar")
		return FileAccess.get_open_error()
	var gravou := f.store_string(JSON.stringify({"versao": VERSAO, "semente": Jogo.semente, "sistemas": sistemas}))
	f.close()
	if not gravou:
		Eventos.aviso.emit("Não consegui salvar")
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(caminho))

# 0 = não tem save que dê pra usar.
func semente_salva() -> int:
	return int(_ler().get("semente", 0))

func carregar() -> bool:
	var d := _ler()
	if d.is_empty() or int(d["semente"]) != Jogo.semente:
		return false
	for no in get_tree().get_nodes_in_group("persistente"):
		no.carregar(d["sistemas"].get(String(no.id_save()), {}))
	return true

# Guarda o save atual ao lado e começa outro mundo.
func novo(semente: int) -> void:
	if FileAccess.file_exists(caminho):
		_guardar_copia("anterior")
	_bloqueado = false
	Jogo.semente = semente
	Jogo.tempo = 0.0

func _ler() -> Dictionary:
	_bloqueado = false
	if not FileAccess.file_exists(caminho):
		return {}
	var json := JSON.new()
	var ok := json.parse(FileAccess.get_file_as_string(caminho)) == OK
	if not ok or not json.data is Dictionary or not json.data.has_all(["versao", "semente", "sistemas"]):
		_guardar_copia("quebrado")
		return {}
	if int(json.data["versao"]) != VERSAO:
		_bloqueado = true
		return {}
	return json.data

func _guardar_copia(nome: String) -> void:
	DirAccess.rename_absolute(ProjectSettings.globalize_path(caminho),
		ProjectSettings.globalize_path("%s_%s.json" % [caminho.get_basename(), nome]))
