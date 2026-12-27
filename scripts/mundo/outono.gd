extends RefCounted
class_name Outono
# A forma do bosque de outono: um morro manso com uma clareira em cima, um lago parado no caminho e uma alameda que sai da praia. O que nasce lá, e como ele se vê de longe.
# Tudo estático, e só faz conta. u = metros do meio da ilha pro lado de casa; v = de lado. As alturas são degraus acima do mar.

const CLAREIRA := Vector2(-12, 4)   # o meio dela é o pé do cogumelo gigante
const PLANO := 18.0                 # m de chão liso em volta dele
const MORRO := 6.0
const LAGO := Vector2(23, -15)
const LAGO_R := 10.5
const AREIA := 5.0                  # m de praia, só do lado de casa
const CAMINHO := 3.2                # metade da largura da alameda
const SALTOS := [[15.6, 0.42, 1, 2.4], [15.4, 0.72, 4, 2.3], [14.8, 1.02, 7, 2.3], [13.8, 1.34, 10, 2.3], [12.2, 1.68, 13, 2.4]]  # os cogumelos que quicam, até o chapéu: m do gigante, rad pro lado, altura, raio
const SOLTOS := [Vector2(38, 9), Vector2(8, -24), Vector2(-34, -16)]  # e os que estão pela mata, só de brincadeira

const OURO := Color("#e0a32e")
const FERRUGEM := Color("#d05c2c")
const VINHO := Color("#8f3634")
const TRONCO := Color("#eadbc0")

# v do meio da alameda em cada u.
static func eixo(u: float) -> float:
	return 4.0 + 1.8 * sin((u + 12.0) * 0.09)

# m de (u, v) até a água do lago; dentro dele, negativo.
static func ate_o_lago(u: float, v: float, e: float) -> float:
	return Vector2((u - LAGO.x) * 0.82, v - LAGO.y).length() - LAGO_R - (e - 0.5) * 5.0

# O mesmo de Ilha._coluna.
static func coluna(u: float, v: float, raio: float, a: float, b: float, c: float, d: float, e: float) -> int:
	var praia := (0.84 + 0.20 * c + 0.05 * d) * raio - sqrt(u * u + v * v)
	if praia <= 0.0:
		return Ilha._mar(praia)
	var lago := ate_o_lago(u, v, e)
	if lago < 0.0:
		return -clampi(1 + int(-lago / 2.4), 1, 3)
	var longe := Vector2(u, v).distance_to(CLAREIRA)
	var alto := 1.6 + (a * 0.65 + b * 0.35) * 3.0
	alto = lerpf(alto, MORRO + 0.5, 1.0 - smoothstep(PLANO, 50.0, longe + (a - 0.5) * 9.0 * smoothstep(PLANO, PLANO + 8.0, longe)))
	if longe < PLANO:
		alto = MORRO + 0.5
	alto = minf(alto, 0.2 + minf(praia, 9.0) * 0.14 + maxf(0.0, praia - 9.0) * 0.42)
	alto = minf(alto, 0.5 + lago * 0.27)
	var capa := Mundo.Bloco.AREIA if praia < AREIA + 3.0 * d and u > 14.0 and lago > 4.0 else Mundo.Bloco.AR
	return Ilha.NIVEL + int(alto) + Terreno.Bioma.OUTONO * 256 + capa * 4096

# Por aqui se anda: a alameda e a clareira ficam sem nada em pé.
static func na_trilha(uv: Vector2, folga := 0.0) -> bool:
	return uv.distance_to(CLAREIRA) < PLANO + 1.0 + folga or uv.x > CLAREIRA.x and absf(uv.y - eixo(uv.x)) < CAMINHO + folga

# As copas mudam de cor em manchas, e não uma a uma: seis em dez são douradas.
static func e_bordo(semente: int, x: float, z: float) -> bool:
	return Gerador._noise(semente + 83, x / 11.0, z / 11.0) * 0.75 + Gerador._hash(semente + 5, int(x), int(z)) * 0.25 > 0.585

