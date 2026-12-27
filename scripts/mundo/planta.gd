extends RefCounted
class_name Planta
# O plano de uma dungeon: que salas tem, onde fica cada uma, o que liga uma na outra e onde está cada chave. Só conta: quem vira isso em bloco é a Alvenaria.
# A receita com `planta` é escrita à mão, com sala de qualquer forma: ver PlantaDesenhada. O resto deste arquivo é a sorteada.
# Mora numa grade de casas. No fundo (-z) fica o chefe; na frente (+z), a escada por onde se entra. As receitas estão em data/masmorras.json (os campos, em docs/CONTRATOS.md §Planta), e o recheio das salas em data/salas.json.
# Os galhos: o 0 está aberto e guarda uma chave; cada um dos outros começa numa porta trancada e guarda a chave de mais um. O último guarda a mestra.
# Uma chave pequena serve em qualquer porta trancada, então a pessoa abre na ordem que quiser: como todo galho devolve uma chave, menos o que tem a mestra, ela nunca fica presa.

enum Liga { ABERTA, CHAVE, MESTRA, ATALHO }

const LADOS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const CENTRO := 0  # os números das três que toda dungeon tem
const CHEFE := 1
const ENTRADA := 2
const FUNDO := -2  # as fileiras da grade: a do chefe...
const FRENTE := 2  # ...e a da entrada
const TENTA := 600

class Sala:
	var tipo := ""
	var casa: Vector2i      # na grade: a de menor x e z
	var lado := 1           # na grade: casas de lado
	var onde: Vector3i      # o canto do chão dela, em blocos
	var galho := 0
	var guarda := ""        # "chave", "mestra" ou nada
	var desenho := ""       # o nome em data/salas.json
	var giro := 0           # quartos de volta do desenho; na livre, mais 4 = espelhado
	var inimigos := {}      # espécie -> quantos
	var bau := -1           # qual dos baús da dungeon é o dela; -1 = não tem

class Vao:
	var de: int             # número da sala; no atalho, a de dentro, de onde se abre
	var ate: int
	var meio: Vector2i      # na grade, em meias casas: o meio da casa (x, z) é (2x + 1, 2z + 1)
	var onde: Vector3i      # o bloco do meio dela, no chão
	var lado: Vector2i      # de `de` pra `ate`
	var liga: Liga
	var custa := 1          # chaves pequenas que ela pede
	var tapa := ""          # o que fecha o vão além da porta, e cada dungeon tira do seu jeito: "teia"

	func outra(sala: int) -> int:
		return ate if sala == de else de

var id := ""
var salas: Array[Sala] = []
var portas: Array[Vao] = []
var livre := false          # escrita à mão: sem grade, vale o `onde` de cada sala e porta
var caracol := false        # a escada roda por dentro da sala da entrada, que sobe até a rua: ver Caracol. O `pe` é o meio dela
var pe: Vector3i            # o primeiro degrau da escada
var escada: Vector2i:       # na grade: a casa em que ela começa, na frente da entrada
	set(casa):
		escada = casa
		pe = Vector3i(casa.x * Alvenaria.PASSO + 6, 0, casa.y * Alvenaria.PASSO + 1)
var _casas: Dictionary = {} # Vector2i -> número da sala
var _de := 0                # as colunas da grade
var _ate := 0
var _sacolas: Dictionary = {}
var _vistas: Dictionary = {}  # ver a_vista

# vez = outra planta pra mesma semente, se a primeira não couber no lugar. null = a receita não tem jeito.
static func gerar(qual: String, semente: int, vez := 0) -> Planta:
	var sorte := RandomNumberGenerator.new()
	if Dados.masmorra(qual).has("planta"):
		sorte.seed = hash("%s %d %d" % [qual, semente, vez / 2])
		var desenhada := Planta.new()
		desenhada.id = qual
		PlantaDesenhada.montar(desenhada, Dados.masmorra(qual), sorte, vez)
		return desenhada
	for tentativa in TENTA:
		sorte.seed = hash("%s %d %d %d" % [qual, semente, vez, tentativa])
		var p := Planta.new()
		p.id = qual
		if p._tentar(Dados.masmorra(qual), sorte):
			return p
	return null

func _tentar(receita: Dictionary, sorte: RandomNumberGenerator) -> bool:
	var largo := int(receita["largo"])
	_de = -sorte.randi_range(0, largo - 2)
	_ate = _de + largo
	var chaves := int(receita["chaves"])
	_por("centro", Vector2i.ZERO, 0, 2)
	_por("chefe", Vector2i(0, FUNDO), chaves, 2)
	escada = Vector2i(sorte.randi_range(0, 1), FRENTE + 1)
	_por("entrada", escada + Vector2i(0, -1), 0)
	_ligar(ENTRADA, CENTRO, escada * 2 + Vector2i(1, -2), Vector2i(0, -1), Liga.ABERTA)
	_ligar(CENTRO, CHEFE, Vector2i(2, 0), Vector2i(0, -1), Liga.MESTRA)  # no meio das duas casas: de frente pra quem chega
	for galho in chaves + 1:
		if not _crescer(galho, chaves, receita["galho"], sorte):
			return false
	if not _atalho(chaves, int(receita["longe"])):
		return false
	_rechear(receita, sorte)
	return true

