extends Node3D
class_name VisaoMundo

const CHUNKS := Mundo.TAM.x / Mundo.CHUNK
const POR_QUADRO := 3
# Quanto cada bioma puxa a cor da grama; 1 = a do campo.
const TINTAS := {
	Terreno.Bioma.MAR: Color(1, 1, 1), Terreno.Bioma.CAMPO: Color(1, 1, 1), Terreno.Bioma.MATA: Color(0.60, 0.72, 0.72),
	Terreno.Bioma.SERRA: Color(1.05, 0.95, 1.35), Terreno.Bioma.PANTANO: Color(0.92, 0.74, 0.62),
}

var mundo: Mundo
var _chao: Dictionary = {}   # Vector3i do chunk -> MeshInstance3D
var _fundo: Dictionary = {}  # as faces em que a luz do dia não chega
var _agua: Dictionary = {}
var _agua_funda: Dictionary = {}  # a de dentro da caverna; quase nenhum pedaço tem
var _sujos: Dictionary = {}      # mexeram neles: refaz já
var _molhados: Dictionary = {}   # só a água deles mudou
var _fila := PertoPrimeiro.new() # ainda não apareceram, ou o save trocou os blocos
var _mar := ShaderMaterial.new()
var _alturas: Image  # y do bloco mais alto de cada coluna: até onde a luz do dia desce
var _luz: ImageTexture
var _alturas_perto: Image  # o menor topo entre a coluna e as oito em volta, pra pintura leve
var _luz_perto: ImageTexture
var _topo := PackedByteArray()  # como a ilha nasceu
var _mexeu_na_luz := false
var _mexeu_na_margem := false

func montar(semente: int = 12345, tudo := true) -> void:
	mundo = Mundo.new()
	mundo.iniciar(Gerador.gerar(semente), Gerador.rio(semente), Terreno.da(semente).bioma)
	add_child(mundo)
	_mar.shader = load("res://scripts/mundo/agua.gdshader")
	_mapear_correnteza()
	_mapear_agua()
	_pintar_grama()
	_medir_alturas(Terreno.da(semente).topo)
	_fila.encher()
	_montar_ate(INF if tudo else PertoPrimeiro.PERTO)
	_mar_em_volta()
	Eventos.bloco_mudou.connect(_ao_mudar)
	mundo.agua_mudou.connect(_ao_molhar)
	mundo.recarregado.connect(refazer_tudo)

func refazer_tudo() -> void:
	_mapear_agua()
	_medir_alturas(_topo)
	_fila.encher()

func material_agua() -> ShaderMaterial:
	return _mar

func terminar() -> void:
	_montar_ate(INF)

func _montar_ate(longe: float) -> void:
	var c := _fila.proximo(longe)
	while c != PertoPrimeiro.NENHUM:
		_refazer(Vector3i(c.x, 0, c.y))
		c = _fila.proximo(longe)

func pendentes() -> Array:
	var todos := _sujos.duplicate()
	for c: Vector2i in _fila.falta:
		todos[Vector3i(c.x, 0, c.y)] = true
	return todos.keys()

func _process(_dt: float) -> void:
	if _mexeu_na_luz:
		_mexeu_na_luz = false
		_luz.update(_alturas)
		_luz_perto.update(_alturas_perto)
	if _mexeu_na_margem:
		_mexeu_na_margem = false
		_mapear_agua()
	for c: Vector3i in _sujos:
		_refazer(c)
		_molhados.erase(c)
	_sujos.clear()
	if not _molhados.is_empty():  # um por quadro: numa enxurrada são vários a cada passo
		var c: Vector3i = _molhados.keys()[0]
		_molhados.erase(c)
		_refazer_agua(c)
	for i in POR_QUADRO:
		var c := _fila.proximo()
		if c == PertoPrimeiro.NENHUM:
			return
		_refazer(Vector3i(c.x, 0, c.y))

