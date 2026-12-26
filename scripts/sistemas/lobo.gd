extends Animal
class_name Lobo
# Mora na mata e na serra; de noite ronda em todo lugar. Caça coelho e cervo, encara gente que chega perto e tem pavor de fogueira.

const FARO := 15.0
const DESISTE := 23.0
const BEIRA_DA_LUZ := 6.8  # daqui pra dentro ele contorna em vez de entrar
const VOLTA := 1.6
const VAI_EMBORA := 5.0    # m/s, de quem amanheceu fora da terra dele
const SOME_DE_DIA := 28.0
const MORDE_PRESA := 1.25
const MORDE_A_CADA := 1.3
const BOTE_NA_PRESA := 1.25
const CHEIO_S := 120.0     # depois de comer, sem caçar

var _presa: Animal
var _cheio := 0.0
var _morde_em := 0.0

func _decidir(dt: float) -> Vector3:
	_cheio = maxf(0.0, _cheio - dt)
	_morde_em -= dt
	if fauna.sobra(self) or not fauna.terra_de_lobo(corpo.position):
		return _voltar_pra_terra()
	var fogo: Variant = fauna.fogo_perto(corpo.position, BEIRA_DA_LUZ)
	if fogo != null and _ate(fogo).length() < Dados.const_("fogueira_afasta_lobo_m"):
		estado = Estado.FOGE
		foge_de = fogo
		_presa = null
		_avanca = false
		return _longe_de(fogo) * dados()["corrida"]
	var quer: Variant = atencao.passo(dt)
	if quer == null:
		_farejar()
		quer = _cacar() if _presa != null else _passear()
	else:
		_presa = null  # gente por perto: a caça fica pra depois
	if fogo != null and quer.normalized().dot(_longe_de(fogo)) < 0.3:
		quer = _longe_de(fogo).rotated(Vector3.UP, PI / 2.0 * _lado) * VOLTA
	return quer

# De dia: quem é da mata volta pra ela. Quem só veio pela noite vai embora, e some longe da vista.
func _voltar_pra_terra() -> Vector3:
	_presa = null
	_avanca = false
	atencao.fase = Atencao.Fase.CALMO
	var pessoa := Jogo.mais_perto(corpo.position)
	if casa != Vector3.INF and not fauna.sobra(self) and fauna.terra_de_lobo(casa):
		estado = Estado.ANDA
		return _ate(casa).normalized() * dados()["corrida"]
	if pessoa == null:
		return Vector3.ZERO
	estado = Estado.FOGE
	foge_de = pessoa.corpo.position
	if _ate(foge_de).length() > SOME_DE_DIA and not fauna.a_vista(corpo.position):
		fauna.sumir(self)
	return _longe_de(foge_de) * VAI_EMBORA

# Atrás de um coelho, só repara em gente bem perto.
func repara() -> float:
	return 0.5 if _presa != null else super()

func briga_em(p: Vector3) -> bool:
	return fauna.terra_de_lobo(p)

func _matilha() -> Array[Lobo]:
	var lista: Array[Lobo] = [self]
	for a in fauna.bichos:
		if a is Lobo and a != self and bando != 0 and a.bando == bando:
			lista.append(a)
	return lista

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
	estado = Estado.ANDA
	_destino = _presa.corpo.position
	var falta := _ate(_presa.corpo.position)
	if falta.length() < BOTE_NA_PRESA:
		if _morde_em <= 0:
			_morde_em = MORDE_A_CADA
			_presa.apanhar(MORDE_PRESA, corpo.position, 1.0, false)
			if _presa.vida <= 0:
				for outro in _matilha():
					outro._cheio = CHEIO_S
					outro._presa = null
		return Vector3.ZERO
	return falta.normalized() * dados()["cacando"]
