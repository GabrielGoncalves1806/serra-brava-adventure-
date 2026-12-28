extends RefCounted
class_name Malha
# Junta faces de caixas numa malha só, com cor por vértice. Serve pro chão e pros modelos.

const CONTAGEM := 1 << 16  # mais que os pontos de qualquer pedaço

static var _contagem := PackedInt32Array(range(CONTAGEM))  # 0, 1, 2...: o índice de um desenho solto é só um pedaço daqui
static var _material: ShaderMaterial
static var _polido: ShaderMaterial
static var _que_some: ShaderMaterial
static var _furado: ShaderMaterial
static var _sem_copa: ShaderMaterial
static var _aceso: StandardMaterial3D
static var _vivo: ShaderMaterial

var raro := true   # o pedaço de chão que precisa da tinta completa: ver MalhaChunk.tem_raro
var _vertices := PackedVector3Array()
var _normais := PackedVector3Array()
var _cores := PackedColorArray()
var _indices := PackedInt32Array()

static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://scripts/mundo/modelo.gdshader")
	return _material

# O mesmo material, com brilho em tudo: o cristal do golem, a água da calha, o bicho dourado. No modelo que mistura os dois, ver num_so.
static func material_polido() -> ShaderMaterial:
	if _polido == null:
		_polido = material().duplicate()
		_polido.set_shader_parameter("aspereza", 0.35)
	return _polido

# Raiz de parede, moldura e cabo de teia: o mesmo material, mas em 3ª pessoa o que fica entre a lente e quem joga não se desenha. O bloco já faz isso sozinho: a face de trás dele não aparece.
# O CameraRig diz a que distância da lente ela está. Só serve pra malha de Molde.malha_que_some, que leva o meio de cada triângulo.
static func material_que_some() -> ShaderMaterial:
	if _que_some == null:
		_que_some = material().duplicate()
	return _que_some

# Árvore na frente de quem joga: o mesmo desenho, com um furo em volta dele.
static func material_furado() -> ShaderMaterial:
	if _furado == null:
		_furado = ShaderMaterial.new()
		_furado.shader = load("res://scripts/mundo/modelo_furado.gdshader")
	return _furado

# E o da árvore em que a câmera entrou: o mesmo, sem a copa.
static func material_sem_copa() -> ShaderMaterial:
	if _sem_copa == null:
		_sem_copa = material_furado().duplicate()
		_sem_copa.set_shader_parameter("sem_copa", true)
	return _sem_copa

# Bicho de pele inteira (Esqueleto): o que acende nele é o mesmo desenho.
static func material_vivo() -> ShaderMaterial:
	if _vivo == null:
		_vivo = ShaderMaterial.new()
		_vivo.shader = load("res://scripts/mundo/modelo_vivo.gdshader")
	return _vivo

# Brasa: não depende de luz e passa do branco, pra pegar o brilho (glow) do ambiente.
static func material_aceso() -> StandardMaterial3D:
	if _aceso == null:
		_aceso = StandardMaterial3D.new()
		_aceso.vertex_color_use_as_albedo = true
		_aceso.vertex_color_is_srgb = true
		_aceso.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_aceso.albedo_color = Color(2.0, 2.0, 2.0)
	return _aceso

func triangulo(a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for v: Vector3 in [a, b, c]:
		_indices.push_back(_vertices.size())
		_vertices.push_back(v)
		_normais.push_back(normal)
		_cores.push_back(cor)

func face(canto: Vector3, tamanho: Vector3, f: Dictionary, cor: Color, giro := Basis.IDENTITY, centro := Vector3.ZERO) -> void:
	var base := _vertices.size()
	for v: Vector3 in f["verts"]:
		_vertices.push_back(giro * (canto + v * tamanho) + centro)
		_normais.push_back(giro * (f["normal"] as Vector3))
		_cores.push_back(cor)
	for i: int in [0, 1, 2, 0, 2, 3]:
		_indices.push_back(base + i)

# Quatro pontos em volta, na ordem de quem olha de frente, com uma cor em cada.
func quadro(pontos: Array, normal: Vector3, cores: Array) -> void:
	var base := _vertices.size()
	for k in 4:
		_vertices.push_back(pontos[k])
		_normais.push_back(normal)
		_cores.push_back(cores[k])
	for i: int in [0, 1, 2, 0, 2, 3]:
		_indices.push_back(base + i)

# Um desenho pronto, no lugar e no giro dados.
func somar(molde: Molde, onde: Transform3D) -> void:
	var base := _vertices.size()
	_vertices.append_array(onde * molde.pontos)
	_normais.append_array(molde.normais if onde.basis == Basis.IDENTITY else Transform3D(onde.basis, Vector3.ZERO) * molde.normais)
	_cores.append_array(molde.cores)
	var ate := _vertices.size()
	_indices.append_array(_contagem.slice(base, ate) if ate <= CONTAGEM else PackedInt32Array(range(base, ate)))

func pontos() -> PackedVector3Array:
	return _vertices

# Fosco e polido num desenho só: o brilho vai marcado na transparência da cor, que o modelo.gdshader lê. O que acende sozinho é outro material, e fica à parte.
static func num_so(fosca: Malha, polida: Malha, acesa: Malha) -> ArrayMesh:
	var base := fosca._vertices.size()
	fosca._vertices.append_array(polida._vertices)
	fosca._normais.append_array(polida._normais)
	for cor in polida._cores:
		fosca._cores.push_back(Color(cor, 0.0))
	for i in polida._indices:
		fosca._indices.push_back(base + i)
	return acesa.fechar(fosca.fechar(), material_aceso())

static func brilha(cor: Color) -> bool:
	return cor.a < 0.002  # zero de verdade: o desenho feito pro chão traz ali o número da camada, de 1 em diante, e também passa por este material

# Com `junto`, entra como mais uma superfície da malha que já existe.
func fechar(junto: ArrayMesh = null, mat: Material = material()) -> ArrayMesh:
	if _vertices.is_empty():
		return junto
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normais
	arrays[Mesh.ARRAY_COLOR] = _cores
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := junto if junto != null else ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	return mesh

# Cada parte: [largura, altura, fundo, x, y, z, cor, giro_y opcional], x/y/z no centro da caixa.
static func voxels(partes: Array) -> ArrayMesh:
	var malha := Malha.new()
	for p: Array in partes:
		var tam := Vector3(p[0], p[1], p[2])
		var giro := Basis(Vector3.UP, p[7] if p.size() > 7 else 0.0)
		for f: Dictionary in MalhaChunk.FACES:
			malha.face(-tam / 2.0, tam, f, Color(p[6] as String), giro, Vector3(p[3], p[4], p[5]))
	return malha.fechar()