# Bloco na borda também muda a face do chunk vizinho.
func _ao_mudar(p: Vector3i) -> void:
	_medir_coluna(p.x, p.z)
	if p.y == Mundo.NIVEL_AGUA:
		_mexeu_na_margem = true
	_ao_molhar(p)  # o canto da água olha também a diagonal
	for d: Vector3i in [Vector3i.ZERO, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		var v := p + d
		if Mundo.dentro(v):
			_sujos[Vector3i(v.x / Mundo.CHUNK, 0, v.z / Mundo.CHUNK)] = true

func _ao_molhar(p: Vector3i) -> void:
	for x in range(maxi(p.x - 1, 0) / Mundo.CHUNK, mini(p.x + 1, Mundo.TAM.x - 1) / Mundo.CHUNK + 1):
		for z in range(maxi(p.z - 1, 0) / Mundo.CHUNK, mini(p.z + 1, Mundo.TAM.z - 1) / Mundo.CHUNK + 1):
			var c := Vector3i(x, 0, z)
			if _chao.has(c):  # quem ainda não apareceu nasce certo
				_molhados[c] = true

func _refazer(c: Vector3i) -> void:
	_fila.falta.erase(Vector2i(c.x, c.z))
	if not _chao.has(c):
		_chao[c] = MeshInstance3D.new()
		_fundo[c] = MeshInstance3D.new()
		_fundo[c].layers = Mundo.SEM_SOL
		_agua[c] = _no_da_agua(1)
		add_child(_chao[c])
		add_child(_fundo[c])
	var funda := Malha.new()
	_chao[c].mesh = MalhaChunk.construir(mundo, c, _alturas_perto.get_data(), funda)
	_fundo[c].mesh = funda.fechar(null, MalhaChunk.material_chao())
	_refazer_agua(c)

func _no_da_agua(camada: int) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.material_override = _mar
	no.layers = camada
	add_child(no)
	return no

func _refazer_agua(c: Vector3i) -> void:
	var funda := Malha.new()
	_agua[c].mesh = MalhaAgua.construir(mundo, c, _alturas_perto.get_data(), funda)
	var la_embaixo := funda.fechar()
	if la_embaixo != null and not _agua_funda.has(c):
		_agua_funda[c] = _no_da_agua(Mundo.SEM_SOL)
	if _agua_funda.has(c):
		_agua_funda[c].mesh = la_embaixo

# O shader da água precisa saber onde tem terra, pro raso e pra espuma.
func _mapear_agua() -> void:
	var area := Mundo.TAM.x * Mundo.TAM.z
	var camada := mundo.blocos.slice(Mundo.NIVEL_AGUA * area, (Mundo.NIVEL_AGUA + 1) * area)
	_mar.set_shader_parameter("mapa", ImageTexture.create_from_image(
		Image.create_from_data(Mundo.TAM.x, Mundo.TAM.z, false, Image.FORMAT_R8, camada)))

func _medir_alturas(topo: PackedByteArray) -> void:
	_topo = topo
	var mapa := topo.duplicate()
	for i in mapa.size():
		if mapa[i] == 0:
			mapa[i] = Mundo.NIVEL_AGUA - 1  # o fundo do mar e do rio
	_alturas = Image.create_from_data(Mundo.TAM.x, Mundo.TAM.z, false, Image.FORMAT_R8, mapa)
	_luz = ImageTexture.create_from_image(_alturas)
	_alturas_perto = Image.create_from_data(Mundo.TAM.x, Mundo.TAM.z, false, Image.FORMAT_R8, _menor_em_volta(mapa))
	_luz_perto = ImageTexture.create_from_image(_alturas_perto)
	for mat: ShaderMaterial in [MalhaChunk.material_chao(), Malha.material(), Malha.material_polido(), _mar]:
		mat.set_shader_parameter("alturas", _luz)
		mat.set_shader_parameter("alturas_perto", _luz_perto)
	var colunas := {}  # onde o jogador já mexeu
	for i: int in mundo.diferencas:
		colunas[i % (Mundo.TAM.x * Mundo.TAM.z)] = true
	for c: int in colunas:
		_medir_coluna(c % Mundo.TAM.x, c / Mundo.TAM.x)

func _medir_coluna(x: int, z: int) -> void:
	_alturas.set_pixel(x, z, Color8(maxi(mundo.altura(x, z) - 1, 0), 0, 0))
	_mexeu_na_luz = true
	for cx in range(maxi(x - 1, 0), mini(x + 2, Mundo.TAM.x)):
		for cz in range(maxi(z - 1, 0), mini(z + 2, Mundo.TAM.z)):
			var menor := 255
			for vx in range(maxi(cx - 1, 0), mini(cx + 2, Mundo.TAM.x)):
				for vz in range(maxi(cz - 1, 0), mini(cz + 2, Mundo.TAM.z)):
					menor = mini(menor, _alturas.get_pixel(vx, vz).r8)
			_alturas_perto.set_pixel(cx, cz, Color8(menor, 0, 0))

# Primeiro numa direção, depois na outra.
static func _menor_em_volta(mapa: PackedByteArray) -> PackedByteArray:
	for passo: int in [1, Mundo.TAM.x]:
		var de := mapa.duplicate()
		for i in range(passo, mapa.size() - passo):
			mapa[i] = mini(de[i], mini(de[i - passo], de[i + passo]))
	return mapa

# A cor da grama de cada bioma, borrada: um vira o outro em uns 6 m.
func _pintar_grama() -> void:
	var mapa := Image.create(Mundo.TAM.x, Mundo.TAM.z, false, Image.FORMAT_RGB8)
	for i in mundo.biomas.size():
		mapa.set_pixel(i % Mundo.TAM.x, i / Mundo.TAM.x, TINTAS[mundo.biomas[i]] * 0.5)  # o shader dobra
	mapa.resize(Mundo.TAM.x / 4, Mundo.TAM.z / 4, Image.INTERPOLATE_BILINEAR)
	var textura := ImageTexture.create_from_image(mapa)
	MalhaChunk.material_chao().set_shader_parameter("tintas", textura)
	Relva.material().set_shader_parameter("tintas", textura)

# Pra onde cada bloco de água corre; 0 = parado. Borrado, pra curva do rio não virar emenda.
func _mapear_correnteza() -> void:
	var mapa := Image.create(Mundo.TAM.x, Mundo.TAM.z, false, Image.FORMAT_RGF)
	mapa.fill(Color(0, 0, 0))
	for c: Vector2i in mundo.rio:
		var soma := Vector2.ZERO
		for x in range(-2, 3):
			for z in range(-2, 3):
				soma += Vector2(mundo.rio.get(c + Vector2i(x, z), Vector2i.ZERO))
		var d := soma.normalized() if mundo.rio[c] != Vector2i.ZERO else Vector2.ZERO
		mapa.set_pixelv(c, Color(d.x, d.y, 0))
	_mar.set_shader_parameter("correnteza", ImageTexture.create_from_image(mapa))

# O mapa acaba na beirada; daqui pra fora é só água de enfeite.
func _mar_em_volta() -> void:
	var lado := float(Mundo.TAM.x)
	var longe := 300.0
	var y := Mundo.NIVEL_AGUA + MalhaChunk.ALTURA_AGUA
	var malha := Malha.new()
	for r: Rect2 in [
		Rect2(-longe, -longe, lado + 2 * longe, longe), Rect2(-longe, lado, lado + 2 * longe, longe),
		Rect2(-longe, 0, longe, lado), Rect2(lado, 0, longe, lado),
	]:
		malha.face(Vector3(r.position.x, y - 1, r.position.y), Vector3(r.size.x, 1, r.size.y),
			MalhaChunk.FACES[0], MalhaAgua.PARADA)
	var mar := MeshInstance3D.new()
	mar.mesh = malha.fechar()
	mar.material_override = _mar
	add_child(mar)
