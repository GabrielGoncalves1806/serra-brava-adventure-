extends Node3D
class_name Masmorra
# Uma dungeon no mundo: onde ela fica, que pedra ela tem e em que sala está cada ponto.
# Por dentro tudo é contado como na Alvenaria; `no_mundo` e `daqui` fazem a volta.

const DEGRAU := 3.0         # ver corte_em
const RAMPA := 8             # blocos depois da porta do tronco em que ainda se corta o morro: ver _soleira

var planta: Planta
var canto: Vector3i         # onde fica o canto da casa (0, 0) da planta, no chão das salas
var giro := 0               # quartos de volta da planta
var desce := 0              # degraus da escada
var pecas: Array[Dictionary] = []  # {o_que, onde: Vector3i do mundo, sala}
var caixa: AABB             # tudo, com a casca e a escada
var estado: EstadoDaMasmorra
var vivas: SalasVivas       # o que tem dentro; null enquanto a ilha dela não chega
var _mundo: Mundo
var _miolos: Array[AABB] = []
var _furo := 0             # 0 = falta olhar, 1 = inteira, 2 = furada: ver furada
var _faixas: Array = []     # na planta livre, o ar de cada sala em caixas: ver ChaoDaSala

func montar(mundo: Mundo, da: Planta, lugar: Dictionary) -> void:
	_mundo = mundo
	planta = da
	estado = EstadoDaMasmorra.new(da)
	canto = lugar["canto"]
	giro = lugar["giro"]
	desce = lugar["desce"]
	for k in planta.salas.size():
		_miolos.append(Lote.no_mundo(Alvenaria.miolo(planta, k), canto, giro))
		if planta.livre:
			_faixas.append(Alvenaria.faixas(planta, k).map(func(c: AABB) -> AABB: return Lote.no_mundo(c, canto, giro)))
	caixa = caixa_de(planta, lugar)

# Tudo que ela ocupa, com a casca e a escada.
static func caixa_de(da: Planta, lugar: Dictionary) -> AABB:
	var pe := Alvenaria.pe_da_escada(da)
	var tudo := AABB(pe + Vector3i(-1, 0, -3), Vector3(3, lugar["desce"] + Alvenaria.ESCADA, lugar["desce"] + 3))
	if da.caracol:
		tudo = Alvenaria.miolo(da, Planta.ENTRADA)
		tudo.size.y = lugar["desce"] + Alvenaria.ESCADA
	for k in da.salas.size():
		tudo = tudo.merge(Alvenaria.miolo(da, k))
	return Lote.no_mundo(tudo, lugar["canto"], lugar["giro"]).grow(Alvenaria.CASCA)

func dados() -> Dictionary:
	return Dados.masmorra(planta.id)

func tema() -> String:
	return dados().get("tema", "")

func no_mundo(local: Vector3i) -> Vector3i:
	return Lote.girar(local, giro) + canto

func daqui(p: Vector3i) -> Vector3i:
	return Lote.girar(p - canto, posmod(-giro, 4))

# A pedra dela e o que tem dentro, em células do mundo: {blocos, pecas}. terra = o Mundo ou a TerraDeIlha. Só conta: serve fora da linha principal.
static func obra(da: Planta, lugar: Dictionary, terra: Object) -> Dictionary:
	var feita := Alvenaria.new(da, lugar["desce"])
	var blocos := {}
	for p: Vector3i in feita.blocos:
		blocos[Lote.girar(p, lugar["giro"]) + (lugar["canto"] as Vector3i)] = Alvenaria.virado(feita.blocos[p], lugar["giro"])
	_na_saida(blocos, terra)
	if da.caracol:
		_soleira(blocos, da, lugar, terra)
	var lista: Array[Dictionary] = []
	for peca in feita.pecas:
		lista.append({"o_que": peca["o_que"], "onde": Lote.girar(peca["onde"], lugar["giro"]) + (lugar["canto"] as Vector3i), "sala": peca["sala"]})
	var limpas: Array[Vector2i] = []  # nada do mapa nasce dentro da casca do tronco
	for x in range(-9, 10) if da.caracol else []:
		for z in range(-9, 10):
			if x * x + z * z <= 81:
				var c := Lote.girar(da.pe + Vector3i(x, 0, z), lugar["giro"]) + (lugar["canto"] as Vector3i)
				limpas.append(Vector2i(c.x, c.z))
	if da.caracol:  # nem na frente da porta
		var pra := Caracol.rumo(lugar["desce"])
		for longe in range(9, 22):
			for n in range(-3, 4):
				var c := Lote.girar(da.pe + Vector3i(pra.x * longe + absi(pra.y) * n, 0, pra.y * longe + absi(pra.x) * n), lugar["giro"]) + (lugar["canto"] as Vector3i)
				limpas.append(Vector2i(c.x, c.z))
	return {"blocos": blocos, "pecas": lista, "limpas": limpas}

