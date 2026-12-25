extends RefCounted
class_name PoseDeRolar
# A cambalhota do boneco: encolhe, dá a volta encostado no chão e levanta. Tem relógio próprio: interrompida, termina a volta.

# quando (0 a 1), giro da volta (0 a 1), encolhido (0 a 1)
const QUADROS := [[0.0, 0.0, 0.0], [0.16, 0.1, 0.75], [0.34, 0.36, 1.0], [0.6, 0.74, 1.0], [0.8, 0.94, 0.7], [1.0, 1.0, 0.0]]
const EXTRA_S := 0.08   # levanta um tantinho depois de parar de andar
# encolhido: ângulos em x (braço e perna pra frente é negativo) e quanto abrem pro lado
const TRONCO := 0.95
const CABECA := 0.75
const COXA := -2.15
const JOELHO := 2.25
const BRACO := -1.35
const COTOVELO := -1.75
const EIXO := Vector3(0, 0.98, 0.16)   # o meio da bola, no boneco em pé

var giro := 0.0          # da volta inteira, 0 a 1
var encolhe := 0.0
var sentido := 1.0       # -1 = de costas
var _p := 1.0
var _numero := 0

func ativa() -> bool:
	return _p < 1.0

# Quanto o corpo está embaixo: desce depressa e levanta devagar. É o que a câmera da 1ª pessoa usa.
func embaixo() -> float:
	return smoothstep(0.0, 0.3, _p) * (1.0 - smoothstep(0.5, 1.0, _p))

func passar(dt: float, rola: Rolamento) -> void:
	if rola == null:
		return
	if rola.numero != _numero:
		_numero = rola.numero
		_p = 0.0
		sentido = -1.0 if rola.de_costas else 1.0
	_p = minf(1.0, _p + dt / (Rolamento.DURA + EXTRA_S))
	var i := 0
	while i < QUADROS.size() - 2 and _p >= QUADROS[i + 1][0]:
		i += 1
	var u: float = (_p - QUADROS[i][0]) / (QUADROS[i + 1][0] - QUADROS[i][0])
	giro = lerpf(QUADROS[i][1], QUADROS[i + 1][1], u)
	encolhe = lerpf(QUADROS[i][2], QUADROS[i + 1][2], smoothstep(0.0, 1.0, u))

# Por cima da pose de andar.
func vestir(b: Boneco) -> void:
	var e := encolhe
	b.tronco.rotation = b.tronco.rotation.lerp(Vector3(TRONCO, 0, 0), e)
	b.cabeca.rotation = b.cabeca.rotation.lerp(Vector3(CABECA, 0, 0), e)
	for i in 2:
		var fora := 1.0 if i == 0 else -1.0
		b.pernas[i].rotation = b.pernas[i].rotation.lerp(Vector3(COXA + fora * 0.12, 0, fora * 0.08), e)
		b.joelhos[i].rotation.x = lerpf(b.joelhos[i].rotation.x, JOELHO, e)
		b.bracos[i].rotation = b.bracos[i].rotation.lerp(Vector3(BRACO, 0, fora * 0.12), e)
		b.cotovelos[i].rotation.x = lerpf(b.cotovelos[i].rotation.x, COTOVELO, e)
	var volta := Basis(Vector3.RIGHT, giro * TAU * sentido)
	b.corpo.transform = Transform3D(volta, b.corpo.position + EIXO - volta * EIXO)
	b.corpo.position.y -= _mais_baixo(b) * minf(1.0, e * 5.0)
	_deitar(b, b.mao, b.cotovelos[1], b.ferramenta, -1.0)
	_deitar(b, b.na_esquerda.get_parent(), b.cotovelos[0], b.na_esquerda, 1.0)

# O cabo fica no eixo da volta, pra fora: assim a lâmina gira no lugar e não entra no chão.
func _deitar(b: Boneco, pulso: Node3D, cotovelo: Node3D, item: MeshInstance3D, fora: float) -> void:
	if item.mesh == null:
		return
	var no_braco := (b.tronco.basis * (cotovelo.get_parent() as Node3D).basis * cotovelo.basis).orthonormalized()
	var cabo := Vector3(fora, 0, 0)
	var fio := Vector3(0, 0, 1)
	var quer := no_braco.inverse() * Basis(fio, cabo, fio.cross(cabo)) * item.basis.orthonormalized().inverse()
	pulso.quaternion = pulso.quaternion.slerp(Quaternion(quer.orthonormalized()), minf(1.0, encolhe * 1.6))

# A altura da parte mais baixa: é ela que encosta no chão. O que está na mão não conta.
func _mais_baixo(b: Boneco) -> float:
	var y := INF
	for no: Node3D in [b.tronco, b.cabeca] + b.bracos + b.cotovelos + b.pernas + b.joelhos:
		var onde := b.corpo.transform
		var cadeia: Array[Node3D] = []
		var pai := no
		while pai != b.corpo:
			cadeia.push_front(pai)
			pai = pai.get_parent()
		for elo in cadeia:
			onde *= elo.transform
		var caixa := (no.get_child(0) as MeshInstance3D).get_aabb()
		for k in 8:
			y = minf(y, (onde * caixa.get_endpoint(k)).y)
	return y
