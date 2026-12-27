extends Node3D
class_name MarLiso
# O mar em que ninguém mexeu, em volta de quem joga: uma placa por pedaço, todas num desenho só, e um aro enorme até o horizonte.
# No pedaço de mar que já é de uma ilha a placa fica até a água dele aparecer: senão, quando a ilha chega, o mar em volta dela some por meio segundo.

const RAIO := 13       # pedaços pra cada lado de quem joga
const LONGE := 400.0   # m: até onde a câmera enxerga

var _mundo: Mundo
var _placas := MultiMeshInstance3D.new()
var _aro := MeshInstance3D.new()
var _aqui := PertoPrimeiro.NENHUM
var _com_agua: Dictionary        # Vector3i do pedaço que já está na cena com a água dele: o _chao da VisaoMundo
var _esperando: Dictionary = {}  # Vector2i -> que placa é a dele

func montar(mundo: Mundo, material: Material, com_agua: Dictionary) -> void:
	_mundo = mundo
	_com_agua = com_agua
	_placas.multimesh = MultiMesh.new()
	_placas.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_placas.multimesh.mesh = _placa([Rect2(0, 0, Mundo.CHUNK, Mundo.CHUNK)])
	var dentro := float(RAIO * Mundo.CHUNK)
	var lado := 2.0 * dentro + Mundo.CHUNK
	_aro.mesh = _placa([Rect2(-LONGE, -LONGE, LONGE * 2 + Mundo.CHUNK, LONGE - dentro), Rect2(-LONGE, lado - dentro, LONGE * 2 + Mundo.CHUNK, LONGE - dentro),
		Rect2(-LONGE, -dentro, LONGE - dentro, lado), Rect2(lado - dentro, -dentro, LONGE - dentro, lado)])
	for no: GeometryInstance3D in [_placas, _aro]:
		no.material_override = material
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(no)

static func _placa(onde: Array) -> ArrayMesh:
	var malha := Malha.new()
	for r: Rect2 in onde:
		malha.face(Vector3(r.position.x, Mundo.NIVEL_AGUA + MalhaChunk.ALTURA_AGUA - 1, r.position.y), Vector3(r.size.x, 1, r.size.y), MalhaChunk.FACES[0], MalhaAgua.PARADA)
	return malha.fechar()

# Mudou o que é mar liso perto dele: refaz mesmo sem ele ter andado.
func mudou() -> void:
	_aqui = PertoPrimeiro.NENHUM

# A água deste pedaço entrou na cena: a placa dele sai.
func coberto(c: Vector2i) -> void:
	if _esperando.has(c):
		_placas.multimesh.set_instance_transform(_esperando[c], Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		_esperando.erase(c)

func seguir(c: Vector2i) -> void:
	if c == _aqui:
		return
	_aqui = c
	_aro.position = Vector3(c.x, 0, c.y) * Mundo.CHUNK
	var onde := PackedFloat32Array()
	_esperando.clear()
	for x in range(c.x - RAIO, c.x + RAIO + 1):
		for z in range(c.y - RAIO, c.y + RAIO + 1):
			var q := Vector2i(x, z)
			var dela := _mundo.tem_blocos(q)
			if dela and not _com_agua.has(Vector3i(x, 0, z)) and _mundo.so_mar(q):
				_esperando[q] = onde.size() / 12
				dela = false
			if not dela:
				onde.append_array([1.0, 0.0, 0.0, x * Mundo.CHUNK, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, z * Mundo.CHUNK])
	_placas.multimesh.instance_count = onde.size() / 12
	if not onde.is_empty():
		_placas.multimesh.buffer = onde
