extends Estrutura
class_name EscadaDeCorda
# Prende na quina de um buraco, ou numa parede, e desenrola até o chão. Ocupa as células por onde desce, mas não barra ninguém: quem sobe e desce nela é o CorpoVoxel.
# Só guarda onde está presa. O comprimento sai do buraco: cavou embaixo, ela desce mais; puseram um bloco no caminho, ela para nele.

const MAXIMO := 40          # células
const MINIMO := 2
const DEGRAUS := 2          # em cada metro
const LARGA := 0.24         # do meio até a corda
const NA_PAREDE := 0.34     # do meio da célula até ela, pro lado da parede
const ROLO := 0.21          # raio do que falta desenrolar
const CAI := 13.0           # m/s² desenrolando
const CORDA := Color("#c2a169")
const CORDA_ESCURA := Color("#9c7d4b")
const PAU := Color("#8a5d38")
const PAU_CLARO := Color("#a87547")

var comprida := 1           # células
var _gomos := MultiMeshInstance3D.new()
var _rolo: MeshInstance3D
var _desce := -1.0          # s desde que soltaram o rolo; menos que 0 = já está toda estendida

# Pra que lado fica a parede em que ela prende.
func parede() -> Vector3i:
	return Construcao.LADOS[giro - 4]

static func achar_lado(mundo: Mundo, em_cima_de: Vector3i, de: Vector3) -> int:
	var melhor := 0
	var maior := -INF
	for k in 4:
		var d: Vector3i = Construcao.LADOS[k]
		var fora := em_cima_de - d  # a parede fica pro lado d de quem está pendurado
		if not cabe(mundo, fora):
			continue
		var olha := (Vector3(em_cima_de) + Vector3.ONE * 0.5 - de).dot(-Vector3(d))
		if olha > maior:
			maior = olha
			melhor = 4 + k
	return melhor

# Desta célula pra baixo tem buraco que chegue?
static func cabe(mundo: Mundo, p: Vector3i) -> bool:
	for k in MINIMO:
		if not livre(mundo, p + Vector3i.DOWN * k):
			return false
	return true

static func livre(mundo: Mundo, p: Vector3i, menos: Object = null) -> bool:
	var tem: Variant = mundo.ocupados.get(p)
	return p.y >= 0 and mundo.bloco(p) == Mundo.Bloco.AR and (tem == null or tem == menos) and not mundo.selado(p)

func _medir(mundo: Mundo) -> int:
	var n := 1
	while n < MAXIMO and livre(mundo, celula + Vector3i.DOWN * n, self):
		n += 1
	return n

func celulas() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for k in comprida:
		lista.append(celula + Vector3i.DOWN * k)
	return lista

func tapa(_c: Vector3i) -> bool:
	return false

func fincar(mundo: Mundo) -> void:
	comprida = _medir(mundo)
	super(mundo)
	_desenhar()
	if not Eventos.bloco_mudou.is_connected(_ao_mudar):
		Eventos.bloco_mudou.connect(_ao_mudar)

func _ao_mudar(p: Vector3i) -> void:
	if p.x != celula.x or p.z != celula.z or p.y > celula.y or _mundo == null or is_queued_for_deletion():
		return
	var nova := _medir(_mundo)
	if nova == comprida:
		return
	for c in celulas():
		if _mundo.ocupados.get(c) == self:
			_mundo.ocupados.erase(c)
	comprida = nova
	for c in celulas():
		_mundo.ocupados[c] = self
	_desenhar()

func caixa() -> AABB:
	var pra := Vector3(parede())
	var meio := position + pra * NA_PAREDE
	var de_lado := Vector3(absf(pra.z), 0, absf(pra.x)) * (LARGA + 0.08) + pra.abs() * 0.07
	return AABB(meio - de_lado - Vector3.UP * (comprida - 1), de_lado * 2.0 + Vector3.UP * comprida)

func texto_acao() -> String:
	return "" if Jogo.jogador != null and Jogo.jogador.corpo.escada == self else "Recolher a escada"

# Soltou agora: desce desenrolando.
func desenrolar() -> void:
	_desce = 0.0
	_rolo = MeshInstance3D.new()
	_rolo.mesh = rolo()
	_malha.add_child(_rolo)
	_passar(0.0)
	Sons.tocar("estica", position)
	set_process(true)

