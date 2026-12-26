extends Node3D
class_name VisaoMundo
# O chão e a água, montados em volta de quem joga: o que está perto aparece, o que ficou longe sai da memória.

const CHUNKS := Mundo.TAM.x / Mundo.CHUNK  # por lado, na ilha de casa
const POR_QUADRO := 3       # sem linhas paralelas
const EM_PARALELO := 4      # pedaços sendo calculados fora da linha principal
const POR_QUADRO_US := 2500 # e quanto do quadro se gasta com eles: um celular fraco faz um passo por vez
const SOLTA_POR_QUADRO := 3
const EMBAIXO_DELE := 24.0  # m
const MAIS_LONGE := 190.0   # m: daqui pra lá a neblina já fechou, em qualquer qualidade
# Quanto cada bioma puxa a cor da grama; 1 = a do campo.
const TINTAS := {
	Terreno.Bioma.MAR: Color(1, 1, 1), Terreno.Bioma.CAMPO: Color(1, 1, 1), Terreno.Bioma.MATA: Color(0.60, 0.72, 0.72),
	Terreno.Bioma.SERRA: Color(1.05, 0.95, 1.35), Terreno.Bioma.PANTANO: Color(0.92, 0.74, 0.62),
}

var mundo: Mundo
var luz := MapaDaLuz.new()
var _chao: Dictionary = {}   # Vector3i do chunk -> MeshInstance3D
var _fundo: Dictionary = {}  # as faces em que a luz do dia não chega
var _agua: Dictionary = {}
var _agua_funda: Dictionary = {}  # a de dentro da caverna; quase nenhum pedaço tem
var _tetos: Dictionary = {}      # o que a malha usou, pra água fazer igual
var _sujos: Dictionary = {}      # mexeram neles: refaz já
var _molhados: Dictionary = {}   # só a água deles mudou
var _fazendo: Dictionary = {}    # chunk -> {tarefa, malha, funda, tetos, velha}
var _fila := PertoPrimeiro.new() # ainda não apareceram, ou o save trocou os blocos
var _mar := ShaderMaterial.new()
var _liso := MarLiso.new()
var _ate := INF                  # m; INF = monta tudo e não solta nada
var _paralelo := DisplayServer.get_name() != "headless"
var _de_sobra: Array[Vector2i] = []
var _aqui := PertoPrimeiro.NENHUM
var corte := INF                 # visão de cima, com o boneco dentro de casa: daqui pra cima a obra não se desenha
var _cortados: Array[Vector3i] = []  # os pedaços em volta dele que estão assim
var _por_cortar: Array[Vector3i] = []  # e os que faltam mudar: um por quadro

func montar(semente: int = 12345, tudo := true) -> void:
	mundo = Mundo.new()
	mundo.iniciar(Gerador.gerar(semente), Gerador.rio(semente), Terreno.da(semente).bioma, Terreno.da(semente).topo)
	add_child(mundo)
	_mar.shader = load("res://scripts/mundo/agua.gdshader")
	luz.montar(mundo, _mar)
	_liso.montar(mundo, _mar)
	add_child(_liso)
	_fila.encher(mundo.pedacos())
	_montar_ate(INF if tudo else PertoPrimeiro.PERTO)
	_liso.seguir(_onde())
	Eventos.bloco_mudou.connect(_ao_mudar)
	mundo.agua_mudou.connect(_ao_molhar)
	mundo.recarregado.connect(refazer_tudo)
	mundo.fora.brotou.connect(_ao_brotar)

# vista = até onde se enxerga, em metros.
func ver_ate(vista: float) -> void:
	_ate = minf(vista, MAIS_LONGE) + PertoPrimeiro.ALEM
	_aqui = PertoPrimeiro.NENHUM

# Até onde se monta, em metros.
func alcance() -> float:
	return minf(_ate, MAIS_LONGE + PertoPrimeiro.ALEM)

# Mais uma ilha no mundo.
func somar(t: Trecho) -> void:
	mundo.por_terra(t)
	var novos := []
	for x in t.lado.x / Mundo.CHUNK:
		for z in t.lado.y / Mundo.CHUNK:
			novos.append(t.origem / Mundo.CHUNK + Vector2i(x, z))
	_fila.encher(novos)
	_liso.mudou()

func refazer_tudo() -> void:
	for c: Vector3i in _chao:
		luz.por(Vector2i(c.x, c.z))
	for c: Vector3i in _fazendo:
		_fazendo[c]["velha"] = true
	_fila.encher(mundo.pedacos())
	_liso.mudou()

func material_agua() -> ShaderMaterial:
	return _mar

# Tudo, e daí em diante nada sai da memória.
func terminar() -> void:
	_ate = INF
	_montar_ate(INF)

