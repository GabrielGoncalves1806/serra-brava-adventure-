extends MovelDeMasmorra
class_name Ventania
# O vento do corredor da geleira. Nasce numa fresta (a letra `r`) e desce a sala em ondas que se veem chegando: assobia, junta risco branco na fresta, e corre até o outro lado.
# Quem é pego com o fogo na mão fica sem ele. Não pega quem está encostado atrás de um pilar, contra o vento. Não tira vida.

const CADA := 7.0            # s entre uma onda e outra
const AVISA := 1.3           # s de assobio antes de ela sair
const CORRE := 16.0          # m/s
const ABRIGO := 2.4          # m até o pilar que segura o vento
const EMPURRA := 0.5         # m
const RISCOS := 54
const RASTRO := 7.0          # m de risco atrás da frente

var _hora := 0.0             # s desde a última saída
var _frente := -1.0          # m que a onda já andou; -1 = não tem onda
var _longe := {}             # célula de pisar -> quantos passos da fresta
var _de := {}                # célula -> a de onde o vento vem até ela
var _na_volta: Array = []    # passos -> as células que estão a essa distância
var _antes := {}             # pessoa -> onde a frente estava em relação a ela
var _riscos := MultiMeshInstance3D.new()

func _visual() -> void:
	super()
	_corpo.mesh = _fresta()
	_corpo.material_override = GeloDoVao.pele()
	_movel.mesh = _escuro()
	_movel.material_override = Malha.material_aceso()
	_movel.reparent(_corpo, false)
	_corpo.rotation.y = _pra_onde()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = _risco()
	m.instance_count = RISCOS
	m.visible_instance_count = 0
	_riscos.multimesh = m
	_riscos.top_level = true
	_riscos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_riscos.material_override = Malha.material_aceso()
	_riscos.custom_aabb = masmorra.miolo(sala).grow(2.0)
	add_child(_riscos)

func celulas() -> Array[Vector3i]:
	return []

func texto_acao() -> String:
	return ""

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	passar(dt)

# Anda pela sala a partir da fresta: o vento faz a curva junto com o corredor.
func _soprar_a_sala() -> void:
	_na_volta = [[celula]]
	_longe = {celula: 0}
	_de = {celula: celula}
	while true:
		var agora: Array = []
		for c: Vector3i in _na_volta[-1]:
			for l in Trilha.LADOS:
				var n := c + l
				if not _longe.has(n) and masmorra.sala_em(Trilha.meio(n)) == sala and not _mundo.barra(n):
					_longe[n] = _na_volta.size()
					_de[n] = c
					agora.append(n)
		if agora.is_empty():
			return
		_na_volta.append(agora)

func passar(dt: float) -> void:
	var gente := Jogo.pessoas.filter(func(p: Pessoa) -> bool: return is_instance_valid(p) and p.corpo != null and masmorra.sala_em(p.corpo.position + Vector3.UP * 0.5) == sala)
	if gente.is_empty():
		_frente = -1.0
		_hora = 0.0
		_antes.clear()
		_riscos.multimesh.visible_instance_count = 0
		return
	if _longe.is_empty():
		_soprar_a_sala()
	var era := _hora
	_hora += dt
	if era < CADA - AVISA and _hora >= CADA - AVISA:
		Sons.tocar("vento_chega", _perto_de(gente[0]))
	if _hora >= CADA:
		_hora -= CADA
		_frente = 0.0
		_antes.clear()
	if _frente >= 0.0:
		_frente += CORRE * dt
		for p: Pessoa in gente:
			_pegar(p)
		if _frente > _na_volta.size() + RASTRO:
			_frente = -1.0
	_riscar()

# O assobio sai do lado de quem está lá: a fresta pode estar a 80 m.
func _perto_de(p: Pessoa) -> Vector3:
	return p.corpo.position + _contra(Vector3i(p.corpo.position.floor())) * 6.0 + Vector3.UP * 1.5

func _pegar(p: Pessoa) -> void:
	var c := Vector3i((p.corpo.position + Vector3.UP * 0.1).floor())
	if not _longe.has(c):
		c = _longe.keys().reduce(func(a: Vector3i, b: Vector3i) -> Vector3i: return a if a.distance_squared_to(c) <= b.distance_squared_to(c) else b)
	var falta: float = _longe[c] - _frente
	var antes: float = _antes.get(p, INF)
	_antes[p] = falta
	if falta > 0.0 or antes <= 0.0 or abrigado(p.corpo.position):
		return
	p.arrastar(-_contra(c) * EMPURRA)
	if p is Jogador and (p as Jogador).chama.acesa():
		(p as Jogador).chama.apagar()

