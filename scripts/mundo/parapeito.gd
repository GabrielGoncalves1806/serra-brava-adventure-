extends RefCounted
class_name Parapeito
# Grade de pontas de gelo, da altura de quem olha: não se pula nem se passa, mas pelos vãos se vê o que está embaixo. São dois blocos, um em cima do outro.

const LADOS := Telhas.LADOS
const CORES := ["#c9f2fc", "#9fdcf0", "#7cc3de", "#aee4f5"]

static func _cor(k: int) -> Color:
	return Color(Color(CORES[k % 4]), Mundo.Bloco.NEVE / 255.0)

# A célula inteira: entre uma ponta e outra o corpo não cabe.
static func caixas(_v: PackedByteArray) -> Array[AABB]:
	return [AABB(Vector3.ZERO, Vector3.ONE)]

# Pra onde a grade segue: outro pedaço dela, ou a parede.
static func bracos(v: PackedByteArray) -> Array:
	return range(4).filter(func(s: int) -> bool: return Telhas._la(v, LADOS[s]) == Formas.PARAPEITO or MalhaChunk._tapa(Telhas._la(v, LADOS[s])))

static func molde(v: PackedByteArray) -> Molde:
	var embaixo := Telhas._la(v, Vector3i.DOWN) == Formas.PARAPEITO
	var lados := bracos(v)
	var pisa := [] if embaixo else range(4).filter(func(s: int) -> bool: return not lados.has(s) and MalhaChunk._tapa(Telhas._la(v, LADOS[s] + Vector3i.DOWN)))
	return Molde.pronto(["parapeito", embaixo, lados, pisa], _fazer.bind(embaixo, lados, pisa))

# pisa = os lados em que há chão: ali o pé da grade encosta na beirada dele.
static func _fazer(de_cima: bool, lados: Array, pisa: Array) -> Molde:
	var m := Molde.new()
	if de_cima:
		_ponta(m, Vector3(0.5, 0, 0.5), 0.17, Vector3(0.53, 0.86, 0.48), 0.0)
		return m
	_ponta(m, Vector3(0.5, 0, 0.5), 0.24, Vector3(0.5, 1.0, 0.5), 0.17)
	for s: int in lados:
		var d := Vector3(LADOS[s])
		var pro_lado := Vector3(d.z, 0, d.x).abs()
		m.caixa(Vector3(0.5, 0.15, 0.5) + d * 0.25, d.abs() * 0.5 + pro_lado * 0.5 + Vector3.UP * 0.3, _cor(1))
		m.caixa(Vector3(0.5, 0.36, 0.5) + d * 0.25, d.abs() * 0.5 + pro_lado * 0.26 + Vector3.UP * 0.12, _cor(0))
		_ponta(m, Vector3(0.5, 0.3, 0.5) + d * 0.34 + pro_lado * 0.08, 0.09, Vector3(0.5, 0.74, 0.5) + d * 0.36, 0.0)
	for s: int in pisa:
		var d := Vector3(LADOS[s])
		m.caixa(Vector3(0.5, 0.06, 0.5) + d * 0.36, d.abs() * 0.28 + Vector3(d.z, 0, d.x).abs() + Vector3.UP * 0.12, _cor(2))
	return m

# Um cristal de quatro lados, do pé até o topo; raio 0 em cima = bico.
static func _ponta(m: Molde, pe: Vector3, raio: float, topo: Vector3, raio_topo: float) -> void:
	for k in 4:
		var a := Vector3(cos(k * PI / 2.0 + 0.5), 0, sin(k * PI / 2.0 + 0.5))
		var b := Vector3(cos((k + 1) * PI / 2.0 + 0.5), 0, sin((k + 1) * PI / 2.0 + 0.5))
		m.triangulo(pe + b * raio, pe + a * raio, topo + a * raio_topo, _cor(k))
		if raio_topo > 0.0:
			m.triangulo(pe + b * raio, topo + a * raio_topo, topo + b * raio_topo, _cor(k))
