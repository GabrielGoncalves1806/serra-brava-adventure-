extends MovelDeMasmorra
class_name AmarraDaRainha
# O toco de raiz em que desce um cabo da teia da Aranha-rainha, como corda de lustre. Cortou aqui, o cabo solta lá em cima. Só vale enquanto tem cabo nele.
# Lâmina corta em três golpes, tocha queima e o fogo sobe sozinho, o resto rasga no dobro do tempo; flecha no toco corta de uma vez; e o mergulho dela também.

const CORTES := 3.0
const SOBE_S := 0.9        # o fogo, do toco até o alto

static var todas: Array[AmarraDaRainha] = []

var cortou := Callable()   # (com_fogo: bool), quem está com o cabo quer saber
var falta := 0.0           # 0 = sem cabo
var _fogo_em := -1.0
var _sacode := 0.0
var _t := 0.0
var _laco := MeshInstance3D.new()

static func de(mundo: Mundo, sala: AABB) -> Array[AmarraDaRainha]:
	var lista: Array[AmarraDaRainha] = []
	for a in todas:
		if is_instance_valid(a) and a._mundo == mundo and sala.grow(1.0).has_point(a.position + Vector3.UP * 0.5):
			lista.append(a)
	return lista

func fincar(mundo: Mundo) -> void:
	super(mundo)
	if not todas.has(self):
		todas.append(self)

func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_PREDELETE:
		todas.erase(self)

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.mesh = Mata.toco()
	_corpo.rotation.y = Mata.acaso(position) * TAU
	add_child(_corpo)
	_laco.mesh = Mata.laco_do_cabo()
	_laco.visible = false
	add_child(_laco)

# Onde o cabo entra nele, no mundo.
func topo() -> Vector3:
	return position + Vector3.UP * 0.95

func ligada() -> bool:
	return falta > 0.0

func ligar(quando_cortar: Callable) -> void:
	cortou = quando_cortar
	falta = CORTES
	_fogo_em = -1.0
	_sacode = 1.0

func desligar() -> void:
	falta = 0.0
	_fogo_em = -1.0

func texto_acao() -> String:
	return ""

func golpear(item: StringName, _quem: Jogador = null) -> String:
	if not ligada() or _fogo_em >= 0.0:
		return ""
	_sacode = 1.0
	if item in TeiaDoVao.FOGO:
		_fogo_em = 0.0
		Sons.tocar("acende_lanterna", topo())
		return ""
	falta -= TeiaDoVao.corta(item)
	Sons.tocar("quebra_folha" if falta <= 0.0 else "estica", topo())
	if falta <= 0.0:
		_cortar(false)
		return ""
	return "" if TeiaDoVao.corta(item) == 1.0 else "O cabo é grosso. Lâmina corta, e fogo queima"

func flechado(_id: StringName) -> bool:
	if ligada():
		romper()
	return false

# De uma vez: flecha, ou a rainha em cima.
func romper() -> void:
	if not ligada():
		return
	Sons.tocar("quebra_folha", topo())
	_cortar(false)

func _cortar(com_fogo: bool) -> void:
	falta = 0.0
	_fogo_em = -1.0
	if is_inside_tree():
		Lascas.do_objeto(get_parent(), "casulo", topo(), Vector3.UP, false)
	if cortou.is_valid():
		cortou.call(com_fogo)

func queimando() -> float:
	return clampf(_fogo_em / SOBE_S, 0.0, 1.0) if _fogo_em >= 0.0 else -1.0

func _tem_vida() -> bool:
	return true

func _physics_process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	if _fogo_em >= 0.0:
		_fogo_em += dt
		if _fogo_em >= SOBE_S:
			_cortar(true)

func _process(dt: float) -> void:
	_t += dt
	_sacode = maxf(0.0, _sacode - dt * 2.0)
	_laco.visible = ligada()
	_laco.material_override = Mata.brasa() if _fogo_em >= 0.0 else null
	var incha := 1.0 + 0.05 * sin(_t * 4.0) + 0.25 * _sacode
	_laco.scale = Vector3(incha, 1.0, incha)
	_corpo.rotation.x = sin(_t * 30.0) * 0.05 * _sacode