# De que lado o vento vem nesta célula: a média dos últimos passos dele.
func _contra(c: Vector3i) -> Vector3:
	if not _de.has(c):
		return Vector3.ZERO
	var la := c
	for k in 4:
		la = _de[la]
	return (Vector3(la - c) * Vector3(1, 0, 1)).normalized()

# Atrás de um pilar, contra o vento, na altura do peito.
func abrigado(onde: Vector3) -> bool:
	var pra := _contra(Vector3i((onde + Vector3.UP * 0.1).floor()))
	if pra == Vector3.ZERO:
		return true
	for k in range(1, 9):
		var c := Vector3i((onde + Vector3.UP * 1.1 + pra * ABRIGO * k / 8.0).floor())
		if _mundo.barra(c):
			return true
	return false

# Os riscos correm com a frente, cada um na sua altura e no seu canto. Antes de ela sair, se juntam na fresta.
func _riscar() -> void:
	var m := _riscos.multimesh
	var avisa := clampf((_hora - (CADA - AVISA)) / AVISA, 0.0, 1.0) if _frente < 0.0 or _hora > CADA - AVISA else 0.0
	if _frente < 0.0 and avisa <= 0.0:
		m.visible_instance_count = 0
		return
	var n := 0
	for k in RISCOS:
		var sorte := fposmod(k * 0.618, 1.0)
		var d := _frente - sorte * RASTRO if _frente >= 0.0 else avisa * 3.0 * sorte
		if d < 0.0 or d >= _na_volta.size() - 1:
			continue
		var volta: Array = _na_volta[int(d)]
		var c: Vector3i = volta[(k * 7 + int(_hora * 0.5)) % volta.size()]
		var pra := -_contra(c)
		if pra == Vector3.ZERO:
			pra = Vector3(sin(_corpo.rotation.y), 0, cos(_corpo.rotation.y))
		var lado := pra.cross(Vector3.UP)
		var p := Trilha.meio(c) + pra * (d - int(d)) + lado * (fposmod(k * 0.377, 1.0) - 0.5) * 0.8 + Vector3.UP * (0.25 + 2.3 * fposmod(k * 0.271, 1.0))
		var comprido := (0.6 + 1.1 * sorte) * (1.0 if _frente >= 0.0 else 0.4 * avisa)
		m.set_instance_transform(n, Transform3D(Basis(lado, Vector3.UP, -pra * comprido), p))
		n += 1
	m.visible_instance_count = n

static func _risco() -> ArrayMesh:
	var m := Molde.new()
	m.caixa(Vector3.ZERO, Vector3(0.035, 0.03, 1.0), Color("#e4f7ff"))
	return m.malha()

# Pra que lado a sala se abre a partir da fresta.
func _pra_onde() -> float:
	var pro_meio := Vector3.ZERO
	for x in range(-3, 4):
		for z in range(-3, 4):
			var c := celula + Vector3i(x, 0, z)
			if masmorra.sala_em(Trilha.meio(c)) == sala:
				pro_meio += Vector3(x, 0, z)
	return atan2(pro_meio.x, pro_meio.z)

# Pontas de gelo em volta de um rasgo escuro, rente à parede, viradas pra onde o vento vai: ele as esculpiu.
static func _fresta() -> ArrayMesh:
	var m := Molde.new()
	var cores := [Color("#5fb9e6"), Color("#8fd8fb"), Color("#469fd2")]
	for k in 13:
		var a := k * TAU / 13.0 + 0.1 * sin(k * 2.0)
		var p := Vector3(cos(a) * 0.72, 1.3 + sin(a) * 1.2, -0.45)
		var fora := Vector3(cos(a), sin(a), 0)
		Torno.tubo(m, PackedVector3Array([p + fora * 0.12, p + fora * 0.02 + Vector3(0, 0, 0.3), p - fora * 0.16 + Vector3(0, 0, 0.7 + 0.25 * (k % 3))]), PackedFloat32Array([0.27, 0.17, 0.0]), 5, [cores[k % 3], cores[(k + 1) % 3]], 0.3)
	return m.malha()

static func _escuro() -> ArrayMesh:
	var m := Molde.new()
	for k in 11:
		var a := k * TAU / 11.0
		var b := (k + 1) * TAU / 11.0
		m.triangulo(Vector3(cos(b) * 0.7, 1.3 + sin(b) * 1.18, -0.44), Vector3(cos(a) * 0.7, 1.3 + sin(a) * 1.18, -0.44), Vector3(0, 1.3, -0.44), Color("#071722"))
	return m.malha()
