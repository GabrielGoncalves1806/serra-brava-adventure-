extends Node
class_name Arquipelago
# Põe no mundo as outras ilhas, uma por vez e só quando alguém sai pro mar pra perto dela: quem fica em casa não paga nada por elas.
# A conta de levantar uma ilha roda fora da linha principal. Quando a partida aberta tem alguma coisa numa ilha, ela é levantada antes de abrir.

signal chegou(ilha: Ilha)

const COMECA_A := 270.0     # m da praia dela, pra quem está no barco ou saiu nadando
const NAO_PODE_FALTAR := 45.0  # se ainda não está pronta, espera
const OLHA_A_CADA := 0.5
const RECONHECE_EM := 20.0  # s depois de abrir: antes disso o jogo ainda está montando o que está em volta
const NO_ALTO := 4.5        # m do mirante
const DO_ALTO_SE_VE := 300.0

var aberta := false             # a partida já abriu: a ilha que chegar daqui em diante vem com as dungeons dela de pé
var prontas: Dictionary = {}    # id -> Ilha
var visitadas: Dictionary = {}  # id -> true: alguém já pisou
var _achados: Dictionary = {}   # id -> true: os baús dela já foram postos, e daí em diante são do save
var _rascunhos: Dictionary = {} # id -> Ilha que ninguém levantou: só diz a forma, pro mapa
var _fazendo: Dictionary = {}   # id -> {tarefa, ilha}
var _reconhecendo: Dictionary = {}  # o mesmo, da que ninguém pediu ainda: só pra saber onde vão as dungeons dela. Um por vez
var _reconhecidas: Dictionary = {}  # id -> true: uma vez por partida aberta
var _aberta_ha := 0.0
var _semente := 0
var _visao: VisaoMundo
var _objetos: Objetos
var _olha_em := 0.0
var _paralelo := DisplayServer.get_name() != "headless"

func montar(visao: VisaoMundo, objetos: Objetos, semente: int) -> void:
	_visao = visao
	_objetos = objetos
	_semente = semente
	add_to_group("persistente")

# Antes de tudo: a partida que vai abrir tem coisa numa ilha? Então ela já vai sendo levantada, junto com a de casa.
func adiantar(semente: int) -> void:
	_semente = semente
	var sistemas := Salvar.sistemas_do_arquivo(semente)
	Ilhas.tirar([])
	Ilhas.tirar(sem_lugar(semente, sistemas))
	Caminhos.de_novo()
	if _paralelo and not sistemas.is_empty():
		for info in _citadas(Salvar.fora_de_casa(sistemas)):
			_comecar(info)

# As ilhas novas que não entram nesta partida, porque alguém já tem alguma coisa no mar em que elas ficariam. Quem só está de passagem (a pessoa e o barco) atrapalha se a terra subiria embaixo dele.
# Olha de novo a cada vez que se abre: no dia em que o lugar estiver livre, a ilha entra, e daí em diante fica (é o "novas" do save).
static func sem_lugar(semente: int, sistemas: Dictionary) -> Array[String]:
	var nao: Array[String] = []
	if sistemas.is_empty():
		return nao
	var parado := sistemas.duplicate()
	parado.erase("jogador")
	parado.erase("barcos")
	parado.erase("visitantes")
	var passando: Array = Salvar.fora_de_casa({"jogador": sistemas.get("jogador", {}), "barcos": sistemas.get("barcos", {}), "visitantes": sistemas.get("visitantes", {})})
	for info in Ilhas.lista(semente):
		if not info["id"] in Ilhas.NOVAS or info["id"] in sistemas.get("arquipelago", {}).get("novas", []):
			continue
		var ilha := Ilha.new(info, semente)
		if not _dentro(info, Salvar.fora_de_casa(parado)).is_empty() or _dentro(info, passando).any(func(p: Array) -> bool:
			return ilha.ponto(floori(p[0]) - ilha.origem.x, floori(p[2]) - ilha.origem.y) > 0):
			nao.append(info["id"])
	return nao

# O que está no quadrado desta ilha. onde = [x, y, z] de cada coisa.
static func _dentro(info: Dictionary, onde: Array) -> Array:
	var dela := Rect2(Vector2(info["origem"]), Vector2.ONE * info["lado"])
	return onde.filter(func(p: Array) -> bool: return dela.has_point(Vector2(p[0], p[2])))