static func plantar(ilha: Ilha) -> void:
	var s := ilha.semente
	for z in ilha.lado:
		for x in ilha.lado:
			var i := x + z * ilha.lado
			var y := ilha._topo[i]
			if y == 0 or ilha._limpas.has(i) or ilha._capa[i] == Mundo.Bloco.AREIA:
				continue
			var uv := ilha.de_frente(Vector2i(x, z))
			var sorte := Gerador._hash(s, x + 500, z + 500)
			var qual := Gerador._hash(s, x + 2000, z + 2000)
			var tipo := ""
			if na_trilha(uv):
				tipo = "cogumelo" if sorte < 0.006 and uv.distance_to(CLAREIRA) > 5.0 else ""
			elif na_trilha(uv, 2.6) and uv.distance_to(CLAREIRA) > PLANO + 3.6:  # a alameda: mais juntas, e todas douradas
				tipo = "arvore_outono" if sorte < 0.28 else ""
			elif sorte < 0.088 and y > Ilha.NIVEL:
				tipo = "bordo" if e_bordo(s, x, z) else "arvore_outono"
			elif sorte > 0.978:
				tipo = "cogumelo" if qual < 0.40 else "graveto" if qual < 0.62 else "cipo" if qual < 0.76 else "pedrinha" if qual < 0.86 else "tronco" if qual < 0.94 else "pedra"
			var alta := int(ObjetoMundo.TIPOS[tipo].get("altura", 0)) > 0 if tipo != "" else false
			if tipo != "" and (not alta or Canion._folgado(ilha, x, z) and not _perto_de_um_que_quica(uv)):
				ilha._por_objeto(tipo, Vector3i(x, y + 1, z))

static func _perto_de_um_que_quica(uv: Vector2) -> bool:
	return SOLTOS.any(func(p: Vector2) -> bool: return p.distance_to(uv) < 5.0)

# O lago é água parada, com folha de nenúfar; o cogumelo gigante, os que quicam em volta dele e os que estão pela mata; e o baú, no alto do chapéu.
static func enfeitar(ilha: Ilha) -> void:
	for z in ilha.lado:
		for x in ilha.lado:
			if ilha._topo[x + z * ilha.lado] == 0 and ate_o_lago(ilha.de_frente(Vector2i(x, z)).x, ilha.de_frente(Vector2i(x, z)).y, 0.5) < 4.0:
				ilha.rio[ilha.origem + Vector2i(x, z)] = Vector2i.ZERO
				ilha._bioma[x + z * ilha.lado] = Terreno.Bioma.OUTONO  # senão ele conta como mar
	var pe := ilha.pra_local(CLAREIRA.x, CLAREIRA.y)
	var chao := Ilha.NIVEL + int(MORRO) + 1
	_por(ilha, {"pos": Vector3i(pe.x, chao, pe.y), "alto": CogumeloGigante.ALTO, "raio": CogumeloGigante.RAIO, "gigante": true}, CogumeloGigante.blocos())
	for salto: Array in SALTOS:
		var c := CLAREIRA + Vector2.from_angle(salto[1]) * float(salto[0])
		_quica(ilha, ilha.pra_local(c.x, c.y), chao, salto[2], salto[3])
	for k in SOLTOS.size():
		var c := ilha.pra_local(SOLTOS[k].x, SOLTOS[k].y)
		if ilha._topo[c.x + c.y * ilha.lado] > Ilha.NIVEL:
			_quica(ilha, c, ilha._topo[c.x + c.y * ilha.lado] + 1, 1, 1.8 + 0.2 * k)
	for f: Array in [["fogueira_velha", 9.5, -4.5, 0.4], ["tronco", 10.5, -7.0, 0.2], ["tronco", 7.0, -6.0, 1.9]]:  # alguém já parou na beira do lago
		ilha._em_pe(f[0], ilha.pra_local(f[1], f[2]), f[3])
	var em_cima := Vector3i(ilha.origem.x + pe.x, chao + CogumeloGigante.ALTO, ilha.origem.y + pe.y)
	ilha.mirante = Vector3(em_cima) + Vector3(0.5, 0, 0.5)
	ilha.baus.append({"pos": em_cima + Vector3i(-2, 0, 1), "giro": int(Gerador._hash(ilha.semente, 5, 5) * 4.0), "tem": {"muda_dourada": 3, "muda_bordo": 3, "bronze": 3, "cristal": 3, "remedio": 1}})

static func _quica(ilha: Ilha, c: Vector2i, chao: int, alto: int, raio: float) -> void:
	_por(ilha, {"pos": Vector3i(c.x, chao, c.y), "alto": alto, "raio": raio}, CogumeloMola.blocos(alto, raio))

