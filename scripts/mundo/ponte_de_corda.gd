extends Node3D
class_name PonteDeCorda
# Uma ponte de corda de um ponto a outro, com barriga. O piso são blocos Formas.CORDA, que ninguém quebra; o desenho é este nó, que balança com o vento e com quem passa.
# Tábuas e pedaços de corda são dois desenhos repetidos: dois envios pra placa de vídeo, do tamanho que ela for.

const LARGA := 2.3           # m de tábua
const PASSO := 0.42          # m entre uma tábua e outra
const CORRIMAO := 0.95
const CORDA_ALTA := 1.25     # no mourão
const POR_CORDA := 22        # pedaços em cada uma
const LACO_A_CADA := 1.3     # m entre uma corda em pé e a outra
const GROSSA := 0.045
const LONGE := 48.0          # m: daqui pra lá ela não balança
const TABUAS := ["#a87a4b", "#8f643b", "#bb8c59", "#9a6d42"]
const CORDA := "#d8bd86"

var _de := Vector3.ZERO
var _ate := Vector3.ZERO
var _cai := 1.5
var _ao_longo := Vector3.RIGHT
var _de_lado := Vector3.BACK
var _comprida := 1.0
var _t := 0.0
var _agito := 0.0            # 0..1: alguém andando nela
var _range_em := 0.0
var _antes := Vector3.INF
var _veio_de := 0            # 1 e 2: a ponta por que entrou
var _tabuas: MultiMesh
var _cordas: MultiMesh

# ---- a parte dos blocos: só conta

# Quanto o piso desce em cada ponto do caminho (t de 0 a 1), de meio em meio metro: é onde o pé encosta.
static func _desce(t: float, cai: float) -> float:
	return roundf(cai * 4.0 * t * (1.0 - t) * 2.0) / 2.0

# célula -> o número do bloco, de ponta a ponta.
static func piso(de: Vector3, ate: Vector3, cai: float) -> Dictionary:
	var blocos := {}
	var ao_longo := (ate - de).normalized()
	var de_lado := Vector3(-ao_longo.z, 0, ao_longo.x)
	var comprida := de.distance_to(ate)
	var folga := Vector3(2, 0, 2)
	var a := de.min(ate) - folga
	var b := de.max(ate) + folga
	for x in range(floori(a.x), ceili(b.x)):
		for z in range(floori(a.z), ceili(b.z)):
			var p := Vector3(x + 0.5, de.y, z + 0.5) - de
			var s := p.dot(ao_longo)
			if absf(p.dot(de_lado)) > LARGA / 2.0 + 0.12 or s < -0.5 or s > comprida + 0.5:
				continue
			var y := de.y - _desce(clampf(s / comprida, 0.0, 1.0), cai)
			var inteiro := y == floorf(y)
			blocos[Vector3i(x, floori(y) - (1 if inteiro else 0), z)] = Formas.CORDA + (1 if inteiro else 0)
	return blocos

# Onde ficam os dois mourões desta ponta.
static func mouroes(de: Vector3, ate: Vector3, ponta: Vector3) -> Array[Vector3]:
	var ao_longo := (ate - de).normalized()
	var de_lado := Vector3(-ao_longo.z, 0, ao_longo.x)
	var pra_tras := -ao_longo if ponta == de else ao_longo
	return [ponta + pra_tras * 0.9 + de_lado * (LARGA / 2.0 + 0.75), ponta + pra_tras * 0.9 - de_lado * (LARGA / 2.0 + 0.75)]

static func molde(_v: PackedByteArray) -> Molde:
	return Molde.new()

static func caixas(v: PackedByteArray) -> Array[AABB]:
	return [AABB(Vector3(0, 0.5 if v[13] == Formas.CORDA + 1 else 0.0, 0), Vector3(1, 0.5, 1))]

# ---- a parte que se vê

func _init(de := Vector3.ZERO, ate := Vector3.RIGHT * 10.0, cai := 1.5) -> void:
	_de = de
	_ate = ate
	_cai = cai
	_ao_longo = (ate - de).normalized()
	_de_lado = Vector3(-_ao_longo.z, 0, _ao_longo.x)
	_comprida = de.distance_to(ate)

func _ready() -> void:
	position = (_de + _ate) / 2.0
	var tabua := Molde.new()
	tabua.caixa(Vector3.ZERO, Vector3(1.0, 0.055, 0.33), Color.WHITE)
	_tabuas = _repetir(tabua, ceili((_comprida + 0.6) / PASSO))
	for k in _tabuas.instance_count:
		_tabuas.set_instance_color(k, Color(TABUAS[(k * 7 + k / 3) % 4]))
	var corda := Molde.new()
	Torno.tubo(corda, PackedVector3Array([Vector3.ZERO, Vector3(0, 0, 1)]), PackedFloat32Array([1.0, 1.0]), 4, [Color.WHITE])
	_cordas = _repetir(corda, POR_CORDA * 4 + _lacos() * 2)
	for k in _cordas.instance_count:
		_cordas.set_instance_color(k, Color(CORDA).darkened(0.10 * (k % 3)))
	_mostrar()

func _lacos() -> int:
	return int(_comprida / LACO_A_CADA)

