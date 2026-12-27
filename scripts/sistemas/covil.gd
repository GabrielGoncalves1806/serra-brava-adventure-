extends Node3D
class_name Covil
# O canto do ogro na serra: onde fica, quando ele está lá e quando volta. Um só por ilha.

const DIAS := 5                  # sem ele, depois de derrotado
const NASCE_ATE := 74.0          # m de quem está mais perto: daí pra lá ele nem existe
const SOME_A := 84.0
const NASCE_DE := 26.0           # e nunca mais perto que isto
const AO_ABRIR := 14.0           # a não ser que a partida tenha sido aberta ali do lado
const CENTRO := [58.0, 96.0]     # m do meio da ilha
const LONGE_DE_OBRA := 45.0      # m de qualquer coisa construída; se não der, LONGE_DE_OBRA_MIN
const LONGE_DE_OBRA_MIN := 20.0
const EM_CIMA := 9.0             # construíram no lugar dele
const LONGE_DE_LUGAR := 16.0     # m de boca de caverna e de ruína
const LONGE_DE_LOBO := 24.0
const AQUECE := 5.0
const FOGO_A := 3.4              # m entre onde ele senta e a fogueira
const PASSO := 3
const OLHA_DE_PERTO := 40        # quantos dos melhores lugares se conferem árvore por árvore
const LIMPO := 8                 # m em volta

var lugar := Vector3.INF         # onde ele senta; INF = ainda não escolhido, ou não há onde
var ogro: Ogro
var volta_em := 0.0              # Jogo.tempo
var visto := false               # já chegaram perto dele uma vez
var _mundo: Mundo
var _objetos: Objetos
var _olha_em := 0.0
var _abriu := 2                  # as primeiras olhadas depois de abrir a partida
var _acampamento: Node3D
var _fogo: Fogo
var _procurou := false

func montar(mundo: Mundo, objetos: Objetos) -> void:
	_mundo = mundo
	_objetos = objetos
	add_to_group("persistente")
	add_to_group("passa_junto")

func em_casa() -> bool:
	return Jogo.tempo >= volta_em

func perto(p: Vector3, quanto: float) -> bool:
	return lugar != Vector3.INF and em_casa() and Fauna._distancia(p, lugar) < quanto

# A fogueira dele esquenta igual à de gente.
func aquece(p: Vector3) -> bool:
	return perto(p, AQUECE + FOGO_A) and p.distance_to(_do_fogo()) < AQUECE

func _physics_process(dt: float) -> void:
	_olha_em -= dt
	if _olha_em > 0:
		return
	_olha_em = 0.5
	var pessoa := Jogo.mais_perto(lugar if lugar != Vector3.INF else Vector3.ZERO)
	if pessoa == null or Jogo.fauna == null or not _objetos.montado():  # sem as árvores, ele nasceria dentro de uma
		return
	if ogro != null:
		var longe := Fauna._distancia(ogro.corpo.position, pessoa.corpo.position)
		visto = visto or longe < 30.0
		if longe > SOME_A:
			Jogo.fauna.sumir(ogro)
			ogro = null
		return
	if em_casa() and not _procurou:
		_procurou = true
		if lugar == Vector3.INF or not _serve(lugar, EM_CIMA):
			_escolher()
		_acampar()
	elif _acampamento == null and lugar != Vector3.INF:
		_acampar()
	if _fogo != null:  # sem ele, o fogo apaga e os ossos ficam
		_fogo.acender(em_casa())
	if not em_casa() or lugar == Vector3.INF:
		return
	var d := Fauna._distancia(lugar, pessoa.corpo.position)
	_abriu -= 1
	if d < NASCE_ATE and (_abriu >= 0 and d > AO_ABRIR or d > NASCE_DE and not Jogo.fauna.a_vista(lugar)):
		if _serve(lugar, EM_CIMA):
			_nascer()
		else:
			_procurou = false  # cresceu ou construíram alguma coisa aqui: procura outro

func adiantar(dt: float) -> void:
	if ogro != null and ogro.atencao.fase == Atencao.Fase.CALMO:
		ogro._sarar(dt)

