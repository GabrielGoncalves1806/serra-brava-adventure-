extends RefCounted
class_name Trilhos
# O trilho da mina: que células se ligam, o desenho de todos os de uma sala numa malha só, e o caminho que um carrinho faz neles.

const LADOS: Array[Vector3i] = [Vector3i.FORWARD, Vector3i.RIGHT, Vector3i.BACK, Vector3i.LEFT]
const LETRAS := ["=", "V", "K", "P", "D", "F"]   # as que têm trilho embaixo
const BITOLA := 0.33                              # do meio até cada ferro
const FERRO := "#8b929b"
const PAU := ["#583822", "#4c301d", "#63432a"]

# Os lados de uma célula que têm trilho.
static func ligas(tem: Dictionary, c: Vector3i) -> Array[Vector3i]:
	return LADOS.filter(func(l: Vector3i) -> bool: return tem.has(c + l))

# tem: célula -> letra. O zero da malha é o canto do mundo de `de`.
static func malha(tem: Dictionary, de: Vector3i) -> ArrayMesh:
	var m := Molde.new()
	for c: Vector3i in tem:
		var meio := Vector3(c - de) + Vector3(0.5, 0, 0.5)
		var l := ligas(tem, c)
		if l.size() == 2 and l[0] != -l[1]:
			_curva(m, meio, l[0], l[1])
		else:
			if l.is_empty() or l.has(Vector3i.LEFT) or l.has(Vector3i.RIGHT):
				_reta(m, meio, Vector3.RIGHT, c)
			if l.has(Vector3i.FORWARD) or l.has(Vector3i.BACK):
				_reta(m, meio, Vector3.BACK, c)
		if tem[c] == "F":
			_para_choque(m, meio, -Vector3(l[0]) if not l.is_empty() else Vector3.BACK)
	return m.malha()

static func _reta(m: Molde, meio: Vector3, eixo: Vector3, c: Vector3i) -> void:
	var lado := eixo.cross(Vector3.UP)
	var giro := Basis(lado, Vector3.UP, -eixo)
	for k: float in [-0.26, 0.24]:
		m.caixa(meio + eixo * k + Vector3(0, 0.035, 0), Vector3(1.02, 0.07, 0.2), Color(PAU[posmod(c.x * 3 + c.z * 5 + int(k > 0), 3)]), giro * Basis(Vector3.UP, 0.05 * (posmod(c.x + c.z * 2, 3) - 1)))
	for s: float in [-1.0, 1.0]:
		m.caixa(meio + lado * BITOLA * s + Vector3(0, 0.1, 0), Vector3(0.08, 0.08, 1.0), Color(FERRO), giro)

# Um quarto de volta, em torno do canto entre os dois lados.
static func _curva(m: Molde, meio: Vector3, a: Vector3i, b: Vector3i) -> void:
	var canto := meio + (Vector3(a) + Vector3(b)) * 0.5
	var de := -Vector3(b)
	var ate := -Vector3(a)
	for k in 3:  # os dormentes, em leque
		var d := de.slerp(ate, (k + 0.5) / 3.0)
		m.caixa(canto + d * 0.5 + Vector3(0, 0.035, 0), Vector3(0.17, 0.07, 0.98), Color(PAU[k]), Basis(d.cross(Vector3.UP), Vector3.UP, -d))
	for raio: float in [0.5 - BITOLA, 0.5 + BITOLA]:
		for k in 4:
			var p := de.slerp(ate, k / 4.0) * raio
			var q := de.slerp(ate, (k + 1) / 4.0) * raio
			m.viga(canto + p + Vector3(0, 0.1, 0), canto + q + Vector3(0, 0.1, 0), 0.08, 0.08, Color(FERRO))

# O fim da linha: dois paus e uma travessa com chapa.
static func _para_choque(m: Molde, meio: Vector3, fora: Vector3) -> void:
	var lado := fora.cross(Vector3.UP)
	for s: float in [-1.0, 1.0]:
		m.caixa(meio + lado * 0.36 * s + fora * 0.3 + Vector3(0, 0.4, 0), Vector3(0.18, 0.8, 0.18), Color(PAU[2]))
	m.caixa(meio + fora * 0.2 + Vector3(0, 0.62, 0), Vector3(1.06, 0.26, 0.2) if absf(fora.z) > 0.5 else Vector3(0.2, 0.26, 1.06), Color(PAU[0]))
	for s: float in [-1.0, 1.0]:
		m.caixa(meio + lado * 0.3 * s + fora * 0.08 + Vector3(0, 0.62, 0), Vector3(0.18, 0.2, 0.1) if absf(fora.z) > 0.5 else Vector3(0.1, 0.2, 0.18), Color("#b0301f"))

# Por onde um carrinho vai saindo de `de`: segue até a ponta da linha. vira = pra onde o desvio está virado: célula -> lado. A primeira célula é a de onde sai.
static func caminho(tem: Dictionary, de: Vector3i, vira: Dictionary) -> Array[Vector3i]:
	var lista: Array[Vector3i] = [de]
	var veio := Vector3i.ZERO
	for passo in tem.size() * 2:
		var aqui := lista[-1]
		var pra := ligas(tem, aqui).filter(func(l: Vector3i) -> bool: return l != -veio)
		if pra.is_empty() or tem[aqui] == "F" and passo > 0:
			break
		if vira.has(aqui):
			pra = [vira[aqui]] if vira[aqui] in pra else []
			if pra.is_empty():
				break
		veio = veio if veio in pra and not vira.has(aqui) else pra[0]
		if lista.has(aqui + veio):
			break
		lista.append(aqui + veio)
	return lista
