extends RefCounted
class_name Gomo
# Um pedaço de raiz, ou uma sala, num dos oito jeitos de virar, pronto pra encostar no vizinho: cada coluna diz que alturas têm que ser rocha e que alturas são ar.
# Vem de um desenho de data/salas.json com `bocas`: [x, z, lado] da célula do meio de cada abertura; a primeira é por onde se entra. Quem junta é o Raizame.

const BASE := 16  # cada coluna guarda um bit por bloco, começando em 16 abaixo do chão da peça

var nome: String
var tipo: String
var giro: int
var bocas: Array[Dictionary] = []  # {c: Vector2i, lado: Vector2i, y}
var eixo := Vector2i.ZERO
var rocha: Array[PackedInt64Array] = []  # [dx, dz, bits]
var ar: Array[PackedInt64Array] = []

static var _prontas: Dictionary = {}  # grupo -> Array[Gomo], nos oito jeitos
static var _trava := Mutex.new()

static func pecas(grupo: String) -> Array:
	_trava.lock()
	if not _prontas.has(grupo):
		var lista := []
		for d: Dictionary in Dados.salas():
			if d.get("peca", "") == grupo:
				for giro in 8:
					lista.append(_preparar(d, giro))
		_prontas[grupo] = lista
	var tem: Array = _prontas[grupo]
	_trava.unlock()
	return tem

static func _virar(p: Vector2i, tam: Vector2i, giro: int) -> Vector2i:
	for vez in giro % 4:
		p = Vector2i(tam.y - 1 - p.y, p.x)
		tam = Vector2i(tam.y, tam.x)
	return Vector2i(tam.x - 1 - p.x, p.y) if giro >= 4 else p

static func _preparar(d: Dictionary, giro: int) -> Gomo:
	var p := Gomo.new()
	p.nome = d["nome"]
	p.tipo = d["tipo"]
	p.giro = giro
	var forma := ChaoDaSala.de(p.nome, giro)
	var tam := Vector2i(String(d["desenho"][0]).length(), d["desenho"].size())
	for b: Array in d["bocas"]:
		var c := _virar(Vector2i(int(b[0]), int(b[1])), tam, giro)
		var lado: Vector2i = PlantaDesenhada.LADO[b[2]]
		for vez in giro % 4:
			lado = Vector2i(-lado.y, lado.x)
		if giro >= 4:
			lado.x = -lado.x
		p.bocas.append({"c": c, "lado": lado, "y": forma.chao(c.x, c.y)})
	if d.has("eixo"):
		p.eixo = _virar(Vector2i(int(d["eixo"][0]), int(d["eixo"][1])), tam, giro)
	var rocha := {}
	var ar := {}
	for f in forma.faixas:
		var pe := int(f.position.y)
		var teto := int(f.end.y) - 1
		_somar(rocha, f, Alvenaria.CASCA, bits(pe - Alvenaria.CASCA, teto + Alvenaria.CASCA))
		_somar(ar, f, 1, bits(pe - 1, teto + 1))
	for par: Array in [[rocha, p.rocha], [ar, p.ar]]:
		for c: Vector2i in par[0]:
			par[1].append(PackedInt64Array([c.x, c.y, par[0][c]]))
	return p

static func _somar(em: Dictionary, f: AABB, folga: int, quais: int) -> void:
	for x in range(int(f.position.x) - folga, int(f.end.x) + folga):
		for z in range(int(f.position.z) - folga, int(f.end.z) + folga):
			em[Vector2i(x, z)] = em.get(Vector2i(x, z), 0) | quais

static func bits(de: int, ate: int) -> int:
	return ((1 << (ate - de + 1)) - 1) << (de + BASE)