func _visual() -> void:
	add_to_group("construcao")
	add_child(_malha)
	_malha.rotation.y = atan2(-parede().x, -parede().z) if giro >= 4 else 0.0
	_malha.add_child(_gomos)

func _desenhar() -> void:
	_malha.mesh = _de_cima(not _mundo.solido(celula + parede() + Vector3i.UP))
	_gomos.multimesh = MultiMesh.new()
	_gomos.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_gomos.multimesh.mesh = _gomo()
	_gomos.multimesh.instance_count = comprida
	for k in comprida:
		_gomos.multimesh.set_instance_transform(k, Transform3D(Basis(), Vector3(0, -k, -NA_PAREDE)))
	_gomos.custom_aabb = AABB(Vector3(-0.4, 1 - comprida, -0.6), Vector3(0.8, comprida, 0.6))

func _tem_vida() -> bool:
	return _desce >= 0.0 or _treme > 0.0

func _process(dt: float) -> void:
	super(dt)
	if _desce >= 0.0:
		_passar(dt)

func _passar(dt: float) -> void:
	_desce += dt
	var ate := minf(CAI * _desce * _desce / 2.0 + 0.4, comprida)
	_gomos.multimesh.visible_instance_count = clampi(int(ate), 0, comprida)
	var falta := 1.0 - ate / comprida
	_rolo.position = Vector3(0, 1.0 - ate, -NA_PAREDE + 0.06)
	_rolo.scale = Vector3(1, 0.45 + 0.55 * falta, 0.45 + 0.55 * falta)
	_rolo.rotation.x = -ate / ROLO
	if ate >= comprida:
		_desce = -1.0
		_gomos.multimesh.visible_instance_count = -1
		_rolo.queue_free()
		_rolo = null
		Sons.tocar("quebra_madeira", position + Vector3.DOWN * (comprida - 1))

# Um metro dela, do pé (0) ao alto (1), no plano z = 0: as duas cordas, que emendam no de cima, e os paus amarrados.
static func _gomo() -> ArrayMesh:
	return Molde.pronto(["escada de corda", "gomo"], func() -> Molde:
		var m := Molde.new()
		for lado: float in [-1.0, 1.0]:
			var pontos := PackedVector3Array()
			for k in 5:
				pontos.append(Vector3(lado * LARGA + sin(k * TAU / 4.0) * 0.012, 1.0 - k / 4.0, cos(k * TAU / 4.0) * 0.012))
			Torno.tubo(m, pontos, [0.024, 0.024, 0.024, 0.024, 0.024], 5, [CORDA, CORDA_ESCURA], 0.5)
		for n in DEGRAUS:
			var y := (n + 0.5) / DEGRAUS
			var torto := 0.016 * (1.0 if n % 2 == 0 else -1.0)
			Torno.tubo(m, PackedVector3Array([Vector3(-LARGA - 0.075, y - torto, 0), Vector3(0, y + 0.006, 0.01), Vector3(LARGA + 0.075, y + torto, 0)]), [0.03, 0.036, 0.03], 6, [PAU, PAU_CLARO])
			for lado: float in [-1.0, 1.0]:  # a ponta do pau, e a corda dando a volta nele
				Torno.tubo(m, PackedVector3Array([Vector3(lado * (LARGA + 0.074), y + lado * torto, 0), Vector3(lado * (LARGA + 0.09), y + lado * torto, 0)]), [0.03, 0.0], 6, [PAU_CLARO])
				Torno.tubo(m, PackedVector3Array([Vector3(lado * LARGA - 0.03, y + lado * torto, 0), Vector3(lado * LARGA, y + lado * torto, 0), Vector3(lado * LARGA + 0.03, y + lado * torto, 0)]), [0.036, 0.052, 0.036], 6, [CORDA_ESCURA, CORDA])
		return m).malha()

