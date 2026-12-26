extends Node3D
class_name Objetos
# Árvores, pedras e coletáveis que nascem com o mapa.

signal mudou(celula: Vector3i)  # sumiu ou voltou a nascer

const DIAS_PRA_RENASCER := 3
const LONGE_DE_CONSTRUCAO := 12.0
const POR_QUADRO := 2  # chunks
const COPA := AABB(Vector3(-1.2, 0.4, -1.2), Vector3(2.4, 5.4, 2.4))  # o que a árvore tapa, a partir do pé

var _mundo: Mundo
var _originais: Dictionary = {}  # índice da célula -> {tipo, pos}
var _vivos: Dictionary = {}      # índice -> ObjetoMundo
var _removidos: Dictionary = {}  # índice -> Jogo.tempo da remoção
var _frutas: Dictionary = {}     # índice -> quando a fruta volta, dos arbustos que ainda não apareceram
var _por_chunk: Dictionary = {}  # Vector2i -> índices do que nasce nele
var _arvores: Dictionary = {}    # Vector2i -> árvores de pé
var _fila := PertoPrimeiro.new()
var _checar_em := 0.0
var bosque := Bosque.new(_vivos_de)
var pomar := Pomar.new(self)     # as que alguém plantou
var _na_frente: Dictionary = {}  # árvores transparentes agora, ou voltando ao normal

func montar(mundo: Mundo, semente: int, tudo := true) -> void:
	_mundo = mundo
	add_to_group("persistente")
	add_child(bosque)
	pomar.montar(mundo)
	add_child(pomar)
	for o: Dictionary in Gerador.objetos(semente, mundo.blocos):
		var pos: Vector3i = o["pos"]
		if Vector2(pos.x - Mundo.MEIO, pos.z - Mundo.MEIO).length() > 2.5:
			if not _originais.has(Mundo.indice(pos)):  # dois na mesma célula: vale o último
				_por_chunk.get_or_add(_chunk(pos), []).append(Mundo.indice(pos))
			_originais[Mundo.indice(pos)] = o
	_fila.encher()
	_montar_ate(INF if tudo else PertoPrimeiro.PERTO)

func ver_ate(miudo: float, fundo: float) -> void:
	ObjetoMundo.miudo_ate = miudo
	ObjetoMundo.fundo_ate = fundo
	for o: ObjetoMundo in _vivos.values():
		o.ajustar_alcance()
	bosque.ver_ate(fundo)

func terminar() -> void:
	_montar_ate(INF)

# As árvores e pedras da ilha inteira já estão no lugar?
func montado() -> bool:
	return _fila.falta.is_empty()

func _montar_ate(longe: float) -> void:
	var c := _fila.proximo(longe)
	while c != PertoPrimeiro.NENHUM:
		_povoar(c)
		c = _fila.proximo(longe)

static func _chunk(p: Vector3i) -> Vector2i:
	return Vector2i(p.x / Mundo.CHUNK, p.z / Mundo.CHUNK)

func _povoar(c: Vector2i) -> void:
	for i: int in _por_chunk.get(c, []):
		if _removidos.has(i) or _vivos.has(i):
			continue
		var pos: Vector3i = _originais[i]["pos"]
		if _cabe(pos) and not _mundo.ocupados.get(pos) is Estrutura and pomar.em(pos) == null:
			_criar(i)
		else:
			_removidos[i] = Jogo.tempo  # construíram ou cavaram antes da vez dela
	bosque.mudou(c)

func _vivos_de(c: Vector2i) -> Array:
	return _por_chunk.get(c, []).map(func(i: int) -> ObjetoMundo: return _vivos.get(i)).filter(func(o: ObjetoMundo) -> bool: return o != null) + pomar.no_chunk(c)

func em(celula: Vector3i) -> ObjetoMundo:
	return _vivos.get(Mundo.indice(celula), pomar.em(celula))

# O tipo da árvore de pé nesta célula, ou "". Vale também pra que ainda não apareceu.
func copa_em(celula: Vector3i) -> String:
	var i := Mundo.indice(celula)
	if not _originais.has(i) or _removidos.has(i):
		return pomar.copa_em(celula)
	var tipo: String = _originais[i]["tipo"]
	return tipo if ObjetoMundo.TIPOS[tipo].has("copa") else ""

# Tem copa nesta coluna ou encostada nela?
func copa_perto(x: int, z: int) -> bool:
	for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if copa_em(Vector3i(x + d.x, _mundo.altura(x + d.x, z + d.y), z + d.y)) != "":
			return true
	return false

func _criar(i: int) -> void:
	var o := ObjetoMundo.new()
	o.virado = _originais[i].get("giro", INF)
	var pos: Vector3i = _originais[i]["pos"]
	o.enterrado = _mundo.altura(pos.x, pos.z) > pos.y + 2
	o.configurar(_originais[i]["tipo"], _originais[i]["pos"])
	o.fincar(_mundo)
	o.destruido.connect(_ao_destruir)
	_vivos[i] = o
	if _frutas.has(i):
		o.fruta_em = _frutas[i]
		_frutas.erase(i)
	if o.dados().has("copa"):
		_arvores.get_or_add(_chunk(o.celula), []).append(o)
	add_child(o)

# Uma do pomar apareceu ou sumiu: o desenho de longe, a transparência e o mapa são os mesmos das outras.
func entrou(o: ObjetoMundo) -> void:
	if o.dados().has("copa"):
		_arvores.get_or_add(_chunk(o.celula), []).append(o)
	bosque.mudou(_chunk(o.celula))
	mudou.emit(o.celula)

func saiu(o: ObjetoMundo) -> void:
	_arvores.get(_chunk(o.celula), []).erase(o)
	bosque.mudou(_chunk(o.celula))
	mudou.emit(o.celula)

