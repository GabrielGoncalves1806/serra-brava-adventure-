extends Node3D
class_name VisaoMundo

const CHUNKS := Mundo.TAM.x / Mundo.CHUNK

var mundo: Mundo
var _chao: Dictionary = {}   # Vector3i do chunk -> MeshInstance3D
var _agua: Dictionary = {}
var _sujos: Dictionary = {}
var _mar := ShaderMaterial.new()

func montar(semente: int = 12345) -> void:
	mundo = Mundo.new()
	mundo.iniciar(Gerador.gerar(semente), Gerador.rio(semente))
	add_child(mundo)
	_mar.shader = load("res://scripts/mundo/agua.gdshader")
	_mapear_correnteza()
	_mapear_agua()
	for x in CHUNKS:
		for z in CHUNKS:
			_refazer(Vector3i(x, 0, z))
	_mar_em_volta()
	Eventos.bloco_mudou.connect(_ao_mudar)
	mundo.recarregado.connect(refazer_tudo)

func refazer_tudo() -> void:
	_mapear_agua()
	for c: Vector3i in _chao:
		_sujos[c] = true

func pendentes() -> Array:
	return _sujos.keys()

func _process(_dt: float) -> void:
	for c: Vector3i in _sujos:
		_refazer(c)
	_sujos.clear()

# Bloco na borda também muda a face do chunk vizinho.
func _ao_mudar(p: Vector3i) -> void:
	if p.y == Mundo.NIVEL_AGUA:
		_mapear_agua()
	for d: Vector3i in [Vector3i.ZERO, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		var v := p + d
		if Mundo.dentro(v):
			_sujos[Vector3i(v.x / Mundo.CHUNK, 0, v.z / Mundo.CHUNK)] = true

func _refazer(c: Vector3i) -> void:
	if not _chao.has(c):
		_chao[c] = MeshInstance3D.new()
		_agua[c] = MeshInstance3D.new()
		_agua[c].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_agua[c].material_override = _mar
		add_child(_chao[c])
		add_child(_agua[c])
	_chao[c].mesh = MalhaChunk.construir(mundo, c)
	_agua[c].mesh = MalhaChunk.construir_agua(mundo, c)

# O shader da água precisa saber onde tem terra, pro raso e pra espuma.
func _mapear_agua() -> void:
	var area := Mundo.TAM.x * Mundo.TAM.z
	var camada := mundo.blocos.slice(Mundo.NIVEL_AGUA * area, (Mundo.NIVEL_AGUA + 1) * area)
	_mar.set_shader_parameter("mapa", ImageTexture.create_from_image(
		Image.create_from_data(Mundo.TAM.x, Mundo.TAM.z, false, Image.FORMAT_R8, camada)))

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

# O mapa acaba em 128 m; daqui pra fora é só água de enfeite.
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
			MalhaChunk.FACES[0], MalhaChunk._cor_bloco(Mundo.Bloco.AGUA, Vector3.UP))
	var mar := MeshInstance3D.new()
	mar.mesh = malha.fechar()
	mar.material_override = _mar
	add_child(mar)
