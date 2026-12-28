extends RefCounted
class_name Enfeites
# Os acessórios no boneco. Cada um mora num canto do corpo (`acessorio`, em data/itens.json); dois do mesmo canto: aparece o primeiro.

# O que pende do cinto: do lado do lampião, no outro quadril. lugar = o passador, no tronco, sem nada, de casaco e de armadura; alca = altura dela no modelo.
const PENDE := {
	&"ima_de_cobre": {"lugar": [Vector3(-.232, .07, .13), Vector3(-.236, .05, .185), Vector3(-.262, .05, .2)], "tam": .46, "alca": .545, "giro": .5},
	&"pe_de_coelho": {"lugar": [Vector3(-.225, .40, -.17), Vector3(-.262, .40, -.17), Vector3(-.275, .40, -.2)], "tam": .46, "alca": .44, "giro": 2.4, "na_mochila": Vector3(-.262, .58, -.31)},  # do lado da mochila
}
# Os outros têm forma própria, em assets/modelos/enfeite_<id>.glb: um grupo por junta, na medida do Boneco. Aqui, quanto cada camada empurra e alarga as peças dele.
const AFASTA := {
	&"capa_de_morcego": [Vector3.ZERO, Vector3(0, .025, -.005), Vector3(0, .02, -.055)],
	&"chapeu_de_pena": [Vector3.ZERO, Vector3.ZERO, Vector3(.012, 0, 0)],
	&"coracao_de_pedra": [Vector3.ZERO, Vector3(0, -.03, .032), Vector3(0, -.02, .075)],
	&"colar_de_presas": [Vector3.ZERO, Vector3(0, -.035, .055), Vector3(0, -.02, .085)],
	&"mochila_de_viajante": [Vector3.ZERO, Vector3(0, 0, -.005), Vector3(0, 0, -.03)],
}
const ALARGA := {
	&"capa_de_morcego": [1.0, 1.14, 1.14], &"bota_de_mola": [1.0, 1.0, 1.17], &"nadadeira": [1.0, 1.0, 1.17], &"garra_de_escalada": [1.0, 1.04, 1.08], &"luva_de_arqueiro": [1.0, 1.0, 1.04], &"coracao_de_pedra": [1.0, 1.0, 1.06], &"colar_de_presas": [1.0, 1.1, 1.15], &"mochila_de_viajante": [1.0, 1.14, 1.2],
}
const POR_CIMA_DE := {"cabeca": "capacete", "pe": "calca"}  # canto -> a peça que ele encontra; os outros, o colete
const SO_SEM_ELMO := {&"chapeu_de_pena": "cabeca"}  # de elmo, só a pena
const JUNTAS := {"tronco": Vector3(0, .88, 0), "cabeca": Vector3(0, 1.52, 0), "ante_e": Vector3(.285, 1.1, 0), "ante_d": Vector3(-.285, 1.1, 0), "canela_e": Vector3(.11, .45, 0), "canela_d": Vector3(-.11, .45, 0)}
const DONA := {"asa_e": "tronco", "asa_d": "tronco", "ponta_e": "asa_e", "ponta_d": "asa_d", "mola_e": "canela_e", "mola_d": "canela_d", "pena": "cabeca"}  # peça que se mexe sozinha -> a que leva ela
const FECHADA := 1.42        # rad que a asa cai dobrada nas costas
const ESTREITA := .6         # e o quanto o couro dela encolhe
const ESTICA_S := .4         # s que a mola fica esticada

var _boneco: Boneco
var _ids: Array[StringName] = []
var _nos := {}          # id -> {nome da peça: o nó dela}
var _roupa := []        # [casaco?, os lugares que têm armadura]
var _guardados := false # na cama
var _abre := 0.0        # a capa: 0 = nas costas, 1 = asa
var _levanta := 0.0     # quanto o vento da corrida ergue ela, em rad
var _molas := 0
var _estica := 0.0
var _t := 0.0

