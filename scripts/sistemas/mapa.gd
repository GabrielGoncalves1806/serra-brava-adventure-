extends Node
class_name Mapa
# O que já se viu da ilha e os marcadores. São da partida, não de uma pessoa. O desenho é das FolhasDoMapa.
# No save, tudo é contado do centro da ilha: se o mapa crescer em volta, nada sai do lugar.

signal marcou  # criou, mudou ou apagou um marcador

const QUADRA := 4            # m: o pedaço que se revela e se pinta de uma vez; divide Mundo.MEIO e FolhasDoMapa.LADO
const RAIO := 42.0           # até onde se revela a céu aberto: o que cabe no minimapa
const RAIO_EMBAIXO := 8.0    # e dentro da caverna
const NOME_ATE := 18
const NOMES: Array[String] = ["Casa", "Caverna", "Minério", "Baú", "Ruína", "Lago", "Horta", "Perigo"]
const CORES: Array[Color] = [Color("#ff5a4f"), Color("#ff9d2e"), Color("#ffe04a"), Color("#74e05a"), Color("#4fd8f0"), Color("#5b8cff"), Color("#c77bff"), Color("#ffffff")]
const POR_QUADRO_US := 700   # quanto tempo de cada quadro o desenho pode gastar
const PARADO_US := 6000      # com o jogo parado, sobra tempo

var marcadores: Array[Dictionary] = []  # {id, nome, cor (posição em CORES), a_vista, lugar: Vector3}
var folhas := FolhasDoMapa.new()
var _vistas: Dictionary = {}    # Vector2i da quadra, contada do centro -> true
var _na_fila: Dictionary = {}   # quadras por pintar
var _fila: Array[Vector2i] = [] # as mesmas; sai do fim
var _estavam: Dictionary = {}   # id da pessoa -> quadra em que ela estava
var _linhas: Dictionary = {}    # o que já vai pro save: "z" -> pares de onde começa e quantas seguidas
var _novas: Dictionary = {}     # "z" -> os x vistos que ainda não estão em _linhas
var _proximo := 1

func montar(mundo: Mundo, objetos: Objetos, construcao: Construcao) -> void:
	add_to_group("persistente")
	process_mode = Node.PROCESS_MODE_ALWAYS
	folhas.montar(mundo, objetos, construcao)
	Eventos.bloco_mudou.connect(_ao_mudar)
	mundo.agua_mudou.connect(_ao_mudar)
	objetos.mudou.connect(_ao_mudar)
	construcao.entrou.connect(func(e: Estrutura) -> void: e.celulas().map(_ao_mudar))
	construcao.saiu.connect(func(e: Estrutura, _quebrada: bool) -> void: e.celulas().map(_ao_mudar))

static func quadra(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x - Mundo.MEIO) / QUADRA), floori((z - Mundo.MEIO) / QUADRA))

func visto(x: int, z: int) -> bool:
	return _vistas.has(quadra(x, z))

func quantas_quadras() -> int:
	return _vistas.size()

func faltam() -> int:
	return _fila.size()

func revelar(em: Vector2, raio: float) -> void:
	var de := quadra(maxf(em.x - raio, Mundo.DE), maxf(em.y - raio, Mundo.DE))
	var ate := quadra(minf(em.x + raio, Mundo.ATE - 1), minf(em.y + raio, Mundo.ATE - 1))
	for x in range(de.x, ate.x + 1):
		for z in range(de.y, ate.y + 1):
			var q := Vector2i(x, z)
			if _vistas.has(q) or (Vector2(q) + Vector2(0.5, 0.5)).distance_to((em - Vector2.ONE * Mundo.MEIO) / QUADRA) > raio / QUADRA:
				continue
			_ver(q)
			_enfileirar(q)

func _ver(q: Vector2i) -> void:
	_vistas[q] = true
	_novas.get_or_add(str(q.y), []).append(q.x)
	if Jogo.em_rede and Jogo.mando:
		Junto.mapa.viu(q)

# Visitando: isto já se viu na ilha de quem hospeda.
func ver_de_fora(q: Vector2i) -> void:
	if not _vistas.has(q) and _no_mapa((Vector2(q) + Vector2(0.5, 0.5)) * QUADRA + Vector2.ONE * Mundo.MEIO):
		_ver(q)
		_enfileirar(q)

