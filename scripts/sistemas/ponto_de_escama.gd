extends PontoFraco
class_name PontoDeEscama
# O ponto fraco do dragão: a escama grande do peito. Fechada, é uma placa rachada ao meio; aberta, as duas metades se soltam pros lados, e aparece a brasa de dentro dele.
# Quem abre é o teto que cai (`Dragao.soterrar`), e não o fim do golpe. A regra é a do PontoFraco; aqui só muda o desenho.

var _metades: Array[Node3D] = []
var _brasa := MeshInstance3D.new()
var _luz_de_dentro := StandardMaterial3D.new()  # a brasa da garganta, vista pela placa

func montar(pai: Node3D, pivo: Vector3) -> void:
	super(pai, pivo)
	for no in get_children():
		if no is MeshInstance3D and no != _clarao:
			no.visible = false
	var r: float = dados()["raio"]
	rotation.x = 0.62  # a frente do peito olha um pouco pra baixo
	var dentro := Molde.new()
	dentro.caixa(Vector3(0, 0, -r * 0.2), Vector3(r * 1.5, r * 1.9, r * 0.3), Color("#5a1d14"))
	for giro: float in [0.0, PI / 4.0]:
		dentro.caixa(Vector3(0, 0, -r * 0.1), Vector3(r * 1.05, r * 1.05, r * 0.36), Color("#ff7a1e"), Basis(Vector3.BACK, giro))
		dentro.caixa(Vector3(0, 0, r * 0.02), Vector3(r * 0.58, r * 0.58, r * 0.34), Color("#ffe08a"), Basis(Vector3.BACK, giro + 0.3))
	_brasa.mesh = dentro.malha()
	_brasa.mesh.surface_set_material(0, Malha.material_aceso())
	_brasa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_brasa)
	_luz_de_dentro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_luz_de_dentro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for lado: float in [-1.0, 1.0]:
		var dobra := Node3D.new()
		dobra.position = Vector3(lado * r * 1.05, 0, r * 0.08)
		var metade := MeshInstance3D.new()
		metade.mesh = _metade(r, lado)
		dobra.add_child(metade)
		add_child(dobra)
		_metades.append(dobra)
	_vestir()

# Meia escama em gota, contada da beirada de fora: curva como o peito, com a rachadura torta no meio. Acende um pouco sozinha, senão vira um buraco quando a garganta acende.
static func _metade(r: float, lado: float) -> ArrayMesh:
	var m := Malha.new()
	var x := func(quanto: float) -> float: return -lado * r * (1.05 - quanto)
	var racha := [Vector2(0.05, 1.0), Vector2(-0.07, 0.6), Vector2(0.08, 0.15), Vector2(-0.07, -0.35), Vector2(0.05, -0.85), Vector2(0.0, -1.4)]
	var beira := [Vector2(0.5, 1.0), Vector2(0.9, 0.62), Vector2(1.0, 0.1), Vector2(0.86, -0.45), Vector2(0.5, -0.95), Vector2(0.0, -1.4)]
	for k in 5:
		var fundo := func(p: Vector2) -> float: return r * (0.2 - 0.34 * p.x * p.x)
		var a := Vector3(x.call(racha[k].x * lado + 0.03), racha[k].y * r, fundo.call(racha[k]))
		var b := Vector3(x.call(racha[k + 1].x * lado + 0.03), racha[k + 1].y * r, fundo.call(racha[k + 1]))
		var c := Vector3(x.call(beira[k].x), beira[k].y * r, fundo.call(beira[k]))
		var d := Vector3(x.call(beira[k + 1].x), beira[k + 1].y * r, fundo.call(beira[k + 1]))
		var cor := Color(["#ffd890", "#f5c069", "#ffd384", "#eab052", "#f7c674"][k])
		var dentro := Color("#7a2f1a")
		if lado > 0:
			m.triangulo(a, c, b, cor)
			m.triangulo(c, d, b, cor.darkened(0.1))
			m.triangulo(a, b, a - Vector3(0, 0, r * 0.16), dentro)
		else:
			m.triangulo(a, b, c, cor)
			m.triangulo(c, b, d, cor.darkened(0.1))
			m.triangulo(b, a, a - Vector3(0, 0, r * 0.16), dentro)
	return m.fechar()

func _vestir() -> void:
	super()
	if _metades.is_empty():
		return
	var fresta := 0.1 if _pisca > 0 else 0.0
	for k in 2:
		var lado := -1.0 if k == 0 else 1.0
		_metades[k].rotation.y = lado * maxf(_p, fresta) * 1.9
		_metades[k].position.x = lado * dados()["raio"] * (1.05 + 0.25 * _p)
	var acesa: float = _dono._corpo.aceso() if is_instance_valid(_dono) and _dono is Dragao else 0.0
	_luz_de_dentro.albedo_color = Color(1.0, 0.66, 0.26, 0.72 * acesa)
	for dobra in _metades:
		(dobra.get_child(0) as MeshInstance3D).material_overlay = _luz_de_dentro if acesa > 0.02 else null
	_globo.visible = false
	_brasa.visible = _p > 0.01 or _pisca > 0