# Põe a pedra dela no mundo, como se a ilha tivesse nascido assim. pronta = as peças de quem já veio com a pedra posta: ver Berco.construir.
func assentar(pronta: Array[Dictionary] = []) -> void:
	pecas = pronta
	if pecas.is_empty():
		var feita := obra(planta, {"canto": canto, "giro": giro, "desce": desce}, _mundo)
		_mundo.assentar(feita["blocos"])
		_mundo.abrir_colunas(feita["limpas"])
		pecas = feita["pecas"]
	vivas = SalasVivas.new()
	vivas.montar(self, _mundo)
	if not Eventos.bloco_mudou.is_connected(_ao_mudar):
		Eventos.bloco_mudou.connect(_ao_mudar)
		_mundo.recarregado.connect(func() -> void: _furo = 0)
	add_child(vivas)

func _ao_mudar(p: Vector3i) -> void:
	if dela(p):
		_furo = 0 if _mundo.solido(p) else 2   # tapou de volta: olha tudo de novo

# Lá em cima ela não tapa nada: a casca só existe embaixo do chão, e a escada sai a céu aberto.
static func _na_saida(blocos: Dictionary, terra: Object) -> void:
	for p: Vector3i in blocos.keys():
		if blocos[p] != Mundo.Bloco.AR:
			var chao: int = terra.nasceu(p.x, p.z)
			if p.y > (chao if chao > 0 else Mundo.NIVEL_AGUA - 1):  # 0 = passa embaixo de rio ou de mar, e lá é tudo casca
				blocos.erase(p)

# Em volta do tronco o chão pode ser mais alto que o piso dele: no vão da porta e até onde se fica de pé lá fora, essa terra sai. Se o morro continua, dali em diante o corte sobe com ele, um degrau por bloco.
static func _soleira(blocos: Dictionary, da: Planta, lugar: Dictionary, terra: Object) -> void:
	var pra := Caracol.rumo(lugar["desce"])
	for longe in range(1, Caracol.PORTA + RAMPA + 1):
		for n in range(-1, 2):
			var pisa := int(lugar["desce"]) + 1 + maxi(0, longe - Caracol.PORTA)
			var c := Lote.girar(da.pe + Vector3i(pra.x * longe + absi(pra.y) * n, pisa, pra.y * longe + absi(pra.x) * n), lugar["giro"]) + (lugar["canto"] as Vector3i)
			for y in range(c.y, terra.nasceu(c.x, c.z) + 1):
				blocos[Vector3i(c.x, y, c.z)] = Mundo.Bloco.AR

# O número da sala em que o ponto está; -1 = em nenhuma. Onde uma passa à vista por cima da outra, é a de quem tem o chão logo embaixo dele.
func sala_em(p: Vector3) -> int:
	if not caixa.has_point(p):
		return -1
	var melhor := -1
	var chao := -INF
	for k in _miolos.size():
		if not _miolos[k].has_point(p):
			continue
		if not planta.livre:
			return k
		for f: AABB in _faixas[k]:
			if f.position.y > chao and f.has_point(p):
				melhor = k
				chao = f.position.y
	return melhor

# O ponto está no ar da sala k, ou a menos de `folga` blocos dele?
func na_sala(p: Vector3, folga: float, k: int) -> bool:
	return _miolos[k].grow(folga).has_point(p) and (not planta.livre or _faixas[k].any(func(f: AABB) -> bool: return f.grow(folga).has_point(p)))

# O ar da sala em caixas, no mundo. O pé de cada uma é onde se pisa.
func faixas(k: int) -> Array:
	return _faixas[k] if planta.livre else [_miolos[k]]

# Na visão de cima, y daqui pra cima se abre pra quem está em p; INF = não é lá dentro. Na sala de chão muito desigual sobe com a pessoa, de DEGRAU em DEGRAU: refazer o desenho custa.
func corte_em(p: Vector3) -> float:
	var onde := em_volta(p + Vector3.UP * 0.5)
	if onde.is_empty():
		return INF
	var pe := canto.y + planta.pe.y
	if planta.caracol and sala_em(p + Vector3.UP * 0.5) < 0 and onde.size() == 1:  # dentro do tronco o corte sobe com a pessoa
		return pe + ceilf((p.y - pe) / DEGRAU) * DEGRAU + Masmorras.PAREDE
	if not planta.livre or sala_em(p + Vector3.UP * 0.5) < 0 and onde.size() == 1:  # na grade, tudo no mesmo chão; na escada, só no pé dela
		return pe + Masmorras.PAREDE if p.y < pe + Masmorras.PAREDE - 1 else INF
	var de := INF
	var ate := -INF
	for k: int in onde:
		for f: AABB in _faixas[k]:
			if onde.size() == 1 or f.grow(3.0).has_point(p):
				de = minf(de, f.position.y)
				ate = maxf(ate, f.position.y)
	if ate - de > DEGRAU:
		ate = minf(ate, de + ceilf((p.y - de) / DEGRAU) * DEGRAU)
	return ate + Masmorras.PAREDE

