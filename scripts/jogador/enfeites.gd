extends RefCounted
class_name Enfeites
# Os acessórios no boneco. Cada um mora num canto do corpo (`acessorio`, em data/itens.json); dois do mesmo canto: aparece o primeiro.

# O que pende do cinto: do lado do lampião, no outro quadril. lugar = o passador, no tronco, sem nada, de casaco e de armadura; alca = altura dela no modelo.
const PENDE := {
	&"ima_de_cobre": {"lugar": [Vector3(-.232, .07, .13), Vector3(-.236, .05, .185), Vector3(-.262, .05, .2)], "tam": .46, "alca": .545, "giro": .5},
}

var _boneco: Boneco
var _ids: Array[StringName] = []
var _nos := {}          # id -> o nó dele
var _camada := -1       # 0 = só a camisa, 1 = casaco, 2 = armadura
var _guardados := false # na cama

func _init(b: Boneco) -> void:
	_boneco = b

# Os ids do que ele veste, na ordem dos lugares; o que não for acessório não aparece.
func por(ids: Array, casaco: bool, armadura: StringName) -> void:
	var cantos := {}
	for id: StringName in ids:
		var canto: String = Dados.item(id).get("acessorio", "")
		if canto != "" and not cantos.has(canto):
			cantos[canto] = id
	var quer: Array[StringName] = []
	quer.assign(cantos.values())
	var camada := 2 if armadura != &"" else int(casaco)
	if quer == _ids and camada == _camada:
		return
	for id: StringName in _nos.keys():
		if not id in quer:
			_nos[id].queue_free()
			_nos.erase(id)
	_ids = quer
	_camada = camada
	for id in _ids:
		if not _nos.has(id):
			_nos[id] = Pendente.new(id, PENDE[id])
			_boneco.tronco.add_child(_nos[id])
		(_nos[id] as Pendente).position = PENDE[id]["lugar"][camada]
	tirar(_guardados)

# Os que se veem agora.
func a_vista() -> Array[StringName]:
	return _ids.filter(func(id: StringName) -> bool: return (_nos[id] as Node3D).visible)

# Na cama ele não dorme com nada disso.
func tirar(sim: bool) -> void:
	_guardados = sim
	for no: Node3D in _nos.values():
		no.visible = not sim

# Os mesmos números que o Cinto recebe; coxa = a direita, no tronco.
func animar(dt: float, passo: float, anda: float, prumo: Vector3, encolhe: float, coxa: Transform3D) -> void:
	for no: Node3D in _nos.values():
		if no is Pendente:
			(no as Pendente).balancar(dt, passo, anda, prumo, encolhe, coxa)

# Preso por uma argola no quadril direito: balança a prumo, e a coxa que sobe empurra ele pra fora.
class Pendente extends Node3D:
	var _anda := Vector2.ZERO  # quanto abriu, pra frente e pro lado
	var _vai := Vector2.ZERO
	var _meio := 0.0           # m da argola até o meio dele

	func _init(id: StringName, como: Dictionary) -> void:
		var couro := MeshInstance3D.new()
		couro.mesh = Malha.voxels([[.05, .055, .03, 0, .01, -.012, "#3b2b1f"]])
		add_child(couro)
		var coisa := MeshInstance3D.new()
		coisa.mesh = Modelos.item(id)
		coisa.scale = Vector3.ONE * como["tam"]
		coisa.position.y = -como["alca"] * como["tam"]
		coisa.rotation.y = como["giro"]
		_meio = como["alca"] * como["tam"] * .6
		add_child(coisa)

	func balancar(dt: float, passo: float, anda: float, prumo: Vector3, encolhe: float, coxa: Transform3D) -> void:
		var cai := Vector2(atan2(prumo.z, -prumo.y), atan2(prumo.x, -prumo.y)) if prumo.y < -.2 else Vector2(Cinto.FORA * .5, 0)
		var quer := cai + Vector2(sin(passo * 2.0 + 1.0) * .10 + .06, cos(passo) * .09) * anda
		var h := minf(dt, .05)
		_vai += ((quer - _anda) * Cinto.PUXA - _vai * Cinto.FREIA) * h
		_anda += _vai * h
		var livre := Vector2(clampf(_anda.x, Cinto.DENTRO, Cinto.FORA), clampf(_anda.y, -Cinto.LADO, Cinto.LADO * .3))
		_vai *= Vector2(float(livre.x == _anda.x), float(livre.y == _anda.y))
		_anda = livre
		if encolhe > 0.0:
			_anda = _anda.lerp(Vector2(Cinto.ENCOLHIDO, 0), smoothstep(0.0, .6, encolhe))
			_vai = Vector2.ZERO
		var meio := coxa.affine_inverse() * (position + Basis.from_euler(Vector3(-_anda.x, 0, _anda.y)) * Vector3(0, -_meio, 0))
		var perto := smoothstep(.17, .11, absf(meio.z)) * smoothstep(.1, 0.0, meio.y)
		rotation = Vector3(-_anda.x, 0, _anda.y - clampf((Cinto.COXA + meio.x) / _meio, 0.0, .6) * perto)