func _physics_process(dt: float) -> void:
	_olha_em -= dt
	if _olha_em > 0.0:
		return
	_olha_em = OLHA_A_CADA
	_reconhecer()
	for id: String in _fazendo.keys():
		if WorkerThreadPool.is_task_completed(_fazendo[id]["tarefa"]):
			_colher(id)
	for quem: Pessoa in Jogo.fauna._gente() if Jogo.fauna != null else []:
		var p := quem.corpo.position
		var no_mar := not Mundo.em_casa(floori(p.x), floori(p.z)) or quem is Jogador and quem.barco != null
		for info in Ilhas.lista(_semente):
			var falta := Ilhas.ate(info, p)
			if falta < NAO_PODE_FALTAR:
				garantir(info["id"])
				if Jogo.mando:
					_pisar(info, p, quem)
			elif falta < (COMECA_A if no_mar else _visao.alcance() if _paralelo else 0.0):  # no PC se enxerga longe: a mais perto já aparece de casa
				_comecar(info)

func _comecar(info: Dictionary) -> void:
	var id: String = info["id"]
	if prontas.has(id) or _fazendo.has(id):
		return
	if _reconhecendo.has(id):  # já está quase: é a mesma
		_fazendo[id] = _reconhecendo[id]
		_reconhecendo.erase(id)
		return
	var ilha := Ilha.new(info, _semente)
	var pedido := Berco.pedido(info) if aberta else {}
	if not _paralelo:
		_levantar(ilha, Salvar.do_jogo, pedido)
		_por(ilha)
		return
	_fazendo[id] = {"ilha": ilha, "tarefa": WorkerThreadPool.add_task(_levantar.bind(ilha, Salvar.do_jogo, pedido))}

# Fora da linha principal: a ilha, e as dungeons que ela tem que ter.
static func _levantar(ilha: Ilha, versao: String, pedido: Dictionary) -> void:
	ilha.trazer(versao)
	if not pedido.is_empty():
		Berco.construir(ilha, pedido)

func _colher(id: String) -> void:
	var ilha: Ilha = _fazendo[id]["ilha"]
	WorkerThreadPool.wait_for_task_completion(_fazendo[id]["tarefa"])
	_fazendo.erase(id)
	_por(ilha)

# Achar o lugar de uma dungeon numa ilha grande demora mais que a viagem de barco, num celular. Então isto se faz antes, com calma, enquanto se joga em casa: na partida em que falta alguma.
# O lugar vai pro save, e a ilha, pro disco: quando alguém for lá, só falta pôr a pedra.
func _reconhecer() -> void:
	if not aberta or not _paralelo:
		return
	_aberta_ha += OLHA_A_CADA
	for id: String in _reconhecendo.keys():
		if WorkerThreadPool.is_task_completed(_reconhecendo[id]["tarefa"]):
			WorkerThreadPool.wait_for_task_completion(_reconhecendo[id]["tarefa"])
			Jogo.masmorras.marcar(_reconhecendo[id]["ilha"])
			Jogo.ravinas.marcar(_reconhecendo[id]["ilha"])
			_reconhecendo.erase(id)
	if _aberta_ha < RECONHECE_EM or not _reconhecendo.is_empty() or not _fazendo.is_empty():
		return
	for info in Ilhas.lista(_semente):
		var pedido := Berco.pedido(info) if not prontas.has(info["id"]) and not _reconhecidas.has(info["id"]) else {}
		if not pedido.get("novas", []).is_empty() or pedido.get("ravina", {}).get("falta", false):
			var ilha := Ilha.new(info, _semente)
			_reconhecidas[info["id"]] = true
			_reconhecendo[info["id"]] = {"ilha": ilha, "tarefa": WorkerThreadPool.add_task(_levantar.bind(ilha, Salvar.do_jogo, pedido))}
			return

# Agora, custe o que custar: com as dungeons dela inteiras.
func garantir(id: String) -> void:
	for info in Ilhas.lista(_semente) if not prontas.has(id) else []:
		if info["id"] == id:
			_comecar(info)
	if _fazendo.has(id):
		_colher(id)
	if Jogo.masmorras != null and prontas.has(id):
		Jogo.masmorras.terminar(id)

# O que `adiantar` pediu já saiu das outras linhas? Antes disso, `garantir` faz a tela esperar parada.
func levantou() -> bool:
	return _fazendo.values().all(func(f: Dictionary) -> bool: return WorkerThreadPool.is_task_completed(f["tarefa"]))

# A ilha em que p está, se não é a de casa.
func garantir_em(p: Vector3) -> void:
	garantir(Ilhas.em(p).get("id", ""))

func _exit_tree() -> void:
	for tarefa: Dictionary in _fazendo.values() + _reconhecendo.values():
		WorkerThreadPool.wait_for_task_completion(tarefa["tarefa"])
	_fazendo.clear()
	_reconhecendo.clear()

