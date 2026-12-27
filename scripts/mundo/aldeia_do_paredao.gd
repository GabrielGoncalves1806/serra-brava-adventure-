extends RefCounted
class_name AldeiaDoParedao
# A aldeia abandonada da ilha do cânion: um nicho grande aberto no paredão, de frente pro leito seco, com casas de barro claro lá dentro. E os outros dois lugares com baú: a mesa do outro lado da ponte e o alto do arco.
# Só o plano, em cima do rascunho da Ilha: roda fora da linha principal, antes de ela virar bloco.

const U := -16.0             # o meio dela, em Canion: no trecho seco
const MEIA := 13.0           # metade da largura
const FUNDO := 10.5          # m pra dentro da pedra
const ALTO := 8.0
const PISO := 3              # degraus acima do mar
const POTES := 6

# De onde a parede começa, em cada u, e o que sobra de cada coluna. {coluna local: quantos blocos de ar em cima do piso}
static func erguer(ilha: Ilha) -> void:
	var plano := [[0.0, 6.4, 4, true], [-7.6, 5.0, 3, false], [7.4, 4.8, 3, false]]  # u a partir do meio, m pra dentro, altura, tem baú
	var centros := plano.map(func(c: Array) -> Vector2i: return ilha.pra_local(U + c[0], _pe_da_parede(ilha, U + c[0]) - c[1]))  # antes de abrir: depois a parede já é outra
	var vao := _abrir(ilha)
	var frente := _pra_frente(ilha)
	var casas: Array[Vector2i] = []
	for k in plano.size():
		var c: Array = plano[k]
		var centro: Vector2i = centros[k]
		_casa(ilha, vao, centro, c[2], frente)
		casas.append(centro)
		if c[3]:
			_bau(ilha, centro - frente, frente, {"turquesa": 2, "lingote_cobre": 5, "engrenagem": 2, "figo_cacto": 4, "tocha": 6})
	_mobiliar(ilha, vao, casas, frente)
	_na_outra_mesa(ilha)
	_em_cima_do_arco(ilha)

# O v em que o chão do cânion vira parede, do lado da outra mesa.
static func _pe_da_parede(ilha: Ilha, u: float) -> float:
	var v := Canion.eixo(u)
	for k in 60:
		var c := ilha.pra_local(u, v)
		if ilha._topo[c.x + c.y * ilha.lado] > Ilha.NIVEL + PISO + 1:
			break
		v -= 0.5
	return v

static func _abrir(ilha: Ilha) -> Dictionary:
	var vao := {}
	var pes := {}
	for u in range(int(U - MEIA) - 2, int(U + MEIA) + 3):
		pes[u] = _pe_da_parede(ilha, u)
	for z in ilha.lado:
		for x in ilha.lado:
			var uv := ilha.de_frente(Vector2i(x, z))
			var longe := absf(uv.x - U) / MEIA
			if longe >= 1.0:
				continue
			var dentro: float = lerpf(pes[floori(uv.x)], pes[floori(uv.x) + 1], uv.x - floorf(uv.x)) - uv.y
			var redondo := sqrt(1.0 - longe * longe)
			if dentro < -1.0 or dentro > FUNDO * redondo:
				continue
			var i := x + z * ilha.lado
			var topo := ilha._topo[i]
			var ar := int(ALTO * redondo * (1.0 - 0.30 * pow(clampf(dentro / FUNDO, 0.0, 1.0), 2.0)) + 0.5)
			if topo <= Ilha.NIVEL + PISO or ar < 2:
				continue
			for y in range(Ilha.NIVEL + PISO + ar + 1, topo + 1) if topo > Ilha.NIVEL + PISO + ar + 2 else []:  # o teto é obra em cima: a luz do dia entra
				ilha._blocos_a_mais[Vector3i(x, y, z)] = Mundo.Bloco.TERRA_VERMELHA
			ilha._topo[i] = Ilha.NIVEL + PISO
			ilha._capa[i] = Mundo.Bloco.AREIA
			ilha._limpas[i] = true
			ilha.ruinas.append(ilha.origem + Vector2i(x, z))
			vao[Vector2i(x, z)] = ar
	return vao

# O lado da grade que mais olha pro leito: é pra lá que as portas dão.
static func _pra_frente(ilha: Ilha) -> Vector2i:
	var pra := Vector2(ilha.pra_local(U, 30.0) - ilha.pra_local(U, -30.0)).normalized()
	return Vector2i(roundi(signf(pra.x)), 0) if absf(pra.x) > absf(pra.y) else Vector2i(0, roundi(signf(pra.y)))

