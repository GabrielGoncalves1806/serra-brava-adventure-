extends RefCounted
class_name Ilha
# Levanta uma ilha que não é a de casa: terra, árvores, ruína e baú. Só faz conta e não toca em nada do jogo: roda em outra linha do processador.
# A mesma semente dá sempre a mesma ilha. A forma de cada uma é uma função de coluna, que o Horizonte também usa pra desenhar ela de longe.

const NIVEL := Mundo.NIVEL_AGUA
const FUNDO := NIVEL - Ilhas.FUNDO   # y até onde é tudo rocha
const PASSOS := [22.0, 10.0, 26.0, 8.0, 34.0, 19.0]  # m entre um sorteio e outro em cada ruído: morro, morrinho, costa, praia, divisa, pedreira
const DEGRAU_DE_AREIA := 2.5  # m de mar pra cada bloco mais fundo

# o Farol: uma torre de pedra antiga, com um caminho em caracol por fora até o topo
const BASE := 11.6        # raio dela no pé
const LARGO := 3.0        # do caminho
const VOLTAS := 2.35
const ALTURA := 22.0
const PE := 4.0           # degraus acima do mar em que ela começa

var info: Dictionary
var semente := 0
var lado := 0
var origem := Vector2i.ZERO
var trecho: Trecho
var objetos: Dictionary = {}             # Mundo.indice -> {tipo, pos, giro}, como no Objetos
var por_chunk: Dictionary = {}           # Vector2i -> índices
var baus: Array[Dictionary] = []         # {pos, giro, tem}
var ruinas: Array[Vector2i] = []         # colunas em que tem bloco posto por cima do terreno
var mirante := Vector3.INF               # quem chega aqui vê o mundo em volta
var _topo := PackedByteArray()
var _bioma := PackedByteArray()
var _capa := PackedByteArray()           # Bloco de cima, ou AR = o do bioma
var _fundo := PackedByteArray()          # blocos de água, onde é mar
var _blocos_a_mais: Dictionary = {}      # Vector3i local -> Bloco
var _limpas: Dictionary = {}             # colunas em que nada nasce
var _dentes: Array[Vector3] = []         # x, z, altura das pedras em pé em volta do Farol

func _init(qual: Dictionary, da_semente: int) -> void:
	info = qual
	semente = da_semente * 7 + hash(String(qual["id"])) % 10007
	lado = qual["lado"]
	origem = qual["origem"]
	if info["id"] == "farol":
		for k in 4:
			var d := Vector2.from_angle(info["giro"] + k * 1.45 + Gerador._hash(semente, k, 1) * 0.7) * (18.0 + 12.0 * Gerador._hash(semente, k, 2))
			_dentes.append(Vector3(d.x, d.y, 6.0 + 8.0 * Gerador._hash(semente, k, 3)))

# O que tem na coluna, de uma vez só: negativo = mar, com tantos blocos de fundo; senão topo + bioma * 256 + bloco de cima * 4096.
# dx e dz contam do meio da ilha; de `a` a `f`, os ruídos de PASSOS.
func _coluna(dx: float, dz: float, a: float, b: float, c: float, d: float, e: float, f: float) -> int:
	return _farol(dx, dz, a, b, c, d, e, f)

static func _mar(ate_a_praia: float) -> int:
	return -clampi(1 + int(-ate_a_praia / DEGRAU_DE_AREIA), 1, Ilhas.FUNDO)

func _farol(dx: float, dz: float, _a: float, b: float, c: float, d: float, _e: float, f: float) -> int:
	var r := sqrt(dx * dx + dz * dz)
	var praia: float = (0.84 + 0.20 * c + 0.05 * d) * info["raio"] - r
	if praia <= 0.0:
		return _mar(praia)
	var alto := clampf(0.4 + praia * 0.17 + (b - 0.4) * 2.6, 0.0, 5.9)
	alto = lerpf(PE, alto, smoothstep(BASE, BASE + 7.0, r))
	var capa := Mundo.Bloco.AR
	for dente in _dentes:
		var q := Vector2(dx - dente.x, dz - dente.y).length()
		if q < 3.6:
			alto = maxf(alto, 3.0 + dente.z * pow(1.0 - q / 4.0, 0.55))
			capa = Mundo.Bloco.PEDRA
	if r < BASE + 1.0:
		capa = Mundo.Bloco.RUINA
		var vira := fposmod((atan2(dz, dx) - info["giro"]) / TAU, 1.0)
		var volta := floorf((BASE - r + (f - 0.5) * 0.6 * smoothstep(5.0, 8.0, r)) / LARGO - vira)
		if volta >= 0.0:
			alto = PE + minf((volta + vira) / VOLTAS, 1.0) * ALTURA
	var bioma := Terreno.Bioma.MATA if praia > 9.0 + 5.0 * c and r > BASE + 1.0 else Terreno.Bioma.CAMPO  # na torre o ar é limpo
	return NIVEL + int(alto) + bioma * 256 + capa * 4096

# De um ponto só, em coluna local. Pra quem desenha de longe.
func ponto(x: int, z: int) -> int:
	var r := PackedFloat32Array()
	for k in PASSOS.size():
		r.append(Gerador._noise(semente + k * 40, x / PASSOS[k], z / PASSOS[k]))
	return _coluna(x + 0.5 - lado / 2.0, z + 0.5 - lado / 2.0, r[0], r[1], r[2], r[3], r[4], r[5])

# Onde, em blocos contando da origem, brilha de noite o que se vê de longe; INF = nada.
func farol() -> Vector3:
	return Vector3(lado / 2.0 + 0.5, NIVEL + PE + ALTURA + 4.2, lado / 2.0 + 0.5) if info["id"] == "farol" else Vector3.INF

