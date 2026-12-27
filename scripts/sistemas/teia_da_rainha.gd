extends Node3D
class_name TeiaDaRainha
# A teia em que a Aranha-rainha se pendura: uma roda de fio no alto do ninho, segura por três ou quatro cabos. Cada um sobe do toco até um gancho de raiz no alto da parede e dali vai até a roda, como corda de lustre, com um nó que brilha no meio.
# Cabo cortado, ela cede pra esse lado; sem nenhum, rasga e cai em pedaços. Aqui só o desenho e a conta de onde se segura: quem corta e quem tece é a Rainha.

const RAIO := 3.0          # m da roda
const RAIOS := 12          # fios que saem do meio
const VOLTAS := 5
const CEDE := [2.4, 1.5, 0.6, 0.0]   # m que o meio desce, com tantos cabos a menos
const INCLINA := 0.42      # rad, pendurada por um só
const CAI_S := 0.7
const TECE_S := 0.7
const TRAPOS := 6          # pedaços em que ela se rasga
const NO := Color("#ffb14a")

class Cabo:
	var toco := Vector3.ZERO       # no mundo: onde ele nasce, embaixo
	var gancho := Vector3.ZERO     # e por onde passa, no alto
	var inteiro := true
	var p := 0.0                   # quanto já foi tecido, ou quanto já caiu
	var espera := 0.0
	var sacode := 0.0
	var de_baixo := MeshInstance3D.new()   # do toco ao gancho
	var de_cima := MeshInstance3D.new()    # do gancho à roda
	var no := MeshInstance3D.new()

class Trapo:
	var no := MeshInstance3D.new()
	var v := Vector3.ZERO
	var gira := Vector3.ZERO
	var ha := 0.0

var meio := Vector3.ZERO           # onde ela fica, inteira, no mundo
var piso := 0.0
var cabos: Array[Cabo] = []
var _roda := MeshInstance3D.new()
var _trapos: Array[Trapo] = []
var _luz := OmniLight3D.new()      # dos nós: sem ela, quem está pendurada vira sombra
var _t := 0.0
var _cede := 0.0
var _v := 0.0
var _pende := Vector2.ZERO         # pra que lado inclina
var _vp := Vector2.ZERO
var _abre := 0.0                   # 0 = não tem roda, 1 = inteira

func _init() -> void:
	top_level = true
	_roda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_roda.visible = false
	add_child(_roda)
	_luz.light_color = Color("#ffc98a")
	_luz.omni_range = 9.0
	_luz.light_energy = 0.0
	add_child(_luz)

# Tece de novo: tocos e ganchos na mesma ordem. Os cabos saem um depois do outro.
func tecer(onde: Vector3, chao: float, tocos: Array[Vector3], ganchos: Array[Vector3]) -> void:
	meio = onde
	piso = chao
	position = onde
	_roda.mesh = _malha_da_roda()
	for c in cabos:
		for m: MeshInstance3D in [c.de_baixo, c.de_cima, c.no]:
			m.queue_free()
	cabos.clear()
	for k in tocos.size():
		var c := Cabo.new()
		c.toco = tocos[k]
		c.gancho = ganchos[k]
		c.espera = 0.25 * k
		for m: MeshInstance3D in [c.de_baixo, c.de_cima]:
			m.mesh = _malha_do_cabo()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
		c.no.mesh = _malha_do_no()
		add_child(c.no)
		cabos.append(c)
	_cede = 0.0
	_v = 0.0
	_pende = Vector2.ZERO
	_vp = Vector2.ZERO
	_abre = 0.0
	passar(0.0)

func inteiros() -> int:
	return cabos.filter(func(c: Cabo) -> bool: return c.inteiro).size()

func cortar(k: int) -> void:
	if not cabos[k].inteiro:
		return
	cabos[k].inteiro = false
	cabos[k].p = 0.0
	_v += 2.2
	for c in cabos:
		c.sacode = 1.0
	if inteiros() == 0:
		_rasgar()

# O nó do cabo k, no mundo.
func no_de(k: int) -> Vector3:
	return cabos[k].gancho.lerp(meio + _beira(cabos[k]), 0.5)

# Onde um pé que quer se segurar em p encosta: no fio da roda mais perto.
func segura(p: Vector3) -> Vector3:
	var l := _roda.transform.affine_inverse() * (p - meio)
	var giro := snappedf(atan2(l.z, l.x), TAU / RAIOS)
	return meio + _roda.transform * (Vector3(cos(giro), 0, sin(giro)) * clampf(Vector2(l.x, l.z).length(), 0.3, RAIO * 0.98))

# O meio da roda agora, cedida como estiver.
func agora() -> Vector3:
	return meio + _roda.position

