extends RefCounted
class_name MapaDaLuz
# O que os shaders precisam saber de cada coluna em volta de quem joga: até onde a luz do dia desce, que bloco tem na altura da água, a cor da grama e a correnteza.
# São texturas de LADO x LADO que dão a volta: a coluna x fica no pixel x % LADO. Assim o mundo cresce e elas não. Quem não está montado é mar liso.

const LADO := 512       # colunas; o mesmo número está nos shaders. Tem que passar do dobro do que se monta
const EM_PEDACOS := LADO / Mundo.CHUNK
const LISO := 255       # no lugar do bloco: mar que ninguém montou, desenhado numa placa só
const FUNDO := Mundo.NIVEL_AGUA - 1  # o do mar
const JANELA := Mundo.CHUNK + 2
const POR_TINTA := 4    # colunas em cada pixel da cor da grama
const TINTA_DO_MAR := Color(0.5, 0.5, 0.5)  # o shader dobra

var alturas := Image.create(LADO, LADO, false, Image.FORMAT_R8)  # y do bloco mais alto de cada coluna
var _perto := Image.create(LADO, LADO, false, Image.FORMAT_R8)   # o menor entre a coluna e as oito em volta, pra pintura leve
var _agua := Image.create(LADO, LADO, false, Image.FORMAT_R8)
var _tintas := Image.create(LADO / POR_TINTA, LADO / POR_TINTA, false, Image.FORMAT_RGB8)
var _corre := Image.create(LADO, LADO, false, Image.FORMAT_RGH)
var _texturas: Dictionary = {}  # Image -> ImageTexture
var _mudou: Dictionary = {}     # Image -> true
var _no_lugar: Dictionary = {}  # canto da textura -> os pedaços montados que caem nele. Quem está escrito lá é o último
var _mundo: Mundo

func montar(mundo: Mundo, agua: ShaderMaterial) -> void:
	_mundo = mundo
	alturas.fill(Color8(FUNDO, 0, 0))
	_perto.fill(Color8(FUNDO, 0, 0))
	_agua.fill(Color8(LISO, 0, 0))
	_tintas.fill(TINTA_DO_MAR)
	_corre.fill(Color(0, 0, 0))
	for i: Image in [alturas, _perto, _agua, _tintas, _corre]:
		_texturas[i] = ImageTexture.create_from_image(i)
	for m: ShaderMaterial in MalhaChunk.tintas_do_chao() + [Malha.material(), Malha.material_polido(), Malha.material_que_some(), Malha.material_vivo(), Malha.material_furado(), Malha.material_sem_copa(), agua]:
		m.set_shader_parameter("alturas", _texturas[alturas])
		m.set_shader_parameter("alturas_perto", _texturas[_perto])
	for m: ShaderMaterial in MalhaChunk.tintas_do_chao() + [Bloquinho.material(), Relva.material(), agua]:
		m.set_shader_parameter("tintas", _texturas[_tintas])
	agua.set_shader_parameter("mapa", _texturas[_agua])
	agua.set_shader_parameter("correnteza", _texturas[_corre])

# Uma vez por quadro: manda pra placa de vídeo só o que mudou.
func mostrar() -> void:
	for i: Image in _mudou:
		_texturas[i].update(i)
	_mudou.clear()

static func _canto(c: Vector2i) -> Vector2i:
	return Vector2i(posmod(c.x, EM_PEDACOS), posmod(c.y, EM_PEDACOS)) * Mundo.CHUNK

func _colar(em: Image, lado: int, dados: PackedByteArray, onde: Vector2i) -> void:
	em.blit_rect(Image.create_from_data(lado, lado, false, em.get_format(), dados), Rect2i(0, 0, lado, lado), onde)
	_mudou[em] = true

# Anota o pedaço e devolve os tetos dele: o topo mais baixo em volta de cada coluna da janela da MalhaChunk.
func por(c: Vector2i) -> PackedByteArray:
	var n := Mundo.CHUNK
	var onde := _canto(c)
	var tetos := tetos_de(c)
	var ali: Array = _no_lugar.get_or_add(onde, [])
	var chegou := not _manda(c)
	if chegou:
		if not ali.is_empty():  # de quem pulou longe, e ainda não soltou o de lá
			_corre.fill_rect(Rect2i(onde, Vector2i.ONE * Mundo.CHUNK), Color(0, 0, 0))
			_mudou[_corre] = true
		ali.erase(c)
		ali.append(c)
	var altos := PackedByteArray()
	var baixos := PackedByteArray()
	var na_agua := PackedByteArray()
	for z in n:
		for x in n:
			altos.append(_mundo.topo_da_luz(c.x * n + x, c.y * n + z))
		baixos.append_array(tetos.slice(1 + (z + 1) * JANELA, 1 + n + (z + 1) * JANELA))
		na_agua.append_array(_mundo.linha(c.x * n, Mundo.NIVEL_AGUA, c.y * n + z, n))
	_colar(alturas, n, altos, onde)
	_colar(_perto, n, baixos, onde)
	_colar(_agua, n, na_agua, onde)
	if chegou:
		_pintar_grama(c, onde)
		_por_correnteza(c, onde)
	return tetos

