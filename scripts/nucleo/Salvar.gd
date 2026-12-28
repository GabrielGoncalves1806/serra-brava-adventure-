extends Node
# Junta o estado de todo nó do grupo "persistente" num JSON só. Cada partida tem o seu arquivo.

const VERSAO := 2  # 2 = a ilha de 256 m; o save guarda o bloco pela posição no mapa
const COM_MAR := 3  # a mesma coisa, com algo fora da ilha de casa. O jogo de antes do mapa maior só abre a 2, então ela continua valendo enquanto der
const ABRE := [VERSAO, COM_MAR]
const AUTOSAVE_S := 30.0

var antigo := "user://save.json"  # de antes das partidas; vale como mais uma
var pasta := "user://partidas"
var caminho := antigo  # o da partida aberta
var nome := ""
var automatico := false  # Principal liga; sem janela (testes) fica desligado
var do_jogo := String(ProjectSettings.get_setting("application/config/version", ""))  # quem faz o APK carimba; "" no projeto
var _bloqueado := false  # save de versão mais nova: não sobrescrever
var _desde_o_ultimo := 0.0
var _visita := {}  # o retrato da ilha de um amigo, enquanto se está nela
var _era := []     # caminho e nome da minha, pra depois

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		antigo = "user://save_teste_%d.json" % OS.get_process_id()  # nunca o save de verdade
		pasta = "user://partidas_teste_%d" % OS.get_process_id()
		caminho = antigo

func _process(dt: float) -> void:
	_desde_o_ultimo += dt
	if automatico and _desde_o_ultimo >= AUTOSAVE_S:
		salvar()

func _notification(o_que: int) -> void:
	# no celular o app vai pro fundo e o sistema pode matar sem avisar
	if o_que in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED] and automatico:
		salvar()

func salvar() -> Error:
	_desde_o_ultimo = 0.0
	if not Jogo.mando:  # a ilha é de um amigo: quem salva é ele, e aqui não se escreve nada
		return OK
	if Carregando.atual != null:  # a partida ainda está pela metade: não pode entrar por cima da boa
		return ERR_BUSY
	if _bloqueado:
		Eventos.aviso.emit("Save de outra versão: não vou sobrescrever")
		return ERR_UNAUTHORIZED
	var tudo := JSON.stringify(retrato())
	# grava ao lado e só depois troca: se cair a luz no meio, o save antigo continua inteiro
	var tmp := caminho.get_basename() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		Eventos.aviso.emit("Não consegui salvar")
		return FileAccess.get_open_error()
	var gravou := f.store_string(tudo)
	f.close()
	if not gravou:
		Eventos.aviso.emit("Não consegui salvar")
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(caminho))

# A partida inteira, como está agora: o que vai pro arquivo, e pra quem chega na ilha.
func retrato() -> Dictionary:
	var sistemas := {}
	for no in get_tree().get_nodes_in_group("persistente"):
		var dele: Dictionary = no.salvar()
		if not dele.is_empty() or not no.is_in_group("so_se_tem"):  # quem nunca recebeu visita grava igual a sempre
			sistemas[String(no.id_save())] = dele
	return {"versao": COM_MAR if _saiu_de_casa(sistemas) else VERSAO, "mapa": Mundo.ATE - Mundo.DE, "jogo": do_jogo, "nome": nome, "semente": Jogo.semente, "sistemas": sistemas}

# A próxima ilha a abrir é a de um amigo, que veio pela rede. d: o retrato(), já passado por JSON. Daqui até acabar_visita(), nada se escreve no disco.
func receber(d: Dictionary) -> void:
	if _era.is_empty():
		_era = [caminho, nome]
	Jogo.mando = false
	_visita = d
	caminho = ""
	nome = _nome_de(d)
	_bloqueado = false
	Jogo.semente = int(d["semente"])
	Jogo.tempo = 0.0

# Com a ilha do amigo ainda na cena não faz nada: senão o autosave gravaria ela por cima da minha. A Principal chama ao sair.
func acabar_visita() -> void:
	if Jogo.mando or Jogo.jogador != null:
		return
	caminho = _era[0]
	nome = _era[1]
	_era = []
	_visita = {}
	Jogo.semente = 0
	Jogo.mando = true

# Tem bloco, construção, item no chão, planta, barco, corpo ou gente fora da ilha de casa?
static func _saiu_de_casa(sistemas: Dictionary) -> bool:
	return not fora_de_casa(sistemas).is_empty()

