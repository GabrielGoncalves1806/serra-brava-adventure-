extends RefCounted
class_name Ilha
# Levanta uma ilha que não é a de casa: terra, árvores, ruína e baú. Só faz conta e não toca em nada do jogo: roda em outra linha do processador.
# A mesma semente dá sempre a mesma ilha. A forma de cada uma é uma função de coluna, que o Horizonte também usa pra desenhar ela de longe.

const NIVEL := Mundo.NIVEL_AGUA
# m entre um sorteio e outro em cada ruído: morro, morrinho, costa, praia, divisa, pedreira
const PASSOS := {"farol": [22.0, 10.0, 26.0, 8.0, 34.0, 19.0], "grande": [30.0, 11.0, 70.0, 14.0, 48.0, 24.0], "partida": [18.0, 9.0, 24.0, 8.0, 30.0, 12.0], "canion": [24.0, 9.0, 40.0, 9.0, 30.0, 14.0], "outono": [20.0, 9.0, 26.0, 8.0, 17.0, 12.0]}
const DEGRAU_DE_AREIA := 2.5  # m de mar pra cada bloco mais fundo

# o Farol: uma torre de pedra antiga, com um caminho em caracol por fora até o topo
const BASE := 11.6        # raio dela no pé
const LARGO := 3.0        # do caminho
const VOLTAS := 2.35
const ALTURA := 22.0
const PE := 4.0           # degraus acima do mar em que ela começa

# a Ilha Partida: um anel de pedra aberto pro lado da ilha de casa, com uma baía escondida em que se entra de barco
const BAIA := 21.0        # raio
const BAIA_PRA_FRENTE := 7.0
const PASSAGEM := 6.5     # metade da largura dela
const CHIFRE := 0.72      # rad, de cada lado da passagem: onde o anel é mais alto

# a Terra Grande: uma serra comprida de dois picos no meio; de um lado a mata, do outro o campo e o pântano
const ALTO := 28.0        # degraus acima do mar, no máximo
const SERRA := 62.0       # metade do comprimento da crista
const MATA := [0.30, 2.85]        # rad, a partir de uma ponta da crista
const PANTANO := [-2.95, -2.05]
const RIOS := [[[40, 58], [42, 84], [36, 118], [45, 154], [40, 190], [45, 228], [43, 270], [43, 310]],
	[[-140, 58], [-143, 84], [-149, 118], [-140, 152], [-147, 188], [-143, 226], [-143, 268], [-143, 308]]]  # [graus, m do meio], como em Rio.PONTOS
# Cada caverna é planejada num quadrado do tamanho da ilha de casa, com 17 m de rocha inteira no meio: é ali que fica o terreiro de uma ruína grande.
const CAVERNA_A := 112.0  # m do meio da ilha, uma na mata e outra no campo
const RUINAS := [["casa", "torre", "acampamento"], ["templo", "acampamento"]]
const TERREIRO := 13.0
const PICO := 54.0        # m do meio até o mais alto, pra frente da crista

# pronta, fica guardada no aparelho: da segunda vez em diante é só ler
const PASTA := "user://ilhas"
const GUARDA := 8         # arquivos
const FORMATO := 3        # muda quando muda o que vai no arquivo

var info: Dictionary
var semente := 0
var lado := 0
var origem := Vector2i.ZERO
var trecho: Trecho
var objetos: Dictionary = {}             # Mundo.indice -> {tipo, pos, giro}, como no Objetos
var por_chunk: Dictionary = {}           # Vector2i -> índices
var baus: Array[Dictionary] = []         # {pos, giro, tem}
var ruinas: Array[Vector2i] = []         # colunas em que tem bloco posto por cima do terreno
var rio: Dictionary = {}                 # Vector2i do mundo -> Vector2i da correnteza
var janelas: Array[Dictionary] = []      # as cavernas: {salas, bocas, de: onde o plano dela começa no mundo, semente, enfeites}
var cavernas: Array[Cavernas] = []       # os planos inteiros, só em quem acabou de ser levantada
var terreiros: Array[Dictionary] = []    # lugar guardado pra uma ruína grande: {pos: Vector3i, onde se pisa no meio, raio (chão plano), rocha (raio sem caverna embaixo), bioma}
var dungeons: Array[Dictionary] = []     # as que já vieram de pé, ver Berco.construir: {planta, lugar, pecas, abertas}. São da partida: não vão pro arquivo da ilha
var sem_lugar: Array[String] = []        # as que não couberam nela
var pontes: Array[Dictionary] = []       # de corda: {de, ate: Vector3 do mundo, onde se pisa em cada ponta, cai: m de barriga}
var ravina: Dictionary = {}              # a que já veio aberta, ver Ravinas.construir: {ravina, abertas, objetos}. Também é da partida
var cogumelos: Array[Dictionary] = []    # os do bosque de outono: {pos: Vector3i, onde o pé encosta no chão, alto, raio, gigante (só um)}
var mirante := Vector3.INF               # quem chega aqui vê o mundo em volta
var _topo := PackedByteArray()
var _bioma := PackedByteArray()
var _capa := PackedByteArray()           # Bloco de cima, ou AR = o do bioma
var _fundo := PackedByteArray()          # blocos de água, onde é mar
var _margem := PackedFloat32Array()      # m até a água do rio; vazio = não tem rio
var _blocos_a_mais: Dictionary = {}      # Vector3i local -> Bloco
var _limpas: Dictionary = {}             # colunas em que nada nasce
var _passos: Array = []
var _cos := 1.0
var _sin := 0.0
var _dentes: Array[Vector3] = []         # x, z, altura das pedras em pé em volta do Farol

