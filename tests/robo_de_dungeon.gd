extends RefCounted
# Joga uma dungeon no mundo: só anda por onde dá pra andar, só mexe no que está do lado, e abre as portas na ordem que o sorteio mandar.

var t: RefCounted  # dungeon_de_teste
var d: Masmorra
var feitos := 0

func _init(de: RefCounted) -> void:
	t = de
	d = de.d

# "" = chegou na sala do chefe; senão, por que parou. ate = quantas coisas faz antes de largar no meio.
func jogar(semente: int, ate := 999) -> String:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente
	for volta in 60:
		if feitos >= ate:
			return "largou no meio"
		var chao: Dictionary = t.chao()
		var salas: Dictionary = t.salas_de(chao)
		if salas.has(Planta.CHEFE):
			return "" if d.estado.tem_mestra() else "entrou na sala do chefe sem a chave mestra"
		if d.estado.chaves() < 0:
			return "gastou chave que não tinha"
		if not _cortar_teia(chao) and not _derreter_gelo(chao) and not _cuidar_das_salas(chao, salas) and not _abrir_porta(chao, sorte):
			return "ficou preso: salas %s, estado %s" % [salas.keys(), d.estado.salvar()]
		feitos += 1
	return "andou em círculo"

func _cuidar_das_salas(chao: Dictionary, salas: Dictionary) -> bool:
	for k: int in salas:
		var s: Planta.Sala = d.planta.salas[k]
		var viva: SalasVivas.Viva = d.vivas.salas[k]
		if viva.chave != null:
			if chao.has(viva.chave.celula):
				t.ir(viva.chave.celula)
				return viva.chave == null
		if d.estado.feitas.has(k):
			continue
		var enigma := resolver(k, chao)
		if enigma != 0:
			return enigma == 1
		if d.vivas.tranca(k) and not s.inimigos.is_empty():
			t.ir(salas[k])
			if viva.bichos.is_empty():
				t.olhar()
			if t.salas_de(t.chao()).size() != 1:
				return false  # não trancou
			t.matar(k)
			return d.estado.feitas.has(k)
		if s.tipo == "enigma":
			for m: MovelDeMasmorra in d.vivas.moveis:
				var onde: Variant = t.do_lado(chao, m.celula) if m.sala == k and m.tipo == "alavanca" and not m.usado() else null
				if onde != null:
					t.ir(onde)
					m.interagir(t.j)
					return m.usado()
	return false

# A teia que tapa um vão alcançável, com a lâmina na mão.
func _cortar_teia(chao: Dictionary) -> bool:
	for m: MovelDeMasmorra in d.vivas.moveis.duplicate():
		if m is TeiaDoVao and not m.usado():
			for c: Vector3i in m.celulas():
				var onde: Variant = t.do_lado(chao, c)
				if onde != null:
					t.ir(onde)
					for golpe in 3:
						m.golpear(&"espada_cobre", t.j)
					return m.usado()
	return false

# A parede de gelo que tapa um vão alcançável: pega fogo num braseiro a que se chega, e leva até ela a tempo.
func _derreter_gelo(chao: Dictionary) -> bool:
	for m: MovelDeMasmorra in d.vivas.moveis.duplicate():
		if m is GeloDoVao:
			for c: Vector3i in m.celulas():
				var onde: Variant = t.do_lado(chao, c)
				for b: MovelDeMasmorra in d.vivas.moveis if onde != null else []:
					var la: Variant = t.do_lado(chao, b.celula) if b.tipo == "braseiro" else null
					if la != null and Trilha.ate(Trilha.chao(t.mundo, la, 100, 6000), onde).size() < 100:
						t.ir(la)
						b.interagir(t.j)
						t.ir(onde)
						for passo in 100:
							if is_instance_valid(m):
								m.passar(t.DT)
						t.j.chama.apagar()
						return d.estado.ligadas.has(GeloDoVao.chave(m.porta)) if is_instance_valid(m) else true
	return false

# O lago, andando por cima do gelo enquanto ele dura, e os espelhos, um por um: 1 = resolveu, -1 = não tem jeito, 0 = não é um destes.
func _da_geleira(k: int, chao: Dictionary) -> int:
	for m: MovelDeMasmorra in d.vivas.moveis.duplicate():
		if m.sala != k:
			continue
		if m is FarolDaGeleira:
			for c: Vector3i in m._espelhos:
				if t.do_lado(chao, c) == null:
					return -1
			t.ir(t.do_lado(chao, m._espelhos.keys()[0]))
			if load("res://tests/test_espelhos.gd").resolver(m) < 0:
				return -1
			for passo in 200:
				m.passar(t.DT)
			return 1 if d.estado.feitas.has(k) else -1
		if m is LagoQueCongela and m.tipo == "alavanca_do_frio":
			var onde: Variant = t.do_lado(chao, m.celula)
			if onde == null:
				return -1
			t.ir(onde)
			m.interagir(t.j)
			var pedra := -1
			for passo in 60 * 12:
				m.passar(t.DT)
				if pedra + 1 < m._celulas.size() and m._t > 0.4 + m._longe[pedra + 1] / 4.2:
					pedra += 1
					if not t.mundo.barra(m._celulas[pedra]):
						return -1  # caiu na água
			t.ir(m._celulas[-1] + Vector3i.UP)
			m._t = m.nasce(m._celulas.size() - 1) + 1.0  # chegou enquanto o último ainda estava lá
			for la: MovelDeMasmorra in d.vivas.moveis:
				if la is LagoQueCongela and la.sala == k and la.tipo == "alavanca_de_la":
					if t.do_lado(t.chao(), la.celula) == null:
						return -1
					la.interagir(t.j)
			return 1 if d.estado.feitas.has(k) else -1
	return 0

