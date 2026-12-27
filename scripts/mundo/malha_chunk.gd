extends Node
class_name MalhaChunk

const CHUNK := 16
const ALTURA := 64
const ALTURA_AGUA := 0.8

const FACES := [
	{"offset": Vector3i(0, 1, 0), "normal": Vector3(0, 1, 0), "verts": [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)]},
	{"offset": Vector3i(0, -1, 0), "normal": Vector3(0, -1, 0), "verts": [Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0)]},
	{"offset": Vector3i(1, 0, 0), "normal": Vector3(1, 0, 0), "verts": [Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(1, 1, 0), Vector3(1, 0, 0)]},
	{"offset": Vector3i(-1, 0, 0), "normal": Vector3(-1, 0, 0), "verts": [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(0, 0, 1)]},
	{"offset": Vector3i(0, 0, 1), "normal": Vector3(0, 0, 1), "verts": [Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 0, 1), Vector3(0, 0, 1)]},
	{"offset": Vector3i(0, 0, -1), "normal": Vector3(0, 0, -1), "verts": [Vector3(1, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, 0), Vector3(1, 0, 0)]},
]

# A malha se faz na janela() do pedaço: os 16 x 16 dele e uma coluna de sobra em volta.
const LADO := CHUNK + 2
const CAMADA := LADO * LADO
# Quanto o índice anda pra chegar no vizinho de cada face, na ordem de FACES.
const VIZINHO := [CAMADA, -CAMADA, 1, -1, LADO, -LADO]

const ABERTO := 64  # somado ao número do bloco sem nada em cima; o shader separa de novo
const TODOS := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
const PONTAS := [0, CHUNK - 1]
const VAZADAS := -4557430888798830400  # 0xC0 em cada byte: tem número de Formas.DE pra cima entre os oito?
enum { VAZIA, MISTA, CHEIA }

# O que só a tinta completa sabe pintar: o que brilha sozinho, e a terra que muda de cor com a altura.
const RAROS := [Mundo.Bloco.NEVE, Mundo.Bloco.GELO, Mundo.Bloco.BRASA, Mundo.Bloco.TERRA_VERMELHA]

static var _chao: ShaderMaterial
static var _liso: ShaderMaterial
static var _raros := _achar_raros()  # os RAROS e as formas feitas deles

# raro = false: a lisa, do pedaço que não tem nada disso (ver tem_raro). No PC as duas são iguais; no celular a lisa custa bem menos placa.
static func material_chao(raro := true) -> ShaderMaterial:
	if _chao == null:
		_chao = ShaderMaterial.new()
		_chao.shader = load("res://scripts/mundo/chao.gdshader")
		_chao.set_shader_parameter("faixas", PackedVector3Array(Canion.FAIXAS.map(func(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b))))
		_liso = _chao.duplicate()
	return _chao if raro else _liso

# As duas, pra quem manda alguma coisa pra elas.
static func tintas_do_chao() -> Array[ShaderMaterial]:
	return [material_chao(), material_chao(false)]

# Este pedaço precisa da completa? capas = Cobertura.da(): na serra a neve e a grama vêm por cima da pedra, e o bloco não diz.
static func tem_raro(blocos: PackedByteArray, capas: PackedByteArray) -> bool:
	if not capas.is_empty():
		return true
	for id in _raros:
		if blocos.has(id):
			return true
	return false

static func _achar_raros() -> PackedByteArray:
	return PackedByteArray(range(1, 256).filter(func(id: int) -> bool: return Formas.material(id) in RAROS))