func _nascer() -> void:
	ogro = Jogo.fauna.criar("ogro", lugar)
	ogro.casa = lugar
	ogro.quintal = 9.0
	ogro.cochila = true
	ogro.fogo = _do_fogo()
	ogro.morreu.connect(_ao_morrer)

func _ao_morrer(_quem: Animal) -> void:
	ogro = null
	visto = true
	volta_em = Jogo.tempo + DIAS * float(Dados.const_("dia_segundos"))
	_procurou = false
	if _fogo != null:
		_fogo.acender(false)
	Eventos.aviso.emit("O ogro da serra caiu!")

func _do_fogo() -> Vector3:
	var pra := Vector3(Mundo.MEIO + 0.5 - lugar.x, 0, Mundo.MEIO + 0.5 - lugar.z).normalized()  # olha pro meio da ilha
	var p := lugar + pra * FOGO_A
	return Vector3(p.x, _mundo.altura(floori(p.x), floori(p.z)), p.z)

# O mais alto e aberto da serra que não encosta em nada de ninguém. A conta é do Terreno, então a ilha dá sempre os mesmos lugares, na mesma ordem.
func _escolher() -> void:
	lugar = Vector3.INF
	var lista := _candidatos()
	for folga: float in [LONGE_DE_OBRA, LONGE_DE_OBRA_MIN]:
		for c: Vector2i in lista:
			var p := Vector3(c.x + 0.5, _mundo.altura(c.x, c.y), c.y + 0.5)
			if _serve(p, folga):
				lugar = p
				return

func _candidatos() -> Array[Vector2i]:
	var t := Terreno.da(Jogo.semente)
	var notas := {}
	var evita: Array = t.cavernas.bocas + t.ruinas.lista
	var volta: Array[int] = []  # quanto somar ao índice pra cada ponto em volta
	var folga: Array[float] = []
	for raio: int in [3, 6, 9]:
		for k in 8:
			volta.append(roundi(cos(k * TAU / 8) * raio) + roundi(sin(k * TAU / 8) * raio) * Terreno.TAM)
			folga.append(raio / 4.0)
	for x in range(Mundo.MEIO - int(CENTRO[1]), Mundo.MEIO + int(CENTRO[1]) + 1, PASSO):
		for z in range(Mundo.MEIO - int(CENTRO[1]), Mundo.MEIO + int(CENTRO[1]) + 1, PASSO):
			var i := x + z * Terreno.TAM
			var r := Vector2(x - Mundo.MEIO, z - Mundo.MEIO).length()
			if t.bioma[i] != Terreno.Bioma.SERRA or t.topo[i] == 0 or r < CENTRO[0] or r > CENTRO[1]:
				continue
			if evita.any(func(b: Dictionary) -> bool: return Vector2(b["pos"].x - x, b["pos"].z - z).length() < LONGE_DE_LUGAR):
				continue
			var torto := 0.0  # precisa de chão pra lutar: cada ponto em volta que foge da altura dele tira nota
			for k in volta.size():
				var y: int = t.topo[i + volta[k]]
				torto += maxf(0.0, absf(y - t.topo[i]) - folga[k]) * (1.6 if y > t.topo[i] else 1.0)
			notas[Vector2i(x, z)] = t.topo[i] - Terreno.NIVEL - torto * 0.8
	var lista: Array[Vector2i] = []
	lista.assign(notas.keys())
	var melhor := func(a: Vector2i, b: Vector2i) -> bool: return notas[a] > notas[b] if notas[a] != notas[b] else a.x * 1000 + a.y < b.x * 1000 + b.y
	lista.sort_custom(melhor)
	# árvore e pedra em volta travam quem rola: entre os melhores, ganha o mais limpo
	lista = lista.slice(0, OLHA_DE_PERTO)
	for c in lista:
		notas[c] -= 2.0 * _estorvos(c)
	lista.sort_custom(melhor)
	return lista

