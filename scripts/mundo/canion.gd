extends RefCounted
class_name Canion
# A forma da ilha do cânion: terra vermelha em faixas, três mesas de topo reto, um arco furado e um cânion que atravessa a ilha, com o mar entrando nele pelo lado de casa.
# Tudo estático, e só faz conta. u = metros do meio da ilha pro lado de casa; v = de lado. As alturas são degraus acima do mar.

const MEIA := 6.5            # metade da largura do fundo
const AGUA_ATE := 14.0       # u: daqui pra frente o cânion é um braço de mar, e se entra nele de barco
const BANCO := 2.2           # m de areia seca entre a água e a parede
const PRAIA := 14.0          # m de rampa de areia em volta da ilha
const CAMPINA := 7.0         # o chão em volta das mesas
const CHAPADA := 14.0        # e o de trás, por onde o cânion segue seco
const ALTA := Vector2(34, 52)    # a mesa mais alta
const ALTA_R := 17.0
const ALTA_H := 25.0
const VARANDA := Vector2(34, 29) # o degrau dela em cima do cânion: é dali que sai a ponte
const VARANDA_R := 15.0
const PONTE_H := 19.0        # a varanda e a mesa do outro lado têm a mesma altura
const PONTE_U := 31.0        # por onde ela passa
const PONTE_CAI := 1.5       # m de barriga no meio
const OUTRA := Vector2(28, -14)
const OUTRA_R := 20.0
const TRILHA := [1.92, -1.0]    # rad em volta da mesa alta: onde a subida começa, na campina, e onde chega na varanda
const ESCADA := [-1.05, -2.0]    # da varanda até o topo
const TRILHA_L := 3.0
const ARCO := Vector2(8, -72)
const ARCO_H := 18.0
const ARCO_FINO := 3.4       # metade da grossura
const VAO := 7.0             # metade da largura do furo
const VAO_ALTO := 13.6
const COLUNAS := 9           # pedras finas em pé, com chapéu
const TURQUESAS := 18
const PESCOCO := 1.6         # raio delas
const CHAPEU := 2.6

# As camadas da terra, de y = FAIXA_DE pra cima, um bloco cada. O desenho do chão, o mapa e a ilha vista de longe usam a mesma lista.
const FAIXA_DE := 26
const TERRACOTA := Color("#b5472f")
const LARANJA := Color("#e08a4f")
const CREME := Color("#ecc594")
const VINHO := Color("#873c33")
const FERRUGEM := Color("#cb6238")
const FAIXAS: Array[Color] = [TERRACOTA, TERRACOTA, TERRACOTA, VINHO, VINHO, VINHO, TERRACOTA, TERRACOTA, TERRACOTA, FERRUGEM, FERRUGEM, LARANJA, LARANJA, LARANJA,  # até 39
	CREME, TERRACOTA, TERRACOTA, TERRACOTA, VINHO, VINHO, FERRUGEM, FERRUGEM, FERRUGEM, LARANJA, LARANJA, CREME,  # até 51
	TERRACOTA, TERRACOTA, TERRACOTA, LARANJA, LARANJA, FERRUGEM, FERRUGEM, TERRACOTA, TERRACOTA, TERRACOTA, TERRACOTA, TERRACOTA]  # até 63
const EM_CIMA := Color("#cc7146")  # o chão que se pisa: poeira de todas elas

static func faixa(y: float) -> Color:
	return FAIXAS[clampi(floori(y) - FAIXA_DE, 0, FAIXAS.size() - 1)]

# v do meio do cânion em cada u: ele serpenteia.
static func eixo(u: float) -> float:
	return 15.0 * sin(u * 0.036 + 0.6)

# m de (u, v) até o pé da parede do cânion; dentro dele, negativo.
static func ate_a_parede(u: float, v: float, e: float, f: float) -> float:
	return absf(v - eixo(u) - (e - 0.5) * 4.0) - MEIA - (f - 0.5) * 2.5 - 5.0 * smoothstep(58.0, 98.0, u)

