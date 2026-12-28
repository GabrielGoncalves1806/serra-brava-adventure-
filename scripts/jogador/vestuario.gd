extends RefCounted
class_name Vestuario
# A armadura no boneco, peça por peça: cada junta veste a do lugar dela. O GLB da armadura (assets/modelos/veste_<nome>.glb) tem um grupo por junta, e cada um vira uma malha só com o pedaço do corpo que ele cobre:
# de armadura, o boneco desenha quase o mesmo tanto de malhas que sem ela. Todo boneco divide as mesmas.

const RECUO := 0.05      # m que a mochila vai pra trás, pra caber a chapa das costas
const SEGUE := .4      # a ombreira acompanha o braço só até aqui: presa nele, o espinho entrava na cabeça

const PECA := {"cabeca": "capacete", "tronco": "armadura", "ombreira": "armadura", "braco": "armadura", "ante": "armadura", "coxa": "calca", "canela": "calca"}  # junta -> o lugar da peça que a cobre (Inventario.veste)
const COS := {"couro": "#6f4a30", "ferro": "#2f4b86", "ogro": "#c2a266", "escama": "#33262a"}  # o cinto que a calça traz: com colete, quem aparece é o dele
# Onde cada junta fica no corpo parado, pra peça solta (o item no chão e o ícone).
const PARADA := {"cabeca": Vector3(0, 1.52, 0), "tronco": Vector3(0, .88, 0), "ombreira_e": Vector3(.285, 1.4, 0), "ombreira_d": Vector3(-.285, 1.4, 0), "ante_e": Vector3(.285, 1.1, 0), "ante_d": Vector3(-.285, 1.1, 0),
	"coxa_e": Vector3(.11, .88, 0), "coxa_d": Vector3(-.11, .88, 0), "canela_e": Vector3(.11, .45, 0), "canela_d": Vector3(-.11, .45, 0)}
# O que vai por dentro da peça solta, pra ela não ser oca: o pano, e na calça a bota.
const PANO := "#4a4038"
const FORRO := {
	"capacete": [],
	"colete": [[.42, .54, .25, 0, .33, 0, "#2f2b2a"]],
	"calca": [[.38, .1, .22, 0, .04, 0, PANO], [.17, .44, .19, 0.11, -.21, 0, PANO], [.15, .4, .17, 0.11, -.6, 0, PANO], [.18, .15, .2, 0.11, -.78, .005, Boneco.COURO], [.18, .09, .11, 0.11, -.815, .125, Boneco.COURO], [.19, .035, .32, 0.11, -.862, .04, "#231811"],
		[.17, .44, .19, -0.11, -.21, 0, PANO], [.15, .4, .17, -0.11, -.6, 0, PANO], [.18, .15, .2, -0.11, -.78, .005, Boneco.COURO], [.18, .09, .11, -0.11, -.815, .125, Boneco.COURO], [.19, .035, .32, -0.11, -.862, .04, "#231811"]],
}


var id: StringName = &""           # o que cobre o tronco: o colete, ou a inteira de antes
var _vestida := {}                 # lugar -> id da peça nele
var _boneco: Boneco
var _ombreiras: Array[MeshInstance3D] = []  # esquerda, direita
var _juntas := {}                  # nome no GLB -> nó
var _dorme := false                # sem o olho aberto
var _tirou := false                # deitado, ela sai do corpo
var _sem_mochila := false          # a das costas (acessório) toma o lugar da mochilinha de sempre
var _caixas := {}                  # nó -> as caixas do corpo ali
var _olhos := []                   # as do olho aberto e as do fechado, que não estão nelas

static var _prontas := {}

func _init(b: Boneco, caixas: Dictionary, olhos: Array) -> void:
	_boneco = b
	for i in 2:
		var lado := "_e" if i == 0 else "_d"
		_juntas.merge({"braco" + lado: b.bracos[i], "ante" + lado: b.cotovelos[i], "coxa" + lado: b.pernas[i], "canela" + lado: b.joelhos[i]})
		_ombreiras.append(MeshInstance3D.new())
		_ombreiras[i].position = b.bracos[i].position
		b.tronco.add_child(_ombreiras[i])
	_juntas.merge({"tronco": b.tronco, "cabeca": b.cabeca})
	_caixas = caixas
	_olhos = olhos

# {junta: {malha, pivo}} do que ela põe em cada uma, sem o corpo.
static func pecas(item: StringName) -> Dictionary:
	return Modelos.partes("veste_" + Armadura.de(item))

# A peça sozinha, em pé no chão, do mesmo desenho que se veste.
static func solta(item: StringName) -> ArrayMesh:
	var chave := "solta %s" % item
	if not _prontas.has(chave):
		var lugar: String = {"colete": "armadura"}.get(Armadura.peca(item), Armadura.peca(item))
		var malhas := []
		var forro: Array = FORRO[Armadura.peca(item)] + ([_cos(item)] if lugar == "calca" else [])
		if not forro.is_empty():
			malhas.append([Malha.voxels(forro), Transform3D(Basis(), PARADA["tronco"])])
		for junta: String in PARADA:
			if _lugar(junta) == lugar:
				malhas.append([pecas(item)[junta]["malha"], Transform3D(Basis(), PARADA[junta])])
		var caixa: AABB = malhas.map(func(m: Array) -> AABB: return m[1] * (m[0] as ArrayMesh).get_aabb()).reduce(func(a: AABB, b: AABB) -> AABB: return a.merge(b))
		for m: Array in malhas:
			m[1] = (m[1] as Transform3D).translated(Vector3(0, -caixa.position.y, 0))
		_prontas[chave] = juntar(malhas)
	return _prontas[chave]

