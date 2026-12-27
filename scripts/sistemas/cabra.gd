extends Animal
class_name Cabra
# A cabra-montesa da serra. Pasta em paz; quem encosta demais leva uma marrada que machuca pouco e joga longe, e na serra isso é ladeira abaixo.

const EMPURRA := 11.0      # m/s de quem levou
const EMPURRA_S := 0.32
const BERRA_A_CADA := [9.0, 22.0]

var _levou: Pessoa
var _leva_s := 0.0
var _pra := Vector3.ZERO
var _berra_em := 5.0

func acertou(pessoa: Pessoa, deu: Escudo.Defesa) -> void:
	super(pessoa, deu)
	if deu == Escudo.Defesa.APAROU:
		return
	_levou = pessoa
	_pra = ataque.rumo
	_leva_s = EMPURRA_S * (0.5 if deu == Escudo.Defesa.SEGUROU else 1.0)   # o escudo segura a dor, e metade do tranco

func _physics_process(dt: float) -> void:
	super(dt)
	if _leva_s > 0.0:
		_leva_s -= dt
		if not is_instance_valid(_levou) or not _levou.arrastar(_pra * EMPURRA * dt):
			_leva_s = 0.0
	_berra_em -= dt
	if _berra_em <= 0.0:
		_berra_em = fauna.sorte.randf_range(BERRA_A_CADA[0], BERRA_A_CADA[1])
		if atencao.fase == Atencao.Fase.CALMO and vida > 0:
			Sons.tocar("berra", corpo.position)
