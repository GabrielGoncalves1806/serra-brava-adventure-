extends Animal
class_name Lobo
# Só anda no escuro, de noite ou na mata fechada: caça coelho e cervo, ataca o jogador e tem pavor de fogueira.

const FARO := 15.0
const DESISTE := 23.0
const BEIRA_DA_LUZ := 6.8  # daqui pra dentro ele contorna em vez de entrar
const VOLTA := 1.6
const FOGE_DO_DIA := 5.0
const SOME_DE_DIA := 18.0
const MORDE_PRESA := 1.25
const MORDE_A_CADA := 1.3
const BOTE_NA_PRESA := 1.25
const CHEIO_S := 120.0     # depois de comer, sem caçar
const PERTO_DEMAIS := 8.0  # e nesse tempo só ataca gente daqui pra dentro

var _presa: Animal
var _cheio := 0.0
var _morde_em := 0.0

func _decidir(dt: float) -> Vector3:
	_cheio = maxf(0.0, _cheio - dt)
	_morde_em -= dt
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var jogador := pessoa.corpo.position
	if not fauna.escuro(corpo.position):
		estado = Estado.FOGE
		foge_de = jogador
		if _ate(jogador).length() > SOME_DE_DIA:
			fauna.sumir(self)
		return _longe_de(jogador) * FOGE_DO_DIA
	_farejar()
	var fogo: Variant = fauna.fogo_perto(corpo.position, BEIRA_DA_LUZ)
	if fogo != null and _ate(fogo).length() < Dados.const_("fogueira_afasta_lobo_m"):
		estado = Estado.FOGE
		foge_de = fogo
		_presa = null
		return _longe_de(fogo) * dados()["corrida"]
	if _cheio > 0 and _ate(jogador).length() > PERTO_DEMAIS:
		if estado == Estado.ATACA or estado == Estado.FOGE:
			_pastar()
		return _passear()
	estado = Estado.ATACA
	var quer := _cacar() if _presa != null else _investir()
	if fogo != null and quer.normalized().dot(_longe_de(fogo)) < 0.3:
		quer = _longe_de(fogo).rotated(Vector3.UP, PI / 2.0 * _lado) * VOLTA
	return quer

func _farejar() -> void:
	if _presa != null and (not is_instance_valid(_presa) or _presa.vida <= 0 or _ate(_presa.corpo.position).length() > DESISTE):
		_presa = null
	if _presa == null and _cheio <= 0:
		var perto := FARO
		for a: Animal in fauna.bichos:
			if a.dados()["arisco"] and _ate(a.corpo.position).length() < perto:
				perto = _ate(a.corpo.position).length()
				_presa = a

func _cacar() -> Vector3:
	var falta := _ate(_presa.corpo.position)
	if falta.length() < BOTE_NA_PRESA:
		if _morde_em <= 0:
			_morde_em = MORDE_A_CADA
			_presa.apanhar(MORDE_PRESA, corpo.position, 1.0, false)
			if _presa.vida <= 0:
				_cheio = CHEIO_S
				_presa = null
		return Vector3.ZERO
	return falta.normalized() * dados()["cacando"]
