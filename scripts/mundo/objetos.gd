extends Node3D
class_name Objetos
# Árvores, pedras e coletáveis que nascem com o mapa.

signal mudou(celula: Vector3i)  # sumiu ou voltou a nascer

const DIAS_PRA_RENASCER := 3
const LONGE_DE_CONSTRUCAO := 12.0
const POR_QUADRO := 10  # objetos
const ALTO := 4  # células do objeto mais alto
const COPA := AABB(Vector3(-1.2, 0.4, -1.2), Vector3(2.4, 5.4, 2.4))  # o que a árvore tapa, a partir do pé
const FURO := 0.9  # m: quanto o furo é mais largo que a linha da câmera até ele

var _mundo: Mundo
var _originais: Dictionary = {}  # índice da célula -> {tipo, pos}
var _vivos: Dictionary = {}      # índice -> ObjetoMundo
var _removidos: Dictionary = {}  # índice -> Jogo.tempo da remoção
var _frutas: Dictionary = {}     # índice -> quando a fruta volta, dos arbustos que ainda não apareceram
var _por_chunk: Dictionary = {}  # Vector2i -> índices do que nasce nele
var _arvores: Dictionary = {}    # Vector2i -> árvores de pé
var _feridos: Dictionary = {}    # índice -> vida que resta, dos que levaram golpe e ficaram longe
var _prontos: Dictionary = {}    # chunks montados
var _fazendo: Array = []         # índices que faltam do chunk que está sendo montado; o último é o próximo
var _qual := PertoPrimeiro.NENHUM  # e que chunk é
var _ate := INF                  # m; INF = monta tudo e não solta nada
var _aqui := []             # em que pedaço está cada pessoa
var _de_sobra: Array[Vector2i] = []
var _fila := PertoPrimeiro.new()
var _checar_em := 0.0
var _modelos: Array = []         # nomes que faltam carregar
var bosque := Bosque.new(_vivos_de)
var pomar := Pomar.new(self)     # as que alguém plantou
var _na_frente: Dictionary = {}  # árvore com furo agora -> a câmera está dentro da copa dela?

func montar(mundo: Mundo, semente: int, tudo := true) -> void:
	_mundo = mundo
	mundo.ausente = ausente
	mundo.recarregado.connect(_tirar_do_ar)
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
		for nome: String in ObjetoMundo.VARIANTES.get(o["tipo"], [o["tipo"]]):
			if not _modelos.has(nome):
				_modelos.append(nome)
	_fila.encher(_por_chunk.keys())
	_montar_ate(INF if tudo else PertoPrimeiro.PERTO)

# O que nasce numa ilha nova: índice -> {tipo, pos}, e os índices de cada pedaço.
func somar(novos: Dictionary, por_chunk: Dictionary) -> void:
	_originais.merge(novos)
	_por_chunk.merge(por_chunk)
	_fila.encher(por_chunk.keys())

# O que nasce no fundo de uma ravina, onde o chão de cima já foi aberto: [{tipo, pos, giro}].
func juntar(novos: Array) -> void:
	var pedacos := {}
	for o: Dictionary in novos:
		var i := Mundo.indice(o["pos"])
		if not _originais.has(i):
			_por_chunk.get_or_add(_chunk(o["pos"]), []).append(i)
		_originais[i] = o.merged({"no_fundo": true})
		pedacos[_chunk(o["pos"])] = true
	for c: Vector2i in pedacos:
		_prontos.erase(c)
	_fila.encher(pedacos.keys())

# vista = até onde se enxerga, em metros.
func montar_ate(vista: float) -> void:
	_ate = minf(vista, VisaoMundo.MAIS_LONGE) + PertoPrimeiro.ALEM
	_aqui = []

func ver_ate(miudo: float, fundo: float) -> void:
	ObjetoMundo.miudo_ate = miudo
	ObjetoMundo.fundo_ate = fundo
	for o: ObjetoMundo in _vivos.values():
		o.ajustar_alcance()
	bosque.ver_ate(fundo)

# Tudo, e daí em diante nada sai da memória.
func terminar() -> void:
	_ate = INF
	_montar_ate(INF)

# O que está em volta de quem joga, já.
func terminar_perto() -> void:
	_montar_ate(PertoPrimeiro.PERTO)

# As árvores e pedras em volta de quem joga já estão no lugar?
func montado() -> bool:
	return _qual == PertoPrimeiro.NENHUM and _fila.nada_a_menos_de(_ate)

func _montar_ate(longe: float) -> void:
	while _comecar(longe):
		_povoar(INF)

static func _chunk(p: Vector3i) -> Vector2i:
	return Mundo.pedaco(p.x, p.z)

