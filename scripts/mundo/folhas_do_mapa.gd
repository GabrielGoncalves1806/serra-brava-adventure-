extends RefCounted
class_name FolhasDoMapa
# O desenho do mapa: a ilha vista de cima, um pixel por coluna, em folhas quadradas que só existem onde já se viu.

const LADO := 64          # pixels de cada folha
const RELEVO := 0.10      # quanto cada degrau clareia ou escurece
const AREA := Mundo.TAM.x * Mundo.TAM.z
const NADA := -1
const TERRA_POSTA := Color("#a8794c")  # bloco que a pessoa colocou: por cima o jogo pinta de grama, e a casa sumiria no mapa
const PEDRA := Color("#9c9da1")
const CHAO := {Mundo.Bloco.RUINA: Color("#a89f8d"), Mundo.Bloco.NEVE: Color("#d3dfea"), Mundo.Bloco.LAMA: Color("#6b5d3c"),
	Mundo.Bloco.TABUA: Color("#c1935c"), Mundo.Bloco.TIJOLO: Color("#868b93")}
const GRAMA := Color("#7fb556")
const BEIRA := Color("#7cc6dc")  # água encostada em terra
const RASO := Color("#4a9cc2")
const FUNDO := Color("#2c6796")
const FUNDURA := 6.0      # blocos de água até a cor mais escura
const COPAS := {"arvore": Color("#3f8f50"), "arvore_mata": Color("#22603a"), "pinheiro_neve": Color("#a9c4cf"), "arvore_brejo": Color("#6f7a38")}

var folhas: Dictionary = {}  # Vector2i -> {imagem: Image, textura: ImageTexture}
var numero := 0              # muda quando uma folha aparece ou some
var _mundo: Mundo
var _objetos: Objetos
var _construcao: Construcao
var _mudou: Dictionary = {}  # folhas com pixel novo, que a placa de vídeo ainda não viu
var _nasceu := PackedByteArray()  # Terreno.topo: o y de cada coluna quando a ilha nasceu, 0 = água
var _mexidas: Dictionary = {}     # colunas em que ele já não vale: ruína e o que a pessoa mudou
var _topos := PackedInt32Array()  # do quadrado que se está pintando
var _x0 := 0
var _z0 := 0
var _lado := 0

func montar(mundo: Mundo, objetos: Objetos, construcao: Construcao) -> void:
	_mundo = mundo
	_objetos = objetos
	_construcao = construcao
	limpar()

func limpar() -> void:
	folhas.clear()
	numero += 1
	_mudou.clear()
	var terreno := Terreno.da(Jogo.semente)
	_nasceu = terreno.topo
	_mexidas.clear()
	for i: int in terreno.ruinas.blocos.keys() + _mundo.diferencas.keys():
		_mexidas[i % AREA] = true

func mexeu(p: Vector3i) -> void:
	_mexidas[p.x + p.z * Mundo.TAM.x] = true

func cor_em(x: int, z: int) -> Color:
	var f: Dictionary = folhas.get(Vector2i(x / LADO, z / LADO), {})
	return f["imagem"].get_pixel(x % LADO, z % LADO) if not f.is_empty() else Color(0, 0, 0, 0)

# Pinta o quadrado que começa nesta coluna. Ele cabe sempre numa folha só.
func pintar(x0: int, z0: int, lado: int) -> void:
	var qual := Vector2i(x0 / LADO, z0 / LADO)
	if not folhas.has(qual):
		folhas[qual] = {"imagem": Image.create(LADO, LADO, false, Image.FORMAT_RGBA8), "textura": null}
	var imagem: Image = folhas[qual]["imagem"]
	_medir(x0, z0, lado)
	for z in range(z0, z0 + lado):
		for x in range(x0, x0 + lado):
			imagem.set_pixel(x % LADO, z % LADO, _cor(x, z))
	_mudou[qual] = true

# Manda pra placa de vídeo só as folhas que mudaram.
func mostrar() -> void:
	for qual: Vector2i in _mudou:
		var f: Dictionary = folhas[qual]
		if f["textura"] == null:
			f["textura"] = ImageTexture.create_from_image(f["imagem"])
			numero += 1
		else:
			f["textura"].update(f["imagem"])
	_mudou.clear()

