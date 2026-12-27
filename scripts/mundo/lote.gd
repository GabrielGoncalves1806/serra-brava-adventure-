extends RefCounted
class_name Lote
# Acha onde uma dungeon cabe: rocha inteira em volta de todas as salas, longe de caverna, de água e de tudo que alguém mexeu, com a escada saindo em chão firme.
# Olha um quadrado do mundo de uma vez só e guarda a conta: dá pra experimentar milhares de lugares em menos de um segundo.

const POR_CIMA := 3       # m de rocha entre o teto e o que tiver em cima
const FOLGA := 4          # m entre a casca e o que é de alguém
const LONGE_DA_BOCA := 9  # m em volta de onde a escada sai, sem nada de ninguém
const SOBE := 44          # degraus, no máximo
const MAIS_FUNDO := 5     # y do chão das salas
const PASSO := 3
const BOCA_JUSTA := 2

var janela: Rect2i        # x e z
var boca := 3             # até quantos blocos pros lados da escada não pode ter árvore nem pedra
var _terra: Object         # o Mundo, ou a TerraDeIlha: o que tiver `linha`, `nasceu` e `barra_mesmo_longe`
var _livre := PackedInt64Array()   # por coluna, um bit por altura: 1 = rocha de que ninguém é dono
var _chao := PackedInt32Array()    # onde se pisa em cima de cada coluna; 0 = água, ou alguém mexeu
var _somas: Dictionary = {}        # [de, ate] -> quantas colunas não servem, somadas desde o canto

func _init(terra: Object, onde: Rect2i) -> void:
	_terra = terra
	janela = onde
	var area := onde.size.x * onde.size.y
	_livre.resize(area)
	_chao.resize(area)
	for y in Mundo.TAM.y - 1:
		var bit := 1 << y
		for z in onde.size.y:
			var l: PackedByteArray = terra.linha(onde.position.x, y, onde.position.y + z, onde.size.x)
			for x in onde.size.x:
				if l[x] != Mundo.Bloco.AR and l[x] != Mundo.Bloco.AGUA:
					_livre[x + z * onde.size.x] |= bit
	for z in onde.size.y:
		for x in onde.size.x:
			var y: int = terra.nasceu(onde.position.x + x, onde.position.y + z)
			_chao[x + z * onde.size.x] = y + 1 if y > Mundo.NIVEL_AGUA else 0

# O que é de alguém não se cobre, não se cava e não se sela: nem a célula, nem FOLGA em volta dela. E a escada não sai perto.
func proibir(p: Vector3i) -> void:
	var bits := 0
	for y in range(maxi(p.y - FOLGA, 0), mini(p.y + FOLGA, Mundo.TAM.y - 2) + 1):
		bits |= 1 << y
	var em_cima := p.y > Mundo.NIVEL_AGUA - FOLGA
	var ate := LONGE_DA_BOCA if em_cima else FOLGA
	for x in range(maxi(p.x - ate, janela.position.x), mini(p.x + ate, janela.end.x - 1) + 1):
		for z in range(maxi(p.z - ate, janela.position.y), mini(p.z + ate, janela.end.y - 1) + 1):
			var i := x - janela.position.x + (z - janela.position.y) * janela.size.x
			if absi(x - p.x) <= FOLGA and absi(z - p.z) <= FOLGA:
				_livre[i] &= ~bits
			if em_cima:
				_chao[i] = 0
	_somas.clear()

# As colunas em que falta rocha em alguma altura de `de` até `ate`.
func _soma(de: int, ate: int) -> PackedInt32Array:
	var chave := de * 64 + ate
	if not _somas.has(chave):
		var faixa := 0
		for y in range(de, ate + 1):
			faixa |= 1 << y
		var largo := janela.size.x
		var s := PackedInt32Array()
		s.resize((largo + 1) * (janela.size.y + 1))
		for z in janela.size.y:
			var na_linha := 0
			for x in largo:
				na_linha += 0 if _livre[x + z * largo] & faixa == faixa else 1
				s[x + 1 + (z + 1) * (largo + 1)] = s[x + 1 + z * (largo + 1)] + na_linha
		_somas[chave] = s
	return _somas[chave]

# c em blocos do mundo.
func _inteira(c: AABB) -> bool:
	var a := Vector2i(int(c.position.x), int(c.position.z)) - janela.position
	var b := Vector2i(int(c.end.x), int(c.end.z)) - janela.position
	if a.x < 0 or a.y < 0 or b.x > janela.size.x or b.y > janela.size.y or c.position.y < 1:
		return false
	var s := _soma(int(c.position.y), int(c.end.y) - 1)
	var largo := janela.size.x + 1
	return s[b.x + b.y * largo] - s[a.x + b.y * largo] - s[b.x + a.y * largo] + s[a.x + a.y * largo] == 0

