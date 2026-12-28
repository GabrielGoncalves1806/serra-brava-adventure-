extends Node
class_name Pegadas
# Conta pra jornada onde a pessoa desta máquina já pisou, e o que ela veste. Olha de segundo em segundo. Visitando, também: quem hospeda fica sabendo por JornadaNaRede.

const A_CADA_S := 1.0
const DENTRO := 3.0   # metros de rocha em cima: já entrou na caverna
const BAIA := 24.0    # m do meio da Ilha Partida: aí é a água de dentro dela
const PRAIA := 3.0    # m de folga na areia
const ENTRADA := 22.0 # m da boca de uma dungeon: já se vê o que é

var _olha_em := 0.0

func _process(dt: float) -> void:
	_olha_em -= dt
	if _olha_em <= 0:
		_olha_em = A_CADA_S
		olhar()

func olhar() -> void:
	var j := Jogo.jogador
	if j == null or Jogo.mundo == null:
		return
	var p := j.corpo.position
	if j.vestido() and (Jogo.mando or Jogo.progressao.feito("fabricou:casaco")):  # o de quem visita pode ser o emprestado
		_fez("vestiu:casaco")
	if j.lampiao.tem():
		_fez("vestiu:lampiao")
	for qual: String in Armadura.CONJUNTOS:
		var pecas := j.inventario.pecas_de(qual)
		if pecas > 0:
			_fez("vestiu:armadura")
		if pecas == 3:
			_fez("vestiu:armadura_" + qual)
	var acessorios := j.inventario.acessorios().size()
	if acessorios > 0:
		_fez("vestiu:acessorio")
	if j.inventario.usa(Inventario.DAS_COSTAS):
		_fez("vestiu:mochila")
	if acessorios >= 3:
		_fez("vestiu:tres_acessorios")
	if Jogo.mundo.fundo(p + Vector3.UP) >= DENTRO:
		_fez("entrou:caverna")
	if Jogo.masmorras != null and Jogo.masmorras.lista.any(func(m: Masmorra) -> bool: return Vector3(m.porta_de_fora()).distance_to(p) <= ENTRADA):
		_fez("achou:dungeon")
	if Jogo.ravinas != null:
		for viu in Jogo.ravinas.o_que_viu(p):
			_fez(viu)
	var ilha := Ilhas.em(p)
	if ilha.is_empty() or ilha["id"] == "casa" or Ilhas.ate(ilha, p) > PRAIA:
		return
	if j.barco == null:
		_fez("chegou:" + ilha["id"])
	elif ilha["id"] == "partida" and Ilhas.ate(ilha, p) < BAIA - ilha["raio"]:
		_fez("chegou:baia")

func _fez(condicao: String) -> void:
	Eventos.fez.emit(condicao, 1)
