extends Node
class_name CaidosNaRede
# Os corpos de quem desmaiou são de quem hospeda: ele diz onde estão, de quem são e o que têm, e quem visita só os mostra.
# Mora em Junto.caidos: o mesmo lugar nos dois jogos.

var _tem := {}          # hospedando: id de quem já recebeu a ilha
var _mudou := false
var _de_pe := false
var _espera: Variant = null  # visitando: o que chegou antes de a ilha ficar de pé

func esquecer() -> void:
	_calar()
	_tem.clear()
	_mudou = false
	_de_pe = false
	_espera = null

func _calar() -> void:
	if is_instance_valid(Jogo.caidos) and Jogo.caidos.mudou.is_connected(_anotar):
		Jogo.caidos.mudou.disconnect(_anotar)

func comecar(id: int) -> void:
	if _tem.is_empty():
		_calar()
		Jogo.caidos.mudou.connect(_anotar)
	_tem[id] = true
	_mudou = true  # eles não vão no retrato da ilha: cada um lê de quem é o corpo

func saiu(id: int) -> void:
	if _tem.erase(id) and _tem.is_empty():
		_calar()
		_mudou = false

func _anotar() -> void:
	_mudou = true

func parada() -> bool:
	return not _mudou

# Quem chama é o Junto, a cada quadro, com mais alguém na ilha.
func passar() -> void:
	if not _mudou or Jogo.caidos == null:
		return
	_mudou = false
	for id: int in _tem:
		_sao.rpc_id(id, Jogo.caidos.pra(Junto.gente[id]["numero"]))

@rpc("authority", "call_remote", "reliable", 0)
func _sao(lista: Array) -> void:
	if not _de_pe:
		_espera = lista
	elif Jogo.caidos != null:
		Jogo.caidos.por_de_fora(lista)

func montou() -> void:
	_de_pe = true
	if _espera != null:
		_sao(_espera)
	_espera = null

# Alguém desmaiou: os outros ficam sabendo.
func contar(quem: Pessoa) -> void:
	var nome: String = quem.nome if quem is Amigo else Junto.gente.get(1, {}).get("nome", "")
	for outro: Pessoa in Jogo.pessoas:
		if outro != quem:
			Junto.conta.aviso(outro, "%s desmaiou" % nome)