func _init(b: Boneco) -> void:
	_boneco = b

# Os ids do que ele veste, na ordem dos lugares; o que não for acessório não aparece.
# cobre: Vestuario.cobre().
func por(ids: Array, casaco: bool, cobre: Array) -> void:
	var cantos := {}
	for id: StringName in ids:
		var canto: String = Dados.item(id).get("acessorio", "")
		if canto != "" and not cantos.has(canto):
			cantos[canto] = id
	var quer: Array[StringName] = []
	quer.assign(cantos.values())
	if quer == _ids and _roupa == [casaco, cobre]:
		return
	for id: StringName in _nos.keys():
		if not id in quer:
			for no: Node3D in _nos[id].values():
				no.queue_free()
			_nos.erase(id)
	_ids = quer
	_roupa = [casaco, cobre]
	for id in _ids:
		if not _nos.has(id):
			_nos[id] = _montar(id)
		if PENDE.has(id):
			(_nos[id]["pende"] as Pendente).position = _onde_pende(id, _camada(id))
		else:
			_encaixar(id)
	tirar(_guardados)

# O que há embaixo deste: 0 = só a camisa, 1 = casaco, 2 = a peça da armadura.
func _camada(id: StringName) -> int:
	var canto: String = Dados.item(id)["acessorio"]
	if _roupa[1].has(POR_CIMA_DE.get(canto, "armadura")):
		return 2
	return int(_roupa[0] or PENDE.has(id) and _roupa[1].has("calca"))

# O que se pendura na mochilinha vai pro lado da grande, que toma o lugar dela.
func _onde_pende(id: StringName, camada: int) -> Vector3:
	if PENDE[id].has("na_mochila") and Inventario.DAS_COSTAS in _ids:
		var larga: float = ALARGA[Inventario.DAS_COSTAS][camada]
		return PENDE[id]["na_mochila"] * Vector3(larga, 1.0, larga) + AFASTA[Inventario.DAS_COSTAS][camada]
	return PENDE[id]["lugar"][camada]

func _montar(id: StringName) -> Dictionary:
	if PENDE.has(id):
		var p := Pendente.new(id, PENDE[id])
		_boneco.tronco.add_child(p)
		return {"pende": p}
	var pecas := Modelos.partes("enfeite_" + id)
	var nos := {}
	for nome: String in pecas:
		var no := MeshInstance3D.new()
		no.mesh = pecas[nome]["malha"]
		nos[nome] = no
	for nome: String in pecas:
		var dona: String = DONA.get(nome, "")
		var pai: Node3D = nos[dona] if _solta(dona) else _junta(nome if dona == "" else dona)
		pai.add_child(nos[nome])
	return nos

# A ponta da asa vai presa na asa, e não no corpo.
func _solta(dona: String) -> bool:
	return dona != "" and not JUNTAS.has(dona)

func _junta(nome: String) -> Node3D:
	return {"tronco": _boneco.tronco, "cabeca": _boneco.cabeca, "ante_e": _boneco.cotovelos[0], "ante_d": _boneco.cotovelos[1], "canela_e": _boneco.joelhos[0], "canela_d": _boneco.joelhos[1]}[nome]

# Cada peça no lugar dela, na roupa de agora.
func _encaixar(id: StringName) -> void:
	var pecas := Modelos.partes("enfeite_" + id)
	var afasta: Vector3 = AFASTA.get(id, [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])[_camada(id)]
	var guia: String = pecas.keys().filter(func(n: String) -> bool: return JUNTAS.has(n))[0]
	afasta += JUNTAS[guia] - pecas[guia]["pivo"]  # a forja assenta o modelo no chão
	var larga: float = ALARGA.get(id, [1.0, 1.0, 1.0])[_camada(id)]
	for nome: String in pecas:
		var no: Node3D = _nos[id][nome]
		var dona: String = DONA.get(nome, "")
		if _solta(dona):  # segue a que leva ela
			no.position = pecas[nome]["pivo"] - pecas[dona]["pivo"]
			continue
		no.position = pecas[nome]["pivo"] - JUNTAS[nome if dona == "" else dona] + afasta
		no.scale = Vector3(larga, 1.0, larga)