func levantar() -> Ilha:
	_relevo()
	_enfeitar()
	_por_blocos()
	_plantar()
	return self

func _relevo() -> void:
	var r: Array[PackedFloat32Array] = []
	for k in PASSOS.size():
		r.append(Ruido.mapa(semente + k * 40, PASSOS[k], lado))
	for m: PackedByteArray in [_topo, _bioma, _capa, _fundo]:
		m.resize(lado * lado)
	var meio := lado / 2.0
	var i := -1
	for z in lado:
		for x in lado:
			i += 1
			var tem := _coluna(x + 0.5 - meio, z + 0.5 - meio, r[0][i], r[1][i], r[2][i], r[3][i], r[4][i], r[5][i])
			if tem < 0:
				_fundo[i] = -tem
			else:
				_topo[i] = tem & 255
				_bioma[i] = tem >> 8 & 15
				_capa[i] = tem >> 12

# O que alguém deixou lá.
func _enfeitar() -> void:
	if info["id"] == "farol":
		_no_topo_do_farol()

func _no_topo_do_farol() -> void:
	var m := lado / 2
	var y := NIVEL + int(PE + ALTURA)
	mirante = Vector3(origem.x + m + 0.5, y + 1, origem.y + m + 0.5)
	for x in range(-3, 4):
		for z in range(-3, 4):
			if Vector2(x, z).length() < 3.1:
				_topo[m + x + (m + z) * lado] = y
				_capa[m + x + (m + z) * lado] = Mundo.Bloco.RUINA
				_limpas[m + x + (m + z) * lado] = true
	var k := 0
	for c: Vector2i in [Vector2i(2, 2), Vector2i(-2, 2), Vector2i(-2, -2), Vector2i(2, -2)]:
		for alto in [4, 2, 3, 1][k]:
			_blocos_a_mais[Vector3i(m + c.x, y + 1 + alto, m + c.y)] = Mundo.Bloco.RUINA
		ruinas.append(origem + Vector2i(m, m) + c)
		k += 1
	for alto in 2:  # a luz fica num pedestal, pra se ver lá de baixo
		_blocos_a_mais[Vector3i(m, y + 1 + alto, m)] = Mundo.Bloco.RUINA
	ruinas.append(origem + Vector2i(m, m))
	_por_objeto("cristal_luz", Vector3i(m, y + 3, m))
	mirante.x += 1.0
	baus.append({"pos": Vector3i(origem.x + m - 1, y + 1, origem.y + m), "giro": int(Gerador._hash(semente, 5, 5) * 4.0),
		"tem": {"lingote_ferro": 6, "bronze": 4, "cristal": 4, "remedio": 2}})

# local: em blocos, contando da origem.
func _por_objeto(tipo: String, local: Vector3i, giro := INF) -> void:
	var p := local + Vector3i(origem.x, 0, origem.y)
	var i := Mundo.indice(p)
	if not objetos.has(i):
		por_chunk.get_or_add(Mundo.pedaco(p.x, p.z), []).append(i)
	objetos[i] = {"tipo": tipo, "pos": p}
	if giro != INF:
		objetos[i]["giro"] = giro

func _por_blocos() -> void:
	var camada := lado * lado
	var blocos := PackedByteArray()
	blocos.resize(camada * (FUNDO + 1))
	blocos.fill(Mundo.Bloco.PEDRA)
	blocos.resize(camada * Mundo.TAM.y)  # o que cresce vem AR
	for i in camada:
		var y := _topo[i]
		if y == 0:
			for k in range(FUNDO + 1, NIVEL + 1):
				blocos[i + k * camada] = Mundo.Bloco.AGUA if k > NIVEL - _fundo[i] else Mundo.Bloco.PEDRA
			continue
		var capa := Gerador._capa(_bioma[i], y - NIVEL, i) if _capa[i] == Mundo.Bloco.AR else Vector2i(_capa[i], Mundo.Bloco.PEDRA)
		var obra := _capa[i] == Mundo.Bloco.RUINA
		if obra:
			capa.y = Mundo.Bloco.RUINA
		for k in range(FUNDO + 1, y - 2):
			blocos[i + k * camada] = Mundo.Bloco.RUINA if obra and k > NIVEL + 1 else Mundo.Bloco.PEDRA
		blocos[i + (y - 2) * camada] = capa.y
		blocos[i + (y - 1) * camada] = capa.y
		blocos[i + y * camada] = capa.x
	for p: Vector3i in _blocos_a_mais:
		blocos[p.x + p.z * lado + p.y * camada] = _blocos_a_mais[p]
	trecho = Trecho.new(origem, Vector2i(lado, lado))
	trecho.blocos = blocos
	trecho.topo = _topo
	trecho.bioma = _bioma

func _plantar() -> void:
	for z in lado:
		for x in lado:
			var i := x + z * lado
			var y := _topo[i]
			if y == 0 or _capa[i] != Mundo.Bloco.AR or _limpas.has(i):
				continue
			var planta: Array = Gerador.NATUREZA[_bioma[i]]
			if Gerador._hash(semente, x + 500, z + 500) < planta[0]:
				var tipo: String = Gerador._sortear(planta[1], Gerador._hash(semente, x + 2000, z + 2000))
				if Gerador.NA_NEVE.has(tipo) and Gerador._capa(_bioma[i], y - NIVEL, i).x == Mundo.Bloco.NEVE:
					tipo = Gerador.NA_NEVE[tipo]
				_por_objeto(tipo, Vector3i(x, y + 1, z))