# O y da primeira coisa que se vê de cima, bloco ou água, em cada coluna do quadrado e uma em volta.
func _medir(x0: int, z0: int, lado: int) -> void:
	_x0 = x0 - 1
	_z0 = z0 - 1
	_lado = lado + 2
	_topos.resize(_lado * _lado)
	var blocos := _mundo.blocos
	for dz in _lado:
		for dx in _lado:
			var x := _x0 + dx
			var z := _z0 + dz
			var y := NADA
			if x >= 0 and z >= 0 and x < Mundo.TAM.x and z < Mundo.TAM.z:
				var i := x + z * Mundo.TAM.x
				y = Mundo.TAM.y - 1 if _mexidas.has(i) else maxi(_nasceu[i], Mundo.NIVEL_AGUA)
				i += y * AREA
				while y > 0 and blocos[i] == Mundo.Bloco.AR:
					y -= 1
					i -= AREA
			_topos[dx + dz * _lado] = y

func _topo(x: int, z: int) -> int:
	return _topos[x - _x0 + (z - _z0) * _lado]

func _cor(x: int, z: int) -> Color:
	var y := _topo(x, z)
	var feito := _construido(x, y, z)
	if feito.a > 0.0:
		return feito
	var i := x + z * Mundo.TAM.x + y * AREA
	var id := _mundo.blocos[i]
	var cor := _da_copa(x, y, z)
	if cor.a == 0.0:
		if id == Mundo.Bloco.AGUA:
			var fundo := 1
			while fundo < y and _mundo.blocos[i - fundo * AREA] == Mundo.Bloco.AGUA:
				fundo += 1
			for vizinho: int in [_topo(x - 1, z), _topo(x + 1, z), _topo(x, z - 1), _topo(x, z + 1)]:
				if vizinho > y:
					return BEIRA
			return RASO.lerp(FUNDO, clampf((fundo - 1) / FUNDURA, 0.0, 1.0))
		cor = _do_chao(id, i, x + z * Mundo.TAM.x)
	# a luz vem de cima e da esquerda: quem sobe pra lá fica escuro, quem desce fica claro
	var degrau := 0.0
	for vizinho: int in [_topo(x - 1, z), _topo(x, z - 1)]:
		if vizinho != NADA:
			degrau += clampf(y - vizinho, -3, 3) * 0.5
	var claro := 1.0 + degrau * RELEVO + (y - Mundo.NIVEL_AGUA) * 0.006 - ((x * 7 + z * 13) % 5) * 0.012
	return Color(minf(cor.r * claro, 1.0), minf(cor.g * claro, 1.0), minf(cor.b * claro, 1.0))

func _do_chao(id: int, i: int, coluna: int) -> Color:
	if id > Mundo.Bloco.TERRA:  # minério no alto sai como pedra: o mapa não entrega veio
		return CHAO.get(id, PEDRA)
	if _mundo.diferencas.has(i):
		return TERRA_POSTA
	return GRAMA * VisaoMundo.TINTAS[_mundo.biomas[coluna]] if not _mundo.biomas.is_empty() else GRAMA

# A copa tapa a coluna do tronco e as quatro encostadas.
func _da_copa(x: int, y: int, z: int) -> Color:
	var tipo := _objetos.copa_em(Vector3i(x, y + 1, z))
	if tipo != "":
		return COPAS[tipo].lightened(0.14)
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		tipo = _objetos.copa_em(Vector3i(x + d.x, _topo(x + d.x, z + d.y) + 1, z + d.y))
		if tipo != "":
			return COPAS[tipo]
	return Color(0, 0, 0, 0)

# Em pé no chão, ou na água.
func _construido(x: int, y: int, z: int) -> Color:
	for celula: Vector3i in [Vector3i(x, y + 1, z), Vector3i(x, y, z)]:
		var e := _construcao.em(celula)
		if e is Peca:  # de cima se vê a mais alta
			for cima in range(16, 0, -1):
				var alta := _construcao.em(celula + Vector3i(0, cima, 0))
				if alta is Peca:
					e = alta
					break
		if e != null:
			return Color(Lascas.DE_OBJETO.get(e.tipo, Lascas.MADEIRA)[1]).lightened(0.12)
	return Color(0, 0, 0, 0)