func _init(qual: Dictionary, da_semente: int) -> void:
	info = qual
	semente = da_semente * 7 + hash(String(qual["id"])) % 10007
	lado = qual["lado"]
	_passos = PASSOS[qual["id"]]
	origem = qual["origem"]
	var giro: float = qual["giro"]
	if qual["id"] in ["partida", "canion", "outono"]:  # a passagem olha pra casa: é por ela que se conhece a ilha de longe
		var pra_casa := Vector2(Ilhas.CASA["centro"] - (qual["centro"] as Vector2i))
		giro = pra_casa.angle() + (Gerador._hash(semente, 1, 1) - 0.5) * 0.5
	_cos = cos(giro)
	_sin = sin(giro)
	if info["id"] == "canion":
		_dentes = Canion.por_colunas(semente)
	elif info["id"] == "farol":
		for k in 4:
			var d := Vector2.from_angle(info["giro"] + k * 1.45 + Gerador._hash(semente, k, 1) * 0.7) * (18.0 + 12.0 * Gerador._hash(semente, k, 2))
			_dentes.append(Vector3(d.x, d.y, 6.0 + 8.0 * Gerador._hash(semente, k, 3)))

# O que tem na coluna, de uma vez só: negativo = mar, com tantos blocos de fundo; senão topo + bioma * 256 + bloco de cima * 4096.
# dx e dz contam do meio da ilha; de `a` a `f`, os ruídos de PASSOS.
func _coluna(dx: float, dz: float, a: float, b: float, c: float, d: float, e: float, f: float) -> int:
	if info["id"] == "canion":
		return Canion.coluna(dx * _cos + dz * _sin, dz * _cos - dx * _sin, info["raio"], _dentes, a, b, c, d, e, f)
	if info["id"] == "outono":
		return Outono.coluna(dx * _cos + dz * _sin, dz * _cos - dx * _sin, info["raio"], a, b, c, d, e)
	if _dentes.size() > 0:
		return _farol(dx, dz, a, b, c, d, e, f)
	return _partida(dx, dz, a, b, c, d, e, f) if lado == 160 else _grande(dx, dz, a, b, c, d, e, f)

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

func _partida(dx: float, dz: float, a: float, b: float, c: float, d: float, e: float, f: float) -> int:
	var praia: float = (0.84 + 0.20 * c + 0.05 * d) * info["raio"] - sqrt(dx * dx + dz * dz)
	if praia <= 0.0:
		return _mar(praia)
	var ao_longo := dx * _cos + dz * _sin
	var de_lado := dz * _cos - dx * _sin
	var na_baia := BAIA + (e - 0.5) * 9.0 - sqrt((ao_longo - BAIA_PRA_FRENTE) * (ao_longo - BAIA_PRA_FRENTE) + de_lado * de_lado)
	var na_passagem := PASSAGEM + (d - 0.5) * 2.0 - absf(de_lado + sin(ao_longo * 0.09) * 2.0) if ao_longo > 0.0 else -99.0
	var agua := maxf(na_baia, na_passagem)
	if agua > 0.0:
		return -clampi(1 + int(agua / 1.7), 1, 5)
	var volta := absf(atan2(de_lado, ao_longo))
	var chifre := (volta - CHIFRE) / 0.62
	var pico := 7.0 + 19.0 * exp(-chifre * chifre)
	var perto_da_agua := minf(-na_baia, -na_passagem * 1.7)
	var alto := 0.6 + minf(minf(-agua, praia) * 0.22, 2.4)
	alto += pico * (0.62 + 0.38 * f + 0.12 * (b - 0.5)) * smoothstep(3.5, 13.0, perto_da_agua) * smoothstep(3.0, 13.0, praia)
	alto = minf(alto + (a - 0.5) * 1.2, ALTO)
	var degrau := int(maxf(alto, 0.0))
	var bioma := Terreno.Bioma.MATA if volta > 1.7 and degrau > 2 else Terreno.Bioma.CAMPO
	return NIVEL + degrau + bioma * 256 + (Mundo.Bloco.PEDRA if degrau > 9 else 0) * 4096

