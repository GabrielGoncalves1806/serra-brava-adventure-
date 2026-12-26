extends RefCounted
class_name Estaleiro
# O desenho do barco: casco de tábuas sobrepostas, dois bancos e a proa alta. A frente é +Z e o zero é a linha da água.

const TABUA := ["#b98a55", "#a97a47", "#c69862"]
const DENTRO := "#8f6a40"
const VIGA := "#6f472a"
const FERRO := "#5f6973"
const FORQUETA := Vector3(0.74, 0.50, 0.22)  # onde o remo se apoia
const CABO := 0.50         # m do apoio até a mão
const PA := 1.35           # e até a ponta da pá
# z, meia largura embaixo e em cima, y embaixo e em cima. Da popa pra proa.
const CAVERNAS := [[-1.45, 0.40, 0.54, 0.02, 0.56], [-0.85, 0.52, 0.70, -0.09, 0.50], [0.0, 0.56, 0.76, -0.12, 0.47], [0.75, 0.46, 0.66, -0.09, 0.52],
	[1.30, 0.24, 0.42, 0.02, 0.64], [1.72, 0.04, 0.10, 0.26, 0.84]]
const CHAO := 0.12         # y do piso: a água tem que ficar embaixo dele
const FILEIRAS := 3

static var _casco: ArrayMesh
static var _remo: ArrayMesh

static func casco() -> ArrayMesh:
	if _casco == null:
		_casco = _fazer()
	return _casco

# Deitado pro +X, com o zero no apoio.
static func remo() -> ArrayMesh:
	if _remo == null:
		_remo = Malha.voxels([[CABO + 0.95, 0.055, 0.055, (0.95 - CABO) / 2.0, 0, 0, "#a97a47"], [0.20, 0.075, 0.075, -CABO + 0.06, 0, 0, VIGA],
			[0.46, 0.035, 0.19, PA - 0.23, 0, 0, "#c69862"], [0.10, 0.07, 0.10, 0.0, 0, 0, FERRO]])
	return _remo

# Um ponto do costado: k = qual caverna, f = 0 embaixo e 1 em cima.
static func _ponto(k: int, f: float, lado: float, folga := 0.0) -> Vector3:
	var c: Array = CAVERNAS[k]
	return Vector3(lado * maxf(0.0, lerpf(c[1], c[2], f) + folga), lerpf(c[3], c[4], f), c[0])

# Meia largura do casco na altura do piso: o que falta pra ele encostar no costado.
static func _meia_no_piso(k: int) -> float:
	var c: Array = CAVERNAS[k]
	return maxf(0.04, lerpf(c[1], c[2], clampf((CHAO - c[3]) / (c[4] - c[3]), 0.0, 1.0)))

# Na proa o casco é mais alto que o piso, e ele sobe junto.
static func _piso(k: int) -> float:
	return maxf(CHAO, CAVERNAS[k][3] + 0.03)

static func _quadro(m: Malha, a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color, pra: Vector3) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 0.000001:
		normal = (d - a).cross(c - a)
	if normal.dot(pra) < 0.0:
		m.quadro([d, c, b, a], -normal.normalized(), [cor, cor, cor, cor])
	else:
		m.quadro([a, b, c, d], normal.normalized(), [cor, cor, cor, cor])

static func _caixa(m: Malha, tam: Vector3, onde: Vector3, cor: String, giro := Basis.IDENTITY) -> void:
	for f: Dictionary in MalhaChunk.FACES:
		m.face(-tam / 2.0, tam, f, Color(cor), giro, onde)

