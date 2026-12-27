extends RefCounted
class_name SegredosDoCanion
# Os dois prêmios de quem procura na ilha do cânion: a ramada no alto da mesa mais alta, com sombra e vista, e a gruta do mar, uma boca no paredão que só se vê de dentro do barco.
# Só o plano, em cima do rascunho da Ilha, como a AldeiaDoParedao.

const RAMADA := 2            # do meio até os esteios
const ESTEIO := 3            # blocos de altura
const GRUTA_U := 41.0        # onde a boca dela abre, no braço de mar: embaixo da outra mesa, entre a foz e a ponte
const BOCA := 2.6            # metade da largura
const CANAL := 5.0           # m de corredor de água até o salão
const SALAO := Vector2(5.6, 6.6)  # metades: ao longo do cânion, e pra dentro da pedra
const TETO := 5              # blocos de ar em cima da água, no meio

static func por(ilha: Ilha) -> void:
	_ramada(ilha)
	_gruta(ilha)

# Quatro esteios, uma grade de vigas em cima, e o que sobrou de quem parava ali pra olhar o mar.
static func _ramada(ilha: Ilha) -> void:
	var c := ilha.pra_local(Canion.ALTA.x, Canion.ALTA.y)
	var y := ilha._topo[c.x + c.y * ilha.lado]
	for x in range(-RAMADA - 1, RAMADA + 2):
		for z in range(-RAMADA - 1, RAMADA + 2):
			var p := c + Vector2i(x, z)
			ilha._limpas[p.x + p.y * ilha.lado] = true
			ilha.ruinas.append(ilha.origem + p)
			if absi(x) == RAMADA and absi(z) == RAMADA:
				for k in range(1, ESTEIO + 1):
					ilha._blocos_a_mais[Vector3i(p.x, y + k, p.y)] = Formas.PILAR
			if absi(z) == RAMADA:
				ilha._blocos_a_mais[Vector3i(p.x, y + ESTEIO + 1, p.y)] = Formas.VIGA
			elif absi(x) <= RAMADA and absi(z) < RAMADA and not (x == 1 and z > 0):  # as ripas, de uma viga à outra; meia já caiu
				ilha._blocos_a_mais[Vector3i(p.x, y + ESTEIO + 1, p.y)] = Formas.VIGA + 1
	ilha._em_pe("tronco", c + Vector2i(-1, 1), 0.0)
	ilha._em_pe("mesa_velha", c + Vector2i(1, -1), 0.4)
	ilha._em_pe("pote", c + Vector2i(2, -1), 1.0)
	ilha._em_pe("pote", c + Vector2i(-2, 0), 2.0)
	AldeiaDoParedao._bau(ilha, c + Vector2i(-1, -1), Vector2i(0, 1), {"turquesa": 2, "assada": 3, "lingote_cobre": 4, "flecha": 12})

# O v em que a água acaba e a pedra começa, do lado da outra mesa.
static func _beira(ilha: Ilha, u: float) -> float:
	var v := Canion.eixo(u)
	for k in 50:
		var c := ilha.pra_local(u, v)
		if ilha._topo[c.x + c.y * ilha.lado] > Ilha.NIVEL + 2:
			break
		v -= 0.5
	return v

# Um corredor de água pra dentro da pedra, e no fim um salão: metade poça, metade areia, com cristal, turquesa e um baú. O chão de cima continua sendo o da mesa: lá dentro é escuro de verdade.
static func _gruta(ilha: Ilha) -> void:
	var beira := _beira(ilha, GRUTA_U)
	var meio := Vector2(GRUTA_U - 1.5, beira - CANAL - SALAO.y)
	var praia: Array[Vector2i] = []
	for z in ilha.lado:
		for x in ilha.lado:
			var uv := ilha.de_frente(Vector2i(x, z))
			var d := (uv - meio) / SALAO
			var no_salao := d.length() < 1.0
			var no_canal := absf(uv.x - lerpf(GRUTA_U, meio.x, clampf((beira - uv.y) / CANAL, 0.0, 1.0))) < BOCA and uv.y > meio.y and uv.y < beira + 4.0
			var topo := ilha._topo[x + z * ilha.lado]
			if not no_salao and not no_canal or topo == 0:  # no mar já é água
				continue
			var ar := maxi(3 if no_canal else 1, int(TETO * sqrt(maxf(0.0, 1.0 - d.length_squared())) + 0.5))
			var seco := no_salao and d.y < -0.15 and not no_canal
			for k in range(Ilha.NIVEL - 1, mini(Ilha.NIVEL + ar, topo) + 1):
				ilha._blocos_a_mais[Vector3i(x, k, z)] = Mundo.Bloco.AR if k > Ilha.NIVEL else Mundo.Bloco.AREIA if seco else Mundo.Bloco.AGUA
			ilha._blocos_a_mais[Vector3i(x, Ilha.NIVEL - 2, z)] = Mundo.Bloco.AREIA
			if topo <= Ilha.NIVEL + ar:  # a beira de areia na frente da boca vira água
				ilha._topo[x + z * ilha.lado] = 0
				ilha._fundo[x + z * ilha.lado] = 2
			ilha._limpas[x + z * ilha.lado] = true
			if seco and ar >= 2:
				praia.append(Vector2i(x, z))
	var fundo := ilha.pra_local(meio.x, meio.y - SALAO.y * 0.62)
	praia.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - fundo).length_squared() < Vector2(b - fundo).length_squared())
	if praia.size() < 12:
		return
	ilha.baus.append({"pos": Vector3i(ilha.origem.x + praia[0].x, Ilha.NIVEL + 1, ilha.origem.y + praia[0].y), "giro": 0, "tem": {"cristal": 4, "turquesa": 3, "lingote_estanho": 4, "remedio": 1}})
	var postos: Array[Vector2i] = [praia[0]]
	for tipo: String in ["cristal_luz", "veio_turquesa", "cristal_luz", "veio_turquesa", "cristal_luz"]:
		for p in praia:
			if postos.all(func(q: Vector2i) -> bool: return Vector2(q - p).length() > 2.3):
				postos.append(p)
				ilha._por_objeto(tipo, Vector3i(p.x, Ilha.NIVEL + 1, p.y))
				break