func _grande(dx: float, dz: float, a: float, b: float, c: float, d: float, e: float, f: float) -> int:
	var praia := minf((0.70 + 0.33 * c + 0.05 * d) * 240.0, 240.0) - sqrt(dx * dx + dz * dz)  # com baías e pontas
	if praia <= 0.0:
		return _mar(praia)
	var ao_longo := dx * _cos + dz * _sin
	var de_lado := dz * _cos - dx * _sin
	var torto := de_lado + (e - 0.5) * 44.0
	var fora := maxf(0.0, absf(ao_longo) - SERRA)
	var sobe := (1.0 - smoothstep(8.0, 86.0, sqrt(fora * fora + torto * torto))) * smoothstep(0.0, 34.0, praia)
	var alto := clampf((a * 0.7 + b * 0.3 - 0.22) * 10.0 + 1.0, 1.0, 6.9)
	alto = minf(alto, 0.5 + praia * 0.2)  # praia rasa em volta toda: dá pra desembarcar em qualquer canto
	var bioma := Terreno.Bioma.CAMPO
	var volta := atan2(de_lado, ao_longo) + (e - 0.5) * 0.35
	if volta > MATA[0] and volta < MATA[1] and praia > 9.0 + 9.0 * d:
		bioma = Terreno.Bioma.MATA
	elif volta > PANTANO[0] and volta < PANTANO[1]:
		var r := sqrt(dx * dx + dz * dz)
		var peso := smoothstep(0.0, 9.0, minf(volta - PANTANO[0], PANTANO[1] - volta) * r) * smoothstep(3.0, 12.0, praia)
		alto = lerpf(alto, 0.4, peso)
		if peso > 0.5:
			bioma = Terreno.Bioma.PANTANO
	var peso_da_serra := smoothstep(0.08, 0.24, sobe)
	if peso_da_serra > 0.0:
		var pico := 1.0 - smoothstep(0.0, 36.0, sqrt((ao_longo - PICO) * (ao_longo - PICO) + torto * torto))
		var outro := 1.0 - smoothstep(0.0, 27.0, sqrt((ao_longo + 50.0) * (ao_longo + 50.0) + torto * torto))
		alto = lerpf(alto, minf(4.0 + 19.0 * sobe * (0.36 + 0.64 * f) + 9.0 * pico + 6.0 * outro, ALTO), peso_da_serra)
		if peso_da_serra > 0.5:
			bioma = Terreno.Bioma.SERRA
	return NIVEL + int(alto) + bioma * 256

# De um ponto só, em coluna local. Pra quem desenha de longe.
func ponto(x: int, z: int) -> int:
	var r := PackedFloat32Array()
	for k in _passos.size():
		r.append(Gerador._noise(semente + k * 40, x / _passos[k], z / _passos[k]))
	return _coluna(x + 0.5 - lado / 2.0, z + 0.5 - lado / 2.0, r[0], r[1], r[2], r[3], r[4], r[5])

# Onde, em blocos contando da origem, brilha de noite o que se vê de longe; INF = nada.
func farol() -> Vector3:
	return Vector3(lado / 2.0 + 0.5, NIVEL + PE + ALTURA + 4.2, lado / 2.0 + 0.5) if info["id"] == "farol" else Vector3.INF

# Do disco, se já foi levantada por esta mesma versão do jogo; senão levanta e guarda. carimbo = a versão; "" = não guarda.
func trazer(carimbo: String) -> Ilha:
	if ler(carimbo):
		return self
	levantar()
	if carimbo != "":
		_guardar(carimbo)
	return self

func arquivo(carimbo: String) -> String:
	return "%s/%s_%d_%s.ilha" % [PASTA, info["id"], semente, ("%s %d" % [carimbo, FORMATO]).md5_text().left(10)]

