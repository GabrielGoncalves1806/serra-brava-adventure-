extends RefCounted
class_name ChaoDaSala
# O chão de uma sala de forma livre: que células são dela, e em que altura se pisa em cada uma. Só conta, e roda também fora da linha principal.
# Em data/salas.json, com `solta`: `desenho`, linhas de letras do mesmo tamanho, em que espaço em branco é a pedra do morro; `chao`, opcional, as mesmas linhas com a altura de cada célula,
# de 0 a 9 e de a (10) a z (35); `alto`, m do chão 0 ao teto; `rampa`, o teto acompanha o chão, e `alto` conta de onde se pisa; `quente`, a outra pedra do tema (ver Alvenaria._aquecer).

const FORA := -1

static var _prontos := {}  # "nome giro" -> ChaoDaSala
static var _trava := Mutex.new()

var linhas := PackedStringArray()
var tam := Vector3i.ZERO         # x, do chão 0 ao teto mais alto, z
var faixas: Array[AABB] = []     # o ar, em caixas, contando do canto; o pé de cada uma é onde se pisa
var area := 0                    # células
var quente := false
var alto := 0                    # m de onde se pisa ao teto: na rampa, em toda parte; nas outras, do chão 0
var _chao := PackedInt32Array()

# giro: quartos de volta do desenho; mais 4 = e depois espelhado, o que está na direita vai pra esquerda.
static func de(nome: String, giro := 0) -> ChaoDaSala:
	var chave := "%s %d" % [nome, giro]
	_trava.lock()
	var c: ChaoDaSala = _prontos.get(chave)
	if c == null:
		c = ChaoDaSala.new(Dados.salas()[Dados.salas().find_custom(func(d: Dictionary) -> bool: return d["nome"] == nome)], giro)
		_prontos[chave] = c
	_trava.unlock()
	return c

# Os desenhos mudaram: só em teste.
static func esquecer() -> void:
	_prontos.clear()

func _init(d: Dictionary, giro: int) -> void:
	linhas = girar(PackedStringArray(d["desenho"]), giro)
	var alturas := girar(PackedStringArray(d["chao"]), giro) if d.has("chao") else PackedStringArray()
	alto = int(d.get("alto", Alvenaria.alto(d["tipo"])))
	var rampa: bool = d.get("rampa", false)
	quente = d.get("quente", false)
	tam = Vector3i(linhas[0].length(), alto, linhas.size())
	for z in tam.z:
		for x in tam.x:
			var h := FORA
			if linhas[z][x] != " ":
				h = _altura(alturas[z][x]) if not alturas.is_empty() else 0
				area += 1
				tam.y = maxi(tam.y, h + alto if rampa else alto)
			_chao.append(h)
	var abertas := {}  # a tira da linha de cima -> o número dela em faixas: a igual logo embaixo só estica
	for z in tam.z:
		var nesta := {}
		var x := 0
		while x < tam.x:
			var h := chao(x, z)
			var ate := x + 1
			while ate < tam.x and chao(ate, z) == h:
				ate += 1
			if h != FORA:
				var tira := Vector3i(x, ate, h)
				if abertas.has(tira):
					faixas[abertas[tira]].size.z += 1
				else:
					faixas.append(AABB(Vector3(x, h, z), Vector3(ate - x, alto if rampa else alto - h, 1)))
				nesta[tira] = abertas.get(tira, faixas.size() - 1)
			x = ate
		abertas = nesta

static func _altura(letra: String) -> int:
	return letra.unicode_at(0) - 87 if letra >= "a" else letra.to_int()

# A altura em que se pisa nesta célula, ou FORA.
func chao(x: int, z: int) -> int:
	return _chao[x + z * tam.x]

static func girar(linhas_dela: PackedStringArray, giro: int) -> PackedStringArray:
	for vez in giro % 4:
		var novas := PackedStringArray()
		for z in linhas_dela[0].length():
			var l := ""
			for x in linhas_dela.size():
				l += linhas_dela[linhas_dela.size() - 1 - x][z]
			novas.append(l)
		linhas_dela = novas
	if giro >= 4:
		for z in linhas_dela.size():
			linhas_dela[z] = linhas_dela[z].reverse()
	return linhas_dela