# O mesmo de Ilha._coluna. dentes = as colunas finas: Vector3(u, v, altura).
static func coluna(u: float, v: float, raio: float, dentes: Array[Vector3], a: float, b: float, c: float, d: float, e: float, f: float) -> int:
	var praia := (0.84 + 0.20 * c + 0.05 * d) * raio - sqrt(u * u + v * v)
	if praia <= 0.0:
		return Ilha._mar(praia)
	var q := ate_a_parede(u, v, e, f)
	if q < 0.0 and u > AGUA_ATE:
		var agua := minf(-q - BANCO, (u - AGUA_ATE) * 0.5)
		if agua > 0.0:
			return -clampi(1 + int(agua / 1.6), 1, 4)
	var alto := chao(u, v, praia, q, a, b, d, e, f)
	var topo := maxf(alto, arco(u, v, b))
	var capa := Mundo.Bloco.AREIA if topo == alto and (alto < 4.0 and praia < PRAIA * (1.0 + 0.6 * d) or q < 0.0) else Mundo.Bloco.TERRA_VERMELHA
	for dente in dentes:
		var r := Vector2(u - dente.x, v - dente.y).length()
		if r < PESCOCO:
			topo = maxf(topo, alto + dente.z)
			capa = Mundo.Bloco.TERRA_VERMELHA
	return Ilha.NIVEL + int(minf(topo, Ilha.ALTO)) + Terreno.Bioma.CANION * 256 + capa * 4096

# Onde se pisa, sem o arco e sem as colunas finas.
static func chao(u: float, v: float, praia: float, q: float, a: float, b: float, d: float, e: float, f: float) -> float:
	var r := sqrt(u * u + v * v)
	var rampa := 0.5 + praia * 0.2
	var alto := CAMPINA + (a - 0.5) * 3.0 + (CHAPADA - CAMPINA) * smoothstep(0.0, 1.0, (18.0 - u) / 26.0) * (1.0 - smoothstep(48.0, 74.0, r))
	var liso := minf(alto, rampa + maxf(0.0, praia - PRAIA) * 0.6)  # sem os patamares: é o que a trilha segue, senão um barranco corta ela
	alto = minf(_degraus(alto, e), rampa + maxf(0.0, praia - PRAIA) * 0.6)
	alto = minf(alto, 2.6 + maxf(0.0, Vector2((u - ARCO.x) * 0.3, v - ARCO.y).length() - 17.0) * 0.45)  # o chão é baixo de um lado e do outro do arco: por baixo dele se vê o céu
	alto = minf(alto, 0.8 + maxf(q, 0.0) * 0.3 + maxf(0.0, praia - PRAIA) * 2.0)  # na foz a praia desce pra água dos dois lados
	var torto := (b - 0.5) * 5.0 + (f - 0.5) * 3.0
	var da_alta := Vector2(u, v).distance_to(ALTA) - ALTA_R - torto * 0.6  # menos torta que a outra: a varanda não pode estreitar na cabeça da ponte
	var volta := atan2(v - ALTA.y, u - ALTA.x)
	if praia > 3.0:
		if da_alta < 0.0:
			alto = ALTA_H
			var sobe := (ESCADA[0] - volta) / (ESCADA[0] - ESCADA[1])
			if da_alta > -TRILHA_L and sobe >= 0.0 and sobe < 1.0:
				alto = PONTE_H + sobe * (ALTA_H - PONTE_H)
		elif Vector2(u, v).distance_to(VARANDA) - VARANDA_R - torto * 0.5 < 0.0:
			alto = PONTE_H
		elif da_alta < TRILHA_L and volta < TRILHA[0] and volta > TRILHA[1]:
			var ja := (TRILHA[0] - volta) / (TRILHA[0] - TRILHA[1])
			alto = lerpf(lerpf(alto, liso, smoothstep(0.0, 0.2, ja)), PONTE_H, ja)  # sai do chão como ele está
		elif Vector2(u, v).distance_to(OUTRA) - OUTRA_R - torto < 0.0:
			alto = PONTE_H
	return _cortar(alto, u, v, rampa, q, b, f)