# Os que se veem agora.
func a_vista() -> Array[StringName]:
	return _ids.filter(func(id: StringName) -> bool: return _nos[id].values().any(func(no: Node3D) -> bool: return no.visible))

# Na cama ele não dorme com nada disso.
func tirar(sim: bool) -> void:
	_guardados = sim
	for id in _ids:
		for nome: String in _nos[id]:
			_nos[id][nome].visible = not sim and not (SO_SEM_ELMO.get(id, "") == nome and _camada(id) == 2)

# Os mesmos números que o Cinto recebe; coxa = a direita, no tronco. corre: 0 a 1. plana: 0 a 1, a capa aberta.
func animar(dt: float, passo: float, anda: float, corre: float, plana: float, prumo: Vector3, encolhe: float, coxa: Transform3D) -> void:
	_t += dt
	for id in _ids:
		var nos: Dictionary = _nos[id]
		if PENDE.has(id):
			(nos["pende"] as Pendente).balancar(dt, passo, anda, prumo, encolhe, coxa)
		elif id == &"capa_de_morcego":
			_bater_asa(nos, dt, passo, anda * lerpf(.35, 1.0, corre) * (1.0 - encolhe), plana, prumo)
		elif id == &"bota_de_mola":
			_esticar(nos, dt)
		elif id == &"chapeu_de_pena":
			(nos["pena"] as Node3D).rotation = Vector3(-.12 - .38 * anda * corre + sin(passo * 2.0) * .09 * anda + sin(_t * 1.9) * .03, .95, 0)

# Dobrada, cai a prumo nas costas e o vento da corrida ergue ela; aberta, é uma asa que pega o ar.
func _bater_asa(nos: Dictionary, dt: float, passo: float, vento: float, plana: float, prumo: Vector3) -> void:
	_abre = move_toward(_abre, plana, dt * (7.0 if plana > _abre else 4.5))
	var cai := clampf(atan2(-prumo.z, -prumo.y), 0.0, 1.0) if prumo.y < 0.0 else 0.0
	_levanta = lerpf(_levanta, cai * .6 + vento * .55, minf(1.0, dt * 6.0))
	var q := smoothstep(0.0, 1.0, _abre)
	for i in 2:
		var fora := 1.0 if i == 0 else -1.0
		var asa: Node3D = nos["asa_e" if i == 0 else "asa_d"]
		var ponta: Node3D = nos["ponta_e" if i == 0 else "ponta_d"]
		var treme := sin(passo * 2.0 + i * 1.3) * .05 * vento + sin(_t * 1.4 + i) * .015
		asa.rotation = Vector3(lerpf(_levanta + treme, .18, q), fora * lerpf(-.10, .16, q), fora * lerpf(-FECHADA - .05 * i, .1 + sin(_t * 5.0) * .035, q))
		asa.scale = Vector3(1.0, lerpf(ESTREITA, 1.0, q), 1.0)
		ponta.rotation = Vector3(lerpf(treme * 1.6, .0, q), fora * lerpf(.22, .14 + sin(_t * 5.0 - .8) * .05, q), fora * lerpf(-.1, 0.0, q))

# Pulou: a mola solta e volta tremendo.
func _esticar(nos: Dictionary, dt: float) -> void:
	var pulos := _boneco.acessorios.molas if _boneco.acessorios != null else 0
	if pulos != _molas:
		_molas = pulos
		_estica = 1.0
	_estica = maxf(0.0, _estica - dt / ESTICA_S)
	for nome: String in ["mola_e", "mola_d"]:
		(nos[nome] as Node3D).scale.y = 1.0 + 2.6 * _estica * absf(cos((1.0 - _estica) * 7.0))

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