# O que está em volta de quem joga, já.
func terminar_perto() -> void:
	_montar_ate(PertoPrimeiro.PERTO)

func _montar_ate(longe: float) -> void:
	while _colher(true):  # os que já estavam sendo calculados não estão mais na fila
		pass
	var c := _fila.proximo(longe)
	while c != PertoPrimeiro.NENHUM:
		_refazer(Vector3i(c.x, 0, c.y))
		c = _fila.proximo(longe)

func pendentes() -> Array:
	var todos := _sujos.duplicate()
	for c: Vector2i in _fila.falta:
		todos[Vector3i(c.x, 0, c.y)] = true
	todos.merge(_fazendo)
	return todos.keys()

# Já apareceu tudo que dá pra ver daqui?
func montado() -> bool:
	return _fazendo.is_empty() and _sujos.is_empty() and _fila.nada_a_menos_de(_ate)

func _onde() -> Vector2i:
	var p := PertoPrimeiro.de_onde()[0]
	return Mundo.pedaco(floori(p.x), floori(p.y))

# Abre a casa em que ele está, ou fecha de volta.
# tudo = também a rocha, e mais longe: é a dungeon, com o morro inteiro em cima.
func cortar(y: float, tudo := false) -> void:
	var onde := _onde()
	var perto: Array[Vector3i] = []
	if y != INF:
		for x in [0, -1, 1, -2, 2] if tudo else [0, -1, 1]:
			for z in [0, -1, 1, -2, 2] if tudo else [0, -1, 1]:
				perto.append(Vector3i(onde.x + x, 0, onde.y + z))
	mundo.corte = y if tudo else INF
	if y == corte and perto == _cortados:
		return
	for c: Vector3i in _cortados + perto:
		if _chao.has(c) and not _por_cortar.has(c) and (y != corte or not _cortados.has(c) or not perto.has(c)):
			_por_cortar.append(c)
	corte = y
	_cortados = perto

func _janela(c: Vector3i) -> PackedByteArray:
	var blocos := MalhaChunk.janela(mundo, c)
	if corte != INF and _cortados.has(c):
		if mundo.corte != INF:
			var de := int(corte) * MalhaChunk.CAMADA
			blocos.resize(de)
			blocos.resize(MalhaChunk.CAMADA * Mundo.TAM.y)  # o que cresce vem AR
			return blocos
		for i in range(int(corte) * MalhaChunk.CAMADA, blocos.size()):
			if Formas.de_obra(blocos[i]):
				blocos[i] = Mundo.Bloco.AR
	return blocos

func _process(_dt: float) -> void:
	var na_dungeon := Jogo.masmorras.teto_de_cima() if Jogo.masmorras != null else INF
	if na_dungeon != INF:
		cortar(na_dungeon, true)
	elif Jogo.construcao != null:
		cortar(Jogo.construcao.casario.teto)
	if not _por_cortar.is_empty():
		_sujos[_por_cortar.pop_front()] = true
	for c: Vector3i in _sujos:
		_refazer(c)
		_molhados.erase(c)
	_sujos.clear()
	if not _molhados.is_empty():  # um por quadro: numa enxurrada são vários a cada passo
		var c: Vector3i = _molhados.keys()[0]
		_molhados.erase(c)
		_refazer_agua(c)
	if _fila.falta.has(_onde()):  # acordou ou caiu em outro canto da ilha: o chão embaixo dele não espera a vez
		_montar_ate(EMBAIXO_DELE)
	if _paralelo:
		var comeco := Time.get_ticks_usec()
		while Time.get_ticks_usec() - comeco < POR_QUADRO_US and (_colher() or _semear()):
			pass
	else:
		for i in POR_QUADRO:
			var c := _fila.proximo(_ate)
			if c == PertoPrimeiro.NENHUM:
				break
			_refazer(Vector3i(c.x, 0, c.y))
	_soltar_longe()
	luz.mostrar()

# Manda mais um pra ser calculado. Devolve se tinha.
func _semear() -> bool:
	var c := _fila.proximo(_ate) if _fazendo.size() < EM_PARALELO else PertoPrimeiro.NENHUM
	if c == PertoPrimeiro.NENHUM:
		return false
	var onde := Vector3i(c.x, 0, c.y)
	var blocos := _janela(onde)
	var tetos := luz.por(c)
	var conta := {"tetos": tetos, "funda": Malha.new(), "velha": false}
	conta["tarefa"] = WorkerThreadPool.add_task(func() -> void: conta["malha"] = MalhaChunk.faces(blocos, onde, tetos, conta["funda"]))
	_fazendo[onde] = conta
	return true

