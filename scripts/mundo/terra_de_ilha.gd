extends RefCounted
class_name TerraDeIlha
# Uma ilha que ainda não está no mundo, respondendo o que o Lote pergunta ao Mundo. Não toca no jogo: serve na linha em que ela está sendo levantada.

var _ilha: Ilha
var _t: Trecho

func _init(ilha: Ilha) -> void:
	_ilha = ilha
	_t = ilha.trecho

func dentro(x: int, z: int) -> bool:
	return x >= _t.origem.x and z >= _t.origem.y and x < _t.origem.x + _t.lado.x and z < _t.origem.y + _t.lado.y

# n blocos seguidos em x. O que passa da beirada vem AR.
func linha(x: int, y: int, z: int, n: int) -> PackedByteArray:
	var saida := PackedByteArray()
	var de := clampi(x, _t.origem.x, _t.origem.x + _t.lado.x)
	var ate := clampi(x + n, de, _t.origem.x + _t.lado.x)
	saida.resize(de - x if ate > de else 0)
	if ate > de and z >= _t.origem.y and z < _t.origem.y + _t.lado.y:
		var i := _t.indice(Vector3i(de, y, z))
		saida.append_array(_t.blocos.slice(i, i + ate - de))
	saida.resize(n)
	return saida

func nasceu(x: int, z: int) -> int:
	return _t.topo[_t.coluna(x, z)] if dentro(x, z) else 0

func bioma(x: int, z: int) -> int:
	return _t.bioma[_t.coluna(x, z)] if dentro(x, z) else Terreno.Bioma.MAR

func barra_mesmo_longe(p: Vector3i) -> bool:
	if not dentro(p.x, p.z):
		return true
	var id := _t.blocos[_t.indice(p)]
	if id != Mundo.Bloco.AR and id != Mundo.Bloco.AGUA:
		return true
	for y in Objetos.ALTO:
		var o: Dictionary = _ilha.objetos.get(Mundo.indice(p - Vector3i(0, y, 0)), {})
		if not o.is_empty():
			var tipo: Dictionary = ObjetoMundo.TIPOS[o["tipo"]]
			return tipo.has("altura") and int(tipo["altura"]) > y
	return false

# A pedra de uma dungeon, direto nos blocos da ilha. Devolve as colunas em que ela abriu o chão.
func assentar(novos: Dictionary) -> Array[Vector2i]:
	var abertas := {}
	for p: Vector3i in novos:
		if dentro(p.x, p.z) and p.y >= 0 and p.y < Mundo.TAM.y:
			_t.blocos[_t.indice(p)] = novos[p]
			if novos[p] == Mundo.Bloco.AR and p.y >= nasceu(p.x, p.z):
				abertas[Vector2i(p.x, p.z)] = true
	var lista: Array[Vector2i] = []
	lista.assign(abertas.keys())
	return lista