# É deste pedaço o que está escrito no lugar dele? O outro que cai ali fica a 512 colunas.
func _manda(c: Vector2i) -> bool:
	var ali: Array = _no_lugar.get(_canto(c), [])
	return not ali.is_empty() and ali[-1] == c

func tirar(c: Vector2i) -> void:
	var mandava := _manda(c)
	var ali: Array = _no_lugar.get(_canto(c), [])
	ali.erase(c)
	if not mandava:  # o lugar já é de outro
		return
	var onde := Rect2i(_canto(c), Vector2i.ONE * Mundo.CHUNK)
	alturas.fill_rect(onde, Color8(FUNDO, 0, 0))
	_perto.fill_rect(onde, Color8(FUNDO, 0, 0))
	_agua.fill_rect(onde, Color8(LISO, 0, 0))
	_tintas.fill_rect(Rect2i(onde.position / POR_TINTA, onde.size / POR_TINTA), TINTA_DO_MAR)
	_corre.fill_rect(onde, Color(0, 0, 0))
	for i: Image in [alturas, _perto, _agua, _tintas, _corre]:
		_mudou[i] = true
	if not ali.is_empty():  # foi e voltou antes de soltar: volta a valer o que continua montado
		por(ali.pop_back())

func tetos_de(c: Vector2i) -> PackedByteArray:
	var largo := JANELA + 2
	var altos := PackedByteArray()
	for z in range(c.y * Mundo.CHUNK - 2, c.y * Mundo.CHUNK - 2 + largo):
		for x in range(c.x * Mundo.CHUNK - 2, c.x * Mundo.CHUNK - 2 + largo):
			altos.append(_mundo.topo_da_luz(x, z))
	var deitado := PackedByteArray()  # primeiro numa direção, depois na outra
	for z in largo:
		for i in range(z * largo + 1, z * largo + 1 + JANELA):
			deitado.append(mini(altos[i], mini(altos[i - 1], altos[i + 1])))
	var tetos := PackedByteArray()
	for i in range(JANELA, JANELA + JANELA * JANELA):
		tetos.append(mini(deitado[i], mini(deitado[i - JANELA], deitado[i + JANELA])))
	return tetos

# Cavaram ou taparam nesta coluna.
func mexeu(p: Vector3i) -> void:
	for x in range(p.x - 1, p.x + 2):
		for z in range(p.z - 1, p.z + 2):
			if not _manda(Mundo.pedaco(x, z)):
				continue
			var menor := 255
			for vx in range(x - 1, x + 2):
				for vz in range(z - 1, z + 2):
					menor = mini(menor, _mundo.topo_da_luz(vx, vz))
			_perto.set_pixel(posmod(x, LADO), posmod(z, LADO), Color8(menor, 0, 0))
			_mudou[_perto] = true
	if not _manda(Mundo.pedaco(p.x, p.z)):
		return
	alturas.set_pixel(posmod(p.x, LADO), posmod(p.z, LADO), Color8(_mundo.topo_da_luz(p.x, p.z), 0, 0))
	_mudou[alturas] = true
	if p.y == Mundo.NIVEL_AGUA:
		_agua.set_pixel(posmod(p.x, LADO), posmod(p.z, LADO), Color8(_mundo.bloco(p), 0, 0))
		_mudou[_agua] = true

# Borrada: um bioma vira o outro em uns 6 m.
func _pintar_grama(c: Vector2i, onde: Vector2i) -> void:
	var largo := Mundo.CHUNK + 2 * POR_TINTA  # com sobra, pra emendar com o pedaço do lado
	var mapa := Image.create(largo, largo, false, Image.FORMAT_RGB8)
	for x in largo:
		for z in largo:
			mapa.set_pixel(x, z, VisaoMundo.TINTAS[_mundo.bioma(Vector3(c.x * Mundo.CHUNK + x - POR_TINTA, 0, c.y * Mundo.CHUNK + z - POR_TINTA))] * 0.5)
	mapa.resize(largo / POR_TINTA, largo / POR_TINTA, Image.INTERPOLATE_BILINEAR)
	_tintas.blit_rect(mapa, Rect2i(Vector2i.ONE, Vector2i.ONE * (Mundo.CHUNK / POR_TINTA)), onde / POR_TINTA)
	_mudou[_tintas] = true

# Pra onde cada bloco de água corre; 0 = parado. Borrado, pra curva do rio não virar emenda.
func _por_correnteza(c: Vector2i, onde: Vector2i) -> void:
	for x in Mundo.CHUNK:
		for z in Mundo.CHUNK:
			var aqui := c * Mundo.CHUNK + Vector2i(x, z)
			if not _mundo.rio.has(aqui):
				continue
			var soma := Vector2.ZERO
			for dx in range(-2, 3):
				for dz in range(-2, 3):
					soma += Vector2(_mundo.rio.get(aqui + Vector2i(dx, dz), Vector2i.ZERO))
			var d := soma.normalized() if _mundo.rio[aqui] != Vector2i.ZERO else Vector2.ZERO
			_corre.set_pixelv(onde + Vector2i(x, z), Color(d.x, d.y, 0))
			_mudou[_corre] = true
