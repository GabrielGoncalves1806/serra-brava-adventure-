extends Node3D
class_name BicaDaRavina
# Um fio d'água que sai de um buraco no alto da parede e cai até o fundo, com respingo, poça e barulho. Só desenho: não molha nem enche nada. Puseram um bloco no caminho, ele para ali.

const LARGO := 0.95
const SAI := 0.34          # m da parede até o meio dele, lá embaixo
const OUVE_A := 24.0
const VE_ATE := 90.0
const CORRENTE := Color(0.5, 0.5, 0.0, 0.0)  # recado pro shader da água: corrente, longe do nível do mar

var _mundo: Mundo
var _boca: Vector3i        # a célula de ar de onde ele cai
var _pra: Vector3i         # pra longe da parede
var _fio := MeshInstance3D.new()
var _poca := MeshInstance3D.new()
var _respingo := CPUParticles3D.new()
var _som: AudioStreamPlayer3D
var _cai := 0
var _agua: Material        # a do jogo
var _leve := ShaderMaterial.new()   # a queda no celular

# bica = {boca, pra}
func montar(mundo: Mundo, bica: Dictionary, agua: Material) -> void:
	_mundo = mundo
	_boca = bica["boca"]
	_pra = bica["pra"]
	position = Vector3(_boca) + Vector3(0.5, 0, 0.5)
	_agua = agua
	_leve.shader = load("res://scripts/mundo/bica_leve.gdshader")
	_leve.set_shader_parameter("boca", position)
	_leve.set_shader_parameter("de_lado", Vector3(_pra.z, 0, -_pra.x))
	_poca.material_override = agua
	_pintar()
	Eventos.qualidade_mudou.connect(_pintar)
	for no: MeshInstance3D in [_fio, _poca]:
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.visibility_range_end = VE_ATE
		add_child(no)
	_montar_respingo()
	_medir()
	Eventos.bloco_mudou.connect(func(p: Vector3i) -> void:
		if absi(p.x - _boca.x) < 3 and absi(p.z - _boca.z) < 3 and p.y <= _boca.y + 1:
			_medir())
	mundo.recarregado.connect(_medir)
	_som = Sons.laco("agua", -13.0, OUVE_A) if is_inside_tree() else null
	if _som != null:
		add_child(_som)

func _pintar() -> void:
	_fio.material_override = _leve if Qualidade.agora()["pintura_leve"] else _agua

func _medir() -> void:
	_cai = 0
	while _cai < 40 and _mundo.bloco(_boca + Vector3i.DOWN * _cai) == Mundo.Bloco.AR:
		_cai += 1
	visible = _cai > 1
	var pe := 1.0 - _cai
	_leve.set_shader_parameter("pe", position.y + pe)
	_fio.mesh = _queda(pe)
	_poca.mesh = _roda(pe + 0.045)
	_respingo.position = Vector3(0, pe + 0.08, 0) + Vector3(_pra) * (SAI - 0.5)
	_respingo.emitting = visible
	if _som != null:
		_som.position = Vector3(0, pe + 1.0, 0)

# A fita: sai deitada do buraco, faz a curva na quina, cai alargando, e tem uma mais fina por trás.
func _queda(pe: float) -> ArrayMesh:
	var m := Malha.new()
	var frente := Vector3(_pra)
	var lado := Vector3(frente.z, 0, -frente.x)
	var perfil: Array[Vector2] = [Vector2(-0.95, 0.20), Vector2(-0.5, 0.17), Vector2(-0.36, 0.08), Vector2(-0.27, -0.14), Vector2(-0.22, -0.6)]   # pra fora, altura
	for k in range(1, 9):
		perfil.append(Vector2(lerpf(-0.22, SAI - 0.5, k / 8.0), lerpf(-0.6, pe, k / 8.0)))
	for fita in 2:
		var antes: Array[Vector3] = []
		for k in perfil.size():
			var meia := LARGO * (0.38 + 0.02 * k + 0.05 * sin(k * 2.3 + fita)) * (1.0 if fita == 0 else 0.6)
			var meio := frente * (perfil[k].x + fita * 0.10) + Vector3(0, perfil[k].y + fita * 0.03, 0) + lado * (0.05 * sin(k * 1.7 + fita * 2.0))
			var agora: Array[Vector3] = [meio - lado * meia, meio + lado * meia]
			if k > 0:
				var normal := (Vector3.UP if k == 1 else frente)
				m.quadro([antes[0], antes[1], agora[1], agora[0]], normal, [CORRENTE, CORRENTE, CORRENTE, CORRENTE])
				m.quadro([antes[1], antes[0], agora[0], agora[1]], -frente, [CORRENTE, CORRENTE, CORRENTE, CORRENTE])
			antes = agora
	return m.fechar()