# Os cogumelos na ordem que eles piscam, e o nó do casulo até ele virar ponte.
func _da_mata(k: int, chao: Dictionary) -> int:
	var daqui: Array = d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.sala == k)
	var cogumelos := daqui.filter(func(m: MovelDeMasmorra) -> bool: return m is CogumeloDaOrdem)
	if not cogumelos.is_empty():
		for n: int in cogumelos[0].ordem():
			var c: CogumeloDaOrdem = cogumelos.filter(func(m: CogumeloDaOrdem) -> bool: return m.numero == n)[0]
			var onde: Variant = t.do_lado(chao, c.celula)
			if onde == null:
				return -1
			t.ir(onde)
			c.interagir(t.j)
		return 1 if d.estado.feitas.has(k) else -1
	for m: MovelDeMasmorra in daqui:
		if m is NoDoFio:
			var onde: Variant = t.do_lado(chao, m.celula)
			if onde == null:
				return -1
			t.ir(onde)
			for golpe in 4:
				m.golpear(&"espada_cobre", t.j)
			for passo in 90:
				m.ponte.passar(t.DT)
			t.olhar()
			return 1 if d.estado.feitas.has(k) and m.ponte.caido() else -1
	return 0

# O vagonete e as lanternas, por tentativa: 1 = resolveu, -1 = não tem jeito, 0 = não é um destes. Quem anda com o carrinho é este robô, passo a passo.
func resolver(k: int, chao: Dictionary) -> int:
	var da_geleira := _da_geleira(k, chao)
	if da_geleira != 0:
		return da_geleira
	var da_mata := _da_mata(k, chao)
	if da_mata != 0:
		return da_mata
	var daqui: Array = d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.sala == k)
	var lanternas := daqui.filter(func(m: MovelDeMasmorra) -> bool: return m is LanternaApagada)
	for m: MovelDeMasmorra in lanternas:
		var onde: Variant = t.do_lado(chao, m.celula)
		if onde == null:
			return -1
		t.ir(onde)
		m.interagir(t.j)
	if not lanternas.is_empty():
		return 1 if d.estado.feitas.has(k) else -1
	var carro := daqui.find_custom(func(m: MovelDeMasmorra) -> bool: return m is Vagonete)
	if carro == -1:
		return 0
	var chaves := daqui.filter(func(m: MovelDeMasmorra) -> bool: return m is ChaveDoTrilho)
	for jeito in 1 << chaves.size():
		for n in chaves.size():
			if chaves[n].virou != (jeito >> n & 1 == 1):
				var onde: Variant = t.do_lado(chao, chaves[n].celula)
				if onde == null:
					return -1
				t.ir(onde)
				chaves[n].interagir(t.j)
		var la: Variant = t.do_lado(chao, daqui[carro].celula)
		if la == null:
			return -1
		t.ir(la)
		daqui[carro].interagir(t.j)
		t.j._pular_pra(Trilha.meio(canto_livre(k)))
		for passo in 1500:
			daqui[carro].andar(t.DT)
			if daqui[carro].caminho.is_empty():
				break
		t.olhar()
		if d.estado.feitas.has(k):
			return 1
	return -1

# Uma célula em que se pisa, longe do trilho.
func canto_livre(k: int) -> Vector3i:
	var linha := Recheio.trilho_de(d, k)
	var m := d.miolo(k)
	for x in range(int(m.position.x), int(m.end.x)):
		for z in range(int(m.position.z), int(m.end.z)):
			var c := Vector3i(x, int(m.position.y), z)
			if d.na_sala(Vector3(c) + Vector3.ONE * 0.5, 0.0, k) and not t.mundo.barra(c) and linha.keys().all(func(l: Vector3i) -> bool: return (l - c).length_squared() > 4):
				return c
	return t.dentro(k)

func _abrir_porta(chao: Dictionary, sorte: RandomNumberGenerator) -> bool:
	var numeros: Array = d.vivas.portas.keys()
	while not numeros.is_empty():
		var p: PortaDeMasmorra = d.vivas.portas[numeros.pop_at(sorte.randi() % numeros.size())]
		var onde: Variant = t.do_lado(chao, p.celula) if p.fechada() else null
		if onde == null:
			continue
		t.ir(onde)
		p.interagir(t.j)
		if not p.fechada():
			return true
	return false