static func _fazer() -> ArrayMesh:
	var m := Malha.new()
	for lado: float in [1.0, -1.0]:
		var fora := Vector3(lado, -0.2, 0)
		for k in CAVERNAS.size() - 1:
			for n in FILEIRAS:
				var de := n / float(FILEIRAS)
				var ate := (n + 1) / float(FILEIRAS)
				var cor := Color(TABUA[(n + (1 if lado > 0 else 2)) % 3])
				# cada tábua passa um dedo por cima da de baixo
				_quadro(m, _ponto(k, ate, lado), _ponto(k + 1, ate, lado), _ponto(k + 1, de, lado, 0.03), _ponto(k, de, lado, 0.03), cor, fora)
				if n > 0:
					_quadro(m, _ponto(k, de, lado, 0.03), _ponto(k + 1, de, lado, 0.03), _ponto(k + 1, de, lado), _ponto(k, de, lado), cor.darkened(0.35), Vector3.DOWN)
			_quadro(m, _ponto(k, 1.0, lado, -0.05), _ponto(k + 1, 1.0, lado, -0.05), _ponto(k + 1, 0.0, lado, -0.03), _ponto(k, 0.0, lado, -0.03), Color(DENTRO), -fora)
			# a borda, mais larga que o costado
			var a := _ponto(k, 1.0, lado, 0.035)
			var b := _ponto(k + 1, 1.0, lado, 0.035)
			var c := _ponto(k + 1, 1.0, lado, -0.075)
			var d := _ponto(k, 1.0, lado, -0.075)
			var alto := Vector3(0, 0.05, 0)
			_quadro(m, a + alto, b + alto, c + alto, d + alto, Color(VIGA).lightened(0.08), Vector3.UP)
			_quadro(m, a + alto, b + alto, b - alto * 0.6, a - alto * 0.6, Color(VIGA), fora)
			_quadro(m, d + alto, c + alto, c - alto * 0.6, d - alto * 0.6, Color(VIGA).darkened(0.1), -fora)
	for k in CAVERNAS.size() - 1:
		_quadro(m, _ponto(k, 0, -1.0), _ponto(k + 1, 0, -1.0), _ponto(k + 1, 0, 1.0), _ponto(k, 0, 1.0), Color(TABUA[1]).darkened(0.25), Vector3.DOWN)
	# o piso, em três tábuas corridas
	for n in 3:
		for k in CAVERNAS.size() - 1:
			var a := _meia_no_piso(k)
			var b := _meia_no_piso(k + 1)
			var de := n / 3.0 * 2.0 - 1.0
			var ate := (n + 1) / 3.0 * 2.0 - 1.0 - 0.03
			_quadro(m, Vector3(a * de, _piso(k), CAVERNAS[k][0]), Vector3(b * de, _piso(k + 1), CAVERNAS[k + 1][0]), Vector3(b * ate, _piso(k + 1), CAVERNAS[k + 1][0]), Vector3(a * ate, _piso(k), CAVERNAS[k][0]),
				Color(DENTRO).lightened(0.06 * n), Vector3.UP)
	for k in CAVERNAS.size() - 1:  # e o escuro entre elas, senão se vê a água
		var a := _meia_no_piso(k)
		var b := _meia_no_piso(k + 1)
		_quadro(m, Vector3(-a, _piso(k) - 0.012, CAVERNAS[k][0]), Vector3(-b, _piso(k + 1) - 0.012, CAVERNAS[k + 1][0]), Vector3(b, _piso(k + 1) - 0.012, CAVERNAS[k + 1][0]), Vector3(a, _piso(k) - 0.012, CAVERNAS[k][0]), Color(VIGA).darkened(0.3), Vector3.UP)
	# popa fechada, por fora e por dentro
	var popa := [_ponto(0, 1.0, -1.0), _ponto(0, 1.0, 1.0), _ponto(0, 0.0, 1.0), _ponto(0, 0.0, -1.0)]
	_quadro(m, popa[0], popa[1], popa[2], popa[3], Color(TABUA[0]), Vector3.FORWARD)
	var recua := Vector3(0, 0, 0.06)
	_quadro(m, popa[0] + recua, popa[1] + recua, popa[2] + recua, popa[3] + recua, Color(DENTRO), Vector3.BACK)
	_caixa(m, Vector3(1.16, 0.07, 0.12), Vector3(0, 0.60, -1.43), VIGA)
	# quilha, roda de proa e argola
	_caixa(m, Vector3(0.09, 0.62, 0.13), Vector3(0, 0.66, 1.72), VIGA, Basis(Vector3.RIGHT, 0.42))
	_caixa(m, Vector3(0.13, 0.13, 0.17), Vector3(0, 0.98, 1.86), TABUA[2], Basis(Vector3.RIGHT, 0.42))
	_caixa(m, Vector3(0.08, 0.06, 2.6), Vector3(0, -0.12, -0.05), VIGA)
	# bancos: o de quem rema e o da proa
	_caixa(m, Vector3(1.30, 0.06, 0.32), Vector3(0, 0.36, -0.46), TABUA[2])
	_caixa(m, Vector3(1.06, 0.06, 0.26), Vector3(0, 0.40, 0.82), TABUA[0])
	_caixa(m, Vector3(0.10, 0.24, 0.20), Vector3(0, 0.23, -0.46), VIGA)
	for lado: float in [1.0, -1.0]:  # as forquetas
		_caixa(m, Vector3(0.05, 0.14, 0.05), Vector3(lado * FORQUETA.x, FORQUETA.y + 0.02, FORQUETA.z + 0.07), FERRO)
		_caixa(m, Vector3(0.05, 0.14, 0.05), Vector3(lado * FORQUETA.x, FORQUETA.y + 0.02, FORQUETA.z - 0.07), FERRO)
	return m.fechar()