# 5 × 5 por fora. O que cair na rocha fica sendo a rocha: ela nasce encostada no paredão.
static func _casa(ilha: Ilha, vao: Dictionary, c: Vector2i, alto: int, frente: Vector2i) -> void:
	var y := Ilha.NIVEL + PISO
	var de_lado := Vector2i(-frente.y, frente.x)
	for a in range(-2, 3):
		for b in range(-2, 3):
			var p := c + frente * a + de_lado * b
			var cabe: int = vao.get(p, 0)
			if cabe == 0:
				continue
			var parede := absi(a) == 2 or absi(b) == 2
			for k in range(1, mini(alto, cabe) + 1):
				var vazio := a == 2 and b == 0 and k <= 2 or absi(b) == 2 and a == 0 and k == 2 or a == 2 and absi(b) == 1 and k == 3 and alto > 3
				if a == 2 and b == 0 and k == 3:  # a verga da porta
					ilha._blocos_a_mais[Vector3i(p.x, y + k, p.y)] = Formas.VIGA + (1 if frente.x != 0 else 0)
				elif parede and not vazio:  # o fundo é da terra do paredão: é o escuro dele que faz a porta se ler de longe
					ilha._blocos_a_mais[Vector3i(p.x, y + k, p.y)] = Mundo.Bloco.TERRA_VERMELHA if a == -2 and absi(b) < 2 else Mundo.Bloco.AREIA
			if cabe > alto and not (a == -1 and b == 1):  # um furo no teto, por onde se subia
				ilha._blocos_a_mais[Vector3i(p.x, y + alto + 1, p.y)] = Mundo.Bloco.AREIA
			if cabe > alto + 1 and (a == 2 and absi(b) == 2 or a == -2 and absi(b) == 2):  # os quatro cantos mais altos
				ilha._blocos_a_mais[Vector3i(p.x, y + alto + 2, p.y)] = Mundo.Bloco.AREIA
	for b: int in [-1, 1]:  # as pontas das vigas do telhado, pra fora
		var p := c + frente * 3 + de_lado * b
		if vao.get(p, 0) > alto:
			ilha._blocos_a_mais[Vector3i(p.x, y + alto, p.y)] = Formas.VIGA + (0 if frente.x != 0 else 1)

static func _bau(ilha: Ilha, c: Vector2i, frente: Vector2i, tem: Dictionary) -> void:
	var y := ilha._topo[c.x + c.y * ilha.lado] + 1
	ilha._limpas[c.x + c.y * ilha.lado] = true
	ilha.baus.append({"pos": Vector3i(ilha.origem.x + c.x, y, ilha.origem.y + c.y), "giro": [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)].find(frente), "tem": tem})

# O que ficou pra trás na frente das casas.
static func _mobiliar(ilha: Ilha, vao: Dictionary, casas: Array[Vector2i], frente: Vector2i) -> void:
	var de_lado := Vector2i(-frente.y, frente.x)
	ilha._em_pe("fogueira_velha", casas[0] + frente * 5 + de_lado, 0.4)
	ilha._em_pe("mesa_velha", casas[1] - frente, 0.0)
	var potes := 0
	for k in 40:
		if potes == POTES:
			break
		var casa := casas[k % 3]
		var p := casa + frente * (3 + k / 12) + de_lado * (int(Gerador._hash(ilha.semente, k, 91) * 7.0) - 3)
		if vao.get(p, 0) >= 2 and p != casa + frente * 3 and not ilha.objetos.has(Mundo.indice(Vector3i(p.x + ilha.origem.x, Ilha.NIVEL + PISO + 1, p.y + ilha.origem.y))) and not ilha._blocos_a_mais.has(Vector3i(p.x, Ilha.NIVEL + PISO + 1, p.y)):
			ilha._em_pe("pote", p, k * 1.7)
			potes += 1

# Do outro lado da ponte: um círculo de barro que já desabou, e no meio o que ninguém levou.
static func _na_outra_mesa(ilha: Ilha) -> void:
	var c := ilha.pra_local(Canion.OUTRA.x - 3.0, Canion.OUTRA.y - 3.0)
	for k in 14:
		var d := Vector2.from_angle(k * TAU / 14.0) * 4.4
		var p := c + Vector2i(roundi(d.x), roundi(d.y))
		var i := p.x + p.y * ilha.lado
		ilha._limpas[i] = true
		for y in [2, 1, 3, 0, 1, 2, 0, 3, 1, 1, 0, 2, 1, 0][k]:
			ilha._blocos_a_mais[Vector3i(p.x, ilha._topo[i] + 1 + y, p.y)] = Mundo.Bloco.AREIA
		ilha.ruinas.append(ilha.origem + p)
	for x in range(-4, 5):
		for z in range(-4, 5):
			ilha._limpas[c.x + x + (c.y + z) * ilha.lado] = true
	for d: Vector2i in [Vector2i(2, 1), Vector2i(-2, 2)]:
		ilha._em_pe("pote", c + d, d.x * 0.7)
	_bau(ilha, c, Vector2i(0, 1), {"lingote_ferro": 5, "bronze": 3, "turquesa": 3, "remedio": 2})

# Se vê de baixo, e subir lá é com quem quiser: o baú fica no alto do arco.
static func _em_cima_do_arco(ilha: Ilha) -> void:
	var c := ilha.pra_local(Canion.ARCO.x, Canion.ARCO.y + 9.5)
	_bau(ilha, c, Vector2i(0, 1), {"turquesa": 4, "cristal": 3, "flecha_cobre": 10, "remedio": 1})
