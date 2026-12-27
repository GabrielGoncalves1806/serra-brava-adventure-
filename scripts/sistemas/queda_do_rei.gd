extends Node3D
class_name QuedaDoRei
# Só o desenho do Rei da mina vencido: o carrinho tomba de lado, ele é jogado pra fora de cambalhota e cai de costas, a coroa voa, quica e roda no chão até parar, e tudo afunda. É a mesma pele: cada um dos três vai pro seu lado (CorpoDoRei.solto).

const TOMBA_S := 0.55
const CAI_S := 0.88
const FICA_S := 4.4
const ACABA_S := 5.8
const MEIO := Vector3(0, 1.2, -0.1)          # em volta de onde ele gira
const DEITA := Vector3(-2.45, 0.60, -0.10)    # e onde isso fica, com ele no chão
const LARGA_S := 0.14                        # a coroa sai da cabeça
const PARA_S := 2.9                          # e para de rodar

var _corpo: CorpoDoRei
var _y := 0.0
var _ha := 0.0
var _coroa := Vector3.ZERO
var _coroa_v := Vector3(-2.3, 4.3, 1.25)
var _quicou := 0
var _caiu_em := 0.0

static func cair(quem: ReiDaMina, modelo: Node3D, vivo: CorpoDoRei) -> void:
	var pai := quem.get_parent()
	if pai == null or not quem.is_inside_tree():  # teste sem cena
		return
	var q := QuedaDoRei.new()
	pai.add_child(q)
	q.position = quem.corpo.position
	q._y = q.position.y
	q._corpo = vivo
	modelo.reparent(q)
	modelo.position = Vector3.ZERO
	modelo.rotation = Vector3(0, modelo.rotation.y, 0)
	vivo.inclina = 0.0
	vivo.tremida = 0.0
	vivo.derrubar(1.0)
	Sons.tocar("batida_de_ferro", q.position)
	Ogro.tremer(q.position, 5.0)

func _process(dt: float) -> void:
	var antes := _ha
	_ha += dt
	if _ha > Animal.PISCA_S:
		_corpo.corpo.pintar(&"pisca", 0.0)
	_corpo.solto = [_do_carro(), _dele(), _da_coroa(dt)]
	_corpo.girar_rodas(14.0 * exp(-1.1 * _ha) * dt)
	_corpo.posar("", null, 0.0, dt)
	_corpo.passar(dt, Transform3D.IDENTITY, Vector3.ZERO, Callable())
	if antes < TOMBA_S and _ha >= TOMBA_S:
		Ogro.tremer(position, 4.0)
		Sons.tocar("porretada", position)
	if _ha > FICA_S:
		var some := (_ha - FICA_S) / (ACABA_S - FICA_S)
		position.y = _y - some * some * 1.9
		if some >= 1.0:
			queue_free()

# De lado no chão, com um repique.
func _do_carro() -> Transform3D:
	var p := clampf(_ha / TOMBA_S, 0.0, 1.0)
	var depois := maxf(0.0, _ha - TOMBA_S)
	return Transform3D(Basis(Vector3.BACK, p * p * 1.75 - 0.16 * absf(sin(depois * 11.0)) * exp(-depois * 5.0)), Vector3(0, 0.75 * p, 0))

func _dele() -> Transform3D:
	var v := clampf(_ha / CAI_S, 0.0, 1.0)
	var depois := maxf(0.0, _ha - CAI_S)
	var onde := MEIO.lerp(DEITA, v) + Vector3.UP * (5.2 * v * (1.0 - v) + 0.26 * absf(sin(depois * 8.0)) * exp(-depois * 4.5))
	return Transform3D(Basis(Vector3.RIGHT, -(1.5 + TAU) * v), onde) * Transform3D(Basis(), -MEIO)

# Voa rodando, quica duas vezes, e roda deitando no chão, cada vez mais depressa e mais baixo, como moeda.
func _da_coroa(dt: float) -> Transform3D:
	if _ha < LARGA_S:
		_coroa = _dele() * _corpo.corpo.casa("coroa")
		return Transform3D.IDENTITY
	if _quicou < 3:
		_coroa_v.y -= 12.0 * dt
		_coroa += _coroa_v * dt
		if _coroa.y < 0.20 and _coroa_v.y < 0.0:
			_quicou += 1
			_coroa.y = 0.20
			_coroa_v = Vector3(_coroa_v.x * 0.6, -_coroa_v.y * 0.42, _coroa_v.z * 0.6)
			_caiu_em = _ha
		if _quicou < 3:
			return Transform3D(Basis.from_euler(Vector3(_ha * 7.0, _ha * 3.0, 0)), _coroa)
	var u := clampf((_ha - _caiu_em) / (PARA_S - _caiu_em), 0.0, 1.0)
	var deita := 0.85 * (1.0 - u) * (1.0 - u)
	var volta := 5.0 * _ha + 26.0 * u * u
	var eixo := Vector3(cos(volta), 0, sin(volta))
	return Transform3D(Basis(eixo, deita) * Basis(Vector3.UP, volta * 0.15), Vector3(_coroa.x, 0.04 + 0.45 * sin(deita), _coroa.z))
