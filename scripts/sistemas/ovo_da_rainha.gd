extends MovelDeMasmorra
class_name OvoDaRainha
# Um casulo em pé na beira do ninho. Quebra com um golpe, flecha ou tocha. Os que sobram inteiros se abrem na segunda fase, e de cada um sai uma aranhinha.

static var todos: Array[OvoDaRainha] = []

var inteiro := true
var _t := randf() * 9.0
var _sacode := 0.0

static func de(mundo: Mundo, sala: AABB) -> Array[OvoDaRainha]:
	var lista: Array[OvoDaRainha] = []
	for o in todos:
		if is_instance_valid(o) and o._mundo == mundo and sala.grow(1.0).has_point(o.position + Vector3.UP * 0.5):
			lista.append(o)
	return lista

func fincar(mundo: Mundo) -> void:
	super(mundo)
	if not todos.has(self):
		todos.append(self)

func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_PREDELETE:
		todos.erase(self)

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.mesh = Mata.casulo(1.25, 0.42)
	_corpo.rotation = Vector3(PI / 2.0, Mata.acaso(position) * TAU, 0)
	_corpo.position.y = 0.6
	add_child(_corpo)
	_movel.mesh = Mata.casca_de_ovo()
	_movel.visible = false
	add_child(_movel)

func texto_acao() -> String:
	return ""

func tapa(_c: Vector3i) -> bool:
	return inteiro

func golpear(_item: StringName, _quem: Jogador = null) -> String:
	quebrar()
	return ""

func flechado(_id: StringName) -> bool:
	quebrar()
	return false

func quebrar() -> void:
	if not inteiro:
		return
	inteiro = false
	Sons.tocar("quebra_folha", position + Vector3.UP * 0.6)
	if is_inside_tree():
		Lascas.do_objeto(get_parent(), "casulo", position + Vector3.UP * 0.7, Vector3.UP, true)
	if _mundo != null:
		for c in celulas():
			_mundo.desocupou.emit(c)

# Vai se abrir: treme primeiro. Quem faz a aranhinha é a rainha.
func tremer() -> void:
	_sacode = 1.0

func refazer() -> void:
	inteiro = true

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	_t += dt
	_sacode = maxf(0.0, _sacode - dt * 0.7)
	_corpo.visible = inteiro
	_movel.visible = not inteiro
	_corpo.scale = Vector3.ONE * (1.0 + 0.03 * sin(_t * 2.1) + 0.07 * sin(_t * 31.0) * _sacode)
	_corpo.rotation.z = sin(_t * 27.0) * 0.12 * _sacode
