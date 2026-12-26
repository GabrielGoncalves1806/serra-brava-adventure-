extends RefCounted
# A aranha da mata (tarefa L116). Mundo plano com uma árvore de mentira; os passos da física são contados na mão.

const MEIO := Vector3(64.5, 34, 64.5)  # o pé da árvore
const DT := 1.0 / 60.0
const REAGE := 0.4  # s de gente: vê o aviso e só então faz alguma coisa

class Tronco extends ObjetoMundo:
	func tapa(_c: Vector3i) -> bool:
		return true

var fauna: Fauna
var j: Jogador
var de_pe := true

func _montar(longe := 20.0, giro := 0.0, com_arvore := true) -> Aranha:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 60.0
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = MEIO + Vector3(longe, 0, 0).rotated(Vector3.UP, giro)
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	Jogo.fauna = fauna
	j.corpo.mover(Vector3.ZERO, DT)
	de_pe = true
	var a: Aranha = fauna.criar("aranha", MEIO)
	if com_arvore:
		var t := Tronco.new()
		for y in 4:
			m.ocupados[Vector3i(64, 34 + y, 64)] = t
		a.set_meta("tronco", t)
		a.morar(MEIO, 3.2, func() -> bool: return de_pe)
	return a

func _limpar() -> void:
	for a: Animal in fauna.bichos:
		if a.has_meta("tronco"):
			(a.get_meta("tronco") as Node).free()
	for k: Vector3i in Jogo.mundo.ocupados.keys():
		Jogo.mundo.ocupados.erase(k)
	Jogo.fauna = null
	fauna.free()
	j.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _passo(anda := Vector3.ZERO) -> void:
	j.corpo.mover(anda, DT)
	for a: Animal in fauna.bichos.duplicate():
		a._physics_process(DT)
	Jogo.tempo += DT

func _ate(condicao: Callable, limite := 8.0) -> bool:
	for i in int(limite / DT):
		if condicao.call():
			return true
		_passo()
	return false

func _perto_da_arvore(a: Aranha) -> bool:
	return _ate(func() -> bool: return a.ataque.fase == Ataque.Fase.AVISA)

func test_de_longe_fica_quieta_e_nao_se_mira_nela() -> bool:
	var a := _montar(12.0)
	for i in 600:
		_passo()
	var certo := a.escondida() and not a.ataque.ativo() and a.corpo.position.y > MEIO.y + 2.5
	# mirando na copa se corta a árvore, e não ela
	certo = certo and fauna.no_raio(a.corpo.position + Vector3(0, 6, 0), Vector3.DOWN, 9.0).is_empty()
	_limpar()
	return certo

func test_farfalha_antes_de_descer() -> bool:
	var a := _montar(8.0)
	_passo()
	var ouviu := _ate(func() -> bool: return a.avisou, 1.0)
	for i in 300:
		_passo()
	var certo := ouviu and a.escondida()
	_limpar()
	return certo

# O aviso inteiro: pelo menos 1 s da mancha no chão até bater, e nenhum dano antes disso. Quem fica parado leva.
func test_quem_nao_reage_leva_so_depois_do_aviso() -> bool:
	var certo := true
	for k in 8:
		var a := _montar(2.0 + 0.35 * k, k * TAU / 8.0)
		if not _perto_da_arvore(a):
			print("a ", 2.0 + 0.35 * k, " m ela não desceu")
			certo = false
		var passos := 0
		while a.ataque.fase == Ataque.Fase.AVISA and passos < 300:
			certo = certo and j.status.vida == 100.0
			_passo()
			passos += 1
		_ate(func() -> bool: return a.ataque.fase == Ataque.Fase.DESCANSA, 1.0)
		if passos * DT < 1.0 or j.status.vida != 100.0 - Animal.ESPECIES["aranha"]["golpes"]["queda"]["dano"]:
			print("direção ", k, ": avisou ", passos * DT, " s e deixou com ", j.status.vida)
			certo = false
		certo = certo and a.corpo.position.y < MEIO.y + 0.6 and not a.escondida()
		_limpar()
	return certo