func _estorvos(c: Vector2i) -> int:
	var quantos := 0
	var t := Terreno.da(Jogo.semente)
	for x in range(-LIMPO, LIMPO + 1):
		for z in range(-LIMPO, LIMPO + 1):
			if x * x + z * z <= LIMPO * LIMPO:
				var p := Vector3i(c.x + x, t.topo[c.x + x + (c.y + z) * Terreno.TAM] + 1, c.y + z)
				var o: Variant = _mundo.ocupados.get(p)
				quantos += 1 if o is ObjetoMundo and o.tapa(o.celula) or _mundo.segura_de_longe(p) else 0
	return quantos

# Cabe ele inteiro, em terra, longe do que construíram e de bloco posto à mão?
func _serve(p: Vector3, folga: float) -> bool:
	var pe := Vector3i(p.floor())
	if pe.y <= Mundo.NIVEL_AGUA or not _mundo.solido(pe + Vector3i.DOWN):
		return false
	for x in range(-1, 2):
		for z in range(-1, 2):
			for y in 3:
				if _mundo.barra_mesmo_longe(pe + Vector3i(x, y + (1 if x != 0 or z != 0 else 0), z)):
					return false
	var achados: Array = Terreno.da(Jogo.semente).ruinas.baus.map(func(b: Dictionary) -> Vector3i: return b["pos"])
	for e: Estrutura in Jogo.construcao.todas() if Jogo.construcao != null else []:
		if Fauna._distancia(e.position, p) < folga and not achados.has(e.celula):
			return false
	for i: int in _mundo.diferencas:
		if _mundo.diferencas[i] != Mundo.Bloco.AR and Fauna._distancia(Vector3(Mundo.lugar(i)), p) < minf(folga, 12.0):
			return false
	return true

# Fogueira, ossos e a fumaça que se vê de longe. Só desenho: não ocupa lugar.
func _acampar() -> void:
	if _acampamento != null:
		_acampamento.queue_free()
		_acampamento = null
		_fogo = null
	if lugar == Vector3.INF:
		return
	_acampamento = Node3D.new()
	add_child(_acampamento)
	var onde := _do_fogo()
	_por("fogueira", onde, 0.0, 1.35)
	var fogo := Fogo.da_fogueira()
	fogo.position = onde
	fogo.scale = Vector3.ONE * 1.35
	fogo.fumaca_de_longe()
	_acampamento.add_child(fogo)
	_fogo = fogo
	var frente := (onde - lugar).normalized()
	var lado := frente.cross(Vector3.UP).normalized()
	for o: Array in [["ossada", lado * 4.6, 0.8, 1.5], ["ossada", lado * -4.2 + frente * 1.2, 2.6, 1.1], ["tronco_caido", frente * 3.0 + lado, 1.9, 1.0]]:
		var p: Vector3 = onde + o[1]
		_por(o[0], Vector3(p.x, _mundo.altura(floori(p.x), floori(p.z)), p.z), o[2], o[3])

func _por(modelo: String, onde: Vector3, giro: float, tamanho: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Modelos.malha(modelo)
	m.position = onde
	m.rotation.y = giro
	m.scale = Vector3.ONE * tamanho
	_acampamento.add_child(m)

# "norte", "sudeste"... de quem está em p.
func pra_que_lado(p: Vector3) -> String:
	return Ilhas.pra_que_lado(p, lugar)

func id_save() -> StringName:
	return &"covil"

# O lugar vai contado do meio da ilha, que pode mudar de número quando o mapa crescer.
func salvar() -> Dictionary:
	return {"volta_em": volta_em, "visto": visto, "lugar": [] if lugar == Vector3.INF else [floori(lugar.x) - Mundo.MEIO, floori(lugar.z) - Mundo.MEIO]}

func carregar(d: Dictionary) -> void:
	if ogro != null:
		Jogo.fauna.sumir(ogro)
		ogro = null
	volta_em = d.get("volta_em", 0.0)
	visto = d.get("visto", false)
	var l: Array = d.get("lugar", [])
	lugar = Vector3.INF
	if l.size() == 2:
		var x := int(l[0]) + Mundo.MEIO
		var z := int(l[1]) + Mundo.MEIO
		lugar = Vector3(x + 0.5, _mundo.altura(x, z), z + 0.5)
	_procurou = false
	_abriu = 2
