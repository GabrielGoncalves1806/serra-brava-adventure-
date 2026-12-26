extends RefCounted
class_name Arcos
# O arco fecha o vão por cima. Entre duas paredes vira uma volta inteira; em fila, cada ponta é meia volta e o meio é verga.

const LADOS := Telhas.LADOS
const ALTURA := 0.74   # até onde a volta sobe na célula
const PASSOS := 5      # por meia volta
const ADUELA := 0.16   # largura da pedra clara que acompanha a volta

static func _arco(id: int) -> bool:
	return id in [Formas.ARCO, Formas.ARCO + 1]

# [lado de cá, lado de lá] do vão, com o número de LADOS: pra onde ele tem parede ou outro arco.
static func rumo(v: PackedByteArray) -> Array:
	var conta := func(s: int) -> int:
		var id := Telhas._la(v, LADOS[s])
		return 2 if _arco(id) else (3 if MalhaChunk._tapa(id) else (1 if Esteios._pilar(id) else 0))
	return [0, 1] if conta.call(0) + conta.call(1) >= conta.call(2) + conta.call(3) else [2, 3]

# Os lados em que a volta desce: os que não têm outro arco.
static func pes(v: PackedByteArray) -> Array:
	return rumo(v).filter(func(s: int) -> bool: return not _arco(Telhas._la(v, LADOS[s])))

static func caixas(v: PackedByteArray) -> Array[AABB]:
	var lista: Array[AABB] = [AABB(Vector3(0, 0.5, 0), Vector3(1, 0.5, 1))]
	for s: int in pes(v):
		var d := Vector3(LADOS[s])
		var fino := Vector3.ONE - d.abs() * 0.8
		lista.append(AABB(Vector3(0.5, 0, 0.5) + d * 0.4 - Vector3(fino.x, 0, fino.z) / 2.0, Vector3(fino.x, 0.5, fino.z)))
	return lista

static func molde(v: PackedByteArray) -> Molde:
	var r := rumo(v)
	var p := pes(v)
	var tampa := [not MalhaChunk._tapa(Telhas._la(v, Vector3i.UP)), not MalhaChunk._tapa(Telhas._la(v, LADOS[r[0]])) and p.has(r[0]), not MalhaChunk._tapa(Telhas._la(v, LADOS[r[1]])) and p.has(r[1])]
	return Molde.pronto(["arco", v[13], r, p, tampa], _fazer.bind(v[13], r, p, tampa))

# A altura da volta em t, de 0 (o lado r[1]) a 1 (o lado r[0]).
static func _volta(t: float, desce_la: bool, desce_ca: bool) -> float:
	var x := 1.0
	if desce_la and desce_ca:
		x = minf(t, 1.0 - t) * 2.0
	elif desce_la:
		x = t
	elif desce_ca:
		x = 1.0 - t
	return ALTURA * sqrt(maxf(0.0, 1.0 - (1.0 - x) * (1.0 - x)))

static func _fazer(id: int, r: Array, p: Array, tampa: Array) -> Molde:
	var m := Molde.new()
	var de := Formas.material(id)
	var ao := Vector3(LADOS[r[0]])        # do lado r[1] pro r[0]
	var fora := Vector3(ao.z, 0, ao.x)    # as duas faces da parede
	var cor := MalhaChunk._cor_bloco(de, Vector3.RIGHT)
	cor.a8 = Formas.pele(de, true)
	var clara := Color(Color((Vigamento.DE_PEDRA if de == Mundo.Bloco.TIJOLO else Vigamento.DE_CAL)[1]), Vigamento.PELE / 255.0)
	var no := func(t: float, y: float, z: float) -> Vector3: return Vector3(0.5, y, 0.5) + ao * (t - 0.5) + fora * z
	var n := PASSOS * 2 if p.size() == 2 else (PASSOS if p.size() == 1 else 1)
	for k in n:
		var t0 := float(k) / n
		var t1 := float(k + 1) / n
		var y0 := _volta(t0, p.has(r[1]), p.has(r[0]))
		var y1 := _volta(t1, p.has(r[1]), p.has(r[0]))
		for lado: float in [0.5, -0.5]:
			_quadro(m, [no.call(t0, 1.0, lado), no.call(t1, 1.0, lado), no.call(t1, y1, lado), no.call(t0, y0, lado)], fora * lado, cor)
			var z := lado * 1.1  # a pedra da volta, um dedo pra fora
			var a0 := minf(1.0, y0 + ADUELA)
			var a1 := minf(1.0, y1 + ADUELA)
			_quadro(m, [no.call(t0, a0, z), no.call(t1, a1, z), no.call(t1, y1, z), no.call(t0, y0, z)], fora * lado, clara.darkened(0.06 * (k % 2)))
			_quadro(m, [no.call(t0, a0, lado), no.call(t1, a1, lado), no.call(t1, a1, z), no.call(t0, a0, z)], Vector3.UP, clara)
		_quadro(m, [no.call(t0, y0, -0.55), no.call(t1, y1, -0.55), no.call(t1, y1, 0.55), no.call(t0, y0, 0.55)], Vector3.DOWN + ao * (y1 - y0) / (t1 - t0), clara.darkened(0.12))
	if tampa[0]:
		_quadro(m, [no.call(0.0, 1.0, -0.5), no.call(1.0, 1.0, -0.5), no.call(1.0, 1.0, 0.5), no.call(0.0, 1.0, 0.5)], Vector3.UP, cor)
	for s: int in [0, 1]:
		if tampa[1 + s]:
			var t := 1.0 - s
			_quadro(m, [no.call(t, 1.0, -0.5), no.call(t, 1.0, 0.5), no.call(t, 0.0, 0.5), no.call(t, 0.0, -0.5)], ao * (1.0 if s == 0 else -1.0), cor)
	return m

# Quatro pontos em volta, virados pra `pra`.
static func _quadro(m: Molde, q: Array, pra: Vector3, cor: Color) -> void:
	if ((q[2] - q[0]) as Vector3).cross(q[1] - q[0]).dot(pra) < 0.0:
		q.reverse()
	m.quadro(q[0], q[1], q[2], q[3], cor)