static func _lugar(junta: String) -> String:
	return PECA[junta.trim_suffix("_e").trim_suffix("_d")]

static func _cos(calca: StringName) -> Array:
	return [.425, .075, .275, 0, .045, 0, COS[Armadura.de(calca)]]

# Os lugares que têm peça agora: "capacete", "armadura" (o colete), "calca".
func cobre() -> Array:
	return _vestida.keys()

# veste: Inventario.veste(). O que não for armadura (de uma partida mais nova que o jogo) não veste nada.
func por(veste: Dictionary) -> void:
	var nova := {}
	var tronco := StringName(veste.get("armadura", &""))
	for lugar: String in ["capacete", "armadura", "calca"]:
		var qual := StringName(veste.get(lugar, tronco if Armadura.inteira(tronco) else &""))
		if Armadura.de(qual) != "":
			nova[lugar] = qual
	if nova != _vestida:
		_vestida = nova
		id = nova.get("armadura", &"")
		_mostrar()

func fechar_olhos(sim: bool) -> void:
	if sim != _dorme:
		_dorme = sim
		_mostrar_em("cabeca")

# Na cama ela não vai: volta quando ele levanta.
func tirar(sim: bool) -> void:
	if sim != _tirou:
		_tirou = sim
		_mostrar()

func tirar_mochilinha(sim: bool) -> void:
	if sim != _sem_mochila:
		_sem_mochila = sim
		_mostrar_em("tronco")

# Depois da pose pronta: a ombreira vai atrás do braço, pela metade.
func seguir() -> void:
	if id != &"":
		for i in 2:
			_ombreiras[i].quaternion = Quaternion().slerp(_boneco.bracos[i].quaternion, SEGUE)

func _mostrar() -> void:
	for nome: String in _juntas:
		_mostrar_em(nome)
	for i in 2:
		_ombreiras[i].mesh = pecas(id)[["ombreira_e", "ombreira_d"][i]]["malha"] if _veste("ombreira") != &"" else null
	seguir()

# A peça que cobre esta junta, ou &"".
func _veste(junta: String) -> StringName:
	return &"" if _tirou else _vestida.get(_lugar(junta), &"")

func _mostrar_em(nome: String) -> void:
	((_juntas[nome] as Node3D).get_child(0) as MeshInstance3D).mesh = _malha(_veste(nome), nome)

func _malha(veste: StringName, nome: String) -> ArrayMesh:
	var em_volta := [_veste("cabeca") != &"", _veste("coxa")] if nome == "tronco" and veste == &"" else []
	var chave := "%s %s %s %s" % [veste, nome, _dorme and nome == "cabeca" or _sem_mochila and nome == "tronco", em_volta]
	if not _prontas.has(chave):
		var corpo := Malha.voxels(_corpo(veste, nome))
		_prontas[chave] = juntar([[corpo, Transform3D()], [pecas(veste)[nome]["malha"], Transform3D()]]) if veste != &"" and pecas(veste).has(nome) else corpo
	return _prontas[chave]

# As caixas do corpo nesta junta. De elmo, sem o cabelo; de couraça, com a mochila mais pra trás.
func _corpo(veste: StringName, nome: String) -> Array:
	var caixas: Array = _caixas[_juntas[nome]]
	if nome == "cabeca":
		return caixas.filter(func(c: Array) -> bool: return veste == &"" or c[6] != Boneco.CABELO) + _olhos[int(_dorme)]
	if nome == "tronco":
		var de_elmo := _veste("cabeca") != &""  # sem colete, só o rolo de cima dela sai da nuca do elmo
		var recua := func(c: Array) -> bool: return c[5] <= -.15 and (veste != &"" or de_elmo and c[4] > .6)
		caixas = caixas.filter(func(c: Array) -> bool: return c[5] > -.15) if _sem_mochila else caixas.map(func(c: Array) -> Array: return [c[0], c[1], c[2], c[3], c[4], c[5] - RECUO, c[6]] if recua.call(c) else c)
		if veste == &"" and _veste("coxa") != &"":
			return caixas + [_cos(_veste("coxa"))]
	return caixas

# [[malha, onde]]: as superfícies de mesmo material viram uma.
static func juntar(malhas: Array) -> ArrayMesh:
	var por_material := {}
	for par: Array in malhas:
		var m: ArrayMesh = par[0]
		var onde: Transform3D = par[1]
		for s in m.get_surface_count():
			var vem := m.surface_get_arrays(s)
			var tem: Array = por_material.get_or_add(m.surface_get_material(s), [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()])
			var de: int = tem[0].size()
			tem[0].append_array(onde * (vem[Mesh.ARRAY_VERTEX] as PackedVector3Array))
			tem[1].append_array(vem[Mesh.ARRAY_NORMAL])
			tem[2].append_array(vem[Mesh.ARRAY_COLOR])
			for i: int in vem[Mesh.ARRAY_INDEX]:
				tem[3].append(de + i)
	var junta := ArrayMesh.new()
	for material: Material in por_material:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for par: Array in [[Mesh.ARRAY_VERTEX, 0], [Mesh.ARRAY_NORMAL, 1], [Mesh.ARRAY_COLOR, 2], [Mesh.ARRAY_INDEX, 3]]:
			arrays[par[0]] = por_material[material][par[1]]
		junta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		junta.surface_set_material(junta.get_surface_count() - 1, material)
	return junta
