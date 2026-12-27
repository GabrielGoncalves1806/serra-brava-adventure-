extends MovelDeMasmorra
class_name LagoQueCongela
# O enigma do lago da geleira. A alavanca (letra `m`) solta o frio: pilares de gelo sobem da água nas células `x`, um atrás do outro, até a outra margem, e derretem por trás de quem corre.
# Do lado de lá, a outra alavanca (`M`, tipo "alavanca_de_la") congela o caminho de vez, e a sala está feita. Quem cai nada até a rampa e tenta de novo.

const SOBE_A := 9.0          # m/s: o gelo nasce correndo na frente
const DERRETE_A := 3.4       # m/s: e se desfaz mais devagar que um passo
const FOLGA := 3.0           # s até o primeiro começar a sumir
const BAMBO_S := 0.9         # o aviso, antes de cada um sumir
const SOBE_S := 0.35
const FUNDO := 5.0           # m do pilar

var _t := -1.0               # s desde que puxaram; -1 = parado
var _celulas: Array[Vector3i] = []   # a de cima de cada pilar, na ordem em que nascem
var _longe: Array[int] = []  # passos de cada uma até a margem de cá
var _qual := {}              # célula -> número dela
var _pilares := MultiMeshInstance3D.new()
var _vai_haste := 0.6
var _espelho := MeshInstance3D.new()   # a água da sala: a do mundo só se desenha no nível do mar e nas correntes

static var _pele_da_agua: StandardMaterial3D

func _visual() -> void:
	super()
	_corpo.mesh = Ferragem.base_da_alavanca()
	_movel.mesh = Ferragem.haste()
	_movel.position.y = Ferragem.EIXO
	_movel.rotation.z = _vai_haste
	if tipo == "alavanca_de_la":
		return
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = _pilar()
	_pilares.multimesh = m
	_pilares.top_level = true
	_pilares.material_override = GeloDoVao.pele()
	_pilares.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pilares.custom_aabb = masmorra.miolo(sala).grow(1.0)
	add_child(_pilares)

func dono() -> LagoQueCongela:
	for m: MovelDeMasmorra in masmorra.vivas.moveis:
		if m is LagoQueCongela and m.sala == sala and m.tipo == "alavanca_do_frio":
			return m
	return null

func fincar(mundo: Mundo) -> void:
	if tipo == "alavanca_do_frio" and _celulas.is_empty():
		_medir(mundo)
	super(mundo)

# Os `x` do desenho, contados a pé a partir da alavanca: quem está mais perto nasce primeiro.
func _medir(mundo: Mundo) -> void:
	var todas := {}
	for p: Dictionary in masmorra.pecas:
		if p["sala"] == sala and p["o_que"] == "x":
			todas[Vector2i(p["onde"].x, p["onde"].z)] = true
	var agora: Array = todas.keys().filter(func(q: Vector2i) -> bool: return true)
	agora.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _ate_mim(a) < _ate_mim(b))
	agora = agora.slice(0, 2)
	var passo := 0
	while not agora.is_empty():
		var depois := []
		for q: Vector2i in agora:
			if todas.has(q):
				todas.erase(q)
				_qual[Vector3i(q.x, celula.y - 1, q.y)] = _celulas.size()
				_celulas.append(Vector3i(q.x, celula.y - 1, q.y))
				_longe.append(passo)
				for l in Trilha.LADOS:
					depois.append(q + Vector2i(l.x, l.z))
		passo += 1
		agora = depois.filter(func(q: Vector2i) -> bool: return todas.has(q))
	_pilares.multimesh.instance_count = _celulas.size()
	_espelho.mesh = _agua(mundo)
	_espelho.material_override = pele_da_agua()
	_espelho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_espelho.top_level = true
	add_child(_espelho)

# Um quadro por célula de água, em azuis que mudam devagar de um lugar pro outro.
func _agua(mundo: Mundo) -> ArrayMesh:
	var m := Molde.new()
	var alto := celula.y - 3.0 - 0.14
	for f: AABB in masmorra.faixas(sala):
		for x in range(int(f.position.x), int(f.end.x)):
			for z in range(int(f.position.z), int(f.end.z)):
				if mundo.bloco(Vector3i(x, celula.y - 4, z)) != Mundo.Bloco.AGUA:
					continue
				var cor := Color("#14557f").lerp(Color("#2a86b4"), 0.5 + 0.5 * sin(x * 0.7 + z * 0.4) * cos(z * 0.6 - x * 0.2))
				m.quadro(Vector3(x, alto, z), Vector3(x + 1, alto, z), Vector3(x + 1, alto, z + 1), Vector3(x, alto, z + 1), cor)
	return m.malha()