# Chegou uma ilha onde o desenho mostrava mar.
func somar(ilha: Ilha) -> void:
	for c in ilha.ruinas:
		folhas.mexeu(Vector3i(c.x, 0, c.y))
	var de := quadra(ilha.origem.x, ilha.origem.y)
	for x in ilha.lado / QUADRA:
		for z in ilha.lado / QUADRA:
			if _vistas.has(de + Vector2i(x, z)):
				_enfileirar(de + Vector2i(x, z))

func _enfileirar(q: Vector2i) -> void:
	if not _na_fila.has(q):
		_na_fila[q] = true
		_fila.append(q)

# Quem muda uma coluna muda a copa, o relevo e a sombra das encostadas.
func _ao_mudar(p: Vector3i) -> void:
	folhas.mexeu(p)
	for x: int in [p.x - 1, p.x + 1]:
		for z: int in [p.z - 1, p.z + 1]:
			if visto(x, z):
				_enfileirar(quadra(x, z))

func _process(_dt: float) -> void:
	_olhar()
	if not _fila.is_empty():
		_pintar(PARADO_US if Jogo.pausado else POR_QUADRO_US)

# O que já se viu está todo pintado?
func montado() -> bool:
	return _fila.is_empty()

func terminar() -> void:
	_olhar()
	_pintar(INF)

func _olhar() -> void:
	var gente: Array[Pessoa] = Jogo.pessoas.duplicate()
	if is_instance_valid(Jogo.jogador) and not gente.has(Jogo.jogador):
		gente.append(Jogo.jogador)
	for pessoa: Pessoa in gente:
		if not is_instance_valid(pessoa) or pessoa.corpo == null:
			continue
		var onde := pessoa.corpo.position
		var q := quadra(onde.x, onde.z)
		if _estavam.get(pessoa.get_instance_id()) != q:
			_estavam[pessoa.get_instance_id()] = q
			var embaixo := Jogo.mundo.fundo(onde + Vector3.UP) >= Mundo.ESCURO
			var antes := _vistas.size()
			revelar(Vector2(onde.x, onde.z), RAIO_EMBAIXO if embaixo else RAIO)
			if _vistas.size() > antes:
				Eventos.fez.emit("descobriu", _vistas.size() - antes)

func _pintar(ate_us: float) -> void:
	var comeco := Time.get_ticks_usec()
	while not _fila.is_empty() and Time.get_ticks_usec() - comeco < ate_us:
		var q: Vector2i = _fila.pop_back()
		_na_fila.erase(q)
		folhas.pintar(q.x * QUADRA + Mundo.MEIO, q.y * QUADRA + Mundo.MEIO, QUADRA)
	folhas.mostrar()

# "" ou o motivo, como todo pedido.
func criar(quem: Jogador, lugar: Vector3, nome: String, cor: int) -> String:
	return _pedir(quem, &"criar", 0, {"lugar": lugar, "nome": nome, "cor": cor})

# dados: só o que muda, entre nome, cor e a_vista.
func mudar(quem: Jogador, id: int, dados: Dictionary) -> String:
	return _pedir(quem, &"mudar", id, dados)

func apagar(quem: Jogador, id: int) -> String:
	return _pedir(quem, &"apagar", id, {})

func _pedir(quem: Jogador, como: StringName, id: int, dados: Dictionary) -> String:
	return Pedidos.aplicar({"tipo": &"marcador", "quem": quem, "item": quem.mao() if quem != null else &"", "como": como, "id": id, "dados": dados}, _aplicar_pedido)

func _aplicar_pedido(pedido: Dictionary) -> String:
	var dados: Dictionary = pedido["dados"].duplicate()
	if dados.has("nome"):
		dados["nome"] = String(dados["nome"]).strip_edges().left(NOME_ATE).strip_edges()
	if pedido["como"] == &"criar":
		dados.merge({"id": _proximo, "a_vista": true})
		_proximo += 1
		marcadores.append(dados)
		marcou.emit()
		Eventos.fez.emit("marcou", 1)
		return ""
	for i in marcadores.size():
		if marcadores[i]["id"] == pedido["id"]:
			if pedido["como"] == &"apagar":
				marcadores.remove_at(i)
			else:
				marcadores[i].merge(dados, true)
			marcou.emit()
			return ""
	return "Esse marcador não existe mais"