static func _cor_bloco(id: int, normal: Vector3) -> Color:
	match id:
		Mundo.Bloco.GRAMA, Mundo.Bloco.TERRA:
			return Color("#6f9e4c") if normal.y > 0 else Color(0.5, 0.35, 0.2)
		Mundo.Bloco.PEDRA:
			return Color(0.6, 0.6, 0.6)
		Mundo.Bloco.AGUA:
			return Color(0.2, 0.4, 0.8)
		Mundo.Bloco.COBRE:
			return Color("#ee7f2b")
		Mundo.Bloco.ESTANHO:
			return Color("#9ed6ee")
		Mundo.Bloco.FERRO:
			return Color("#b27862")
		Mundo.Bloco.RUINA:
			return Color("#958f82")
		Mundo.Bloco.NEVE:
			return Color("#eaf2fa")
		Mundo.Bloco.LAMA:
			return Color("#5d5133")
		Mundo.Bloco.GELO:
			return Color("#8fcfea")
		Mundo.Bloco.BRASA, Mundo.Bloco.QUEIMADA:  # a mesma rocha, com e sem fogo na rachadura
			return Color("#86726b")
		Mundo.Bloco.AREIA:
			return Color("#ecca98") if normal.y > 0 else Color("#f0c384")  # o degrau na sombra: sem o tom quente ele fica cinza
		Mundo.Bloco.TERRA_VERMELHA:  # no chão quem dá a cor é a altura: ver Canion.FAIXAS
			return Color("#b9553a")
		Mundo.Bloco.AZULEJO:  # as cores dele estão no desenho
			return Color.WHITE
		Mundo.Bloco.TABUA:
			return Color("#dba45c") if normal.y == 0 else Color("#c39259")
		Mundo.Bloco.LISA:
			return Color("#b98a55")
		Mundo.Bloco.TIJOLO:
			return Color("#969ba2")
		Mundo.Bloco.TRONCO:
			return Color("#7a5133")
		Mundo.Bloco.BARRO:
			return Color("#a85c44")
		Mundo.Bloco.CARVAO:
			return Color("#1e2028")
	return Color(0.7, 0.7, 0.3)

# Com `tetos` (o topo mais baixo em volta de cada coluna da janela), as faces em que a luz do dia não chega vão pra `funda`.
static func construir(mundo: Mundo, c: Vector3i, tetos := PackedByteArray(), funda: Malha = null) -> ArrayMesh:
	var malha := faces(janela(mundo, c), c, tetos, funda, Cobertura.da(mundo, c), PeleLisa.de(mundo, c))
	return malha.fechar(null, material_chao(malha.raro))

# Os blocos do pedaço e uma coluna em volta, na ordem x + z * LADO + y * CAMADA.
static func janela(mundo: Mundo, c: Vector3i) -> PackedByteArray:
	return mundo.quadrado(c.x * CHUNK - 1, c.z * CHUNK - 1, LADO)

