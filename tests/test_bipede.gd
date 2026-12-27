extends RefCounted
# O bicho de duas pernas de pele inteira (tarefa H5), no goblin: o pé que planta, o passo, a arma que troca de mão em mão, e a luta igual.

const DT := 1.0 / 60.0
const PE := 34

var fauna: Fauna
var j: Jogador
var m: Mundo

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar() -> void:
	m = Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 160.0
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = Vector3(20.5, PE, 20.5)
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	fauna._lobo_em = 99999.0
	Jogo.fauna = fauna

func _limpar() -> void:
	Jogo.fauna = null
	fauna.free()
	j.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _goblin(onde := Vector3(40.5, PE, 40.5)) -> Goblin:
	var g: Goblin = fauna.criar("goblin", onde)
	g._modelo.rotation.y = 0.0
	return g

# Onde uma junta está, no mundo.
func _onde(g: Goblin, junta: String) -> Vector3:
	return g.no_mundo() * g._vivo.corpo.agora(junta).origin

# Anda como manda `rumo(t)` (m/s), e mede os pés por fora: quanto o preso andou, quanto entrou no chão, e em que ordem tocaram.
func _andar(onde: Vector3, dura: float, rumo: Callable, dt := DT) -> Dictionary:
	var g := _goblin(onde)
	var fez := {"desliza": 0.0, "afunda": 0.0, "toques": [], "voo": 0, "dois": 0, "quadros": 0}
	var preso := {}
	var t := 0.0
	g._modelo.rotation.y = atan2(rumo.call(0.0).x, rumo.call(0.0).z)
	while t < dura:
		t += dt
		var quer: Vector3 = rumo.call(t)
		g.corpo.mover(quer, dt)
		if quer.length() > 0.1:
			g._virar(quer, dt)
		g.position = g.corpo.position
		g._animar_vivo(dt)
		var no_chao := 0
		for k in 2:
			var q: CorpoVivo.Perna = g._vivo.pernas[k]
			var bola := _onde(g, g._vivo.corpo.nomes()[q.ossos[3]])
			if q.no_chao():
				no_chao += 1
				if preso.has(k):
					fez["desliza"] = maxf(fez["desliza"], Vector2(bola.x - preso[k].x, bola.z - preso[k].z).length())
				else:
					preso[k] = bola
					if t > dura * 0.4:
						fez["toques"].append(k)
				fez["afunda"] = maxf(fez["afunda"], g._chao_em(bola.x, bola.z, g.position.y) - bola.y)
			else:
				preso.erase(k)
		if t > dura * 0.4:
			fez["quadros"] += 1
			fez["voo"] += int(no_chao == 0)
			fez["dois"] += int(no_chao == 2)
	fauna.sumir(g)
	return fez

# Reto, em curva, mudando de passo, com o quadro comprido do celular, e em degrau. Cada goblin tem um tamanho, e isso vale pra todos.
func test_o_pe_preso_nao_escorrega() -> bool:
	_montar()
	for x in range(38, 44):
		for z in range(66, 70):
			m.definir_bloco(Vector3i(x, PE, z), Formas.CORTE)
	var certo := []
	for caso: Array in [[1.5, 0.0, DT], [2.4, 0.8, DT], [4.7, 0.0, DT], [4.7, 1.2, 1.0 / 25.0]]:
		var fez := _andar(Vector3(40.5, PE, 40.5), 4.0, func(t: float) -> Vector3: return Vector3(0, 0, caso[0]).rotated(Vector3.UP, t * caso[1]), caso[2])
		certo.append(fez["desliza"] < 0.01 and fez["afunda"] < 0.02 and fez["toques"].size() > 6)
		if not certo[-1]:
			print(caso, " ", fez)
	var muda := _andar(Vector3(40.5, PE, 40.5), 7.0, func(t: float) -> Vector3: return Vector3(0, 0, [0.0, 1.2, 4.7, 2.2, 0.0, 4.7, 0.0][mini(6, int(t))]))
	var degrau := _andar(Vector3(41.0, PE, 62.0), 8.0, func(_t: float) -> Vector3: return Vector3(0, 0, 1.5))
	certo.append_array([muda["desliza"] < 0.01, muda["afunda"] < 0.02, degrau["desliza"] < 0.02, degrau["afunda"] < 0.04])
	if certo.has(false):
		print(muda, "\n", degrau)
	_limpar()
	return _deu(certo)

# Um pé de cada vez. Andando sempre tem um no chão, e às vezes os dois; correndo, um pedaço sem nenhum.
func test_anda_e_corre_diferente() -> bool:
	_montar()
	var certo := []
	for v: float in [1.5, 4.7]:
		var fez := _andar(Vector3(40.5, PE, 30.5), 5.0, func(_t: float) -> Vector3: return Vector3(0, 0, v))
		var ordem: Array = fez["toques"]
		var troca := true
		for i in range(1, ordem.size()):
			troca = troca and ordem[i] != ordem[i - 1]
		certo.append(troca and ordem.size() > 6)
		certo.append(fez["voo"] == 0 and fez["dois"] > fez["quadros"] / 20 if v < 2.0 else fez["voo"] > fez["quadros"] / 6)
		if certo.has(false):
			print(v, " ", fez)
	_limpar()
	return _deu(certo)