func _por(ilha: Ilha) -> void:
	prontas[ilha.info["id"]] = ilha
	_visao.somar(ilha.trecho)
	_objetos.somar(ilha.objetos, ilha.por_chunk)
	if Jogo.mapa != null:
		Jogo.mapa.somar(ilha)
	for ponte in ilha.pontes:
		add_child(PonteDeCorda.new(ponte["de"], ponte["ate"], ponte["cai"]))
	for c in ilha.cogumelos:
		add_child(CogumeloGigante.new(c["pos"]) if c.has("gigante") else CogumeloMola.new(c["pos"], c["alto"], c["raio"]))
	chegou.emit(ilha)
	ilha.esquecer()

# Só quando alguém pisa lá: baú é construção, e com ela a ilha teria que ser levantada toda vez que a partida abre.
func _por_baus(ilha: Ilha) -> void:
	if _achados.has(ilha.info["id"]) or ilha.baus.is_empty():
		return
	_achados[ilha.info["id"]] = true
	for b: Dictionary in ilha.baus:
		Jogo.construcao.achado(&"bau", b["pos"], b["giro"])
		var bau: Bau = Jogo.fabrica.peca(Jogo.construcao.em(b["pos"]))
		for id: String in b["tem"]:
			bau.inserir(StringName(id), b["tem"][id])

func _pisar(info: Dictionary, p: Vector3, quem: Pessoa) -> void:
	var ilha: Ilha = prontas[info["id"]]
	if not visitadas.has(info["id"]) and Ilhas.em(p).get("id") == info["id"] and Jogo.mundo.bioma(p) != Terreno.Bioma.MAR and not (quem is Jogador and quem.barco != null):
		visitadas[info["id"]] = true
		_por_baus(ilha)
		Eventos.aviso.emit("Você chegou: %s" % info["nome"])
	if ilha.mirante != Vector3.INF and not visitadas.has(info["id"] + ":alto") and p.distance_to(ilha.mirante) < NO_ALTO:
		visitadas[info["id"] + ":alto"] = true
		Jogo.mapa.revelar(Vector2(p.x, p.z), DO_ALTO_SE_VE)
		Eventos.aviso.emit(_do_alto(info, p))

func _do_alto(info: Dictionary, p: Vector3) -> String:
	for outra in Ilhas.lista(_semente):
		if outra["id"] == "grande":
			return "Daqui de cima se vê longe. Tem uma terra enorme pro %s" % Ilhas.pra_que_lado(p, Vector3(outra["centro"].x, 0, outra["centro"].y))
	return "Daqui de cima se vê longe: o mapa ganhou o mar em volta da %s" % info["nome"]

# O que tem nesta coluna, como em Ilha.ponto, se ela é de uma ilha que ainda não foi levantada; 0 = não é. Assim quem viu de longe já vê a forma dela no mapa.
func rascunho(x: int, z: int) -> int:
	for info in Ilhas.lista(_semente):
		var dentro := Vector2i(x, z) - (info["origem"] as Vector2i)
		if prontas.has(info["id"]) or dentro.x < 0 or dentro.y < 0 or dentro.x >= info["lado"] or dentro.y >= info["lado"]:
			continue
		if not _rascunhos.has(info["id"]):
			_rascunhos[info["id"]] = Ilha.new(info, _semente)
		return _rascunhos[info["id"]].ponto(dentro.x, dentro.y)
	return 0

# A ilha em que este lugar fica, se ela ainda não está de pé aqui; "" = não falta nenhuma.
func por_levantar(p: Vector3i) -> String:
	for info in Ilhas.lista(_semente):
		if not prontas.has(info["id"]) and Rect2i(info["origem"], Vector2i.ONE * int(info["lado"])).has_point(Vector2i(p.x, p.z)):
			return info["id"]
	return ""

# A partida vai abrir: o que ela tem fora de casa precisa de chão antes. Quem chama é o Salvar.
func preparar(sistemas: Dictionary) -> void:
	for info in _citadas(Salvar.fora_de_casa(sistemas)):
		garantir(info["id"])

# As ilhas em que tem alguma coisa. onde = [x, y, z] de cada uma.
func _citadas(onde: Array) -> Array[Dictionary]:
	return Ilhas.lista(_semente).filter(func(info: Dictionary) -> bool: return not _dentro(info, onde).is_empty())

func id_save() -> StringName:
	return &"arquipelago"

func salvar() -> Dictionary:
	var novas := Ilhas.lista(_semente).map(func(i: Dictionary) -> String: return i["id"]).filter(func(id: String) -> bool: return id in Ilhas.NOVAS)
	return {"visitadas": visitadas.keys(), "achados": _achados.keys(), "novas": novas}

func carregar(d: Dictionary) -> void:
	visitadas.clear()
	_achados.clear()
	for id: String in d.get("visitadas", []):
		visitadas[id] = true
	for id: String in d.get("achados", []):
		_achados[id] = true