# O arquivo: tamanho aberto (4 bytes), resumo do resto (32) e o resto, comprimido. Não bateu, não vale.
func ler(carimbo: String) -> bool:
	if carimbo == "" or not FileAccess.file_exists(arquivo(carimbo)):
		return false
	var tudo := FileAccess.get_file_as_bytes(arquivo(carimbo))
	if tudo.size() < 40 or _resumo(tudo.slice(36)) != tudo.slice(4, 36):
		return false
	var d: Variant = bytes_to_var(tudo.slice(36).decompress(tudo.decode_u32(0), FileAccess.COMPRESSION_ZSTD))
	if not d is Dictionary:
		return false
	trecho = Trecho.new(origem, Vector2i(lado, lado))
	for parte: String in ["blocos", "topo", "bioma", "rio"]:
		trecho.set(parte, d[parte])
	rio = d["rio"]
	for parte: String in ["objetos", "por_chunk", "mirante"]:
		set(parte, d[parte])
	for parte: String in ["baus", "ruinas", "terreiros", "janelas", "pontes", "cogumelos"]:
		get(parte).assign(d[parte])
	return true

func _guardar(carimbo: String) -> void:
	var d := {"blocos": trecho.blocos, "topo": trecho.topo, "bioma": trecho.bioma, "rio": rio}
	for parte: String in ["objetos", "por_chunk", "mirante", "baus", "ruinas", "terreiros", "janelas", "pontes", "cogumelos"]:
		d[parte] = get(parte)
	var aberto := var_to_bytes(d)
	var fechado := aberto.compress(FileAccess.COMPRESSION_ZSTD)
	var frente := PackedByteArray([0, 0, 0, 0])
	frente.encode_u32(0, aberto.size())
	DirAccess.make_dir_recursive_absolute(PASTA)
	var onde := arquivo(carimbo)
	var f := FileAccess.open(onde + ".tmp", FileAccess.WRITE)
	if f == null:
		return  # sem espaço, por exemplo: da próxima vez levanta de novo
	var gravou := f.store_buffer(frente) and f.store_buffer(_resumo(fechado)) and f.store_buffer(fechado)
	f.close()
	if not gravou or DirAccess.rename_absolute(onde + ".tmp", onde) != OK:
		DirAccess.remove_absolute(onde + ".tmp")
		return
	var velhas := Array(DirAccess.get_files_at(PASTA)).filter(func(a: String) -> bool: return a.ends_with(".ilha") and PASTA + "/" + a != onde)
	velhas.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_modified_time(PASTA + "/" + a) > FileAccess.get_modified_time(PASTA + "/" + b))
	for a: String in velhas.slice(GUARDA - 1):
		DirAccess.remove_absolute(PASTA + "/" + a)

