extends RefCounted
class_name Torno
# Formas em curva pra um Molde, de faces retas e poucos lados: o tubo que segue um caminho e afunila (raiz, perna, fio), e o que gira em volta de um eixo (casulo, chapéu, barriga). Cada face tem o seu tom.

const VARIA := 0.07  # quanto o tom muda de uma face pra outra

static func _tom(cor: Color, k: int) -> Color:
	var q := (posmod(k * 7919 + (k / 3) * 104729, 11) / 10.0 - 0.5) * 2.0 * VARIA
	return cor.lightened(q) if q > 0 else cor.darkened(-q)

# Um tubo pelos pontos, com um raio em cada. As pontas de raio 0 fecham em bico. torce = rad que ele gira por ponto; cores = uma por ponto, ou uma só. pinta = (meio da face, pra onde ela olha, cor) -> Color, pra musgo só em cima, por exemplo.
static func tubo(m: Molde, pontos: PackedVector3Array, raios: PackedFloat32Array, lados: int, cores: Array, torce := 0.0, pinta := Callable()) -> void:
	var n := pontos.size()
	var pra_cima := Vector3.UP if absf((pontos[1] - pontos[0]).normalized().y) < 0.9 else Vector3.RIGHT
	var antes: Array[Vector3] = []
	for k in n:
		var rumo := (pontos[mini(k + 1, n - 1)] - pontos[maxi(k - 1, 0)]).normalized()
		var lado := rumo.cross(pra_cima).normalized()
		pra_cima = lado.cross(rumo).normalized()  # o mesmo jeito passa de um pro outro: o tubo não se enrola nele mesmo
		var anel: Array[Vector3] = []
		for q in lados:
			var a := TAU * q / lados + torce * k
			anel.append(pontos[k] + (lado * cos(a) + pra_cima * sin(a)) * raios[k])
		if k > 0:
			var cor: Color = cores[mini(k - 1, cores.size() - 1)]
			for q in lados:
				var r := (q + 1) % lados
				var tom := _tom(cor, k * lados + q)
				if pinta.is_valid():
					var meio := (antes[q] + antes[r] + anel[q] + anel[r]) / 4.0
					tom = _tom(pinta.call(meio, (meio - (pontos[k - 1] + pontos[k]) / 2.0).normalized(), cor), k * lados + q)
				if raios[k] > 0.001:
					m.triangulo(antes[q], anel[r], anel[q], tom)
				if raios[k - 1] > 0.001:
					m.triangulo(antes[q], antes[r], anel[r], tom)
		antes = anel

# O perfil [[raio, altura], ...] rodado em volta do Y, no lugar dado. amassa = o quanto cada quina foge do redondo.
static func roda(m: Molde, perfil: Array, lados: int, cores: Array, onde := Transform3D(), amassa := 0.0) -> void:
	var antes: Array[Vector3] = []
	for k in perfil.size():
		var anel: Array[Vector3] = []
		for q in lados:
			var a := TAU * (q + (0.5 if k % 2 == 1 else 0.0)) / lados
			var r: float = perfil[k][0] * (1.0 + amassa * (posmod(q * 31 + k * 17, 7) / 3.0 - 1.0))
			anel.append(onde * Vector3(cos(a) * r, perfil[k][1], sin(a) * r))
		if k > 0:
			var cor: Color = cores[mini(k - 1, cores.size() - 1)]
			var meio := k % 2 == 1  # os anéis se desencontram meia face: a forma fica de losangos, e não de fatias
			for q in lados:
				var r := (q + 1) % lados
				var tom := _tom(cor, k * lados + q)
				var outro := _tom(cor, k * lados + q + 5)
				if perfil[k - 1][0] > 0.001:
					m.triangulo(antes[q], anel[q] if meio else anel[r], antes[r], tom)
				if perfil[k][0] > 0.001:
					if meio:
						m.triangulo(antes[r], anel[q], anel[r], outro)
					else:
						m.triangulo(antes[q], anel[q], anel[r], outro)
		antes = anel

# De um ponto a outro com barriga pra baixo, em `partes` pedaços.
static func barriga(de: Vector3, ate: Vector3, cai: float, partes := 4) -> PackedVector3Array:
	var pontos := PackedVector3Array()
	for k in partes + 1:
		var t := k / float(partes)
		pontos.append(de.lerp(ate, t) + Vector3.DOWN * cai * 4.0 * t * (1.0 - t))
	return pontos

static func fio(m: Molde, pontos: PackedVector3Array, grosso: float, cor: Color, lados := 3) -> void:
	var raios := PackedFloat32Array()
	raios.resize(pontos.size())
	raios.fill(grosso)
	tubo(m, pontos, raios, lados, [cor])

# Curva macia por uns poucos pontos (Catmull-Rom).
static func curva(pontos: PackedVector3Array, partes: int) -> PackedVector3Array:
	var saida := PackedVector3Array()
	var n := pontos.size()
	for k in n - 1:
		for q in partes:
			saida.append(pontos[k].cubic_interpolate(pontos[k + 1], pontos[maxi(k - 1, 0)], pontos[mini(k + 2, n - 1)], q / float(partes)))
	saida.append(pontos[n - 1])
	return saida
