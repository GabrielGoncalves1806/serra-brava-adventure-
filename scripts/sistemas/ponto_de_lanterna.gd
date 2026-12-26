extends PontoFraco
class_name PontoDeLanterna
# O ponto fraco que é uma lanterna: duas folhas de ferro que se escancaram, e o fogo lá dentro. A regra é a do PontoFraco; aqui só muda o desenho.

var _folhas: Array[Node3D] = []
var _brasa := MeshInstance3D.new()

func montar(pai: Node3D, pivo: Vector3) -> void:
	super(pai, pivo)
	for velho in _palpebras:
		velho.visible = false
	for no in get_children():
		if no is MeshInstance3D and no != _clarao:
			no.visible = false
	var r: float = dados()["raio"]
	var acesa := Molde.new()
	for giro: float in [0.0, PI / 4.0]:
		acesa.caixa(Vector3(0, 0, -r * 0.2), Vector3(r * 1.5, r * 1.5, r * 0.3), Color("#c8541c"), Basis(Vector3.BACK, giro))
		acesa.caixa(Vector3(0, 0, -r * 0.1), Vector3(r * 0.85, r * 0.85, r * 0.3), Color("#ffb84d"), Basis(Vector3.BACK, giro))
	_brasa.mesh = acesa.malha()
	_brasa.mesh.surface_set_material(0, Malha.material_aceso())
	_brasa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_brasa)
	for lado: float in [-1.0, 1.0]:
		var dobra := Node3D.new()
		dobra.position = Vector3(lado * r * 1.02, 0, r * 0.12)
		var folha := MeshInstance3D.new()
		folha.mesh = _folha(r, lado)
		dobra.add_child(folha)
		add_child(dobra)
		_folhas.append(dobra)
	_vestir()

# Meia porta de oito lados, contada da dobradiça, com três frestas por onde se vê a brasa.
static func _folha(r: float, lado: float) -> ArrayMesh:
	var m := Molde.new()
	for k in 5:
		var y := (k - 2) * r * 0.4
		var largo := r * (1.0 if absf(y) < r * 0.5 else 0.72)
		m.caixa(Vector3(-lado * (r - largo / 2.0), y, 0), Vector3(largo, r * 0.31, r * 0.14), Color("#6b747d" if k % 2 == 0 else "#5a626b"))
	m.caixa(Vector3(-lado * r * 0.1, 0, r * 0.05), Vector3(r * 0.2, r * 1.5, r * 0.16), Color("#4b525a"))
	m.caixa(Vector3(-lado * r * 0.86, 0, r * 0.1), Vector3(r * 0.14, r * 0.5, r * 0.16), Color("#d9a53a"))
	return m.malha()

func _vestir() -> void:
	super()
	if _folhas.is_empty():
		return
	var fresta := 0.12 if _pisca > 0 else 0.0
	for k in 2:
		_folhas[k].rotation.y = (-1.0 if k == 0 else 1.0) * maxf(_p, fresta) * 2.1
	_globo.visible = false