static func _resumo(dados: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(dados)
	return h.finish()

func levantar() -> Ilha:
	_relevo()
	if info["id"] == "grande":
		_correr_rios()
		_guardar_terreiros()
		for k in terreiros.size():
			_abrir_caverna(k)
	_enfeitar()
	_por_blocos()
	_plantar()
	return self

func _relevo() -> void:
	var r: Array[PackedFloat32Array] = []
	for k in _passos.size():
		r.append(Ruido.mapa(semente + k * 40, _passos[k], lado))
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

# Já está no mundo: larga o rascunho, que na Terra Grande pesa mais que ela.
func esquecer() -> void:
	janelas.clear()
	for c in cavernas:  # ela e o terreno dela apontam um pro outro: sem soltar aqui, os dois ficariam na memória pra sempre
		c.terreno.ruinas._t = null
		c.terreno = null
	cavernas.clear()
	objetos = {}
	por_chunk = {}
	_blocos_a_mais.clear()
	_limpas.clear()
	for m: PackedByteArray in [_capa, _fundo]:
		m.clear()
	_margem.clear()

# O mesmo rio da ilha de casa: nasce no pé da serra, rebaixa o vale em volta e deságua no mar. E as poças do pântano.
func _correr_rios() -> void:
	var t := Terreno.new()
	t.semente = semente
	t.tam = lado
	t.meio = lado / 2
	t.giro = info["giro"]
	t.topo = _topo
	var leito := {}
	for por_onde: Array in RIOS:
		leito.merge(Rio.cavar(t, por_onde))
	_margem = Rio.margem(leito, lado)
	for c: Vector2i in leito:
		rio[c + origem] = leito[c]
	var poca := Ruido.mapa(semente + 611, 7.0, lado)
	for i in lado * lado:
		if _topo[i] == 0:
			continue
		if _margem[i] == 0.0:
			_topo[i] = 0
			_fundo[i] = 1
		elif _margem[i] < Terreno.VALE:
			_topo[i] = mini(_topo[i], NIVEL + maxi(0, ceili(_margem[i] - Terreno.MARGEM_PLANA)))
		if _bioma[i] == Terreno.Bioma.PANTANO and _topo[i] == NIVEL and _margem[i] > 2.0 and poca[i] > 0.62:
			_topo[i] = 0
			_fundo[i] = 1

# Dois chãos planos, um na mata e um no campo, com rocha inteira embaixo. Umas pedras em pé dizem que já teve alguma coisa ali.
func _guardar_terreiros() -> void:
	for k in 2:
		var pra := Vector2.from_angle(info["giro"] + (PI / 2.0 if k == 0 else -PI / 2.0)) * CAVERNA_A
		var c := Vector2i(lado / 2 + roundi(pra.x), lado / 2 + roundi(pra.y))
		var y := maxi(_topo[c.x + c.y * lado], NIVEL + 1)
		for x in range(-30, 31):
			for z in range(-30, 31):
				var r := Vector2(x, z).length()
				var i := c.x + x + (c.y + z) * lado
				if r <= TERREIRO:
					_topo[i] = y
					_limpas[i] = true
				elif _topo[i] > 0:  # a rampa em volta, pra ninguém ficar preso
					_topo[i] = clampi(_topo[i], y - ceili(r - TERREIRO), y + ceili(r - TERREIRO))
		terreiros.append({"pos": Vector3i(origem.x + c.x, y + 1, origem.y + c.y), "raio": TERREIRO, "rocha": Cavernas.LONGE_DO_COMECO, "bioma": _bioma[c.x + c.y * lado]})
		for n in 7:
			var d := Vector2.from_angle(n * TAU / 7.0) * 10.0
			_por_objeto(["menir", "menir_2", "coluna_quebrada"][n % 3], Vector3i(c.x + roundi(d.x), y + 1, c.y + roundi(d.y)), atan2(-d.x, -d.y))

# Planeja a caverna, os filões e as ruínas num quadrado igual ao da ilha de casa, e traz pra cá.
func _abrir_caverna(k: int) -> void:
	var n := Terreno.TAM
	var meio: Vector3i = terreiros[k]["pos"]
	var de := Vector2i(meio.x - origem.x, meio.z - origem.y) - Vector2i.ONE * Terreno.MEIO
	var t := Terreno.new()
	t.semente = semente + 17 + k * 31
	for z in n:
		var i := de.x + (de.y + z) * lado
		t.topo.append_array(_topo.slice(i, i + n))
		t.bioma.append_array(_bioma.slice(i, i + n))
		t.margem.append_array(_margem.slice(i, i + n))
	var sem_boca := t.topo.duplicate()
	for vez in 10:  # quase sempre a primeira serve
		t.topo = sem_boca.duplicate()
		t.cavernas = Cavernas.new(t, vez)
		if t.cavernas.inteira():
			break
	t.ruinas = Ruinas.new(t, RUINAS[k], false)
	for z in n:
		for x in n:
			_topo[de.x + x + (de.y + z) * lado] = t.topo[x + z * n]
	for i: int in t.cavernas.vazios:
		_blocos_a_mais[_do_plano(i, de)] = Mundo.Bloco.AR
	for i: int in t.ruinas.blocos:
		var p := _do_plano(i, de)
		_blocos_a_mais[p] = t.ruinas.blocos[i]
		ruinas.append(origem + Vector2i(p.x, p.z))
	var minerio := Filoes.achar(t)
	for i: int in minerio:
		_blocos_a_mais[_do_plano(i, de)] = minerio[i]
	for i: int in t.cavernas.rampas.keys() + t.cavernas.limpas.keys():
		_limpas[de.x + i % n + (de.y + i / n) * lado] = true
	var achados := []
	Gerador._encher_cavernas(t.semente, t, achados)
	var ocupadas := {}
	for o: Dictionary in achados + t.ruinas.objetos:
		var p: Vector3i = o["pos"]
		ocupadas[Mundo.indice(p)] = true
		_por_objeto(_mais_rico(o["tipo"], p), p + Vector3i(de.x, 0, de.y), o.get("giro", INF))
	for b: Dictionary in t.ruinas.baus:
		var tem := {}
		for id: String in b["tem"]:
			tem[id] = b["tem"][id] * 2
		baus.append({"pos": b["pos"] + Vector3i(origem.x + de.x, 0, origem.y + de.y), "giro": b["giro"], "tem": tem})
	cavernas.append(t.cavernas)
	janelas.append({"salas": t.cavernas.salas, "bocas": t.cavernas.bocas, "de": origem + de, "semente": t.semente, "enfeites": Grutas.achar(t.cavernas, t.semente, ocupadas, origem + de)})

static func _do_plano(i: int, de: Vector2i) -> Vector3i:
	return Vector3i(i % Terreno.TAM + de.x, i / (Terreno.TAM * Terreno.TAM), i / Terreno.TAM % Terreno.TAM + de.y)

# Longe de casa o minério é melhor: não tem veio pobre, e metade dos comuns é rico.
func _mais_rico(tipo: String, p: Vector3i) -> String:
	if not tipo.begins_with("veio_") or tipo == "veio_carvao" or tipo.ends_with("_rico"):
		return tipo
	if tipo.ends_with("_pobre"):
		return tipo.trim_suffix("_pobre")
	return tipo + "_rico" if Gerador._hash(semente + p.y, p.x + 100, p.z + 300) < 0.5 else tipo

# O que alguém deixou lá.
func _enfeitar() -> void:
	if info["id"] == "farol":
		_no_topo_do_farol()
	elif info["id"] == "partida":
		_no_fundo_da_baia()
	elif info["id"] == "outono":
		Outono.enfeitar(self)
	elif info["id"] == "canion":
		_lapidar()
		_estender_ponte()
		AldeiaDoParedao.erguer(self)
		SegredosDoCanion.por(self)
		mirante = Vector3(origem.x, 0, origem.y) + Vector3(pra_local(Canion.ALTA.x, Canion.ALTA.y).x + 0.5, NIVEL + Canion.ALTA_H + 1.0, pra_local(Canion.ALTA.x, Canion.ALTA.y).y + 0.5)

# O que uma coluna de terra não faz sozinha: o furo do arco, com o céu do outro lado, e o chapéu das pedras finas.
func _lapidar() -> void:
	for z in lado:
		for x in lado:
			var uv := de_frente(Vector2i(x, z))
			var i := x + z * lado
			var furo := int(Canion.furo(uv.x, uv.y))
			if furo > 0 and _topo[i] > NIVEL + furo:  # o chão passa a ser o de baixo: a luz desce até ele, e o arco é obra em cima
				for y in range(NIVEL + furo + 1, _topo[i] + 1):
					_blocos_a_mais[Vector3i(x, y, z)] = Mundo.Bloco.TERRA_VERMELHA
				_topo[i] = NIVEL + 2
				_capa[i] = Mundo.Bloco.AREIA
				_limpas[i] = true
				ruinas.append(origem + Vector2i(x, z))
			for dente in _dentes:
				var r := uv.distance_to(Vector2(dente.x, dente.y))
				if r >= Canion.PESCOCO and r < Canion.CHAPEU and _topo[i] > 0:
					var pe := pra_local(dente.x, dente.y)
					var alto := _topo[pe.x + pe.y * lado]
					for k in 3 if r < Canion.CHAPEU - 0.5 else 2:
						if alto - k > _topo[i] + 2:
							_blocos_a_mais[Vector3i(x, alto - k, z)] = Mundo.Bloco.TERRA_VERMELHA
							_limpas[i] = true
					ruinas.append(origem + Vector2i(x, z))

# A ponte de corda, da varanda da mesa alta até a outra mesa, por cima do cânion.
func _estender_ponte() -> void:
	var pontas := vao_da_ponte()
	var de := pra_local(Canion.PONTE_U, pontas.x)
	var ate := pra_local(Canion.PONTE_U, pontas.y)
	var y := NIVEL + int(Canion.PONTE_H) + 1
	var ponte := {"de": Vector3(de.x + origem.x + 0.5, y, de.y + origem.y + 0.5), "ate": Vector3(ate.x + origem.x + 0.5, y, ate.y + origem.y + 0.5), "cai": Canion.PONTE_CAI}
	pontes.append(ponte)
	var piso := PonteDeCorda.piso(ponte["de"], ponte["ate"], ponte["cai"])
	for c: Vector3i in piso:
		var p := c - Vector3i(origem.x, 0, origem.y)
		if _topo[p.x + p.z * lado] < c.y:
			_blocos_a_mais[p] = piso[c]
		_limpas[p.x + p.z * lado] = true
		ruinas.append(Vector2i(c.x, c.z))
	for ponta: Vector3 in [ponte["de"], ponte["ate"]]:  # os quatro mourões
		for m in PonteDeCorda.mouroes(ponte["de"], ponte["ate"], ponta):
			var c := Vector3i(m.floor()) - Vector3i(origem.x, 0, origem.y)
			var chao: int = _topo[c.x + c.z * lado]
			for k in range(chao + 1, y + 2):
				_blocos_a_mais[Vector3i(c.x, k, c.z)] = Formas.PILAR
			_limpas[c.x + c.z * lado] = true
			ruinas.append(origem + Vector2i(c.x, c.z))

# Em que v a ponte começa e acaba: do meio do cânion pra cada lado, até a mesa.
func vao_da_ponte() -> Vector2:
	var alto := NIVEL + int(Canion.PONTE_H)
	var v := Vector2.ONE * Canion.eixo(Canion.PONTE_U)
	for lado_dela in 2:
		for passo in 60:
			var c := pra_local(Canion.PONTE_U, v[lado_dela])
			if maxi(ponto(c.x, c.y), 0) & 255 >= alto:
				break
			v[lado_dela] += -0.5 if lado_dela == 0 else 0.5
	return v

# E a volta: que (u, v) tem a coluna local.
func de_frente(c: Vector2i) -> Vector2:
	var d := Vector2(c) + Vector2.ONE * (0.5 - lado / 2.0)
	return Vector2(d.x * _cos + d.y * _sin, d.y * _cos - d.x * _sin)

# A coluna local que fica em (u, v): metros do meio pro lado de casa, e de lado.
func pra_local(u: float, v: float) -> Vector2i:
	return Vector2i(floori(lado / 2.0 + u * _cos - v * _sin), floori(lado / 2.0 + u * _sin + v * _cos))

# No fundo da baía, de frente pra quem entra: um barco grande quebrado na areia, o que sobrou do acampamento de quem veio nele, e cristais nas pedras em volta.
func _no_fundo_da_baia() -> void:
	var pra := func(ao_longo: float, de_lado: float) -> Vector2i:
		return Vector2i(roundi(lado / 2.0 + ao_longo * _cos - de_lado * _sin), roundi(lado / 2.0 + ao_longo * _sin + de_lado * _cos))
	var fundo := BAIA_PRA_FRENTE
	while _topo[pra.call(fundo, 0.0).x + pra.call(fundo, 0.0).y * lado] == 0 and fundo > -50.0:
		fundo -= 0.5
	var y := NIVEL + 1
	for x in range(-9, 6):  # areia plana, da água até uns metros pra dentro
		for z in range(-9, 10):
			var c: Vector2i = pra.call(fundo - 5.0 + x, float(z))
			for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
				var i := c.x + d.x + (c.y + d.y) * lado
				if _topo[i] > 0:
					_topo[i] = mini(_topo[i], y + maxi(0, maxi(absi(z) - 6, -x - 6)))
					_limpas[i] = true
					_capa[i] = Mundo.Bloco.AR
	# o casco, deitado de proa pra terra: costelas e tábuas, com um lado mais comido que o outro
	for n in range(-5, 5):
		var meia := 2 if n > -4 else 1 if n > -5 else 0
		for z in range(-meia, meia + 1):
			var c: Vector2i = pra.call(fundo - 5.0 + n, float(z))
			var i := c.x + c.y * lado
			if _topo[i] == 0:
				continue
			_blocos_a_mais[Vector3i(c.x, _topo[i], c.y)] = Mundo.Bloco.LISA
			if absi(z) == meia:
				var sobra := 3 if meia == 0 else (2 if z < 0 else 1) + (1 if n % 3 == 0 else 0) - (1 if Gerador._hash(semente, n + 20, z + 9) < 0.35 else 0)
				for k in sobra:
					_blocos_a_mais[Vector3i(c.x, _topo[i] + 1 + k, c.y)] = Mundo.Bloco.LISA
				if sobra > 0:
					ruinas.append(origem + c)
	# o que restou do mastro, com a verga caída encostada nele: é o que se vê da entrada da baía
	var mastro: Vector2i = pra.call(fundo - 3.0, 0.0)
	var pe := _topo[mastro.x + mastro.y * lado] + 1
	for k in 8:
		_blocos_a_mais[Vector3i(mastro.x, pe + k, mastro.y)] = Mundo.Bloco.LISA
	ruinas.append(origem + mastro)
	var verga := Vector2i(0, 1) if absf(_cos) > absf(_sin) else Vector2i(1, 0)
	for k: int in [1, 2, 3, 4]:
		for baixo in 2:
			_blocos_a_mais[Vector3i(mastro.x + verga.x * k, pe + 6 - k - baixo, mastro.y + verga.y * k)] = Mundo.Bloco.LISA
		ruinas.append(origem + mastro + verga * k)
	for o: Array in [["tenda_rasgada", -7.0, 5.0, 0.6], ["fogueira_velha", -5.0, -5.0, 0.0], ["ossada", -8.0, -3.5, 2.2], ["mesa_velha", -9.0, 3.0, 1.0]]:
		_em_pe(o[0], pra.call(fundo + o[1], o[2]), o[3])
	for k in 9:
		var c: Vector2i = pra.call(BAIA_PRA_FRENTE + cos(1.1 + k * 0.51) * (BAIA + 6.5), sin(1.1 + k * 0.51) * (BAIA + 6.5))
		_em_pe("cristal_luz" if k % 2 == 0 else "flor_brejo", c, k * 1.3)
	var bau: Vector2i = pra.call(fundo - 5.0 - 1.0, 0.0)
	baus.append({"pos": Vector3i(origem.x + bau.x, _topo[bau.x + bau.y * lado] + 1, origem.y + bau.y), "giro": 0,
		"tem": {"remedio": 3, "lingote_cobre": 6, "fio_cobre": 4, "engrenagem": 2, "tocha": 8, "semente_milho": 4}})

# Em cima do chão desta coluna, se ela é seca.
func _em_pe(tipo: String, c: Vector2i, giro: float) -> void:
	var i := c.x + c.y * lado
	if _topo[i] > 0 and not _blocos_a_mais.has(Vector3i(c.x, _topo[i] + 1, c.y)):
		_por_objeto(tipo, Vector3i(c.x, _topo[i] + 1, c.y), giro)
		_limpas[i] = true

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
	blocos.resize(camada * NIVEL)
	blocos.fill(Mundo.Bloco.PEDRA)
	blocos.resize(camada * Mundo.TAM.y)  # o que cresce vem AR
	var areia: bool = info["id"] in ["canion", "outono"]
	for i in camada:
		var y := _topo[i]
		if y == 0:
			for k in range(NIVEL - _fundo[i] + 1, NIVEL + 1):
				blocos[i + k * camada] = Mundo.Bloco.AGUA
			if areia and _fundo[i] < Ilhas.FUNDO:
				blocos[i + (NIVEL - _fundo[i]) * camada] = Mundo.Bloco.AREIA
			continue
		for k in range(y + 1, NIVEL):  # rampa de caverna
			blocos[i + k * camada] = Mundo.Bloco.AR
		if _bioma[i] == Terreno.Bioma.CANION:  # a parede do cânion mostra o miolo: é tudo da mesma terra, até embaixo do mar
			for k in range(NIVEL - 4, y + 1):
				blocos[i + k * camada] = _capa[i] if k > y - 3 else Mundo.Bloco.TERRA_VERMELHA
			continue
		var capa := Gerador._capa(_bioma[i], y - NIVEL, i) if _capa[i] == Mundo.Bloco.AR else Vector2i(_capa[i], Mundo.Bloco.PEDRA)
		var obra := _capa[i] == Mundo.Bloco.RUINA
		if obra:
			capa.y = Mundo.Bloco.RUINA
		for k in range(NIVEL, y - 2):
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
	trecho.rio = rio

func _plantar() -> void:
	if info["id"] == "canion":
		Canion.plantar(self)
		return
	if info["id"] == "outono":
		Outono.plantar(self)
		return
	for z in lado:
		for x in lado:
			var i := x + z * lado
			var y := _topo[i]
			if y == 0 or _capa[i] != Mundo.Bloco.AR or _limpas.has(i) or not _margem.is_empty() and _margem[i] < Gerador.LONGE_DO_RIO:
				continue
			var planta: Array = Gerador.NATUREZA[_bioma[i]]
			if Gerador._hash(semente, x + 500, z + 500) < planta[0]:
				var tipo: String = Gerador._sortear(planta[1], Gerador._hash(semente, x + 2000, z + 2000))
				if Gerador.NA_NEVE.has(tipo) and Gerador._capa(_bioma[i], y - NIVEL, i).x == Mundo.Bloco.NEVE:
					tipo = Gerador.NA_NEVE[tipo]
				_por_objeto(tipo, Vector3i(x, y + 1, z))