# Tem chunk pra montar? Continua o que ficou pela metade ou pega o mais perto.
func _comecar(longe: float) -> bool:
	if _qual == PertoPrimeiro.NENHUM:
		_qual = _fila.proximo(longe)
		_fazendo = _por_chunk.get(_qual, []).duplicate()
	return _qual != PertoPrimeiro.NENHUM

# Até `quantos` objetos do chunk da vez. Devolve quantos fez.
func _povoar(quantos: float) -> int:
	var feitos := 0
	while not _fazendo.is_empty():
		if feitos >= quantos:
			return feitos
		var i: int = _fazendo.pop_back()
		if _removidos.has(i) or _vivos.has(i) or _tirado(i):
			continue
		var pos: Vector3i = _originais[i]["pos"]
		if _cabe(pos) and not _mundo.ocupados.get(pos) is Estrutura and pomar.em(pos) == null:
			_criar(i)
			feitos += 1
		else:
			_removidos[i] = Jogo.tempo  # construíram ou cavaram antes da vez dela
	_prontos[_qual] = true
	bosque.mudou(_qual)
	_qual = PertoPrimeiro.NENHUM
	return feitos

# Ficou longe: sai da cena e da conta do mundo. O que se sabe de cada um fica, pra voltar igual.
func _soltar(c: Vector2i) -> void:
	if not _prontos.erase(c):
		return
	bosque.soltar(c)
	for i: int in _por_chunk[c]:
		var o: ObjetoMundo = _vivos.get(i)
		if o == null:
			continue
		if o.fruta_em > Jogo.tempo:
			_frutas[i] = o.fruta_em
		if o.vida_restante() < 1.0:
			_feridos[i] = o.vida
		_vivos.erase(i)
		_arvores.get(c, []).erase(o)
		o.guardar()
	_fila.pedir(c)

# Uma dungeon abriu o chão embaixo do que já estava montado: sai da cena, sem contar como colhido por ninguém.
func _tirar_do_ar() -> void:
	for i: int in _vivos.keys():
		if _originais.has(i) and _tirado(i):
			(_vivos[i] as ObjetoMundo).guardar()
			_vivos.erase(i)

# Abriram o chão embaixo dele? O que nasceu junto com o buraco fica.
func _tirado(i: int) -> bool:
	return _mundo.aberta(_originais[i]["pos"]) and not _originais[i].has("no_fundo")

# O tipo do que existe nesta célula e ainda não está montado, ou "".
func ausente(p: Vector3i) -> String:
	for y in ALTO:
		var i := Mundo.indice(p - Vector3i(0, y, 0))
		if _originais.has(i) and not _vivos.has(i) and not _removidos.has(i) and not _tirado(i):
			var tipo: String = _originais[i]["tipo"]
			return tipo if int(ObjetoMundo.TIPOS[tipo].get("altura", 1)) > y else ""
	return ""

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
	if _feridos.has(i):
		o.vida = _feridos[i]
		_feridos.erase(i)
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

# Como o que nasceu nesta célula está: [sumiu, vida ou -1 se inteira, quando a fruta volta]. [] = aqui não nasce nada.
func estado(c: Vector3i) -> Array:
	var i := Mundo.indice(c)
	if not _originais.has(i):
		return []
	var o: ObjetoMundo = _vivos.get(i)
	if o != null:
		return [false, o.vida if o.vida_restante() < 1.0 else -1.0, o.fruta_em]
	return [_removidos.has(i), _feridos.get(i, -1.0), _frutas.get(i, 0.0)]

# Visitando: está assim na ilha de quem hospeda.
func por_de_fora(c: Vector3i, estado_dela: Array, pancada: Vector3) -> void:
	var i := Mundo.indice(c)
	if estado_dela.size() != 3 or not _originais.has(i):
		return
	var o: ObjetoMundo = _vivos.get(i)
	if estado_dela[0]:
		if o != null:
			o.sumir(pancada)
		elif not _removidos.has(i):
			_removidos[i] = Jogo.tempo
			mudou.emit(c)
			bosque.mudou(_chunk(c))
		return
	if _removidos.erase(i):
		mudou.emit(c)
		if _prontos.has(_chunk(c)) and _cabe(c):
			_criar(i)
			o = _vivos[i]
		bosque.mudou(_chunk(c))
	if o != null:
		o.ficou_com(estado_dela[1] if estado_dela[1] >= 0.0 else float(o.dados().get("vida", 1)), pancada)
		if o.fruta_em != estado_dela[2]:
			o.fruta_em = estado_dela[2]
		return
	_feridos.erase(i)
	_frutas.erase(i)
	if estado_dela[1] >= 0.0:
		_feridos[i] = estado_dela[1]
	if estado_dela[2] > Jogo.tempo:
		_frutas[i] = estado_dela[2]