func _beira(c: Cabo) -> Vector3:
	return _roda.transform * (((c.gancho - meio) * Vector3(1, 0, 1)).normalized() * RAIO * 0.96)

func passar(dt: float) -> void:
	_t += dt
	var tem := inteiros()
	var pende := Vector2.ZERO
	for c in cabos:
		if c.inteiro:
			var pra := (c.gancho - meio).normalized()
			pende += Vector2(pra.x, pra.z)
	var faltam := cabos.size() - tem
	_v += (((CEDE[3 - mini(faltam, 3)] if tem > 0 else CEDE[1]) - _cede) * 60.0 - _v * 5.5) * dt     # balança antes de parar
	_cede += _v * dt
	var quer := pende.normalized() * INCLINA * faltam / maxf(cabos.size() - 1.0, 1.0) if faltam > 0 and pende.length() > 0.05 else Vector2.ZERO
	_vp += ((quer - _pende) * 45.0 - _vp * 5.0) * dt
	_pende += _vp * dt
	_abre = minf(1.0, _abre + dt / TECE_S) if tem > 0 else 0.0
	var eixo := Vector3(-_pende.y, 0, _pende.x)   # sobe do lado que ainda tem cabo
	_roda.transform = Transform3D(Basis(eixo.normalized(), eixo.length()) if eixo.length() > 0.001 else Basis.IDENTITY, Vector3(_pende.x * 0.6, -_cede + sin(_t * 1.5) * 0.02, _pende.y * 0.6))
	if tem > 0:
		_roda.basis = _roda.basis.scaled_local(Vector3.ONE * maxf(0.05, smoothstep(0.0, 1.0, _abre)))
	_roda.visible = tem > 0
	_luz.position = _roda.position + Vector3(_pende.y, -3.4, 1.6 - _pende.x)   # embaixo dela, que é de onde se olha
	_luz.light_energy = 1.5 * _abre * (0.94 + 0.06 * sin(_t * 4.0))
	_luz.visible = _abre > 0.0
	for c in cabos:
		_passar_cabo(c, dt)
	for t in _trapos.duplicate():
		_passar_trapo(t, dt)

func _passar_cabo(c: Cabo, dt: float) -> void:
	if c.espera > 0.0:
		c.espera -= dt
	else:
		c.p = minf(1.0, c.p + dt / (TECE_S if c.inteiro else CAI_S))
	c.sacode = maxf(0.0, c.sacode - dt * 1.6)
	var embaixo := c.toco - meio
	var alto := c.gancho - meio
	var ca := _beira(c)
	c.de_baixo.visible = c.p > 0.0 and (c.inteiro or c.p < 1.0)
	c.de_cima.visible = c.de_baixo.visible
	c.no.visible = c.inteiro and c.p >= 1.0
	if not c.de_baixo.visible:
		return
	if c.inteiro:                 # sai da roda, passa no gancho e desce até o toco
		_esticar(c.de_cima, ca, ca.lerp(alto, minf(1.0, c.p * 2.0)))
		_esticar(c.de_baixo, alto, alto.lerp(embaixo, clampf(c.p * 2.0 - 1.0, 0.01, 1.0)))
		c.no.position = alto.lerp(ca, 0.5) + Vector3.UP * sin(_t * 38.0) * 0.09 * c.sacode
		c.no.scale = Vector3.ONE * (1.0 + 0.08 * sin(_t * 4.0) + 0.3 * c.sacode)
		return
	# solto: o de baixo escorrega do gancho, o de cima cai pendurado nele
	var u := c.p * c.p
	_esticar(c.de_baixo, alto.lerp(embaixo, u), embaixo + Vector3(0, 0.05, 0))
	_esticar(c.de_cima, alto, alto + (ca - alto).normalized().slerp(Vector3(0.01, -1, 0.01).normalized(), minf(1.0, u * 1.6)) * alto.distance_to(ca) * (1.0 - 0.75 * u))

# Vira trapo: cada pedaço cai rodando, devagar, por cima de quem estiver embaixo, e murcha no chão.
func _rasgar() -> void:
	if not is_inside_tree():
		return
	for k in TRAPOS:
		var t := Trapo.new()
		t.no.mesh = _malha_do_trapo()
		t.no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.no.transform = _roda.transform * Transform3D(Basis(Vector3.UP, -TAU * k / TRAPOS), Vector3.ZERO)
		var pra := t.no.basis.x.normalized()
		t.v = pra * (0.5 + 0.5 * Mata.acaso(meio, k)) + Vector3.UP * 0.4
		t.gira = Vector3(pra.z, 0.3 * (k % 3 - 1), -pra.x) * (1.4 + Mata.acaso(meio, k + 9))
		add_child(t.no)
		_trapos.append(t)

