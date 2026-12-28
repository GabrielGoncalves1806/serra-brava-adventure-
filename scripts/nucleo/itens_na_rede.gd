extends Node
class_name ItensNaRede
# O que está no chão. Quem hospeda diz o que caiu, quem pegou e o que sumiu, cada um pelo seu número; a queda e o balanço cada aparelho desenha o seu.
# Mora em Junto.itens: o mesmo lugar nos dois jogos.

const OLHA_MS := 100
const VOA_S := 0.15    # de quem pegou, até a mão dele

var _tem := {}         # hospedando: id de quem já recebeu a ilha
var _contei := {}      # número -> [quantos, onde], como os outros sabem
var _olha_em := 0
var _de_pe := false
var _espera: Array[Callable] = []  # visitando: o que chegou antes de a ilha ficar de pé

func esquecer() -> void:
	if Jogo.drops != null and is_instance_valid(Jogo.drops) and Jogo.drops.pegaram.is_connected(_pegaram):
		Jogo.drops.pegaram.disconnect(_pegaram)
	_tem.clear()
	_contei.clear()
	_espera.clear()
	_de_pe = false

# Hospedando: a ilha dele acabou de sair daqui, com o que está no chão agora.
func comecar(id: int) -> void:
	if _tem.is_empty():
		_contei.clear()
		Jogo.drops.pegaram.connect(_pegaram)
	else:
		_olhar()  # os outros ficam sabendo do que é novo antes de ele entrar na conta
	for d in Jogo.drops.lista():
		_contei[d.numero] = [d.n, d.position]
	_tem[id] = true

func saiu(id: int) -> void:
	if _tem.erase(id) and _tem.is_empty() and Jogo.drops != null and Jogo.drops.pegaram.is_connected(_pegaram):
		Jogo.drops.pegaram.disconnect(_pegaram)

func montou() -> void:
	_de_pe = true
	for o_que in _espera:
		o_que.call()
	_espera.clear()

# Quem chama é o Junto, a cada quadro, com mais alguém na ilha.
func passar(agora: int) -> void:
	if _tem.is_empty() or Jogo.drops == null or agora < _olha_em:
		return
	_olha_em = agora + OLHA_MS
	_olhar()

func _olhar() -> void:
	var novos := []
	var mudou := []
	var vivos := {}
	for d in Jogo.drops.lista():
		vivos[d.numero] = true
		if not _contei.has(d.numero):
			novos.append([d.numero, String(d.id), d.n, d.position, d.raridade, d._dir if d.fincado else Vector3.ZERO, d._em])
			_contei[d.numero] = [d.n, d.position]
		elif d.n != _contei[d.numero][0] or d.position.distance_to(_contei[d.numero][1]) > 0.3:
			mudou.append([d.numero, d.n, d.position])
			_contei[d.numero] = [d.n, d.position]
	var foram := _contei.keys().filter(func(k: int) -> bool: return not vivos.has(k))
	for k: int in foram:
		_contei.erase(k)
	for id: int in _tem:
		if not novos.is_empty():
			_cairam.rpc_id(id, novos)
		if not mudou.is_empty() or not foram.is_empty():
			_mudaram.rpc_id(id, mudou, foram)

func _pegaram(d: Drop, quem: Jogador, quanto: int) -> void:
	if not _contei.has(d.numero):  # caiu e foi pego sem ninguém ter visto
		_olhar()
	var id: int = (quem as Amigo).id if quem is Amigo else 1
	for outro: int in _tem:
		_pegou.rpc_id(outro, d.numero, id, String(d.id), quanto)

@rpc("authority", "call_remote", "reliable", 0)
func _cairam(novos: Array) -> void:
	_na_ilha(func() -> void:
		for i: Variant in novos:
			if not (i is Array and i.size() == 7 and i[0] is int and i[1] is String and i[2] is int and i[3] is Vector3 and i[4] is String and i[5] is Vector3 and i[6] is Vector3i) \
					or Dados.item(StringName(i[1])).is_empty() or Jogo.drops.com_o_numero(i[0]) != null:
				continue
			var d := Jogo.drops.soltar(StringName(i[1]), i[2], i[3])
			d.numero = i[0]
			d.realcar(i[4] if Saque.COR.has(i[4]) else "")
			if i[5] != Vector3.ZERO:
				d.fincar(i[5], i[6]))

@rpc("authority", "call_remote", "reliable", 0)
func _mudaram(quais: Array, foram: Array) -> void:
	_na_ilha(func() -> void:
		for i: Variant in quais:
			var d: Drop = Jogo.drops.com_o_numero(i[0]) if i is Array and i.size() == 3 and i[0] is int and i[1] is int and i[2] is Vector3 else null
			if d != null:
				d.n = i[1]
				d.acertar(i[2])
		for k: Variant in foram:
			var d: Drop = Jogo.drops.com_o_numero(k) if k is int else null
			if d != null:
				d.queue_free())

# Foi pra mão de alguém: voa até ela, e quem pegou ouve e lê, como sempre.
@rpc("authority", "call_remote", "reliable", 0)
func _pegou(qual: int, quem: int, o_que: String, quanto: int) -> void:
	_na_ilha(func() -> void:
		if quem == Junto.eu():
			Drop.dizer_que_peguei(StringName(o_que), quanto)
		var pessoa: Pessoa = Jogo.jogador if quem == Junto.eu() else Junto.corpos.amigos.get(quem)
		var d := Jogo.drops.com_o_numero(qual)
		if d == null or pessoa == null:
			return
		var voa := NoChao.new(Modelos.item(d.id))
		Jogo.drops.get_parent().add_child(voa)
		voa.position = d.position
		if quanto >= d.n:
			d.visible = false  # daqui a pouco ele some da conta
		var t := voa.create_tween()
		t.tween_property(voa, "position", pessoa.corpo.position + Vector3.UP * 0.6, VOA_S)
		t.tween_callback(voa.queue_free))

func _na_ilha(o_que: Callable) -> void:
	if _de_pe:
		if Jogo.drops != null and not Jogo.mando:
			o_que.call()
	else:
		_espera.append(o_que)