# pos chega em blocos contados da origem da ilha, e fica guardado em blocos do mundo.
static func _por(ilha: Ilha, cogumelo: Dictionary, blocos: Dictionary) -> void:
	var pe: Vector3i = cogumelo["pos"]
	for c: Vector3i in blocos:
		var p := pe + c
		ilha._blocos_a_mais[p] = blocos[c]
		ilha._limpas[p.x + p.z * ilha.lado] = true
		ilha.ruinas.append(ilha.origem + Vector2i(p.x, p.z))
	cogumelo["pos"] = pe + Vector3i(ilha.origem.x, 0, ilha.origem.y)
	ilha.cogumelos.append(cogumelo)

# ---- de longe

# As copas, uma a uma, e o cogumelo: é a silhueta que chama pra lá. Entra na malha que o Horizonte fez do chão.
static func de_longe(malha: Malha, ilha: Ilha) -> void:
	for z in range(4, ilha.lado, 5):
		for x in range(4, ilha.lado, 5):
			var c := Vector2i(x + int(Gerador._hash(9, x, z) * 3.0), z + int(Gerador._hash(8, x, z) * 3.0))
			var tem := ilha.ponto(c.x, c.y)
			if tem <= 0 or tem >> 12 != 0 or (tem & 255) <= Ilha.NIVEL or na_trilha(ilha.de_frente(c), 1.0):
				continue
			var cor := OURO
			if e_bordo(ilha.semente, c.x, c.y):
				cor = FERRUGEM if Gerador._hash(7, x, z) < 0.6 else VINHO
			_copa(malha, Vector3(c.x, (tem & 255) + 3.0, c.y), 1.7 + 0.7 * Gerador._hash(6, x, z), 4.0 + 1.6 * Gerador._hash(5, x, z), cor.lightened(0.12 * Gerador._hash(4, x, z)))
	var pe := ilha.pra_local(CLAREIRA.x, CLAREIRA.y)
	malha.somar(CogumeloGigante.molde(true), Transform3D(Basis(), Vector3(pe.x + 0.5, Ilha.NIVEL + MORRO + 1.0, pe.y + 0.5)))

static func _copa(malha: Malha, pe: Vector3, raio: float, alta: float, cor: Color) -> void:
	var anel: Array[Vector3] = []
	for k in 5:
		var a := k * TAU / 5.0 + pe.x
		anel.append(pe + Vector3(cos(a) * raio, alta * 0.42, sin(a) * raio))
	for k in 5:
		var p := anel[k]
		var q := anel[(k + 1) % 5]
		for t: Array in [[p, pe + Vector3.UP * alta, q], [q, pe, p]]:
			var luz := 0.80 + 0.28 * ((t[2] - t[0]) as Vector3).cross(t[1] - t[0]).normalized().dot(Vector3(-0.55, 0.6, -0.58))
			malha.triangulo(t[0], t[1], t[2], Color(cor.r * luz, cor.g * luz, cor.b * luz, 1.0))

# ---- o tapete

# Um punhado de folhas deitadas, pro Relva espalhar no chão e na água do lago. A cor vem dividida pela tinta da grama daqui, que o desenho do mato multiplica.
static func folhas_no_chao() -> ArrayMesh:
	var m := Molde.new()
	var cores := [OURO, FERRUGEM, OURO.lightened(0.15), VINHO, Color("#dc8f2c")]
	var tinta: Color = VisaoMundo.TINTAS[Terreno.Bioma.OUTONO]
	for k in cores.size():
		var a := k * 2.4
		var meio := Vector3(cos(a), 0, sin(a)) * (0.14 + 0.09 * k) + Vector3.UP * (0.025 + 0.012 * (k % 3))
		var giro := Basis(Vector3.UP, k * 1.9) * Basis(Vector3.RIGHT, 0.16 * (k % 3 - 1))
		var cor := Color(cores[k].r / tinta.r, cores[k].g / tinta.g, cores[k].b / tinta.b)
		m.triangulo(meio + giro * Vector3(0, 0, -0.19), meio + giro * Vector3(0.115, 0.03, 0), meio + giro * Vector3(0, 0, 0.18), cor)
		m.triangulo(meio + giro * Vector3(0, 0, -0.19), meio + giro * Vector3(0, 0, 0.18), meio + giro * Vector3(-0.115, 0.03, 0), cor.darkened(0.1))
	return m.malha()