# Por coluna da janela, um bit por altura: 1 = rocha de que ninguém é dono.
func livre() -> PackedInt64Array:
	return _livre

func chao(x: int, z: int) -> int:
	return _chao[x - janela.position.x + (z - janela.position.y) * janela.size.x] if janela.has_point(Vector2i(x, z)) else 0

# Onde fica a planta com o canto dela em `canto` e girada: {canto, giro, desce, porta: onde se pisa lá fora}, ou {} se não cabe. giradas: as caixas das salas com o canto em zero, já no giro.
func cabe(giradas: Array[AABB], pe: Vector3i, canto: Vector3i, giro: int) -> Dictionary:
	for c in giradas:
		if not _inteira(AABB(c.position + Vector3(canto), c.size)):
			return {}
	# a escada sobe reto até sair no chão de fora
	for k in range(1, SOBE + 1):
		var degrau := girar(pe + Vector3i(0, k, k - 1), giro) + canto
		var fora := chao(degrau.x, degrau.z)
		if fora == 0:
			return {}
		if degrau.y >= fora:
			return {"canto": canto, "giro": giro, "desce": k - 1, "porta": girar(pe + Vector3i(0, k, k), giro) + canto} if k > 6 and _boca_livre(Vector3i(degrau.x, fora, degrau.z), giro) else {}
		if degrau.y + Alvenaria.ESCADA + 1 < fora:  # ainda dentro do morro: tem que ser rocha em volta
			var lado := girar(Vector3i(1, 0, 0), giro).abs()
			if not _inteira(AABB(degrau - lado * 3 - Vector3i(0, 2, 0), Vector3(lado * 6) + Vector3(1, Alvenaria.ESCADA + 3, 1))):
				return {}
	return {}

# Em volta da saída, e do trecho da escada que fica a céu aberto, o chão é quase plano, de ninguém e sem árvore.
func _boca_livre(p: Vector3i, giro: int) -> bool:
	for x in range(-3, 4):
		for z in range(-8, 6):
			var q := p + girar(Vector3i(x, 0, z), giro)
			q.y = chao(q.x, q.z)
			if absi(q.y - p.y) > (4 if z < 0 else 2) or absi(x) < boca and z > -7 and z < 4 and _terra.barra_mesmo_longe(q):
				return false
	return true

# Todos os lugares, de `PASSO` em `PASSO`, do mais raso pro mais fundo. nota: {canto, giro, desce, porta} -> float; ganha o maior. chega = para no primeiro que tirar isto.
func achar(planta: Planta, nota: Callable, chega := INF) -> Dictionary:
	var caixas: Array[AABB] = []
	for k in planta.salas.size():
		for f in Alvenaria.faixas(planta, k):
			var c := f.grow(Alvenaria.CASCA)
			c.size.y += POR_CIMA
			caixas.append(c)
	caixas.sort_custom(func(a: AABB, b: AABB) -> bool: return a.size.x > b.size.x)  # as grandes primeiro: são as que não cabem
	var pe := Alvenaria.pe_da_escada(planta)
	var melhor := {}
	var maior := -INF
	var giradas := []
	for giro in 4:
		var lista: Array[AABB] = []
		lista.assign(caixas.map(func(c: AABB) -> AABB: return no_mundo(c, Vector3i.ZERO, giro)))
		giradas.append(lista)
	var mais_raso := 26
	if planta.livre:  # na serra o chão é alto, e a sala mais funda pode ficar bem embaixo do chão 0
		mais_raso = maxi(26, Array(_chao).max() - 8)
	for y in range(mais_raso, MAIS_FUNDO - 1, -PASSO):
		for giro in 4:
			for x in range(janela.position.x, janela.end.x, PASSO):
				for z in range(janela.position.y, janela.end.y, PASSO):
					var deu := cabe(giradas[giro], pe, Vector3i(x, y, z), giro)
					if deu.is_empty():
						continue
					var vale: float = nota.call(deu)
					if vale > maior:
						maior = vale
						melhor = deu
						if vale >= chega:
							return melhor
	return melhor

# Quartos de volta em torno do canto da planta. Vale pra célula.
static func girar(p: Vector3i, giro: int) -> Vector3i:
	for k in giro:
		p = Vector3i(-p.z, p.y, p.x)
	return p

static func no_mundo(c: AABB, canto: Vector3i, giro: int) -> AABB:
	var a := Vector3(girar(Vector3i(c.position), giro) + canto)
	var b := Vector3(girar(Vector3i(c.end) - Vector3i.ONE, giro) + canto)
	return AABB(a.min(b), (a - b).abs() + Vector3.ONE)