# O que prende ela: duas estacas fincadas atrás da quina ou, com parede em cima, dois pinos.
static func _de_cima(na_quina: bool) -> ArrayMesh:
	return Molde.pronto(["escada de corda", na_quina], func() -> Molde:
		var m := Molde.new()
		for lado: float in [-1.0, 1.0]:
			var x := lado * LARGA
			if na_quina:
				Torno.tubo(m, PackedVector3Array([Vector3(x, 0.98, -NA_PAREDE), Vector3(x, 1.035, -NA_PAREDE - 0.13), Vector3(x + lado * 0.03, 1.04, -0.74), Vector3(x + lado * 0.05, 1.10, -0.86)]), [0.024, 0.026, 0.026, 0.024], 5, [CORDA, CORDA_ESCURA])
				Torno.tubo(m, PackedVector3Array([Vector3(x + lado * 0.05, 0.96, -0.82), Vector3(x + lado * 0.06, 1.12, -0.89), Vector3(x + lado * 0.07, 1.30, -0.97), Vector3(x + lado * 0.07, 1.34, -0.985)]), [0.05, 0.055, 0.045, 0.0], 6, [PAU, PAU, PAU_CLARO])
				Torno.tubo(m, PackedVector3Array([Vector3(x + lado * 0.055, 1.07, -0.868), Vector3(x + lado * 0.057, 1.105, -0.884), Vector3(x + lado * 0.06, 1.14, -0.898)]), [0.058, 0.078, 0.058], 6, [CORDA_ESCURA, CORDA])
			else:
				Torno.tubo(m, PackedVector3Array([Vector3(x, 0.95, -0.52), Vector3(x, 0.97, -NA_PAREDE + 0.05), Vector3(x, 0.98, -NA_PAREDE + 0.09)]), [0.045, 0.04, 0.0], 6, [PAU, PAU_CLARO])
				Torno.tubo(m, PackedVector3Array([Vector3(x, 0.96, -NA_PAREDE - 0.05), Vector3(x, 0.97, -NA_PAREDE), Vector3(x, 0.98, -NA_PAREDE + 0.04)]), [0.05, 0.072, 0.05], 6, [CORDA_ESCURA, CORDA])
		return m).malha()

# Ela enrolada: o que cai desenrolando, o ícone, e a que fica no chão e na mão.
static func rolo() -> ArrayMesh:
	return Molde.pronto(["escada de corda", "rolo"], func() -> Molde:
		var m := Molde.new()
		for lado: float in [-1.0, 1.0]:
			for volta in 2:  # duas voltas de corda de cada lado, uma por cima da outra
				var pontos := PackedVector3Array()
				var raios := PackedFloat32Array()
				for k in 13:
					var a := TAU * k / 12.0 + volta * 0.4
					pontos.append(Vector3(lado * (LARGA + volta * 0.035), cos(a), sin(a)) * Vector3(1, ROLO - volta * 0.05, ROLO - volta * 0.05))
					raios.append(0.027)
				Torno.tubo(m, pontos, raios, 5, [CORDA, CORDA_ESCURA])
		for n in 7:  # os paus, em volta
			var a := TAU * n / 7.0
			var r := ROLO + 0.012 * (n % 2)
			Torno.tubo(m, PackedVector3Array([Vector3(-LARGA - 0.1, cos(a) * r, sin(a) * r), Vector3(0, cos(a) * (r + 0.01), sin(a) * (r + 0.01)), Vector3(LARGA + 0.1, cos(a) * r, sin(a) * r)]), [0.028, 0.034, 0.028], 6, [PAU, PAU_CLARO])
			for lado: float in [-1.0, 1.0]:
				Torno.tubo(m, PackedVector3Array([Vector3(lado * (LARGA + 0.1), cos(a) * r, sin(a) * r), Vector3(lado * (LARGA + 0.115), cos(a) * r, sin(a) * r)]), [0.028, 0.0], 6, [PAU_CLARO])
		return m).malha()

# Pra sombra de quem vai pôr: ela pendurada, com os três primeiros metros.
static func amostra() -> ArrayMesh:
	return Molde.pronto(["escada de corda", "amostra"], func() -> Molde:
		var m := Molde.new()
		for k in 3:
			for lado: float in [-1.0, 1.0]:
				m.caixa(Vector3(lado * LARGA, 0.5 - k, -NA_PAREDE), Vector3(0.05, 1.0, 0.05), CORDA)
			for n in DEGRAUS:
				m.caixa(Vector3(0, (n + 0.5) / DEGRAUS - k, -NA_PAREDE), Vector3(LARGA * 2.0 + 0.15, 0.07, 0.07), PAU)
		return m).malha()
