extends Node3D
class_name Fios
# Desenha os fios esticados. Com energia, um brilho corre por eles.

const RAIO := 0.023
const LADOS := 5

var _fabrica: Fabrica
var _vivos: Dictionary = {}  # [célula, célula] -> MeshInstance3D
var _apagado := ShaderMaterial.new()
var _aceso := ShaderMaterial.new()

func _init(fabrica: Fabrica) -> void:
	_fabrica = fabrica
	for m: ShaderMaterial in [_apagado, _aceso]:
		m.shader = load("res://scripts/sistemas/fio.gdshader")
	_aceso.set_shader_parameter("ligado", 1.0)
	fabrica.rede_mudou.connect(_refazer)

func _refazer() -> void:
	var agora := {}
	for par: Array in _fabrica.energia.fios():
		var a := Jogo.construcao.em(par[0])
		var b := Jogo.construcao.em(par[1])
		if a == null or b == null:
			continue
		var fio: MeshInstance3D = _vivos.get(par)
		if fio == null:
			fio = MeshInstance3D.new()
			fio.mesh = malha(a.ponta(), b.ponta(), RAIO)
			add_child(fio)
		fio.material_override = _aceso if _fabrica.energia.energizado(a) else _apagado
		agora[par] = fio
	for par: Array in _vivos:
		if not agora.has(par):
			_vivos[par].queue_free()
	_vivos = agora

# Tubo de poucas facetas pelo caminho do fio. UV.x = metros andados.
static func malha(a: Vector3, b: Vector3, raio: float) -> ArrayMesh:
	var pontos := Energia.curva(a, b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lado := (b - a).cross(Vector3.UP).normalized()
	if lado == Vector3.ZERO:
		lado = Vector3.RIGHT
	var andou := 0.0
	for i in pontos.size() - 1:
		var cima := lado.cross((pontos[i + 1] - pontos[i]).normalized())
		var passo := pontos[i].distance_to(pontos[i + 1])
		for k in LADOS:
			var fora: Array[Vector3] = []
			for q in 2:
				var g := TAU * (k + q) / LADOS
				fora.append((lado * cos(g) + cima * sin(g)) * raio)
			st.set_normal((fora[0] + fora[1]).normalized())
			for v: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_uv(Vector2(andou + passo * v[0], 0))
				st.add_vertex(pontos[i + v[0]] + fora[v[1]])
		andou += passo
	return st.commit()
