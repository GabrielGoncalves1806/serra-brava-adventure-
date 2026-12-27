extends RefCounted
class_name Molde
# Um desenho feito de caixas, guardado solto: junta-se com outros numa malha só sem refazer conta nenhuma.

const PEDACO := 1.1  # face comprida se parte: no celular a luz da tocha é contada no vértice

static var _prontos: Dictionary = {}
static var _trava := Mutex.new()

var pontos := PackedVector3Array()
var normais := PackedVector3Array()
var cores := PackedColorArray()

# Faz uma vez só cada desenho. O pedaço do chão se monta em outra linha: um de cada vez aqui dentro.
static func pronto(chave: Array, fazer: Callable) -> Molde:
	_trava.lock()
	if not _prontos.has(chave):
		_prontos[chave] = fazer.call()
	var m: Molde = _prontos[chave]
	_trava.unlock()
	return m

# Quatro cantos em volta, na ordem de quem olha de frente.
func quadro(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color) -> void:
	triangulo(a, b, c, cor)
	triangulo(a, c, d, cor)

func triangulo(a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for v: Vector3 in [a, b, c]:
		pontos.push_back(v)
		normais.push_back(normal)
		cores.push_back(cor)

# Caixa pelo centro, partida no comprimento.
func caixa(centro: Vector3, tamanho: Vector3, cor: Color, giro := Basis.IDENTITY) -> void:
	var eixo := tamanho.max_axis_index()
	var n := ceili(tamanho[eixo] / PEDACO)
	var passo := tamanho
	passo[eixo] /= n
	for k in n:
		var meio := Vector3.ZERO
		meio[eixo] = (k + 0.5) * passo[eixo] - tamanho[eixo] / 2.0
		for f: Dictionary in MalhaChunk.FACES:
			var de_ponta: float = (f["normal"] as Vector3)[eixo]
			if de_ponta > 0 and k < n - 1 or de_ponta < 0 and k > 0:
				continue
			var v: Array = f["verts"].map(func(q: Vector3) -> Vector3: return centro + giro * (meio + (q - Vector3.ONE * 0.5) * passo))
			quadro(v[0], v[1], v[2], v[3], cor)

# Viga de um ponto a outro. `alto` é a medida em pé dela.
func viga(de: Vector3, ate: Vector3, larga: float, alto: float, cor: Color) -> void:
	var ao_longo := (ate - de).normalized()
	var lado := Vector3.UP.cross(ao_longo)
	lado = Vector3.RIGHT if lado.length() < 0.01 else lado.normalized()
	caixa((de + ate) / 2.0, Vector3(larga, alto, de.distance_to(ate)), cor, Basis(lado, ao_longo.cross(lado), ao_longo))

func somar(outro: Molde, onde := Transform3D()) -> void:
	pontos.append_array(onde * outro.pontos)
	normais.append_array(Transform3D(onde.basis, Vector3.ZERO) * outro.normais)
	cores.append_array(outro.cores)

func malha() -> ArrayMesh:
	var m := ArrayMesh.new()
	if pontos.is_empty():
		return m
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pontos
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, Malha.material())
	return m

# A mesma, com o meio de cada triângulo no uv: ver Malha.material_que_some.
func malha_que_some() -> ArrayMesh:
	if pontos.is_empty():
		return ArrayMesh.new()
	var arrays := malha().surface_get_arrays(0)
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for k in range(0, pontos.size(), 3):
		var meio := (pontos[k] + pontos[k + 1] + pontos[k + 2]) / 3.0
		for q in 3:
			uv.push_back(Vector2(meio.x, meio.y))
			uv2.push_back(Vector2(meio.z, 0.0))
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, Malha.material_que_some())
	return m