func _repetir(m: Molde, quantas: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m.malha()
	mm.instance_count = quantas
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.custom_aabb = AABB(-Vector3.ONE * (_comprida / 2.0 + 3.0), Vector3.ONE * (_comprida + 6.0))
	add_child(no)
	return mm

# O meio do piso em s metros da ponta. A tábua acompanha o degrau de meio metro em que se pisa, só que macio.
func _meio(s: float, alto := 0.0) -> Vector3:
	var t := clampf(s / _comprida, 0.0, 1.0)
	var solto := sin(PI * t)
	var desce := _cai * 4.0 * t * (1.0 - t)
	if alto == 0.0:
		var w := desce * 2.0 + 0.5
		var f := w - floorf(w)
		desce = (floorf(w) - 0.5 + 0.5 * smoothstep(0.0, 0.3, f) + 0.5 * smoothstep(0.7, 1.0, f)) / 2.0
	else:
		desce *= 0.92
	var onda := sin(s * 0.9 - _t * 2.1) * (0.012 + 0.035 * _agito) * solto
	var lado := sin(_t * 0.8) * 0.03 * solto + sin(_t * 3.7 + s * 0.4) * 0.025 * _agito * solto
	return _de + _ao_longo * s + Vector3.UP * (alto - desce + onda) + _de_lado * lado * (1.0 + alto) - position

func _corrimao(s: float, de_que_lado: float) -> Vector3:
	var na_ponta := maxf(0.0, 1.0 - minf(s, _comprida - s) / 2.4)
	return _meio(s, CORRIMAO + (CORDA_ALTA - CORRIMAO) * na_ponta * na_ponta) + _de_lado * de_que_lado * (LARGA / 2.0 + 0.06 + 0.55 * na_ponta * na_ponta)

func _mostrar() -> void:
	for k in _tabuas.instance_count:
		var s := -0.2 + k * PASSO
		var a := _meio(s - 0.12)
		var b := _meio(s + 0.12)
		var frente := (b - a).normalized()
		var sorte := posmod(k * 7919, 13) / 12.0 - 0.5
		var lado := (frente * sorte * 0.10 - _de_lado).normalized()  # pra esquerda de quem vai: ao contrário a tábua sai do avesso
		_tabuas.set_instance_transform(k, Transform3D(Basis(lado * (LARGA - 0.12 * absf(sorte) * 2.0), frente.cross(lado), frente), (a + b) / 2.0 + Vector3.DOWN * 0.03 + _de_lado * sorte * 0.08))
	var n := 0
	for lado: float in [-1.0, 1.0]:
		for alta: bool in [false, true]:
			var antes := Vector3.INF
			for k in POR_CORDA + 1:
				var s := lerpf(-0.9, _comprida + 0.9, k / float(POR_CORDA))
				var p := _corrimao(clampf(s, 0.0, _comprida), lado) + _ao_longo * (minf(s, 0.0) + maxf(s - _comprida, 0.0)) if alta else _meio(s) + _de_lado * lado * (LARGA / 2.0 - 0.12) + Vector3.DOWN * 0.07
				if antes != Vector3.INF:
					_pedaco(n, antes, p, GROSSA)
					n += 1
				antes = p
		for k in _lacos():
			var s := (k + 0.7) * _comprida / (_lacos() + 0.4)
			_pedaco(n, _meio(s) + _de_lado * lado * (LARGA / 2.0 - 0.10) + Vector3.DOWN * 0.06, _corrimao(s, lado), GROSSA * 0.6)
			n += 1

func _pedaco(n: int, a: Vector3, b: Vector3, grosso: float) -> void:
	var frente := b - a
	var lado := frente.cross(Vector3.UP if absf(frente.normalized().y) < 0.9 else Vector3.RIGHT).normalized() * grosso
	_cordas.set_instance_transform(n, Transform3D(Basis(lado, frente.cross(lado).normalized() * grosso, frente), a))

func _process(dt: float) -> void:
	var j := Jogo.jogador
	if j == null or j.corpo == null or j.corpo.position.distance_to(position) > LONGE + _comprida / 2.0:
		return
	_t += dt
	var p := j.corpo.position - _de
	var s := p.dot(_ao_longo)
	var nela := s > 0.0 and s < _comprida and absf(p.dot(_de_lado)) < LARGA / 2.0 + 0.6 and absf(p.y + _desce(clampf(s / _comprida, 0.0, 1.0), _cai)) < 0.8
	var andou := nela and _antes != Vector3.INF and _antes.distance_to(j.corpo.position) > dt * 1.0
	_antes = j.corpo.position
	_agito = move_toward(_agito, 1.0 if andou else 0.0, dt * (2.5 if andou else 0.5))
	if nela and (s < 1.5 or s > _comprida - 1.5):  # de uma ponta à outra
		var ponta := 1 if s < 1.5 else 2
		if _veio_de == 3 - ponta:
			Eventos.fez.emit("atravessou:ponte", 1)
		_veio_de = ponta
	elif not nela and p.length() > _comprida * 2.0 + 10.0 or p.y < -4.0:
		_veio_de = 0
	_range_em -= dt
	if andou and _range_em <= 0.0:
		_range_em = randf_range(0.7, 1.5)
		Sons.tocar("range_corda", j.corpo.position)
	_mostrar()
