extends Node
class_name Mola
# O que o Trampolim de gosma faz: quem pisa nele sobe. Quem cai de mais alto sobe um pouco mais, até o teto.

const SOBE := 13.6          # m/s: quase quatro blocos
const TETO := 16.4          # m/s: cinco e meio
const DEVOLVE := 0.82       # do tanto que se vinha caindo
const RAIO := 0.62          # m do meio dele
const ALTO := 0.55
const DESCANSA_S := 0.18

var _dela: Estrutura
var _em := 0.0
var _afunda := 0.0          # 1 = acabou de ser pisado
var _caindo := {}           # quem -> com que velocidade vinha

func _init(dela: Estrutura) -> void:
	_dela = dela

func _physics_process(dt: float) -> void:
	_em -= dt
	_afunda = move_toward(_afunda, 0.0, dt * 3.2)
	if _dela._malha != null:
		var u := _afunda * cos(_afunda * 9.0)
		_dela._malha.scale = Vector3(1.0 + 0.10 * u, 1.0 - 0.45 * u, 1.0 + 0.10 * u)
	for quem: Pessoa in Jogo.pessoas:
		if not is_instance_valid(quem) or quem.corpo == null:
			continue
		var corpo := quem.corpo
		if em_cima(corpo.position) and corpo.no_chao and _em <= 0.0:
			corpo.velocidade_y = clampf(-float(_caindo.get(quem, 0.0)) * DEVOLVE, SOBE, TETO)
			corpo.no_chao = false
			_em = DESCANSA_S
			_afunda = 1.0
			Sons.tocar("trampolim", _dela.position, 1.0 + 0.12 * (corpo.velocidade_y - SOBE) / (TETO - SOBE))
			if quem == Jogo.jogador:
				Eventos.fez.emit("quicou", 1)
		_caindo[quem] = corpo.velocidade_y

func em_cima(p: Vector3) -> bool:
	return Fauna._distancia(p, _dela.position) < RAIO and p.y - _dela.position.y > -0.1 and p.y - _dela.position.y < ALTO
