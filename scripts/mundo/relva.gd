extends Node3D
class_name Relva
# Capim e flores em cima do chão de grama. Só enfeite: não ocupa célula, não colide e sai sempre igual no mesmo mundo.

const LADO := Mundo.CHUNK
const CAMADA := Mundo.TAM.x * Mundo.TAM.z
const POR_BLOCO := 3      # tufos num bloco de mato fechado
const FLORES := [["petala", "#f4f1e6"], ["petala", "#f3c53f"], ["petala", "#b48ae0"]]  # uma cor por canteiro natural
const LONGE := 90.0       # o shader já encolheu tudo antes disto

var _mundo: Mundo
var _semente := 0
var _malhas: Array[ArrayMesh] = [Modelos.malha("capim")]
var _tufos: Dictionary = {}  # Vector2i do chunk -> um MultiMeshInstance3D por malha
var _sujos: Dictionary = {}
var _vento := ShaderMaterial.new()

func montar(mundo: Mundo, semente: int) -> void:
	_mundo = mundo
	_semente = semente
	_vento.shader = load("res://scripts/mundo/relva.gdshader")
	for f: Array in FLORES:
		_malhas.append(Modelos.tingida("flor", {f[0]: f[1]}))
	_refazer_tudo()
	Eventos.bloco_mudou.connect(_sujar)
	Eventos.construido.connect(func(_id: StringName, p: Vector3i) -> void:
		_sujar(p)
		_sujar((p + Vector3i(2, 0, 2)).min(Mundo.TAM - Vector3i.ONE)))  # a maior ocupa 3
	mundo.recarregado.connect(func() -> void:
		for c: Vector2i in _tufos:
			_sujos[c] = true)

func _sujar(p: Vector3i) -> void:
	_sujos[Vector2i(p.x / LADO, p.z / LADO)] = true

func _process(_dt: float) -> void:
	for c: Vector2i in _sujos:
		_refazer(c)
	_sujos.clear()

func _refazer_tudo() -> void:
	for x in Mundo.TAM.x / LADO:
		for z in Mundo.TAM.z / LADO:
			_refazer(Vector2i(x, z))

func _refazer(c: Vector2i) -> void:
	var lugares: Array[Array] = []
	for m in _malhas:
		lugares.append([])
	for x in range(c.x * LADO, (c.x + 1) * LADO):
		for z in range(c.y * LADO, (c.y + 1) * LADO):
			var y := _chao(x, z)
			if y >= 0:
				_plantar(x, y, z, lugares)
	if not _tufos.has(c):
		_tufos[c] = _malhas.map(_novo_grupo)
	for i in _malhas.size():
		var mm: MultiMesh = _tufos[c][i].multimesh
		mm.instance_count = lugares[i].size()
		for k in lugares[i].size():
			mm.set_instance_transform(k, lugares[i][k])

func _novo_grupo(malha: ArrayMesh) -> MultiMeshInstance3D:
	var g := MultiMeshInstance3D.new()
	g.multimesh = MultiMesh.new()
	g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	g.multimesh.mesh = malha
	g.material_override = _vento
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_range_end = LONGE
	add_child(g)
	return g

# Altura da grama livre nesta coluna, ou -1.
func _chao(x: int, z: int) -> int:
	var i := x + z * Mundo.TAM.x + (Mundo.TAM.y - 1) * CAMADA
	while i >= 0 and _mundo.blocos[i] == Mundo.Bloco.AR:
		i -= CAMADA
	if i < 0 or not _mundo.blocos[i] in [Mundo.Bloco.GRAMA, Mundo.Bloco.TERRA]:
		return -1
	var y := i / CAMADA + 1
	return -1 if _mundo.ocupados.has(Vector3i(x, y, z)) else y

# A sorte sai da coluna: mexer num bloco não embaralha o mato do lado.
func _plantar(x: int, y: int, z: int, lugares: Array[Array]) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(Vector3i(x, _semente, z))
	var mato := smoothstep(0.35, 0.75, Gerador._noise(_semente + 7, x / 9.0, z / 9.0))
	for k in POR_BLOCO:
		if sorte.randf() < lerpf(0.06, 0.62, mato):
			lugares[0].append(_lugar(x, y, z, sorte))
	var florido := smoothstep(0.62, 0.85, Gerador._noise(_semente + 19, x / 7.0, z / 7.0))
	if sorte.randf() < 0.008 + 0.38 * florido:
		var cor := int(Gerador._noise(_semente + 31, x / 16.0, z / 16.0) * 2.99)
		lugares[1 + cor].append(_lugar(x, y, z, sorte))

func _lugar(x: int, y: int, z: int, sorte: RandomNumberGenerator) -> Transform3D:
	var tamanho := sorte.randf_range(0.75, 1.3)
	return Transform3D(Basis(Vector3.UP, sorte.randf() * TAU).scaled(Vector3.ONE * tamanho),
		Vector3(x + sorte.randf_range(0.2, 0.8), y, z + sorte.randf_range(0.2, 0.8)))