# De qualquer lado e pra qualquer lado: quem reage em 0,4 s andando já escapa. Rolando, com sobra.
func test_quem_reage_como_gente_escapa_andando() -> bool:
	var certo := true
	for k in 8:
		for foge: float in [0.0, PI / 2.0, -PI / 2.0]:
			var a := _montar(3.6, k * TAU / 8.0)
			_perto_da_arvore(a)
			var pra := (j.corpo.position - MEIO).normalized().rotated(Vector3.UP, foge) * j.velocidade_andar
			var t := 0.0
			while a.ataque.armado() and t < 4.0:
				_passo(pra if t > REAGE else Vector3.ZERO)
				t += DT
			if j.status.vida < 100.0:
				print("direção ", k, ", fugindo a ", rad_to_deg(foge), " graus, levou a queda")
				certo = false
			_limpar()
	return certo

# Quem está de costas e só reage quando a mira trava ainda se salva rolando.
func test_rolar_na_ultima_hora_salva() -> bool:
	var a := _montar(3.0)
	_perto_da_arvore(a)
	_ate(func() -> bool: return a.ataque.fase == Ataque.Fase.BATE)
	j.rolamento.p = 0.0
	j.rolamento.dir = Vector3.RIGHT
	_ate(func() -> bool: return a.ataque.fase == Ataque.Fase.DESCANSA, 1.0)
	var certo := j.status.vida == 100.0
	_limpar()
	return certo

func test_mancha_diz_onde_ela_cai() -> bool:
	var a := _montar(3.4, 0.7)
	_perto_da_arvore(a)
	_ate(func() -> bool: return a.ataque.preso())
	var marcado := a.onde_cai()
	_ate(func() -> bool: return a.ataque.fase == Ataque.Fase.DESCANSA)
	var certo := Fauna._distancia(marcado, a.corpo.position) < 0.3 and Fauna._distancia(marcado, j.corpo.position) < 0.5
	if not certo:
		print("marcou ", marcado, ", caiu em ", a.corpo.position, ", a pessoa em ", j.corpo.position)
	_limpar()
	return certo

func test_golpe_flecha_ou_machado_derrubam_ela_sem_golpe() -> bool:
	var certo := true
	for jeito: String in ["golpe", "flecha", "arvore"]:
		var a := _montar(3.0 if jeito == "golpe" else 12.0)
		if jeito == "golpe":
			_perto_da_arvore(a)
			_ate(func() -> bool: return a.ataque.p > 0.5)
			a.apanhar(4.0, j.corpo.position)
		elif jeito == "flecha":
			a.ouvir_flecha(MEIO + Vector3.UP * 3.0, j.corpo.position)
		else:
			de_pe = false
		var caiu := _ate(func() -> bool: return a.corpo.no_chao and not a.escondida(), 1.5)
		if not caiu or j.status.vida < 100.0 or a.atencao.fase != Atencao.Fase.BRAVO:
			print(jeito, ": caiu ", caiu, ", vida ", j.status.vida, ", fase ", a.atencao.fase)
			certo = false
		_limpar()
	return certo

# No chão: bote avisado, e nunca colada. E sem árvore ela briga do mesmo jeito.
func test_sem_arvore_ela_briga_no_chao() -> bool:
	var a := _montar(4.0, 0.0, false)
	a.atencao.ultimo = j.corpo.position
	a.atencao.enfurecer()
	var certo := _ate(func() -> bool: return a.ataque.fase == Ataque.Fase.AVISA)
	var t := 0.0
	while a.ataque.fase == Ataque.Fase.AVISA:
		_passo()
		t += DT
	certo = certo and t >= 0.5 and j.status.vida == 100.0
	certo = certo and _ate(func() -> bool: return j.status.vida < 100.0, 6.0)
	certo = certo and _ate(func() -> bool: return not a.ataque.ativo())
	for i in 24:
		_passo()
	certo = certo and Fauna._distancia(a.corpo.position, j.corpo.position) > 2.0
	_limpar()
	return certo

func test_foi_embora_ela_volta_pra_arvore_e_sara() -> bool:
	var a := _montar(3.0)
	_perto_da_arvore(a)
	a.apanhar(5.0, j.corpo.position)
	_ate(func() -> bool: return a.corpo.no_chao)
	j.corpo.position = MEIO + Vector3(40, 0, 0)
	a._brabo = 0.0
	var certo := _ate(func() -> bool: return a.escondida(), 40.0)
	_ate(func() -> bool: return a.vida >= a.vida_cheia(), 20.0)
	certo = certo and a.vida == a.vida_cheia() and a.corpo.position.y > MEIO.y + 2.5
	_limpar()
	return certo