func _por(tipo: String, casa: Vector2i, galho: int, lado := 1) -> int:
	var s := Sala.new()
	s.tipo = tipo
	s.casa = casa
	s.lado = lado
	s.onde = Vector3i(casa.x * Alvenaria.PASSO + 1, 0, casa.y * Alvenaria.PASSO + 1)
	s.galho = galho
	salas.append(s)
	for x in lado:
		for z in lado:
			_casas[casa + Vector2i(x, z)] = salas.size() - 1
	return salas.size() - 1

func _ligar(de: int, ate: int, meio: Vector2i, lado: Vector2i, liga: Liga) -> void:
	var p := Vao.new()
	p.de = de
	p.ate = ate
	p.meio = meio
	p.onde = Vector3i(meio.x * 7 - 1, 0, meio.y * 7 - 1)
	p.lado = lado
	p.liga = liga
	portas.append(p)

func _livre(casa: Vector2i) -> bool:
	return casa.x >= _de and casa.x < _ate and casa.y >= FUNDO and casa.y <= FRENTE and not _casas.has(casa)

# De que casas desta sala dá pra sair pra uma livre: [[casa, lado]].
func _saidas(sala: int) -> Array:
	var lista := []
	var s := salas[sala]
	for x in s.lado:
		for z in s.lado:
			for d in LADOS:
				if _livre(s.casa + Vector2i(x, z) + d):
					lista.append([s.casa + Vector2i(x, z), d])
	return lista

# Uma fila de salas saindo de uma que já se alcança sem a chave deste galho. A última guarda alguma coisa.
func _crescer(galho: int, chaves: int, quantas: Array, sorte: RandomNumberGenerator) -> bool:
	var de := CENTRO
	if galho > 0 and sorte.randf() < 0.5:
		var antes := range(ENTRADA + 1, salas.size())
		de = antes[sorte.randi() % antes.size()]
	for k in sorte.randi_range(int(quantas[0]), int(quantas[1])):
		var saidas := _saidas(de)
		if saidas.is_empty():
			return false
		var por_onde: Array = saidas[sorte.randi() % saidas.size()]
		var nova := _por("", por_onde[0] + por_onde[1], galho)
		_ligar(de, nova, por_onde[0] * 2 + Vector2i.ONE + por_onde[1], por_onde[1], Liga.CHAVE if k == 0 and galho > 0 else Liga.ABERTA)
		de = nova
	salas[de].guarda = "chave" if galho < chaves else "mestra"
	return true

# Do galho da mestra de volta pro começo, pra quem já foi até o fim. minimo = portas entre ela e o centro. false = não deu.
func _atalho(chaves: int, minimo: int) -> bool:
	var mestra := salas.size() - 1
	var longe := passos(mestra, CENTRO)
	if longe < minimo:
		return false
	for de in range(mestra, ENTRADA, -1):
		if salas[de].galho != chaves:
			break
		for d in LADOS:
			var ate: int = _casas.get(salas[de].casa + d, -1)
			if ate == -1 or ate == CHEFE or salas[ate].galho != 0 or entre(de, ate) != null:
				continue
			if passos(de, mestra) + 1 + passos(ate, CENTRO) <= longe - 2:
				_ligar(de, ate, salas[de].casa * 2 + Vector2i.ONE + d, d, Liga.ATALHO)
				return true
	return false

func _rechear(receita: Dictionary, sorte: RandomNumberGenerator) -> void:
	var baus := 0
	for s in salas:
		if s.tipo == "":
			s.tipo = _da_sacola("guarda " + s.guarda, receita["guarda"][s.guarda], sorte) if s.guarda != "" else _da_sacola("tipos", _repetir(receita["tipos"]), sorte)
		var deste := Dados.salas().filter(func(d: Dictionary) -> bool: return d["tipo"] == s.tipo and not d.has("solta") and d["desenho"].size() == s.lado * 14 - 3 and d.get("tema", "") == receita.get("tema", ""))
		s.desenho = _da_sacola("desenho " + s.tipo, deste.map(func(d: Dictionary) -> String: return d["nome"]), sorte)
		s.giro = sorte.randi() % 4 if s.lado == 1 and not _de_nome(s.desenho).has("fixa") else 0
		if s.tipo == "luta":
			var opcoes: Array = receita["inimigos"][mini(s.galho, receita["inimigos"].size() - 1)]
			var bando: Dictionary = opcoes[sorte.randi() % opcoes.size()]
			for especie: String in bando:
				s.inimigos[especie] = int(bando[especie])
		elif s.tipo == "tesouro":
			s.bau = baus
			baus += 1