# A poça: só onde tem chão embaixo e nada em cima, senão ela passava da beira do degrau e ficava no ar.
func _roda(y: float) -> ArrayMesh:
	var m := Malha.new()
	var meio := Vector3(_pra) * (SAI - 0.35) + Vector3(0, y, 0)
	var volta: Array[Vector3] = []
	for k in 16:
		var a := TAU * k / 16.0
		var vai := Vector3(cos(a), 0, sin(a))
		var r := 0.0
		while r < 0.85 + 0.22 * sin(k * 1.18) and _tem_chao(meio + vai * (r + 0.05)):
			r += 0.05
		volta.append(meio + vai * r)
	for k in 16:
		m.quadro([meio, volta[k], volta[(k + 1) % 16], meio], Vector3.UP, [CORRENTE, CORRENTE, CORRENTE, CORRENTE])
	return m.fechar()

func _tem_chao(p: Vector3) -> bool:
	var c := Vector3i((position + p).floor())
	return _mundo.solido(c + Vector3i.DOWN) and not _mundo.solido(c)

func _montar_respingo() -> void:
	var gota := BoxMesh.new()
	gota.size = Vector3.ONE * 0.05
	var tinta := StandardMaterial3D.new()
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tinta.albedo_color = Color("#d8f0ff")
	gota.material = tinta
	_respingo.mesh = gota
	_respingo.amount = 22
	_respingo.lifetime = 0.55
	_respingo.direction = Vector3.UP
	_respingo.spread = 62.0
	_respingo.initial_velocity_min = 1.0
	_respingo.initial_velocity_max = 2.5
	_respingo.gravity = Vector3(0, -9.0, 0)
	_respingo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_respingo.emission_sphere_radius = 0.22
	_respingo.visibility_range_end = 40.0
	add_child(_respingo)
	Particulas.cuidar(_respingo)

# Onde ela cabe nesta ravina, do lado que não tem trilha, longe das pontes e das portas das salas: {boca, pra, cava: as células que a água comeu da parede}. {} = em lugar nenhum. Só conta.
static func achar(r: Ravina, blocos: Dictionary, terra: Object) -> Dictionary:
	for parte: float in [0.70, 0.62, 0.76, -0.58, -0.66, 0.54, -0.50, 0.18, -0.36]:
		var u := r.metade() * parte
		if absf(u - r.ponte_do_alto()) < 4.0 or absf(u - r.ponte_do_meio()) < 4.5 or r.salas.any(func(s: Array) -> bool: return s[2] < 0 and absf(float(s[1]) - u) < 5.0):
			continue
		for v in range(8, 0, -1):   # de dentro da rocha pro vazio: a primeira célula de ar é a encostada na parede
			var c := r.coluna(u, -v)
			var boca := Vector3i(c.x, int(terra.nasceu(c.x, c.y)) - 5, c.y)
			if blocos.get(boca) != Mundo.Bloco.AR:
				continue
			for d in Ravina.LADOS:
				if blocos.get(boca + d, Mundo.Bloco.PEDRA) == Mundo.Bloco.AR or blocos.get(boca - d) != Mundo.Bloco.AR or blocos.get(boca - d * 2) != Mundo.Bloco.AR:
					continue
				var cava: Array[Vector3i] = [boca + d]   # o buraco de onde ela sai
				for y in range(Ravina.FUNDO + 1, boca.y):
					for longe in 2:                      # o sulco: ela e o ar na frente dela
						var p := Vector3i(c.x, y, c.y) - d * longe
						if blocos.get(p, Mundo.Bloco.PEDRA) != Mundo.Bloco.AR:
							cava.append(p)
				if cava.size() < 26:
					return {"boca": boca, "pra": -d, "cava": cava}
			break
	return {}
