extends RefCounted
class_name Arredores
# O mundo em volta da ilha de casa. Onde não tem Trecho é mar igual, que não ocupa memória nenhuma.

signal brotou(c: Vector2i)  # este pedaço era só mar e agora tem blocos próprios

var _trechos: Dictionary = {}  # Vector2i do pedaço (16 x 16) -> Trecho
var _nasceu: Dictionary = {}   # Mundo.indice -> o bloco de antes, só onde mexeram
static var _de_mar: Array[PackedByteArray] = []  # 16 blocos seguidos: embaixo do fundo, na água, e em cima

func por(t: Trecho) -> void:
	for x in t.lado.x / Mundo.CHUNK:
		for z in t.lado.y / Mundo.CHUNK:
			_trechos[t.origem / Mundo.CHUNK + Vector2i(x, z)] = t

func limpar() -> void:
	_trechos.clear()
	_nasceu.clear()

func pedacos() -> Array:
	return _trechos.keys()

func tem(c: Vector2i) -> bool:
	return _trechos.has(c)

func trecho(x: int, z: int) -> Trecho:
	return _trechos.get(Mundo.pedaco(x, z))

# O dono do quadrado inteiro, de até CHUNK + 2 colunas de lado; null = mar, ou mais de um dono.
func trecho_de(x0: int, z0: int, lado: int) -> Trecho:
	var t := trecho(x0, z0)
	for x: int in [x0, x0 + lado / 2, x0 + lado - 1]:
		for z: int in [z0, z0 + lado / 2, z0 + lado - 1]:
			if Mundo.em_casa(x, z) or trecho(x, z) != t:
				return null
	return t

static func do_mar(x: int, y: int, z: int) -> int:
	if y > Mundo.NIVEL_AGUA:
		return Mundo.Bloco.AR
	return Mundo.Bloco.AGUA if y > Mundo.NIVEL_AGUA - Ilhas.fundura(x, z) else Mundo.Bloco.PEDRA

func bloco(p: Vector3i) -> int:
	var t := trecho(p.x, p.z)
	return t.blocos[t.indice(p)] if t != null else do_mar(p.x, p.y, p.z)

func bioma(x: int, z: int) -> int:
	var t := trecho(x, z)
	return t.bioma[t.coluna(x, z)] if t != null else Terreno.Bioma.MAR

func topo(x: int, z: int) -> int:
	var t := trecho(x, z)
	return t.topo[t.coluna(x, z)] if t != null else 0

# O mar deste pedaço passa a ter blocos próprios, iguais aos de antes.
func abrir(c: Vector2i) -> void:
	_trechos[c] = Trecho.de_mar(c)
	brotou.emit(c)

# Devolve se ficou diferente de como nasceu.
func trocar(i: int, p: Vector3i, id: int) -> bool:
	var c := Mundo.pedaco(p.x, p.z)
	if not _trechos.has(c):
		abrir(c)
	var t: Trecho = _trechos[c]
	var k := t.indice(p)
	if not _nasceu.has(i):
		_nasceu[i] = t.blocos[k]
	t.blocos[k] = id
	if _nasceu[i] != id:
		return true
	_nasceu.erase(i)
	return false

# Troca como nasceu. O que alguém já mudou ali fica.
func assentar(i: int, p: Vector3i, id: int) -> void:
	var c := Mundo.pedaco(p.x, p.z)
	if not _trechos.has(c):
		abrir(c)
	if _nasceu.has(i):
		_nasceu[i] = id
		return
	var t: Trecho = _trechos[c]
	t.blocos[t.indice(p)] = id

# Tudo como nasceu.
func desfazer() -> void:
	for i: int in _nasceu:
		var p := Mundo.lugar(i)
		var t := trecho(p.x, p.z)
		t.blocos[t.indice(p)] = _nasceu[i]
	_nasceu.clear()

# n blocos seguidos em x, sem sair de um pedaço.
func linha(x: int, y: int, z: int, n: int) -> PackedByteArray:
	var t := trecho(x, z)
	if t != null:
		var i := t.indice(Vector3i(x, y, z))
		return t.blocos.slice(i, i + n)
	if _de_mar.is_empty():
		for id: int in [Mundo.Bloco.PEDRA, Mundo.Bloco.AGUA, Mundo.Bloco.AR]:
			var l := PackedByteArray()
			l.resize(Mundo.CHUNK)
			l.fill(id)
			_de_mar.append(l)
	if y >= Mundo.NIVEL_AGUA or y <= Mundo.NIVEL_AGUA - Ilhas.FUNDO:
		return _de_mar[0 if y < Mundo.NIVEL_AGUA else (1 if y == Mundo.NIVEL_AGUA else 2)].slice(0, n)
	var saida := PackedByteArray()
	for k in n:
		saida.append(do_mar(x + k, y, z))
	return saida
