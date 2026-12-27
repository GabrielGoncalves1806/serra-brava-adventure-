class_name Cobertura
# A neve e a grama que a pedra da serra ganha por cima, só no desenho: sem isso a encosta vira xadrez, porque o Gerador sorteia o bloco de cada coluna (_capa).
# No andar em que ele sorteia, a pedra se veste inteira do que tem do lado. Entre um e outro a cobertura vem em manchas, e quem as desenha é o shader do chão.

const CANTO := 128  # somado ao código do bloco no canto do quadro em que a cobertura chega
const NASCEU := 128 # na conta de da(): ninguém mexeu na coluna
const NEVE := Mundo.NIVEL_AGUA + Gerador.NEVE_DE
const GRAMA := Mundo.NIVEL_AGUA + Gerador.PEDRA_DE

# Pra cada coluna da janela da MalhaChunk: NASCEU se ninguém mexeu nela, + o y em que o topo nasceu, se for na serra. Vazia = não tem serra no pedaço.
static func da(mundo: Mundo, c: Vector3i) -> PackedByteArray:
	var x0 := c.x * MalhaChunk.CHUNK
	var z0 := c.z * MalhaChunk.CHUNK
	var saida := PackedByteArray()
	if not _tem_serra(mundo, x0, z0):
		return saida
	for z in range(z0 - 1, z0 + MalhaChunk.CHUNK + 1):
		for x in range(x0 - 1, x0 + MalhaChunk.CHUNK + 1):
			if mundo.mexidas.has(Vector2i(x, z)):
				saida.append(0)
				continue
			var y := mundo.nasceu(x, z)
			saida.append(NASCEU + (y if y >= GRAMA and mundo.bioma(Vector3(x, 0, z)) == Terreno.Bioma.SERRA else 0))
	return saida

static func _tem_serra(mundo: Mundo, x0: int, z0: int) -> bool:
	if mundo.biomas.is_empty():
		return false
	var em_casa := Mundo.em_casa(x0, z0)
	var t: Trecho = null if em_casa else mundo.fora.trecho(x0, z0)
	if not em_casa and t == null:
		return false
	for z in range(z0, z0 + MalhaChunk.CHUNK):  # a ilha começa sempre em pedaço inteiro
		var i := x0 + z * Mundo.TAM.x if em_casa else t.coluna(x0, z)
		if (mundo.biomas if em_casa else t.bioma).slice(i, i + MalhaChunk.CHUNK).has(Terreno.Bioma.SERRA):
			return true
	return false

# De que bloco é a pele deste quadro da pedra: k = a face; topo = o y em que a coluna nasceu.
static func pele(y: int, topo: int, k: int) -> int:
	if y != topo:
		return Mundo.Bloco.PEDRA
	if topo >= NEVE:
		return Mundo.Bloco.NEVE
	return Mundo.Bloco.TERRA if topo == GRAMA else Mundo.Bloco.PEDRA

# O que se vê de cima neste bloco: a pedra que nasceu no topo, vestida. É o que o mapa pinta.
static func de_cima(mundo: Mundo, p: Vector3i, id: int) -> int:
	if id != Mundo.Bloco.PEDRA or p.y < GRAMA or p.y != mundo.nasceu(p.x, p.z) or mundo.mexidas.has(Vector2i(p.x, p.z)) or mundo.bioma(Vector3(p)) != Terreno.Bioma.SERRA:
		return id
	return pele(p.y, p.y, 0)

# Em cima, só no topo; de lado, só a neve escorre.
static func escorre(y: int, topo: int, k: int) -> bool:
	return y == topo if k == 0 else y >= NEVE - 1

# Marca os cantos em que a cobertura chega no quadro que acabou de entrar na malha: em cima os quatro; de lado só os do alto, e daí ela escorre.
static func marcar(malha: Malha, cor: Color) -> void:
	cor.a8 += CANTO
	var de := malha._cores.size() - 4
	var alto := maxf(malha._vertices[de].y, malha._vertices[de + 1].y)
	for i in range(de, de + 4):
		if malha._vertices[i].y >= alto:
			malha._cores[i] = cor