func test_solta_teia_e_a_teia_vira_curativo() -> bool:
	var a := _montar(3.0, 0.0, false)
	a.apanhar(99.0, MEIO + Vector3.LEFT)
	var teias := 0
	for d in Jogo.drops.lista():
		teias += d.n if d.id == &"teia" else 0
	var receita: Dictionary = {}
	for r: Dictionary in Dados.receitas():
		if r["saida"] == "curativo":
			receita = r
	j.status.vida = 40.0
	var comeu := j.status.comer(&"curativo") == ""
	var certo: bool = teias == 2 and receita.get("custo", {}).size() == 2 and int(receita["custo"].get("teia", 0)) == 2 and int(receita["custo"].get("cipo", 0)) == 1 and receita["estacao"] == "" and comeu and j.status.vida == 70.0
	if not certo:
		print(teias, " teias, receita ", receita, ", vida ", j.status.vida)
	_limpar()
	return certo

# De cima de um pilar, com arco: ela não fica embaixo servindo de alvo (tarefa L119).
func test_flechada_de_onde_nao_chega_ela_corre_pra_arvore() -> bool:
	var a := _montar(5.0)
	a.despencar()
	_ate(func() -> bool: return a.corpo.no_chao)
	a._brabo = 0.0
	j.corpo.position.y += 5.0
	for y in 5:
		Jogo.mundo.definir_bloco(Vector3i(j.corpo.position.floor()) + Vector3i(0, y - 5, 0), Mundo.Bloco.TIJOLO)
	a.flechado(5.0, j.corpo.position, 0.3)
	var certo := _ate(func() -> bool: return a.escondida(), 6.0)
	for i in 300:
		_passo()
	certo = certo and a.vida > 10.0 and j.status.vida == 100.0
	_limpar()
	return certo

# Numa sala fechada, sem árvore: pendurada no teto, à vista, cai do mesmo jeito, não sai da cerca e volta pro teto.
func test_no_teto_de_uma_sala() -> bool:
	var a := _montar(20.0, 0.0, false)
	for x in range(57, 73):
		for z in range(57, 73):
			for y in range(34, 39):
				if y == 38 or x in [57, 72] or z in [57, 72]:
					Jogo.mundo.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.PEDRA)
	a.cerca = AABB(Vector3(58, 34, 58), Vector3(14, 4, 14))
	a.morar(MEIO, 3.0)
	for i in 120:
		_passo()
	var certo := a.escondida()  # quem está fora da sala não conta
	j.corpo.position = MEIO + Vector3(3.2, 0, 1.0)
	certo = certo and _perto_da_arvore(a)
	certo = certo and _ate(func() -> bool: return j.status.vida < 100.0, 3.0)
	for i in 300:
		_passo()
		certo = certo and a.cerca.grow(0.1).has_point(a.corpo.position)
	j.corpo.position = MEIO + Vector3(20, 0, 0)
	a._brabo = 0.0
	certo = certo and _ate(func() -> bool: return a.escondida(), 30.0)
	if not certo:
		print("a aranha do teto está em ", a.corpo.position, ", vida ", j.status.vida)
	_limpar()
	return certo

# Caiu em cima de quem não saiu: bate e quica pra fora, não fica dentro da pessoa (tarefa L120).
func test_quem_leva_a_queda_nao_fica_com_ela_dentro() -> bool:
	var certo := true
	for k in 6:
		var a := _montar(3.4, k * TAU / 6.0)
		_perto_da_arvore(a)
		_ate(func() -> bool: return a.ataque.fase == Ataque.Fase.DESCANSA)
		for i in 15:
			_passo()
		var perto := 99.0
		for i in 240:
			_passo()
			perto = minf(perto, Fauna._distancia(a.corpo.position, j.corpo.position))
		if perto < 0.7:
			print("direção ", k, ": chegou a ", perto, " m do meio da pessoa")
			certo = false
		_limpar()
	return certo
