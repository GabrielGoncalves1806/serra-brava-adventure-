extends RefCounted
class_name Vidraca
# Vidro e janela: caixilho fino no meio da parede, que se junta com o do lado. O vidro mesmo não se desenha, só o reflexo dele:
# transparência na frente da câmera é o que mais pesa no celular.

const CAIXILHO := "#4f331f"
const REFLEXO := "#e6f3fb"
const FOLHA := Carpintaria.FOLHA
const FINO := 0.07
const LADOS := Telhas.LADOS

# Pra que lado fica a rua: o que não tem telhado em cima ou, sem telhado ainda, o que não dá em outra parede. Empatou, pra longe de quem põe.
static func rua(mundo: Mundo, p: Vector3i, olha: int) -> int:
	var no_x := _segura(mundo, p, 0) + _segura(mundo, p, 1)
	var no_z := _segura(mundo, p, 2) + _segura(mundo, p, 3)
	var par := [2, 3] if no_x > no_z or no_x == no_z and olha >= 2 else [0, 1]
	var notas := par.map(func(s: int) -> int:
		var nota := 2 if mundo.coberto(Vector3(p + LADOS[s])) else 0
		for n in range(1, 16):
			if Formas.de_obra(mundo.bloco(p + LADOS[s] * n)) or Formas.de_obra(mundo.bloco(p + LADOS[s] * n + Vector3i.DOWN)):
				return nota + 1
		return nota)
	if notas[0] == notas[1]:
		return olha if par.has(olha) else par[0]
	return par[0] if notas[0] < notas[1] else par[1]

static func _segura(mundo: Mundo, p: Vector3i, s: int) -> int:
	var id := mundo.bloco(p + LADOS[s])
	return 1 if MalhaChunk._tapa(id) or _vidro(id) else 0

static func _vidro(id: int) -> bool:
	return id >= Formas.VIDRO and id < Formas.JANELA + 4

static func _cor(c: String) -> Color:
	return Color(Color(c), Vigamento.PELE / 255.0)

# Pra que lados o vidro vai: os que têm parede ou outro vidro.
static func bracos(v: PackedByteArray) -> Array:
	if v[13] >= Formas.JANELA:
		return [2, 3] if v[13] - Formas.JANELA < 2 else [0, 1]
	var lista := []
	for s in 4:
		var id := Telhas._la(v, LADOS[s])
		if MalhaChunk._tapa(id) or _vidro(id):
			lista.append(s)
	for par: Array in [[0, 1], [2, 3]]:  # no meio de uma parede, só ao longo dela
		if lista.has(par[0]) and lista.has(par[1]) and lista.any(func(s: int) -> bool: return not par.has(s) and not _vidro(Telhas._la(v, LADOS[s]))):
			return par
	if lista.size() == 1:
		lista.append(lista[0] ^ 1)
	return lista if not lista.is_empty() else [0, 1]

static func caixas(v: PackedByteArray) -> Array[AABB]:
	var lista: Array[AABB] = []
	for s: int in bracos(v):
		var meia := AABB(Vector3(0.4, 0, 0.4), Vector3(0.2, 1, 0.2))
		lista.append(meia.expand(Vector3(0.4, 0, 0.4) + Vector3(LADOS[s]) * 0.4).expand(Vector3(0.6, 1, 0.6) + Vector3(LADOS[s]) * 0.4))
	return lista

static func molde(v: PackedByteArray) -> Molde:
	var lados := bracos(v)
	var acaba := lados.map(func(s: int) -> bool: return not _vidro(Telhas._la(v, LADOS[s])))
	var em_cima := not _vidro(Telhas._la(v, Vector3i.UP))
	var embaixo := not _vidro(Telhas._la(v, Vector3i.DOWN))
	var toras := lados.any(func(s: int) -> bool: return Telhas._la(v, LADOS[s]) == Mundo.Bloco.TRONCO)  # a tora é redonda: a folha fica mais pra fora
	var folhas := lados.map(func(s: int) -> bool: return MalhaChunk._tapa(Telhas._la(v, LADOS[s])))  # sem parede do lado não tem onde ela encostar: ia tapar a porta
	return Molde.pronto(["vidro", v[13], lados, acaba, folhas, em_cima, embaixo, toras], func() -> Molde: return _fazer(v[13], lados, acaba, folhas, em_cima, embaixo, 0.71 if toras else 0.62))

static func _fazer(id: int, lados: Array, acaba: Array, folhas: Array, em_cima: bool, embaixo: bool, longe: float) -> Molde:
	var m := Molde.new()
	var cor := _cor(CAIXILHO)
	var meio := Vector3.ONE * 0.5
	var janela := id >= Formas.JANELA
	for n in lados.size():
		var d := Vector3(LADOS[lados[n]])
		var grosso := Vector3.ONE * FINO
		var barra := d.abs() * 0.5 + (Vector3.ONE - d.abs()) * FINO
		for y: float in ([1.0 - FINO / 2.0] if em_cima else []) + ([FINO / 2.0] if embaixo else []) + ([0.5] if janela else []):
			m.caixa(Vector3(0.5, y, 0.5) + d * 0.25, Vector3(barra.x, FINO, barra.z), cor)
		if acaba[n]:
			m.caixa(meio + d * (0.5 - FINO / 2.0), Vector3(grosso.x, 1.0, grosso.z), cor)
		_reflexo(m, d, n)
	if janela or lados.size() != 2 or lados[0] / 2 != lados[1] / 2:
		m.caixa(meio, Vector3(FINO, 1.0, FINO), cor)
	if janela:
		var fora := Vector3(LADOS[id - Formas.JANELA])
		for n in 2:
			var d := Vector3(LADOS[lados[n]])
			if folhas[n]:  # a folha de madeira, aberta e encostada na parede da rua
				var larga := d.abs() * 0.44 + fora.abs() * 0.05
				var c := meio + d * 0.76 + fora * longe
				m.caixa(c, Vector3(larga.x, 1.06, larga.z), _cor(FOLHA[0]))
				for y: float in [-0.34, 0.34]:
					m.caixa(c + fora * 0.035 + Vector3.UP * y, Vector3(larga.x if larga.x > 0.1 else 0.04, 0.1, larga.z if larga.z > 0.1 else 0.04), _cor(FOLHA[1]))
	return m

# Dois riscos claros, tortos, dos dois lados.
static func _reflexo(m: Molde, d: Vector3, n: int) -> void:
	if n > 0:
		return
	for r: Array in [[0.12, 0.09], [0.29, 0.04]]:
		var a: Vector3 = Vector3(0.5, 0.62, 0.5) + d * r[0]
		var sobe := d * 0.16 + Vector3.UP * 0.24
		var largo: Vector3 = d * r[1]
		m.quadro(a + sobe, a + sobe + largo, a + largo, a, Color(Color(REFLEXO), Mundo.Bloco.COBRE / 255.0))
		m.quadro(a, a + largo, a + sobe + largo, a + sobe, Color(Color(REFLEXO), Mundo.Bloco.COBRE / 255.0))