# Os que apanharam e estão de pé: [[índice, vida]]. Não vão pra partida, mas quem chega na ilha os vê como estão.
func feridos() -> Array:
	var lista := _feridos.keys().map(func(i: int) -> Array: return [i, _feridos[i]])
	for i: int in _vivos:
		if _vivos[i].vida_restante() < 1.0:
			lista.append([i, _vivos[i].vida])
	return lista

func _ao_destruir(o: ObjetoMundo) -> void:
	var i := Mundo.indice(o.celula)
	_vivos.erase(i)
	_removidos[i] = Jogo.tempo
	mudou.emit(o.celula)
	bosque.mudou(_chunk(o.celula))
	_arvores.get(_chunk(o.celula), []).erase(o)

func _process(dt: float) -> void:
	if not _modelos.is_empty():  # logo ao abrir, um por quadro: senão o jogo engasga ao chegar num bioma novo
		var modelo := Modelos.malha(_modelos.pop_back())
		if Bosque.ralo:
			Modelos.rala(modelo)
	var falta := POR_QUADRO
	while falta > 0 and _comecar(_ate):
		falta -= maxi(1, _povoar(falta))
	if is_instance_valid(Jogo.jogador):
		bosque.atualizar(_chunk(Vector3i(Jogo.jogador.corpo.position.floor())))
	_soltar_longe()
	_abrir_visao()
	if Jogo.tempo >= _checar_em and Jogo.mando:
		_checar_em = Jogo.tempo + 2.0
		renascer()

func _soltar_longe() -> void:
	if _ate == INF:
		return
	var agora := PertoPrimeiro.de_onde().map(func(p: Vector2) -> Vector2i: return Mundo.pedaco(floori(p.x), floori(p.y)))
	if agora != _aqui:  # o amigo também deixa pedaço pra trás
		_aqui = agora
		_de_sobra = PertoPrimeiro.de_sobra(_prontos.keys(), _ate)
	if not _de_sobra.is_empty():
		_soltar(_de_sobra.pop_back())

# A árvore com o pé aqui fica entre a câmera e o peito dele? A largura do furo só conta pro lado da câmera: a que está nas costas não tapa nada.
static func tapa(pe: Vector3, camera: Vector3, peito: Vector3) -> bool:
	return AABB(COPA.position + pe, COPA.size).grow(FURO).intersects_segment(camera, peito.move_toward(camera, minf(FURO, camera.distance_to(peito) * 0.5))) != null

# Árvore entre a câmera e o jogador ganha um furo em volta dele. Na 1ª pessoa não tem o que tapar.
func _abrir_visao() -> void:
	var j := Jogo.jogador
	if j == null:
		return
	var tapam := {}
	if j.camera_rig.modo != CameraRig.Modo.PRIMEIRA:
		var camera := j.camera_rig.camera.global_position
		var peito := j.corpo.position + Vector3.UP
		for m: ShaderMaterial in [Malha.material_furado(), Malha.material_sem_copa()]:
			m.set_shader_parameter("peito", peito)
		var perto := _chunk(Vector3i(peito))
		for x in range(-1, 2):
			for z in range(-1, 2):
				for o: ObjetoMundo in _arvores.get(perto + Vector2i(x, z), []):
					if tapa(o.position, camera, peito):
						var dentro := o.dentro_da_copa(camera, _na_frente.get(o, false))
						if _na_frente.get(o) != dentro:
							o.furar(true, dentro)
						tapam[o] = dentro
	for o: Variant in _na_frente:
		if not tapam.has(o) and is_instance_valid(o) and not o.is_queued_for_deletion():  # pela rede ela pode ter caído neste mesmo quadro
			o.furar(false)
	_na_frente = tapam

# Árvore, cogumelo e flor voltam depois de 3 dias, se o lugar ainda serve e não tem construção por perto.
func renascer() -> void:
	var espera: float = DIAS_PRA_RENASCER * Dados.const_("dia_segundos")
	for i: int in _removidos.keys():
		var info: Dictionary = ObjetoMundo.TIPOS[_originais[i]["tipo"]]
		if (info.has("copa") or info.has("renasce")) and Jogo.tempo - _removidos[i] >= espera and _lugar_livre(_originais[i]["pos"]):
			_removidos.erase(i)
			mudou.emit(_originais[i]["pos"])
			if not _fila.falta.has(_chunk(_originais[i]["pos"])) and _chunk(_originais[i]["pos"]) != _qual:  # senão ela nasce quando chegar a vez do chunk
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
	_feridos.clear()
	for par: Array in d.get("feridos", []):  # só na ilha que veio pela rede
		if _originais.has(int(par[0])):
			_feridos[int(par[0])] = float(par[1])
	_prontos.clear()
	_qual = PertoPrimeiro.NENHUM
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
	_fila.encher(_por_chunk.keys())
	if ja_tinha_tudo and not is_inside_tree():
		terminar()
