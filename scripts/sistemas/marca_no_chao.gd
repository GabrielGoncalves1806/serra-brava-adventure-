extends MeshInstance3D
class_name MarcaNoChao
# O desenho no chão de onde o golpe vai cair. Uma face por bloco, na altura de cada um: em morro ele sobe junto.

const ALTO := 0.04
const DESNIVEL := 3

var _tinta := ShaderMaterial.new()

func _init() -> void:
	top_level = true
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tinta.shader = load("res://scripts/sistemas/marca_no_chao.gdshader")
	_tinta.render_priority = 2
	material_override = _tinta

# pe = onde está o chão embaixo dele, se ele não pisa nele
func comecar(dono: Animal, pe := dono.corpo.position) -> void:
	var golpe := dono.ataque.golpe
	var raio: float = golpe["longe"] + golpe["raio"] if golpe.has("raio") else golpe["alcance"]
	_tinta.set_shader_parameter("forma", 0 if golpe.has("raio") else 1 if golpe.has("arco") else 2)
	_tinta.set_shader_parameter("de", pe)
	_tinta.set_shader_parameter("raio", golpe.get("raio", golpe.get("alcance", 0.0)))
	_tinta.set_shader_parameter("longe", golpe.get("longe", 0.0))
	_tinta.set_shader_parameter("miolo", golpe.get("miolo", 0.0))
	_tinta.set_shader_parameter("meio_arco", deg_to_rad(golpe.get("arco", 0.0)) / 2.0)
	_tinta.set_shader_parameter("meia_largura", golpe.get("largura", 0.0) / 2.0)
	if is_inside_tree():
		mesh = _forrar(dono.corpo.mundo, pe, raio)
		dono.corpo.mundo.sombrear(self, dono.corpo.position)

# O círculo anda junto com a mira de quem cai de cima.
func cair_a(longe: float) -> void:
	_tinta.set_shader_parameter("longe", longe)

# A faixa para antes do fim: alguma coisa segura o golpe.
func ate(m: float) -> void:
	_tinta.set_shader_parameter("raio", m)

# E este sai do lugar com quem voa. O forro é o do começo: chame com `longe` até onde a marca pode ir.
func andar(de: Vector3, longe: float) -> void:
	_tinta.set_shader_parameter("de", de)
	cair_a(longe)

# Um círculo solto, sem bicho: a dinamite. Quem enche ele é quem chamou.
func circulo(mundo: Mundo, meio: Vector3, raio: float) -> void:
	_tinta.set_shader_parameter("forma", 0)
	_tinta.set_shader_parameter("de", meio)
	_tinta.set_shader_parameter("raio", raio)
	_tinta.set_shader_parameter("longe", 0.0)
	_tinta.set_shader_parameter("rumo", Vector2(0, 1))
	if is_inside_tree():
		mesh = _forrar(mundo, meio, raio)
		mundo.sombrear(self, meio)

func encher(p: float) -> void:
	visible = true
	_tinta.set_shader_parameter("p", p)
	_tinta.set_shader_parameter("presa", 1.0 if p > 0.75 else 0.0)

func passar(ataque: Ataque) -> void:
	var racha := ataque.fase == Ataque.Fase.DESCANSA and ataque.golpe.has("raio")
	visible = ataque.armado() or racha
	if not visible:
		return
	if racha:
		_tinta.set_shader_parameter("forma", 3)
	_tinta.set_shader_parameter("rumo", Vector2(ataque.rumo.x, ataque.rumo.z))
	_tinta.set_shader_parameter("segura", 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.03) if ataque.segurando() else 0.0)
	_tinta.set_shader_parameter("p", 1.0 if ataque.fase == Ataque.Fase.BATE else ataque.p)
	_tinta.set_shader_parameter("presa", 1.0 if ataque.preso() or ataque.fase == Ataque.Fase.BATE else 0.0)

func _forrar(mundo: Mundo, meio: Vector3, raio: float) -> ArrayMesh:
	var pontos := PackedVector3Array()
	var n := ceili(raio) + 1
	var pe := Vector3i(meio.floor())
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			if Vector2(x, z).length() > raio + 1.0:
				continue
			for y in range(DESNIVEL, -DESNIVEL - 1, -1):
				var c := pe + Vector3i(x, y, z)
				if mundo.solido(c + Vector3i.DOWN) and not mundo.solido(c):
					var v := Vector3(c) + Vector3(0, ALTO, 0)
					if mundo.agua(c) > 0:  # em cima da água rasa, e não no fundo dela
						v.y += mundo.altura_da_agua(c)
					for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
						pontos.append(v + Vector3(d.x, 0, d.y))
					break
	if pontos.is_empty():
		return null
	var partes := []
	partes.resize(Mesh.ARRAY_MAX)
	partes[Mesh.ARRAY_VERTEX] = pontos
	var forro := ArrayMesh.new()
	forro.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	return forro
