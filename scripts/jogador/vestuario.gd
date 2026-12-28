extends RefCounted
class_name Vestuario
# A armadura no boneco. O GLB dela (assets/modelos/veste_<nome>.glb) tem um grupo por junta, e cada um vira uma malha só com o pedaço do corpo que ele cobre:
# de armadura, o boneco desenha quase o mesmo tanto de malhas que sem ela. Todo boneco divide as mesmas.

const RECUO := 0.05      # m que a mochila vai pra trás, pra caber a chapa das costas
const SEGUE := .4      # a ombreira acompanha o braço só até aqui: presa nele, o espinho entrava na cabeça

var id: StringName = &""           # a que ele veste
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
	return Modelos.partes(String(item).replace("armadura", "veste"))

# O que não for armadura (de uma partida mais nova que o jogo) não veste nada.
func por(qual: StringName) -> void:
	var nova := qual if Dados.item(qual).has("defende") else &""
	if nova != id:
		id = nova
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
		_ombreiras[i].mesh = pecas(id)[["ombreira_e", "ombreira_d"][i]]["malha"] if _veste() != &"" else null
	seguir()

func _veste() -> StringName:
	return &"" if _tirou else id

func _mostrar_em(nome: String) -> void:
	((_juntas[nome] as Node3D).get_child(0) as MeshInstance3D).mesh = _malha(_veste(), nome)

func _malha(veste: StringName, nome: String) -> ArrayMesh:
	var chave := "%s %s %s" % [veste, nome, _dorme and nome == "cabeca" or _sem_mochila and nome == "tronco"]
	if not _prontas.has(chave):
		var corpo := Malha.voxels(_corpo(veste, nome))
		_prontas[chave] = juntar([corpo, pecas(veste)[nome]["malha"]]) if veste != &"" and pecas(veste).has(nome) else corpo
	return _prontas[chave]

# As caixas do corpo nesta junta. De elmo, sem o cabelo; de couraça, com a mochila mais pra trás.
func _corpo(veste: StringName, nome: String) -> Array:
	var caixas: Array = _caixas[_juntas[nome]]
	if nome == "cabeca":
		return caixas.filter(func(c: Array) -> bool: return veste == &"" or c[6] != Boneco.CABELO) + _olhos[int(_dorme)]
	if nome == "tronco" and _sem_mochila:
		return caixas.filter(func(c: Array) -> bool: return c[5] > -.15)
	if nome == "tronco" and veste != &"":
		return caixas.map(func(c: Array) -> Array: return c if c[5] > -.15 else [c[0], c[1], c[2], c[3], c[4], c[5] - RECUO, c[6]])
	return caixas

# As superfícies de mesmo material viram uma.
static func juntar(malhas: Array) -> ArrayMesh:
	var por_material := {}
	for m: ArrayMesh in malhas:
		for s in m.get_surface_count():
			var vem := m.surface_get_arrays(s)
			var tem: Array = por_material.get_or_add(m.surface_get_material(s), [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()])
			var de: int = tem[0].size()
			tem[0].append_array(vem[Mesh.ARRAY_VERTEX])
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