# Terra em camadas anda em patamares, com barranco entre um e outro; aqui e ali a chuva fez uma rampa, e é por ela que se sobe.
static func _degraus(alto: float, e: float) -> float:
	var n := alto / 3.5
	var em_patamar := (floorf(n) + smoothstep(0.55, 0.95, n - floorf(n))) * 3.5
	return lerpf(em_patamar, alto, smoothstep(0.42, 0.56, e))

# O cânion: fundo de areia, um pé de barranco, e a parede com duas saliências. De um lado, uma trilha sai da praia de dentro e chega na chapada.
static func _cortar(alto: float, u: float, v: float, rampa: float, q: float, b: float, f: float) -> float:
	var fundo := minf(1.0 + 3.0 * clampf((AGUA_ATE - u) / 58.0, 0.0, 1.0), rampa) if u < AGUA_ATE else 0.6
	if q < 0.0:
		return minf(alto, fundo)
	if u < 11.0 and u > -40.0 and v > eixo(u) and q < 2.8:
		return minf(alto, lerpf(fundo, alto, clampf((11.0 - u) / 47.0, 0.0, 1.0)))
	if q < 1.6 + b:
		return minf(alto, fundo + 3.0 + 3.0 * f)
	if q < 3.2 + b * 1.6:
		return minf(alto, fundo + 9.0 + 3.0 * b)
	return alto

# O arco: uma parede fina de pé, de topo reto, com as pontas em degraus. 0 = aqui não tem.
static func arco(u: float, v: float, b: float) -> float:
	if absf(u - ARCO.x) > ARCO_FINO + (b - 0.5) * 1.6:
		return 0.0
	var longe := absf(v - ARCO.y)
	return ARCO_H if longe < 11.5 else 13.0 if longe < 13.5 else 7.0 if longe < 15.5 else 0.0

# Até onde vai o furo nesta coluna, em degraus acima do mar; 0 = ela é inteira.
static func furo(u: float, v: float) -> float:
	var x := (v - ARCO.y) / VAO
	return VAO_ALTO * sqrt(1.0 - x * x) if absf(x) < 1.0 and absf(u - ARCO.x) < 6.0 else 0.0

# Longe do cânion, das mesas e do arco: é contra o céu que elas aparecem.
static func por_colunas(semente: int) -> Array[Vector3]:
	var lista: Array[Vector3] = []
	for k in COLUNAS * 4:
		var onde := Vector2.from_angle(k * TAU / COLUNAS + Gerador._hash(semente, k, 1) * 1.4) * (58.0 + 26.0 * Gerador._hash(semente, k, 2))
		if lista.size() == COLUNAS or absf(onde.y - eixo(onde.x)) < 18.0 or onde.distance_to(ALTA) < ALTA_R + 9.0 or onde.distance_to(OUTRA) < OUTRA_R + 7.0 or onde.distance_to(ARCO) < 26.0 \
				or lista.any(func(l: Vector3) -> bool: return Vector2(l.x, l.y).distance_to(onde) < 11.0):
			continue
		lista.append(Vector3(onde.x, onde.y, 6.0 + 6.0 * Gerador._hash(semente, k, 3)))
	return lista

# O que nasce nela. Pouca coisa e bem espalhada: é seco. Nada em cima das trilhas, embaixo do arco e na cabeça da ponte.
static func plantar(ilha: Ilha) -> void:
	var s := ilha.semente
	for z in ilha.lado:
		for x in ilha.lado:
			var i := x + z * ilha.lado
			var y := ilha._topo[i]
			if y == 0 or ilha._limpas.has(i) or ilha._blocos_a_mais.has(Vector3i(x, y + 1, z)):
				continue
			var uv := ilha.de_frente(Vector2i(x, z))
			var sorte := Gerador._hash(s, x + 500, z + 500)
			var qual := Gerador._hash(s, x + 2000, z + 2000)
			var tipo := ""
			if ilha._capa[i] == Mundo.Bloco.AREIA:
				tipo = _na_areia(uv, y - Ilha.NIVEL, sorte, qual, Gerador._noise(s + 71, x / 11.0, z / 11.0))
			elif not na_trilha(uv) and sorte < 0.034:
				tipo = "cacto" if qual < 0.30 else "arbusto_seco" if qual < 0.56 else "agave" if qual < 0.70 else "cacto_bola" if qual < 0.82 else "pedra_vermelha" if qual < 0.994 else "ossada"
			if tipo != "" and (tipo not in ["cacto", "palmeira"] or _folgado(ilha, x, z)):
				ilha._por_objeto(tipo, Vector3i(x, y + 1, z))

	_por_turquesa(ilha)