static func pele_da_agua() -> StandardMaterial3D:
	if _pele_da_agua == null:
		_pele_da_agua = GeloDoVao.pele().duplicate()
		_pele_da_agua.roughness = 0.12
		_pele_da_agua.emission = Color(0.02, 0.10, 0.16)
		_pele_da_agua.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _pele_da_agua

func _ate_mim(q: Vector2i) -> float:
	return Vector2(q - Vector2i(celula.x, celula.z)).length()

func celulas() -> Array[Vector3i]:
	var lista := super()
	lista.append_array(_celulas)
	return lista

func tapa(c: Vector3i) -> bool:
	return firme(_qual[c]) if _qual.has(c) else true

func usado() -> bool:
	return masmorra.estado.feitas.has(sala)

func nasce(k: int) -> float:
	return _longe[k] / SOBE_A

func some(k: int) -> float:
	return FOLGA + _longe[k] / DERRETE_A

# Dá pra pisar neste pilar agora?
func firme(k: int) -> bool:
	return usado() or _t >= nasce(k) + SOBE_S * 0.6 and _t < some(k)

func texto_acao() -> String:
	return "" if usado() else ("Congelar de vez" if tipo == "alavanca_de_la" else "Soltar o frio")

func interagir(_quem: Node = null) -> void:
	if usado():
		return
	Sons.tocar("alavanca", position)
	_vai_haste = -0.6
	if tipo == "alavanca_de_la":
		Sons.tocar("gelo_racha", position)
		masmorra.vivas.fazer(sala)
		return
	Sons.tocar("vento_chega", position + Vector3.UP)
	_t = 0.0

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	_movel.rotation.z = move_toward(_movel.rotation.z, _vai_haste, dt * 6.0)
	if tipo == "alavanca_de_la":
		return
	if _t >= 0.0:
		_t += dt
		if _t > some(_celulas.size() - 1) + 0.5:
			_t = -1.0
			_vai_haste = 0.6
	_espelho.position.y = 0.03 * sin(Jogo.tempo * 1.3)
	_mostrar()

func _mostrar() -> void:
	var m := _pilares.multimesh
	var n := 0
	for k in _celulas.size():
		var quanto := _altura(k)
		if quanto <= 0.0:
			continue
		var treme := sin(_t * 60.0 + k) * 0.03 if not usado() and _t > some(k) - BAMBO_S else 0.0
		var p := Vector3(_celulas[k]) + Vector3(0.5 + treme, 1.0 - FUNDO + (quanto - 1.0) * FUNDO * 0.8, 0.5 - treme)
		m.set_instance_transform(n, Transform3D(Basis(Vector3.UP, (k * 7 % 6) * PI / 3.0), p))
		n += 1
	m.visible_instance_count = n

# De 0 (no fundo) a 1 (na altura da margem).
func _altura(k: int) -> float:
	if usado():
		return 1.0
	if _t < 0.0:
		return 0.0
	return clampf((_t - nasce(k)) / SOBE_S, 0.0, 1.0) * clampf(1.0 - (_t - some(k)) / 0.4, 0.0, 1.0)

# Um pilar de seis lados, do fundo da água à margem; o topo é liso, que é onde se pisa.
static func _pilar() -> ArrayMesh:
	var m := Molde.new()
	var cores := [Color("#5fb9e6"), Color("#8fd8fb"), Color("#469fd2")]
	Torno.tubo(m, PackedVector3Array([Vector3.ZERO, Vector3(0.04, FUNDO * 0.55, 0.02), Vector3(0, FUNDO - 0.28, 0), Vector3(0, FUNDO, 0)]), PackedFloat32Array([0.44, 0.5, 0.62, 0.57]), 6, [cores[2], cores[0], cores[1]], 0.12)
	for k in 6:
		var a := Vector3(cos(k * TAU / 6.0), 0, sin(k * TAU / 6.0)) * 0.57
		var b := Vector3(cos((k + 1) * TAU / 6.0), 0, sin((k + 1) * TAU / 6.0)) * 0.57
		m.triangulo(Vector3(0, FUNDO, 0) + a, Vector3(0, FUNDO, 0) + b, Vector3(0, FUNDO + 0.02, 0), Color("#d3f4ff") if k % 2 else Color("#bfeafa"))
	return m.malha()