# Onde se pisa mais perto do meio da sala.
func meio_da_sala(k: int) -> Vector3:
	var meio := _miolos[k].get_center()
	var melhor := Vector3(meio.x, _miolos[k].position.y, meio.z)
	if planta.livre:
		var perto := INF
		for f: AABB in _faixas[k]:
			var q := Vector3(clampf(meio.x, f.position.x + 0.5, f.end.x - 0.5), f.position.y, clampf(meio.z, f.position.z + 0.5, f.end.z - 0.5))
			if Fauna._distancia(q, meio) < perto:
				perto = Fauna._distancia(q, meio)
				melhor = q
	return melhor

# As salas de um ponto: a dele ou, no vão de uma porta, as duas; na escada, a da entrada. [] = lá fora.
func em_volta(p: Vector3) -> Array:
	var sala := sala_em(p)
	if sala >= 0:
		return [sala]
	if not caixa.has_point(p):
		return []
	for v in planta.portas:
		if Lote.no_mundo(Alvenaria.vao(v), canto, giro).grow(0.05).has_point(p):
			return [v.de, v.ate]
	return [Planta.ENTRADA] if dela(Vector3i(p.floor())) else []

# Este ponto está nas salas de baixo, ou no vão entre duas delas? No tronco não: de lá, até do fundo, se vê pela porta a copa da árvore vizinha.
func no_fundo(p: Vector3) -> bool:
	var salas := em_volta(p)
	return not salas.is_empty() and not salas.has(Planta.ENTRADA)

# Alguém já abriu buraco nela? Antes da vitória não dá: a pedra é selada.
func furada() -> bool:
	if estado.vitorias > 0 and _furo == 0:
		_furo = 1
		for i: int in _mundo.diferencas:
			if _mundo.diferencas[i] == Mundo.Bloco.AR and dela(Mundo.lugar(i)):
				_furo = 2
				break
	return estado.vitorias > 0 and _furo == 2

func miolo(sala: int) -> AABB:
	return _miolos[sala]

# Esta célula é dela? O ar das salas, a escada e a casca de pedra em volta.
func dela(p: Vector3i) -> bool:
	var meio := Vector3(p) + Vector3.ONE * 0.5
	if not caixa.has_point(meio):
		return false
	if range(_miolos.size()).any(func(k: int) -> bool: return na_sala(meio, Alvenaria.CASCA, k)):
		return true
	if planta.caracol:  # o tronco, do chão do salão até a rua
		return p.y > canto.y and na_sala(Vector3(meio.x, _miolos[Planta.ENTRADA].position.y + 0.5, meio.z), Alvenaria.CASCA, Planta.ENTRADA)
	# a escada: cada degrau com a casca dele, que passa por cima e por baixo dos vizinhos
	var c := daqui(p) - Alvenaria.pe_da_escada(planta)
	if absi(c.x) > 1 + Alvenaria.CASCA or c.z < -3 or c.z > desce - 1 + Alvenaria.CASCA:
		return false
	return c.y >= maxi(c.z + 1 - Alvenaria.CASCA, 0) - Alvenaria.CASCA and c.y < clampi(c.z + 1 + Alvenaria.CASCA, 0, desce) + Alvenaria.ESCADA + Alvenaria.CASCA

# Ninguém quebra, põe nem molha aqui? Tudo dela, até o chefe cair; depois, só a sala dele, que é onde se luta de novo.
func selada(p: Vector3i) -> bool:
	return estado.selada() or na_sala(Vector3(p) + Vector3.ONE * 0.5, Alvenaria.CASCA, Planta.CHEFE)

# Onde se fica de pé do lado de fora, olhando pra escada.
func porta_de_fora() -> Vector3i:
	return no_mundo(planta.pe + (Caracol.porta(desce) if planta.caracol else Vector3i(0, desce + 1, desce + 1)))

func salvar() -> Dictionary:
	return {"planta": planta.salvar(), "canto": [canto.x - Mundo.MEIO, canto.y, canto.z - Mundo.MEIO], "giro": giro, "desce": desce, "estado": estado.salvar()}

func carregar(d: Dictionary) -> void:
	estado.carregar(d)
	if vivas != null:
		vivas.refazer()

static func lugar_do_save(d: Dictionary) -> Dictionary:
	return {"canto": Vector3i(int(d["canto"][0]) + Mundo.MEIO, int(d["canto"][1]), int(d["canto"][2]) + Mundo.MEIO), "giro": int(d["giro"]), "desce": int(d["desce"])}