# Só conta, sem tocar no mundo nem na cena: pode rodar fora da linha principal. capas = Cobertura.da()
static func faces(blocos: PackedByteArray, c: Vector3i, tetos: PackedByteArray, funda: Malha, capas := PackedByteArray(), lisa: PeleLisa = null) -> Malha:
	var malha := Malha.new()
	malha.raro = tem_raro(blocos, capas)
	var x0 := c.x * CHUNK
	var z0 := c.z * CHUNK
	var faixas := _faixas(blocos)
	for y in ALTURA:
		for z in range(z0, z0 + CHUNK):
			var n := (y + 1) * LADO + z - z0 + 1
			if faixas[n] == VAZIA:
				continue
			var i0 := 1 + (z - z0 + 1) * LADO + y * CAMADA
			var xs := TODOS
			# faixa enterrada só pode aparecer pelas pontas
			if faixas[n] + faixas[n - 1] + faixas[n + 1] + faixas[n - LADO] + faixas[n + LADO] == 5 * CHEIA:
				if _tapa(blocos[i0 - 1]) and _tapa(blocos[i0 + CHUNK]):
					continue
				xs = PONTAS
			for dx: int in xs:
				var i := i0 + dx
				var id := blocos[i]
				if id == Mundo.Bloco.AR or id == Mundo.Bloco.AGUA:
					continue
				if id >= Formas.DE:
					var no_escuro := funda != null and tetos[i % CAMADA] - (y + 1) >= Mundo.ESCURO
					(funda if no_escuro else malha).somar(Formas.molde(Formas.volta(blocos, i)), Transform3D(Basis(), Vector3(x0 + dx, y, z)))
					continue
				var x := x0 + dx
				var p := Vector3i(x, y, z)
				# o shader do chão precisa saber qual é o bloco e se tem algo em cima
				var cristais := Cristais.tem(id)
				var pele := Mundo.Bloco.PEDRA if cristais else id  # o minério é pedra igual à da parede, com os cristais saindo dela
				var feito := id >= Mundo.Bloco.TABUA and not cristais
				if feito:
					pele = Formas.pele(id, false)
				var codigo := pele if y < ALTURA - 1 and _tapa(blocos[i + VIZINHO[0]]) else pele + ABERTO
				var topo := capas[i % CAMADA] & (Cobertura.NASCEU - 1) if id == Mundo.Bloco.PEDRA and not capas.is_empty() else 0
				var coberta := topo > 0 and y >= topo - 1
				for k in 6:
					var fora := k == 0 and y == ALTURA - 1  # em cima do mapa não tem vizinho pra ler
					if k == 1 and y == 0:  # e embaixo é rocha
						continue
					if not fora:
						var v := blocos[i + VIZINHO[k]]
						if v != Mundo.Bloco.AR and v != Mundo.Bloco.AGUA and v < Formas.DE:
							continue
					var f: Dictionary = FACES[k]
					# um tico de diferença por bloco: mais que isso vira listra, porque o desenho passa de um pro outro. A variação de lugar é do shader
					var cor := _cor_bloco(id if feito else pele, f["normal"]).darkened(posmod(x * 7 + z * 13 + y * 5, 5) * 0.005)
					cor.a8 = codigo if k < 2 or not feito else Formas.pele(id, true) + (codigo & ABERTO)
					var qual := malha
					if funda != null and not fora and tetos[(i + VIZINHO[k]) % CAMADA] - (y + 1) >= Mundo.ESCURO:
						qual = funda
					if id == Mundo.Bloco.TRONCO and k > 1:
						Toras.por(qual, blocos, i, p, k)
						continue
					var veste := coberta and (k == 0 or k > 1 and capas[(i + VIZINHO[k]) % CAMADA] != 0)  # do lado de um buraco cavado, a pedra é pedra
					var de_que := Cobertura.pele(y, topo, k) if veste else pele
					if lisa != null and lisa.mole(dx, y, z - z0):
						_lisa(lisa, qual, p, Vector3i(dx, y, z - z0), k, de_que, cor.a8 & ABERTO, id if cristais else 0, veste and de_que == pele and Cobertura.escorre(y, topo, k))
						continue
					if de_que != pele:
						cor = _cor_bloco(de_que, f["normal"])
						cor.a8 = de_que + (codigo & ABERTO)
					qual.face(Vector3(p), Vector3.ONE, f, cor)
					if veste and de_que == pele and Cobertura.escorre(y, topo, k):
						Cobertura.marcar(qual, cor)
					if cristais:
						Cristais.por(qual, blocos, i, p, k, id)
					elif Vigamento.tem(id):
						Vigamento.por(qual, blocos, i, p, k, id)
	return malha