func _passar_trapo(t: Trapo, dt: float) -> void:
	t.ha += dt
	var chao := piso - meio.y + 0.1
	if t.no.position.y > chao:
		t.v.y = maxf(-4.2, t.v.y - 9.0 * dt)       # pano: cai até uma velocidade, e plana
		t.no.position += (t.v + t.no.basis.x.normalized() * sin(t.ha * 5.0) * 0.8) * dt
		t.no.basis = Basis(t.gira.normalized(), t.gira.length() * dt * (0.6 + 0.4 * cos(t.ha * 4.0))) * t.no.basis
	var some := smoothstep(1.3, 2.4, t.ha)
	if some >= 1.0:
		t.no.queue_free()
		_trapos.erase(t)
		return
	if some > 0.0:
		t.no.scale = Vector3(1.0 - some * 0.8, 1.0, 1.0 - some * 0.8)

# ---------- as malhas

static var _prontas: Dictionary = {}

static func _guardada(nome: String, fazer: Callable) -> ArrayMesh:
	if not _prontas.has(nome):
		_prontas[nome] = fazer.call()
	return _prontas[nome]

static func _malha_do_cabo() -> ArrayMesh:   # 1 m no Y, três fios trançados
	return _guardada("cabo", func() -> ArrayMesh:
		var m := Molde.new()
		for q in 3:
			var linha := PackedVector3Array()
			for k in 9:
				var a := k * TAU * 0.25 + q * TAU / 3.0
				linha.append(Vector3(cos(a) * 0.055, k / 8.0, sin(a) * 0.055))
			Torno.fio(m, linha, 0.045, Mata.SEDA)
		return m.malha_que_some())

static func _malha_do_no() -> ArrayMesh:
	return _guardada("no", func() -> ArrayMesh:
		var m := Molde.new()
		var aceso := Molde.new()
		Torno.roda(aceso, [[0.0, 0.3], [0.2, 0.2], [0.29, 0.0], [0.2, -0.2], [0.0, -0.3]], 7, [NO * 0.95, NO * 0.8, NO * 0.72, NO * 0.62], Transform3D(), 0.06)
		var volta := PackedVector3Array()
		for k in 30:
			var y := lerpf(-0.26, 0.26, k / 29.0)
			var r := 0.31 * sqrt(maxf(0.05, 1.0 - pow(y / 0.33, 2.0)))
			volta.append(Vector3(cos(k * 1.25) * r, y, sin(k * 1.25) * r))
		Torno.fio(m, volta, 0.03, Mata.SEDA)
		return Ferragem._com_brilho(m, aceso))

static func _malha_da_roda() -> ArrayMesh:
	return _guardada("roda", func() -> ArrayMesh:
		var m := Molde.new()
		_fatia(m, 0, RAIOS)
		return m.malha())

# Um sexto da roda, com a beira desfiada.
static func _malha_do_trapo() -> ArrayMesh:
	return _guardada("trapo", func() -> ArrayMesh:
		var m := Molde.new()
		_fatia(m, 0, RAIOS / TRAPOS)
		for k in 5:
			var a := TAU / TRAPOS * (k + 0.5) / 5.0
			var de := Vector3(cos(a), 0, sin(a)) * RAIO * (0.55 + 0.1 * (k % 3))
			Torno.fio(m, PackedVector3Array([de, de * 1.25 + Vector3(0, -0.18, 0.05), de * 1.35 + Vector3(0.04, -0.5, 0)]), 0.02, Mata.SEDA)
		return m.malha())

static func _fatia(m: Molde, de: int, quantos: int) -> void:
	var ponta := func(k: int) -> Vector3: return Vector3(cos(TAU * k / RAIOS), 0, sin(TAU * k / RAIOS)) * RAIO
	for k in range(de, de + quantos + (0 if quantos == RAIOS else 1)):
		Torno.fio(m, PackedVector3Array([Vector3.ZERO, ponta.call(k) * 0.5 + Vector3.DOWN * 0.05, ponta.call(k)]), 0.03, Mata.SEDA)
	for v in range(1, VOLTAS + 1):
		var t := v / float(VOLTAS)
		for k in range(de, de + quantos):
			var a: Vector3 = ponta.call(k) * t
			var b: Vector3 = ponta.call(k + 1) * t
			Torno.fio(m, PackedVector3Array([a, (a + b) * 0.5 * (0.93 if v < VOLTAS else 0.9), b]), 0.022 if v < VOLTAS else 0.035, Mata.SEDA)

static func _esticar(m: MeshInstance3D, de: Vector3, ate: Vector3) -> void:
	var d := ate - de
	if d.length() < 0.02:
		m.visible = false
		return
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(x, d, x.cross(y)), de)