# O lugar [x, y, z] de tudo que está fora da ilha de casa. Sistema novo que guarda lugar no mundo entra aqui: é daqui que se sabe que ilhas levantar antes de abrir.
static func fora_de_casa(sistemas: Dictionary) -> Array:
	var onde: Array = [sistemas.get("jogador", {}).get("pos", [Mundo.MEIO, 0, Mundo.MEIO])]
	onde.append_array(sistemas.get("construcoes", {}).get("lista", []).map(func(c: Array) -> Array: return c.slice(1, 4)))
	onde.append_array(sistemas.get("drops", {}).get("itens", []).map(func(i: Array) -> Array: return i.slice(2, 5)))
	onde.append_array(sistemas.get("pomar", {}).get("lista", []).map(func(pe: Array) -> Array: return [pe[1] + Mundo.MEIO, pe[2], pe[3] + Mundo.MEIO]))
	onde.append_array(sistemas.get("barcos", {}).get("lista", []).map(func(b: Array) -> Array: return [b[0], 0, b[1]]))
	onde.append_array(sistemas.get("tocas", {}).get("faltando", []).map(func(t: Array) -> Array: return [t[0] + Mundo.MEIO, t[1], t[2] + Mundo.MEIO]))
	onde.append_array(sistemas.get("caidos", {}).get("lista", []).map(func(c: Array) -> Array: return [c[0] + Mundo.MEIO, c[1], c[2] + Mundo.MEIO]))
	for v: Dictionary in sistemas.get("visitantes", {}).get("lista", []):
		onde.append(v["jogador"]["pos"])
	var cama: Array = sistemas.get("sono", {}).get("cama", [])
	if cama.size() == 3:
		onde.append([cama[0] + Mundo.MEIO, cama[1], cama[2] + Mundo.MEIO])
	var mundo: Dictionary = sistemas.get("mundo", {})
	var objetos: Dictionary = sistemas.get("objetos", {})
	var fora: Array[int] = []  # índice de bloco ou de árvore: quase todos são de casa, e isto roda a cada vez que se salva
	for lista: Array in [objetos.get("removidos", []), objetos.get("frutas", [])]:
		for par: Array in lista:
			if par[0] >= Mundo.CASA:
				fora.append(int(par[0]))
	for lista: Array in [mundo.get("diferencas", []), mundo.get("corrente", [])]:
		for k in range(0, lista.size(), 2):
			if lista[k] >= Mundo.CASA:
				fora.append(int(lista[k]))
	for i in fora:
		var p := Mundo.lugar(i)
		onde.append([p.x, p.y, p.z])
	return onde.filter(func(p: Array) -> bool: return not Mundo.em_casa(floori(p[0]), floori(p[2])))

# O mesmo, da partida que vai abrir. Quase sempre nada saiu de casa, e aí nem precisa entender o arquivo.
func fora_do_arquivo(semente: int) -> Array:
	var sistemas := sistemas_do_arquivo(semente)
	return fora_de_casa(sistemas) if not sistemas.is_empty() else []

# Tudo que ela guarda, se tem algo fora de casa; {} = não tem, ou não é desta ilha.
func sistemas_do_arquivo(semente: int) -> Dictionary:
	if not Jogo.mando:
		return _visita["sistemas"] if int(_visita["semente"]) == semente and int(_visita["versao"]) == COM_MAR else {}
	if not FileAccess.file_exists(caminho) or not FileAccess.get_file_as_string(caminho).contains("\"versao\":%d" % COM_MAR):
		return {}
	var d := _decifrar(caminho)
	return d["sistemas"] if not d.is_empty() and int(d["semente"]) == semente else {}

# 0 = não tem save que dê pra usar.
func semente_salva() -> int:
	return int(_ler().get("semente", 0))

func carregar() -> bool:
	var d := _ler()
	if d.is_empty() or int(d["semente"]) != Jogo.semente:
		return false
	_abrir_nela(d)
	return true

# O mesmo, com a tela de carregar na frente. fora: ver Berco.nascer; respira: chamado entre um sistema e outro
func carregar_em_passos(fora: Callable, respira: Callable) -> bool:
	var d := _ler()
	if d.is_empty() or int(d["semente"]) != Jogo.semente:
		return false
	await _abrir_nela(d, fora, respira)
	return true

static func _sem_parar() -> void:
	pass