# RASCUNHO: a mesma face, com os cantos da PeleLisa. A cor e o desenho saem da ladeira que ela ficou, e não do lado do bloco.
static func _lisa(lisa: PeleLisa, malha: Malha, p: Vector3i, aqui: Vector3i, k: int, de_que: int, aberto: int, minerio: int, escorre: bool) -> void:
	var q := lisa.quadro(Vector3(p), aqui.x, aqui.y, aqui.z, k)
	var normal := PeleLisa.normal_de(q)
	if escorre and minf(minf(q[0].y, q[1].y), minf(q[2].y, q[3].y)) > 41.4:  # coberta inteira: é neve, sem mancha pra desenhar
		de_que = Mundo.Bloco.NEVE
		escorre = false
	# só a parede em pé tem a cor de lado: senão um quadro azul ou de terra aparece sozinho no meio da ladeira
	if normal.y > (0.4 if de_que == Mundo.Bloco.NEVE or escorre else 0.3 if aberto > 0 and de_que <= Mundo.Bloco.TERRA else 0.5):
		normal = Vector3(normal.x, maxf(normal.y, 0.62), normal.z).normalized()
	var cor := _cor_bloco(de_que, Vector3.UP if normal.y > 0.5 else Vector3.RIGHT)
	if de_que == Mundo.Bloco.NEVE and normal.y > 0.5:
		cor = cor.darkened(0.13 * (1.0 - normal.y) / 0.4)  # de frente pro sol ela estourava
	cor.a8 = de_que + aberto
	var cores := PackedColorArray([cor, cor, cor, cor])
	if escorre:
		for i in 4:
			if k == 0 or (FACES[k]["verts"][i] as Vector3).y > 0.5:
				cores[i].a8 = cor.a8 + Cobertura.CANTO
	PeleLisa.face(malha, q, cores, normal)
	if minerio > 0:
		Cristais.na_ladeira(malha, p, k, minerio, (q[0] + q[1] + q[2] + q[3]) / 4.0, normal)

# Um bloco só, como ele ficaria em p: é o da sombra de quem vai colocar.
static func um(mundo: Mundo, p: Vector3i, id: int) -> Malha:
	var blocos := vazia()
	for y in 5:
		for z in 5:
			var n := 0
			for b: int in mundo.linha(p.x - 2, p.y + y - 2, p.z + z - 2, 5) if p.y + y >= 2 and p.y + y - 2 < ALTURA else []:
				blocos[n + z * LADO + y * CAMADA] = b
				n += 1
	return no_meio(blocos, p, id)

# Uma janela pequena e sem nada: um bloco no MEIO e dois pra cada lado.
const MEIO := 2 + 2 * LADO + 2 * CAMADA

static func vazia() -> PackedByteArray:
	var blocos := PackedByteArray()
	blocos.resize(CAMADA * 5)
	return blocos

# O bloco no meio da janela pequena, já emendado com o que há nela, no lugar p.
static func no_meio(blocos: PackedByteArray, p: Vector3i, id: int) -> Malha:
	blocos[MEIO] = id
	var malha := Malha.new()
	if id >= Formas.DE:
		malha.somar(Formas.molde(Formas.volta(blocos, MEIO)), Transform3D(Basis(), Vector3(p)))
		return malha
	for k in 6:
		if not _tapa(blocos[MEIO + VIZINHO[k]]):
			if id == Mundo.Bloco.TRONCO and k > 1:
				Toras.por(malha, blocos, MEIO, p, k)
				continue
			var cor := _cor_bloco(id, FACES[k]["normal"])
			cor.a8 = Formas.pele(id, k > 1)
			malha.face(Vector3(p), Vector3.ONE, FACES[k], cor)
			if Vigamento.tem(id):
				Vigamento.por(malha, blocos, MEIO, p, k, id)
	return malha

# Enche a célula, e esconde a face do vizinho?
static func _tapa(id: int) -> bool:
	return id != Mundo.Bloco.AR and id != Mundo.Bloco.AGUA and id < Formas.DE

# Resumo de cada linha de 16 blocos do chunk, com uma de sobra em volta (y e z).
# Em cima do mapa é vazio, e embaixo é rocha.
static func _faixas(blocos: PackedByteArray) -> PackedByteArray:
	var faixas := PackedByteArray()
	faixas.resize(LADO * (ALTURA + 2))  # tudo VAZIA
	for n in LADO:
		faixas[n] = CHEIA
	for y in ALTURA:
		for z in LADO:
			var i := 1 + z * LADO + y * CAMADA
			var linha := blocos.slice(i, i + CHUNK)
			var furos := linha.count(Mundo.Bloco.AR) + linha.count(Mundo.Bloco.AGUA)
			if furos < CHUNK:
				var inteira := furos == 0 and (linha.decode_u64(0) | linha.decode_u64(8)) & VAZADAS == 0
				faixas[(y + 1) * LADO + z] = CHEIA if inteira else MISTA
	return faixas