# No pé dos paredões, espalhada: a pedra azul que só tem aqui.
static func _por_turquesa(ilha: Ilha) -> void:
	var postos: Array[Vector2] = []
	for z in range(1, ilha.lado - 1):
		for x in range(1, ilha.lado - 1):
			var i := x + z * ilha.lado
			var y := ilha._topo[i]
			if y == 0 or ilha._limpas.has(i) or Gerador._hash(ilha.semente, x + 3000, z + 3000) > 0.06:
				continue
			var parede := [i - 1, i + 1, i - ilha.lado, i + ilha.lado].any(func(v: int) -> bool: return ilha._topo[v] >= y + 4)
			var uv := ilha.de_frente(Vector2i(x, z))
			if not parede or na_trilha(uv) or y > Ilha.NIVEL + 12 or postos.any(func(p: Vector2) -> bool: return p.distance_to(uv) < 11.0) or postos.size() >= TURQUESAS:
				continue
			postos.append(uv)
			ilha._por_objeto("veio_turquesa", Vector3i(x, y + 1, z))

# Palmeira na praia de dentro e em grupos na de fora; no leito seco, o que a enxurrada trouxe.
static func _na_areia(uv: Vector2, degrau: int, sorte: float, qual: float, grupo: float) -> String:
	var no_fundo := absf(uv.y - eixo(uv.x)) < MEIA + 4.0
	if no_fundo and uv.x < AGUA_ATE + 3.0 and uv.x > -4.0:
		return "palmeira" if sorte < 0.05 and absf(uv.y - eixo(uv.x)) > 2.5 else ""
	if no_fundo and uv.x < 0.0:
		return ("arbusto_seco" if qual < 0.4 else "pedra_vermelha" if qual < 0.8 else "agave") if sorte < 0.012 else ""
	if degrau >= 1 and degrau <= 2 and grupo > 0.72 and sorte < 0.07 and absf(uv.y - ARCO.y) > 13.0:  # na frente do arco não: é por ele que se vê o céu
		return "palmeira"
	return ("pedra_vermelha" if qual < 0.4 else "arbusto_seco" if qual < 0.8 else "graveto") if degrau >= 1 and sorte < 0.006 else ""

# Por aqui se sobe: a trilha em volta da mesa alta, a escada dela, a do paredão e as duas cabeças da ponte.
static func na_trilha(uv: Vector2) -> bool:
	var d := uv - ALTA
	var volta := d.angle()
	if absf(d.length() - ALTA_R) < 6.5 and volta < TRILHA[0] + 0.15 and volta > ESCADA[1] - 0.15:
		return true
	if uv.distance_to(VARANDA) < 9.0 or uv.distance_to(Vector2(PONTE_U, 0)) < 7.0:
		return true
	return uv.x < 16.0 and uv.x > -46.0 and uv.y - eixo(uv.x) > 0.0 and uv.y - eixo(uv.x) < MEIA + 8.0

# Nada fincado encostado, pra copa e braço não se cruzarem.
static func _folgado(ilha: Ilha, x: int, z: int) -> bool:
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var i := clampi(x + dx, 0, ilha.lado - 1) + clampi(z + dz, 0, ilha.lado - 1) * ilha.lado
			for y in range(1, 3):
				if ilha.objetos.has(Mundo.indice(Vector3i(ilha.origem.x + x + dx, ilha._topo[i] + y, ilha.origem.y + z + dz))):
					return false
	return true