func id_save() -> StringName:
	return &"mapa"

# Cada linha de quadras vira pares: onde começa e quantas seguidas. Só refaz a linha em que apareceu quadra: com o mapa todo visto, todas de uma vez dão tranco.
func _juntar() -> void:
	for z: String in _novas:
		var trechos: Array[Vector2i] = []
		trechos.assign(_novas[z].map(func(x: int) -> Vector2i: return Vector2i(x, 1)))
		var tinha: Array = _linhas.get(z, [])
		for k in range(0, tinha.size(), 2):
			trechos.append(Vector2i(tinha[k], tinha[k + 1]))
		trechos.sort()
		var pares: Array[int] = []
		for t in trechos:
			if not pares.is_empty() and pares[-2] + pares[-1] == t.x:
				pares[-1] += t.y
			else:
				pares.append_array([t.x, t.y])
		_linhas[z] = pares
	_novas.clear()

func salvar() -> Dictionary:
	_juntar()
	return {"visto": _linhas.duplicate(), "marcadores": salvar_marcadores()}

func salvar_marcadores() -> Array:
	return marcadores.map(func(m: Dictionary) -> Array:
		return [m["id"], m["nome"], m["cor"], m["a_vista"], [m["lugar"].x - Mundo.MEIO, m["lugar"].y, m["lugar"].z - Mundo.MEIO]])

func _carregar_marcadores(lista: Variant) -> void:
	marcadores.clear()
	_proximo = 1
	for m: Variant in lista if lista is Array else []:
		if m is Array and m.size() == 5 and m[4] is Array and m[4].size() == 3:
			var lugar := Vector3(float(m[4][0]) + Mundo.MEIO, float(m[4][1]), float(m[4][2]) + Mundo.MEIO)
			marcadores.append({"id": int(m[0]), "nome": str(m[1]), "cor": clampi(int(m[2]), 0, CORES.size() - 1), "a_vista": bool(m[3]), "lugar": lugar})
			_proximo = maxi(_proximo, int(m[0]) + 1)

# Visitando: os marcadores são os de quem hospeda.
func marcadores_de_fora(lista: Array) -> void:
	_carregar_marcadores(lista)
	marcou.emit()

func carregar(d: Dictionary) -> void:
	_vistas.clear()
	_linhas.clear()
	_novas.clear()
	_na_fila.clear()
	_fila.clear()
	_estavam.clear()
	folhas.limpar()
	var linhas: Variant = d.get("visto")
	for z: Variant in linhas if linhas is Dictionary else {}:
		var pares: Variant = linhas[z]
		if not str(z).is_valid_int() or not pares is Array or not pares.all(func(n: Variant) -> bool: return n is float or n is int):
			continue
		for k in range(0, pares.size() - 1, 2):
			for x in range(int(pares[k]), int(pares[k]) + mini(int(pares[k + 1]), (Mundo.ATE - Mundo.DE) / QUADRA)):
				if not _vistas.has(Vector2i(x, int(z))) and _no_mapa(Vector2(x + 0.5, int(z) + 0.5) * QUADRA + Vector2.ONE * Mundo.MEIO):
					_ver(Vector2i(x, int(z)))
	_juntar()  # aqui a tela ainda está carregando
	_carregar_marcadores(d.get("marcadores"))
	# o que está perto de quem joga sai do fim da fila, primeiro
	var aqui := Vector2(quadra(Jogo.jogador.corpo.position.x, Jogo.jogador.corpo.position.z)) if is_instance_valid(Jogo.jogador) else Vector2.ZERO
	var ordem := _vistas.keys()
	ordem.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return aqui.distance_squared_to(a) > aqui.distance_squared_to(b))
	for q: Vector2i in ordem:
		_enfileirar(q)
	marcou.emit()

static func _no_mapa(p: Vector2) -> bool:
	return p.x >= Mundo.DE and p.y >= Mundo.DE and p.x < Mundo.ATE and p.y < Mundo.ATE