func _abrir_nela(d: Dictionary, fora: Callable = Berco.na_hora, respira: Callable = _sem_parar) -> void:
	if do_jogo != "" and String(d.get("jogo", "")) != do_jogo:
		_copiar_como_estava(".antes")
		if not d.has("mapa"):  # de quando o mundo era só a ilha: esta cópia nenhuma versão seguinte troca
			_copiar_como_estava(".mapa_pequeno")
	if Jogo.arquipelago != null:
		Jogo.arquipelago.preparar(d["sistemas"])
	await respira.call()
	if Jogo.masmorras != null:
		await Jogo.masmorras.preparar(d["sistemas"], fora)
	await respira.call()
	if Jogo.ravinas != null:
		await Jogo.ravinas.preparar(d["sistemas"], fora)
	await respira.call()
	for no in get_tree().get_nodes_in_group("persistente"):
		no.carregar(d["sistemas"].get(String(no.id_save()), {}))
		await respira.call()

# Todas as que existem, da última jogada pra mais velha. Só lê: quebrada ou de outra versão vem com serve = false.
func partidas() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var arquivos: Array[String] = []
	if FileAccess.file_exists(antigo):
		arquivos.append(antigo)
	for f in DirAccess.get_files_at(pasta) if DirAccess.dir_exists_absolute(pasta) else PackedStringArray():
		if f.ends_with(".json") and not f.ends_with("_quebrado.json"):
			arquivos.append(pasta + "/" + f)
	for a in arquivos:
		var d := _decifrar(a)
		var serve := not d.is_empty() and int(d["versao"]) in ABRE
		var tempo: float = d["sistemas"].get("jogo", {}).get("tempo", 0.0) if serve else 0.0
		lista.append({"caminho": a, "nome": _nome_de(d), "dia": int(tempo / Dados.const_("dia_segundos")) + 1,
			"quando": FileAccess.get_modified_time(a), "serve": serve})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["quando"] > b["quando"])
	return lista

# Mundo novo, num arquivo que ainda não existe. Só grava quando o jogo salvar.
func comecar(novo_nome: String, semente: int) -> void:
	acabar_visita()
	DirAccess.make_dir_recursive_absolute(pasta)
	var n := 1
	while FileAccess.file_exists("%s/ilha_%d.json" % [pasta, n]):
		n += 1
	caminho = "%s/ilha_%d.json" % [pasta, n]
	nome = novo_nome
	_bloqueado = false
	Jogo.semente = semente
	Jogo.tempo = 0.0

# Aponta pra partida; quem lê o resto é carregar(), com o mundo montado.
func abrir(qual: String) -> bool:
	acabar_visita()
	var d := _decifrar(qual)
	if d.is_empty() or not int(d["versao"]) in ABRE:
		return false
	caminho = qual
	nome = _nome_de(d)
	_bloqueado = false
	Jogo.semente = int(d["semente"])
	return true

# Vai pra lixeira do sistema, pra dar pra buscar se foi sem querer.
func apagar(qual: String) -> void:
	if not Jogo.mando:
		return
	var inteiro := ProjectSettings.globalize_path(qual)
	if DisplayServer.get_name() == "headless" or OS.move_to_trash(inteiro) != OK:
		DirAccess.remove_absolute(inteiro)

func _nome_de(d: Dictionary) -> String:
	var n := String(d.get("nome", ""))
	return n if n != "" else "Primeira ilha"

# O conteúdo do arquivo, ou {} se não dá pra entender. Não mexe em nada.
func _decifrar(qual: String) -> Dictionary:
	if not FileAccess.file_exists(qual):
		return {}
	var json := JSON.new()
	var ok := json.parse(FileAccess.get_file_as_string(qual)) == OK
	return json.data if ok and json.data is Dictionary and json.data.has_all(["versao", "semente", "sistemas"]) else {}

func _ler() -> Dictionary:
	_bloqueado = false
	if not Jogo.mando:
		return _visita
	var d := _decifrar(caminho)
	if d.is_empty():
		if FileAccess.file_exists(caminho):
			_guardar_copia("quebrado")
	elif not int(d["versao"]) in ABRE:
		_bloqueado = true
		return {}
	return d

func _guardar_copia(fim: String) -> void:
	if not Jogo.mando:
		return
	DirAccess.rename_absolute(ProjectSettings.globalize_path(caminho),
		ProjectSettings.globalize_path("%s_%s.json" % [caminho.get_basename(), fim]))

# Outra versão do jogo gravou esta partida: guarda como estava. Não termina em .json, então não entra na lista.
func _copiar_como_estava(fim: String) -> void:
	if not Jogo.mando:
		return
	var pra := ProjectSettings.globalize_path(caminho.get_basename() + fim)
	# copia ao lado e só depois troca: se o jogo morrer no meio, a cópia que já existia continua inteira
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(caminho), pra + ".tmp") != OK or DirAccess.rename_absolute(pra + ".tmp", pra) != OK:
		Eventos.aviso.emit("Não consegui guardar a cópia da partida")
