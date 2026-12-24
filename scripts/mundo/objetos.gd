extends Node3D
class_name Objetos
# Árvores, pedras e coletáveis que nascem com o mapa.

const DIAS_PRA_RENASCER := 3
const LONGE_DE_CONSTRUCAO := 12.0
const COPA := AABB(Vector3(-1.1, 0.4, -1.1), Vector3(2.2, 3.9, 2.2))  # o que a árvore tapa, a partir do pé
const VEIOS := {Mundo.Bloco.COBRE: "veio_cobre", Mundo.Bloco.ESTANHO: "veio_estanho", Mundo.Bloco.FERRO: "veio_ferro"}

var _mundo: Mundo
var _originais: Dictionary = {}  # índice da célula -> {tipo, pos}
var _vivos: Dictionary = {}      # índice -> ObjetoMundo
var _removidos: Dictionary = {}  # índice -> Jogo.tempo da remoção
var _checar_em := 0.0
var _na_frente: Dictionary = {}  # árvores transparentes agora, ou voltando ao normal

func montar(mundo: Mundo, semente: int) -> void:
	_mundo = mundo
	add_to_group("persistente")
	for o: Dictionary in Gerador.objetos(semente, mundo.blocos):
		if o["tipo"] is int:  # minério: o gerador dá o bloco do chão, o modelo fica em cima dele
			o = {"tipo": VEIOS[o["tipo"]], "pos": o["pos"] + Vector3i.UP}
		var pos: Vector3i = o["pos"]
		if Vector2(pos.x - 64, pos.z - 64).length() > 2.5:
			_originais[Mundo.indice(pos)] = o
	for i: int in _originais:
		_criar(i)

func em(celula: Vector3i) -> ObjetoMundo:
	return _vivos.get(Mundo.indice(celula))

func _criar(i: int) -> void:
	var o := ObjetoMundo.new()
	o.configurar(_originais[i]["tipo"], _originais[i]["pos"])
	o.fincar(_mundo)
	o.destruido.connect(_ao_destruir)
	_vivos[i] = o
	add_child(o)

func _ao_destruir(o: ObjetoMundo) -> void:
	var i := Mundo.indice(o.celula)
	_vivos.erase(i)
	_removidos[i] = Jogo.tempo

func _process(dt: float) -> void:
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
		for o: ObjetoMundo in _vivos.values():
			if o.tipo == "arvore" and AABB(COPA.position + o.position, COPA.size).intersects_segment(camera, peito) != null:
				_na_frente[o] = true
	for o: Variant in _na_frente.keys():
		if not is_instance_valid(o) or o.is_queued_for_deletion() or not o.clarear(_na_frente[o], dt):
			_na_frente.erase(o)
		else:
			_na_frente[o] = false  # quem ainda tapa se anota de novo no próximo quadro

# Árvore volta depois de 3 dias, se o lugar ainda serve e não tem construção por perto.
func renascer() -> void:
	var espera: float = DIAS_PRA_RENASCER * Dados.const_("dia_segundos")
	for i: int in _removidos.keys():
		if _originais[i]["tipo"] == "arvore" and Jogo.tempo - _removidos[i] >= espera and _lugar_livre(_originais[i]["pos"]):
			_removidos.erase(i)
			_criar(i)

func _lugar_livre(pos: Vector3i) -> bool:
	if not _mundo.solido(pos + Vector3i.DOWN):
		return false
	for y in 4:
		if _mundo.solido(pos + Vector3i(0, y, 0)) or _mundo.ocupados.has(pos + Vector3i(0, y, 0)):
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
	return {"removidos": fora, "frutas": frutas}

func carregar(d: Dictionary) -> void:
	_removidos.clear()
	for par: Array in d.get("removidos", []):
		if _originais.has(int(par[0])):  # save de outra versão pode citar o que não nasce mais
			_removidos[int(par[0])] = float(par[1])
	for i: int in _originais:
		if _vivos.has(i):
			_vivos[i].arrancar()
			_vivos.erase(i)
	for i: int in _originais:
		# save de quando minério era bloco: já cavaram ali ou tem terra em cima
		if VEIOS.values().has(_originais[i]["tipo"]) and not _cabe(_originais[i]["pos"]):
			_removidos[i] = Jogo.tempo
		if not _removidos.has(i):
			_criar(i)
	for par: Array in d.get("frutas", []):
		if _vivos.has(int(par[0])):
			_vivos[int(par[0])].fruta_em = float(par[1])