static func _de_nome(desenho: String) -> Dictionary:
	return Dados.salas()[Dados.salas().find_custom(func(d: Dictionary) -> bool: return d["nome"] == desenho)]

# Tira um; só repete depois que saíram todos.
func _da_sacola(qual: String, todos: Array, sorte: RandomNumberGenerator) -> Variant:
	if _sacolas.get(qual, []).is_empty():
		_sacolas[qual] = todos.duplicate()
	return _sacolas[qual].pop_at(sorte.randi() % _sacolas[qual].size())

static func _repetir(pesos: Dictionary) -> Array:
	var lista := []
	for o_que: String in pesos:
		for k in int(pesos[o_que]):
			lista.append(o_que)
	return lista

func entre(a: int, b: int) -> Vao:
	for p in portas:
		if p.de == a and p.ate == b or p.de == b and p.ate == a:
			return p
	return null

# As portas de uma sala, pelo número.
func portas_de(sala: int) -> Array:
	return range(portas.size()).filter(func(k: int) -> bool: return portas[k].de == sala or portas[k].ate == sala)

# Pede luz que alcança longe?
func grande(sala: int) -> bool:
	return ChaoDaSala.de(salas[sala].desenho, salas[sala].giro).area > 200 if livre else salas[sala].lado > 1

# As salas que se veem desta sem porta no meio: a ponte e o poço embaixo dela.
func a_vista(sala: int) -> Array:
	if not livre:
		return []
	if not _vistas.has(sala):
		var dela := Alvenaria.faixas(self, sala)
		_vistas[sala] = range(salas.size()).filter(func(k: int) -> bool:
			return k != sala and Alvenaria.miolo(self, k).grow(0.1).intersects(Alvenaria.miolo(self, sala)) \
				and Alvenaria.faixas(self, k).any(func(f: AABB) -> bool: return dela.any(func(g: AABB) -> bool: return g.grow(0.1).intersects(f))))
	return _vistas[sala]

# Quantas portas no caminho mais curto, com todas abertas menos o atalho; -1 = não chega.
func passos(a: int, b: int) -> int:
	var longe := {a: 0}
	var fila := [a]
	while not fila.is_empty():
		var aqui: int = fila.pop_front()
		if aqui == b:
			return longe[aqui]
		for k: int in portas_de(aqui):
			var la: int = portas[k].outra(aqui)
			if portas[k].liga != Liga.ATALHO and not longe.has(la):
				longe[la] = longe[aqui] + 1
				fila.append(la)
	return -1

# Onde se acorda depois de desmaiar: o `@` da sala da entrada; sem ele, na frente da escada.
func acorda() -> Vector3i:
	if livre:
		var c := ChaoDaSala.de(salas[ENTRADA].desenho, salas[ENTRADA].giro)
		for z in c.tam.z:
			var x := c.linhas[z].find("@")
			if x >= 0:
				return salas[ENTRADA].onde + Vector3i(x, c.chao(x, z), z)
	return pe + Vector3i(0, 0, -6)

# Vai inteira no save: mexer no gerador ou nas receitas não muda a dungeon de quem já tem uma.
func salvar() -> Dictionary:
	if livre:
		return PlantaDesenhada.salvar(self)
	return {"id": id, "escada": [escada.x, escada.y],
		"salas": salas.map(func(s: Sala) -> Array: return [s.tipo, s.casa.x, s.casa.y, s.lado, s.galho, s.guarda, s.desenho, s.giro, s.inimigos, s.bau]),
		"portas": portas.map(func(p: Vao) -> Array: return [p.de, p.ate, p.meio.x, p.meio.y, p.lado.x, p.lado.y, p.liga])}

static func ler(d: Dictionary) -> Planta:
	if d.has("livre"):
		return PlantaDesenhada.ler(d)
	var p := Planta.new()
	p.id = d["id"]
	p.escada = Vector2i(int(d["escada"][0]), int(d["escada"][1]))
	for l: Array in d["salas"]:
		var s := p.salas[p._por(l[0], Vector2i(int(l[1]), int(l[2])), int(l[4]), int(l[3]))]
		s.guarda = l[5]
		s.desenho = l[6]
		s.giro = int(l[7])
		for especie: String in l[8]:
			s.inimigos[especie] = int(l[8][especie])
		s.bau = int(l[9])
	for l: Array in d["portas"]:
		p._ligar(int(l[0]), int(l[1]), Vector2i(int(l[2]), int(l[3])), Vector2i(int(l[4]), int(l[5])), int(l[6]) as Liga)
	return p