# Mostra um que ficou pronto. Se mexeram nele enquanto isso, a conta não vale mais. espera = pega um mesmo que ainda não esteja.
func _colher(espera := false) -> bool:
	for c: Vector3i in _fazendo:
		var conta: Dictionary = _fazendo[c]
		if not espera and not WorkerThreadPool.is_task_completed(conta["tarefa"]):
			continue
		WorkerThreadPool.wait_for_task_completion(conta["tarefa"])
		_fazendo.erase(c)
		if not conta["velha"]:
			_mostrar(c, conta["malha"], conta["funda"], conta["tetos"])
		return true
	return false

func _exit_tree() -> void:
	for c: Vector3i in _fazendo:
		WorkerThreadPool.wait_for_task_completion(_fazendo[c]["tarefa"])
	_fazendo.clear()

# Bloco na borda também muda a face do chunk vizinho. Quem não apareceu ainda nasce certo.
func _ao_mudar(p: Vector3i) -> void:
	luz.mexeu(p)
	_ao_molhar(p)  # o canto da água olha também a diagonal
	for d: Vector3i in [Vector3i.ZERO, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		var v := Mundo.pedaco(p.x + d.x, p.z + d.z)
		_sujar(Vector3i(v.x, 0, v.y))

func _sujar(c: Vector3i) -> void:
	if _fazendo.has(c):
		_fazendo[c]["velha"] = true
	if _chao.has(c) or _fazendo.has(c):
		_sujos[c] = true

# Era mar liso, e agora tem buraco ou bloco.
func _ao_brotar(c: Vector2i) -> void:
	_liso.mudou()
	_fila.pedir(c)
	if PertoPrimeiro.longe(c, PertoPrimeiro.de_onde()) <= _ate:
		_sujos[Vector3i(c.x, 0, c.y)] = true

func _ao_molhar(p: Vector3i) -> void:
	for x: int in [p.x - 1, p.x + 1]:
		for z: int in [p.z - 1, p.z + 1]:
			var v := Mundo.pedaco(x, z)
			var c := Vector3i(v.x, 0, v.y)
			if _chao.has(c):  # quem ainda não apareceu nasce certo
				_molhados[c] = true

func _refazer(c: Vector3i) -> void:
	var tetos := luz.tetos_de(Vector2i(c.x, c.z)) if _chao.has(c) else luz.por(Vector2i(c.x, c.z))  # depois de montado, luz.mexeu() já cuida
	var funda := Malha.new()
	_mostrar(c, MalhaChunk.faces(_janela(c), c, tetos, funda), funda, tetos)

func _mostrar(c: Vector3i, malha: Malha, funda: Malha, tetos: PackedByteArray) -> void:
	_fila.falta.erase(Vector2i(c.x, c.z))
	_tetos[c] = tetos
	if not _chao.has(c):
		_chao[c] = MeshInstance3D.new()
		_fundo[c] = MeshInstance3D.new()
		_fundo[c].layers = Mundo.SEM_SOL
		_agua[c] = _no_da_agua(1)
		add_child(_chao[c])
		add_child(_fundo[c])
	_chao[c].mesh = malha.fechar(null, MalhaChunk.material_chao())
	_fundo[c].mesh = funda.fechar(null, MalhaChunk.material_chao())
	_refazer_agua(c)

func _no_da_agua(camada: int) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.material_override = _mar
	no.layers = camada
	add_child(no)
	return no

func _refazer_agua(c: Vector3i) -> void:
	var funda := Malha.new()
	_agua[c].mesh = MalhaAgua.construir(mundo, c, _tetos[c], funda)
	var la_embaixo := funda.fechar()
	if la_embaixo != null and not _agua_funda.has(c):
		_agua_funda[c] = _no_da_agua(Mundo.SEM_SOL)
	if _agua_funda.has(c):
		_agua_funda[c].mesh = la_embaixo

# Quem andou deixou pedaço pra trás: sai um pouco por quadro. Os blocos continuam no mundo.
func _soltar_longe() -> void:
	var onde := _onde()
	_liso.seguir(onde)
	if onde != _aqui:
		_aqui = onde
		var montados := _chao.keys().map(func(c: Vector3i) -> Vector2i: return Vector2i(c.x, c.z))
		_de_sobra = PertoPrimeiro.de_sobra(montados, _ate)
	for k in mini(SOLTA_POR_QUADRO, _de_sobra.size()):
		_soltar(_de_sobra.pop_back())

func _soltar(p: Vector2i) -> void:
	var c := Vector3i(p.x, 0, p.y)
	if not _chao.has(c):
		return
	for nos: Dictionary in [_chao, _fundo, _agua, _agua_funda]:
		if nos.has(c):
			nos[c].queue_free()
			nos.erase(c)
	_tetos.erase(c)
	_molhados.erase(c)
	luz.tirar(p)
	_fila.pedir(p)