# A faca, o porrete, a panela e o topete estão na mesma pele: só aparece o que é dele. O resto encolhe até sumir, e é um desenho só.
func test_so_aparece_o_que_e_dele() -> bool:
	_montar()
	var certo := []
	var g := _goblin()
	for arma: String in ["faca", "porrete"]:
		for lider: bool in [false, true]:
			g.armar(arma)
			g.lider = lider
			g._process(DT)
			var tem := func(junta: String) -> bool: return g._vivo.corpo.agora(junta).basis.get_scale().x > 0.5
			certo.append([tem.call("faca"), tem.call("porrete"), tem.call("panela"), tem.call("topete")] == [arma == "faca", arma == "porrete", lider, not lider])
	certo.append(g._modelo.find_children("*", "MeshInstance3D", true, false).filter(func(n: MeshInstance3D) -> bool: return not n.get_parent() is OlhosNoEscuro).size() == 1)
	_limpar()
	return _deu(certo)

func _golpear(g: Goblin, golpe: Dictionary, fase: int, p: float, quadros := 40) -> void:
	g.ataque.golpe = golpe
	for i in quadros:
		g.ataque.fase = fase as Ataque.Fase
		g.ataque.p = p
		g._animar_vivo(DT)

# No aviso, a arma sobe acima da cabeça, e o golpe desce. O porrete vai nas duas mãos.
func test_o_aviso_se_le_de_longe() -> bool:
	_montar()
	var certo := []
	var golpes: Dictionary = Animal.ESPECIES["goblin"]["golpes"]
	for arma: String in ["faca", "porrete"]:
		var g := _goblin()
		g.armar(arma)
		for i in 30:
			g._animar_vivo(DT)
		var ponta := func() -> Vector3: return g._vivo.corpo.agora(arma) * Vector3(0, 0.36, 0)
		var calma: float = ponta.call().y
		_golpear(g, golpes[arma], Ataque.Fase.AVISA, 1.0)
		var alto: float = ponta.call().y
		var mao := g._vivo.corpo.agora("mao_e").origin
		var na_arma := mao.distance_to(g._vivo.corpo.agora(arma).origin) < 0.20
		_golpear(g, golpes[arma], Ataque.Fase.BATE, 0.95, 12)
		certo.append_array([alto > 1.0, alto > calma + 0.35, na_arma == (arma == "porrete"), ponta.call().z > 0.45, ponta.call().y < alto - 0.35])
		if certo.has(false):
			print(arma, " calma ", calma, " aviso ", alto, " mão ", mao, " bateu ", ponta.call())
		fauna.sumir(g)
	_limpar()
	return _deu(certo)

# Sentado, encolhido e de susto: o corpo muda de altura, e o pé fica no chão.
func test_o_corpo_acompanha_o_jeito() -> bool:
	_montar()
	var g := _goblin()
	g._animar_vivo(DT)
	var alto := func(jeito: String, junta: String) -> float:
		for i in 60:
			g._vivo.posar(jeito, g.ataque, 0.0, DT)
			g._vivo.passar(DT, g.no_mundo(), Vector3.ZERO, g._chao_em)
		return g._vivo.corpo.agora(junta).origin.y
	var de_pe: float = alto.call("", "quadril")
	var certo := [alto.call("senta", "quadril") < de_pe - 0.17, alto.call("senta", "dedos_e") < 0.06, alto.call("encolhe", "cabeca") < alto.call("", "cabeca") - 0.12, absf(alto.call("", "quadril") - de_pe) < 0.02]
	_limpar()
	return _deu(certo)

# A flecha crava na pele, no osso em que bateu, mesmo com o goblin maior ou menor que o modelo.
func test_a_flecha_crava_na_pele() -> bool:
	_montar()
	var certo := []
	for tamanho: float in [0.93, 1.07]:
		var g := _goblin()
		g._modelo.scale = Vector3.ONE * tamanho
		g._animar_vivo(DT)
		var bateu := Flechas._no_corpo(g, g.position + Vector3(0, 0.5 * tamanho, 3), Vector3(0, 0, -1))
		var ponto: Vector3 = bateu[1]
		certo.append_array([bateu[0] != g._modelo, absf(ponto.y - g.position.y - 0.5 * tamanho) < 0.01, ponto.z - g.position.z > 0.10, ponto.z - g.position.z < 0.32])
		if certo.has(false):
			print(tamanho, " ", bateu[0], " ", ponto - g.position)
		fauna.sumir(g)
	_limpar()
	return _deu(certo)

# Vira de costas sem sair do lugar, na pressa do jogo: troca os pés, e nenhum se arrasta. Nas poses paradas também não.
func test_vira_no_lugar_trocando_os_pes() -> bool:
	_montar()
	var g := _goblin()
	var preso := {}
	var pior := {}
	var trocou := 0
	for k in 60 * 11:
		var t := k / 60.0
		g._virar(Vector3(0, 0, 1 if int(t / 1.5) % 2 == 0 else -1), DT)
		var jeito: String = ["", "", "senta", "encolhe", "procura", "espia", "rebola"][mini(6, int(t / 1.5))]
		g._vivo.posar(jeito, g.ataque, 0.0, DT)
		if k == 0:
			g._vivo.plantar(g.no_mundo(), g._chao_em)
		g._vivo.passar(DT, g.no_mundo(), Vector3.ZERO, g._chao_em)
		for i in 2:
			var q: CorpoVivo.Perna = g._vivo.pernas[i]
			var bola := _onde(g, g._vivo.corpo.nomes()[q.ossos[3]])
			if not q.no_chao():
				trocou += int(preso.has(i))
				preso.erase(i)
			elif preso.has(i):
				pior[jeito] = maxf(pior.get(jeito, 0.0), Vector2(bola.x - preso[i].x, bola.z - preso[i].z).length())
			else:
				preso[i] = bola
	var certo := [pior.values().max() < 0.02, trocou >= 10]
	if certo.has(false):
		print("virando ", pior, " trocou ", trocou)
	_limpar()
	return _deu(certo)