# Saiu uma plantada daqui: a da ilha que estava esperando o lugar conta os dias de novo.
func adiar(celula: Vector3i) -> void:
	for c in Pomar._em_volta(celula, 1, -1, 1):
		if _removidos.has(Mundo.indice(c)):
			_removidos[Mundo.indice(c)] = Jogo.tempo

func _ao_destruir(o: ObjetoMundo) -> void:
	var i := Mundo.indice(o.celula)
	_vivos.erase(i)
	_removidos[i] = Jogo.tempo
	mudou.emit(o.celula)
	bosque.mudou(_chunk(o.celula))
	_arvores.get(_chunk(o.celula), []).erase(o)

func _process(dt: float) -> void:
	for k in POR_QUADRO:
		var c := _fila.proximo()
		if c == PertoPrimeiro.NENHUM:
			break
		_povoar(c)
	if is_instance_valid(Jogo.jogador):
		bosque.atualizar(_chunk(Vector3i(Jogo.jogador.corpo.position)))
	_abrir_visao(dt)
	if Jogo.tempo >= _checar_em:
		_checar_em = Jogo.tempo + 2.0
		renascer()

# Árvore entre a câmera e o jogador fica transparente. Na 1ª pessoa não tem o que tapar.
func _abrir_visao(dt: float) -> void:
	var j := Jogo.jogador
	if j == null:
		return
	var camera := j.camera_rig.camera.global_position
	var peito := j.corpo.position + Vector3.UP
	if j.camera_rig.modo != CameraRig.Modo.PRIMEIRA:
		var perto := _chunk(Vector3i(peito))
		for x in range(-1, 2):
			for z in range(-1, 2):
				for o: ObjetoMundo in _arvores.get(perto + Vector2i(x, z), []):
					if AABB(COPA.position + o.position, COPA.size).intersects_segment(camera, peito) != null:
						_na_frente[o] = true
	for o: Variant in _na_frente.keys():
		if not is_instance_valid(o) or o.is_queued_for_deletion() or not o.clarear(_na_frente[o], dt):
			_na_frente.erase(o)
		else:
			_na_frente[o] = false  # quem ainda tapa se anota de novo no próximo quadro

# Árvore, cogumelo e flor voltam depois de 3 dias, se o lugar ainda serve e não tem construção por perto.
func renascer() -> void:
	var espera: float = DIAS_PRA_RENASCER * Dados.const_("dia_segundos")
	for i: int in _removidos.keys():
		var info: Dictionary = ObjetoMundo.TIPOS[_originais[i]["tipo"]]
		if (info.has("copa") or info.has("renasce")) and Jogo.tempo - _removidos[i] >= espera and _lugar_livre(_originais[i]["pos"]):
			_removidos.erase(i)
			mudou.emit(_originais[i]["pos"])
			if not _fila.falta.has(_chunk(_originais[i]["pos"])):  # senão ela nasce quando chegar a vez do chunk
				_criar(i)
				bosque.mudou(_chunk(_originais[i]["pos"]))

func _lugar_livre(pos: Vector3i) -> bool:
	if not _mundo.solido(pos + Vector3i.DOWN) or pomar.encostada(pos):
		return false
	for y in 4:
		if _mundo.bloco(pos + Vector3i(0, y, 0)) != Mundo.Bloco.AR or _mundo.ocupados.has(pos + Vector3i(0, y, 0)):
			return false
	if Jogo.jogador != null and Jogo.jogador.corpo.position.distance_to(Vector3(pos)) < 3.0:
		return false
	for pessoa: Pessoa in Jogo.pessoas:
		if is_instance_valid(pessoa) and pessoa.corpo != null and pessoa.corpo.position.distance_to(Vector3(pos)) < 3.0:
			return false
	for c: Node3D in get_tree().get_nodes_in_group("construcao") if is_inside_tree() else []:
		if c.position.distance_to(Vector3(pos)) <= LONGE_DE_CONSTRUCAO:
			return false
	return true

func _cabe(pos: Vector3i) -> bool:
	return _mundo.solido(pos + Vector3i.DOWN) and not _mundo.solido(pos)

func id_save() -> StringName:
	return &"objetos"

func salvar() -> Dictionary:
	var fora: Array = []
	for i: int in _removidos:
		fora.append([i, _removidos[i]])
	var frutas: Array = []
	for i: int in _vivos:
		if _vivos[i].fruta_em > Jogo.tempo:
			frutas.append([i, _vivos[i].fruta_em])
	for i: int in _frutas:
		if _frutas[i] > Jogo.tempo:
			frutas.append([i, _frutas[i]])
	return {"removidos": fora, "frutas": frutas}

func carregar(d: Dictionary) -> void:
	_removidos.clear()
	for par: Array in d.get("removidos", []):
		if _originais.has(int(par[0])):  # save de outra versão pode citar o que não nasce mais
			_removidos[int(par[0])] = float(par[1])
	_frutas.clear()
	for par: Array in d.get("frutas", []):
		if _originais.has(int(par[0])):
			_frutas[int(par[0])] = float(par[1])
	var ja_tinha_tudo := _fila.falta.is_empty()
	bosque.limpar()
	for o: ObjetoMundo in _vivos.values():
		o.arrancar()
	_vivos.clear()
	_arvores.clear()
	for i: int in _originais:
		# save de quando minério era bloco: já cavaram ali ou tem terra em cima
		if String(_originais[i]["tipo"]).begins_with("veio_") and not _cabe(_originais[i]["pos"]):
			_removidos[i] = Jogo.tempo
	_fila.encher()
	if ja_tinha_tudo and not is_inside_tree():
		terminar()
