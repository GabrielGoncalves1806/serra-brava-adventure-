extends RefCounted
# O quebrador (tarefa A12): o que ele quebra com cada ferramenta, em quanto tempo, e o que nunca toca.

const Campo := preload("res://tests/campo_da_farm.gd")
const EU := Vector3i(5, 0, 5)
const FRENTE := Vector3i(5, 0, 6)  # giro 0 olha pra +z

class DeAlguem extends Masmorras:
	var dona := Masmorra.new()
	func em(_p: Vector3i) -> Masmorra:
		return dona

var campo: Campo

func _novo(ferramenta: StringName) -> Quebrador:
	var q := Quebrador.new(Campo.Q + EU, 0)
	if ferramenta != &"":
		q.inserir(ferramenta, 1)
	return q

func test_fala_a_lingua_das_maquinas() -> bool:
	var q := Quebrador.new(Vector3i.ZERO, 0)
	var certo := [not q.aceita(&"madeira"), not q.aceita(&"espada_ferro"), q.aceita(&"machado1"), q.aceita(&"picareta4"), q.aceita(&"enxada")]
	certo.append(q.inserir(&"machado2", 3) == 2)
	certo.append(not q.aceita(&"machado4") and q.inserir(&"machado4", 1) == 1)
	certo.append(q.conteudo() == {&"machado2": 1} and q.proximo() == &"")
	var outro := Quebrador.new(Vector3i.ZERO, 0)
	outro.carregar(JSON.parse_string(JSON.stringify(q.salvar())))
	certo.append(outro.conteudo() == {&"machado2": 1})
	certo.append(q.tirar(&"machado2", 5) == 1 and q.conteudo().is_empty() and q.tirar(&"machado2", 1) == 0)
	return Campo.certo(certo)

func test_a_frente_segue_o_giro() -> bool:
	return Campo.certo(range(4).map(func(g: int) -> bool: return Quebrador.new(Vector3i(3, 4, 5), g).frente() == Vector3i(3, 4, 5) + Esteira.DIRECOES[g]))

func test_machado_derruba_arvore_no_tempo_da_regua() -> bool:
	campo = Campo.new()
	await campo.abrir()
	var certo := []
	for par: Array in [[&"machado1", 12], [&"machado4", 6]]:
		campo.objeto("arvore", FRENTE)
		var q := _novo(par[0])
		campo.andar(q, par[1] * Braco.GOLPE_S - 0.3)
		certo.append(campo.m.ocupados.has(Campo.Q + FRENTE) and q.trabalhando)
		campo.andar(q, 0.3 + Braco.OLHA_S + 0.1)
		certo.append(not campo.m.ocupados.has(Campo.Q + FRENTE))
		certo.append(q.conteudo() == {par[0]: 1})
	certo.append(campo.no_chao(&"madeira") == 10)
	campo.fechar()
	return Campo.certo(certo)

func test_derruba_a_plantada_so_quando_cresce() -> bool:
	campo = Campo.new()
	await campo.abrir()
	Jogo.pomar.plantar(&"muda_arvore", Campo.Q + FRENTE)
	var q := _novo(&"machado4")
	campo.andar(q, 30.0)
	var certo := [Jogo.pomar.em(Campo.Q + FRENTE) != null, not q.trabalhando]
	Jogo.tempo += 1.5 * 240.0
	Jogo.pomar.crescer()
	campo.andar(q, 30.0)
	certo.append(Jogo.pomar.em(Campo.Q + FRENTE) != null and Jogo.pomar.em(Campo.Q + FRENTE).tipo == "meia_arvore")
	Jogo.tempo += 2.0 * 240.0
	Jogo.pomar.crescer()
	certo.append(Jogo.pomar.copa_em(Campo.Q + FRENTE) == "arvore")
	campo.andar(q, 30.0)
	certo.append(Jogo.pomar.em(Campo.Q + FRENTE) == null and campo.no_chao(&"madeira") == 5)
	campo.fechar()
	return Campo.certo(certo)

func test_picareta_respeita_o_nivel() -> bool:
	campo = Campo.new()
	await campo.abrir()
	campo.bloco(FRENTE, Mundo.Bloco.FERRO)
	var fraca := _novo(&"picareta2")
	campo.andar(fraca, 30.0)
	var certo := [campo.m.bloco(Campo.Q + FRENTE) == Mundo.Bloco.FERRO, not fraca.trabalhando, fraca.motivo(true) == Regua.precisa("ferro")]
	campo.andar(_novo(&"picareta3"), 10 * Braco.GOLPE_S + Braco.OLHA_S + 0.3)
	certo.append(campo.m.bloco(Campo.Q + FRENTE) == Mundo.Bloco.AR and campo.no_chao(&"ferro") == 3)
	campo.objeto("veio_cobre", FRENTE)
	campo.andar(_novo(&"picareta4"), 20.0)
	certo.append(not campo.m.ocupados.has(Campo.Q + FRENTE) and campo.no_chao(&"cobre") == 4)
	campo.fechar()
	return Campo.certo(certo)

func test_enxada_colhe_so_o_maduro_e_deixa_a_terra() -> bool:
	campo = Campo.new()
	await campo.abrir()
	Jogo.construcao.colocar(&"canteiro", Campo.Q + FRENTE, 0)
	var canteiro := Jogo.construcao.em(Campo.Q + FRENTE)
	var q := _novo(&"enxada")
	campo.andar(q, 5.0)
	var certo := [canteiro.cultura == "", not q.trabalhando]
	canteiro.plantar("milho", Jogo.tempo)
	campo.andar(q, 5.0)
	certo.append(canteiro.cultura == "milho")
	Jogo.tempo += 90.0
	campo.andar(q, 5.0)
	certo.append(Jogo.construcao.em(Campo.Q + FRENTE) == canteiro and canteiro.cultura == "")
	certo.append(campo.no_chao(&"milho") == 3 and campo.no_chao(&"semente_milho") == 1)
	campo.fechar()
	return Campo.certo(certo)

# Com as três ferramentas, um minuto em cada.
func _nao_toca(ainda: Callable) -> bool:
	for id: StringName in [&"machado4", &"picareta4", &"enxada"]:
		campo.andar(_novo(id), 60.0)
		if not ainda.call():
			print("quebrou com ", id)
			return false
	return true

func test_nunca_toca_no_que_e_de_alguem() -> bool:
	campo = Campo.new()
	await campo.abrir()
	var c := Campo.Q + FRENTE
	var certo := []
	for id: StringName in [&"bau", &"serraria", &"esteira", &"parede", &"cama", &"poste", &"tocha", &"canteiro"]:
		Jogo.construcao.colocar(id, c, 0)
		if id == &"canteiro":
			Jogo.construcao.em(c).plantar("milho", Jogo.tempo)
		certo.append(_nao_toca(func() -> bool: return Jogo.construcao.em(c) != null and Jogo.construcao.em(c).tipo == String(id) and Jogo.construcao.em(c).vida_restante() == 1.0))
		Jogo.construcao.quebrar(c)
	for id: int in [Mundo.Bloco.TABUA, Mundo.Bloco.TIJOLO, Mundo.Bloco.PEDRA, Mundo.Bloco.TERRA, Formas.TELHA]:
		campo.m.definir_bloco(c, id)
		certo.append(_nao_toca(func() -> bool: return campo.m.bloco(c) == id))
		campo.m.definir_bloco(c, Mundo.Bloco.AR)
	for id: int in [Mundo.Bloco.RUINA, Mundo.Bloco.TABUA, Mundo.Bloco.AZULEJO]:  # ruína, farol e aldeia nasceram com a ilha, e são casa também
		campo.bloco(FRENTE, id)
		certo.append(_nao_toca(func() -> bool: return campo.m.bloco(c) == id))
	campo.bloco(FRENTE, Mundo.Bloco.AR)
	for tipo: String in ["muda_arvore", "meia_arvore", "arbusto", "menir"]:
		var o := campo.objeto(tipo, FRENTE)
		certo.append(_nao_toca(func() -> bool: return campo.m.ocupados.get(c) == o))
		o.arrancar()
	campo.fechar()
	return Campo.certo(certo)

func test_nunca_toca_em_dungeon() -> bool:
	campo = Campo.new()
	await campo.abrir()
	var c := Campo.Q + FRENTE
	campo.bloco(FRENTE, Mundo.Bloco.PEDRA)
	var antes := campo.m.selo
	campo.m.selo = func(_p: Vector3i) -> bool: return true
	var certo := [_nao_toca(func() -> bool: return campo.m.bloco(c) == Mundo.Bloco.PEDRA)]
	campo.m.selo = antes
	var de_antes := Jogo.masmorras
	var falsa := DeAlguem.new()
	Jogo.masmorras = falsa  # o chefe já caiu: quem joga pode quebrar, a máquina não
	certo.append(_nao_toca(func() -> bool: return campo.m.bloco(c) == Mundo.Bloco.PEDRA))
	Jogo.masmorras = de_antes
	falsa.dona.free()
	falsa.free()
	campo.andar(_novo(&"picareta4"), 20.0)
	certo.append(campo.m.bloco(c) == Mundo.Bloco.AR)
	campo.fechar()
	return Campo.certo(certo)

func test_nao_derruba_o_que_esta_em_cima() -> bool:
	campo = Campo.new()
	await campo.abrir()
	campo.bloco(FRENTE, Mundo.Bloco.PEDRA)
	Jogo.construcao.colocar(&"bau", Campo.Q + FRENTE + Vector3i.UP, 0)
	campo.andar(_novo(&"picareta4"), 30.0)
	var certo := [campo.m.bloco(Campo.Q + FRENTE) == Mundo.Bloco.PEDRA]
	campo.fechar()
	return Campo.certo(certo)

func test_diz_por_que_esta_parado() -> bool:
	campo = Campo.new()
	await campo.abrir()
	var q := _novo(&"")
	var certo := [q.motivo(true).contains("machado") and q.motivo(true).contains("enxada"), q.motivo(false).contains("energia")]
	campo.objeto("arvore", FRENTE)
	q.inserir(&"machado1", 1)
	certo.append(q.motivo(true) == "")
	for i in 100:
		q.processar(0.05, false)
	certo.append(not q.trabalhando and (campo.m.ocupados[Campo.Q + FRENTE] as ObjetoMundo).vida_restante() == 1.0)
	campo.fechar()
	return Campo.certo(certo)

# Dormindo, o passo é bem maior que o quadro: o tempo não se perde.
func test_passo_grande_da_no_mesmo() -> bool:
	campo = Campo.new()
	await campo.abrir()
	campo.objeto("arvore", FRENTE)
	var q := _novo(&"machado1")
	for i in ceili(12 * Braco.GOLPE_S / Sono.PASSO) + 3:
		q.processar(Sono.PASSO, true)
	var certo := [not campo.m.ocupados.has(Campo.Q + FRENTE)]
	campo.fechar()
	return Campo.certo(certo)

func test_a_maquina_sempre_salva_uma_muda() -> bool:
	campo = Campo.new()
	await campo.abrir()
	seed(3)
	var q := _novo(&"machado4")
	var antes := 0
	var certo := []
	for i in 30:
		campo.objeto("arvore", FRENTE)
		campo.andar(q, 8.0)
		var agora := campo.no_chao(&"muda_arvore")
		certo.append(agora - antes in [1, 2])
		antes = agora
	var zeros := 0
	for i in 30:  # na mão, continua podendo não vir nenhuma
		var a := campo.objeto("arvore", FRENTE)
		while not a.is_queued_for_deletion():
			a.golpear(&"machado4")
		zeros += int(campo.no_chao(&"muda_arvore") == antes)
		antes = campo.no_chao(&"muda_arvore")
	certo.append(zeros > 0)
	campo.fechar()
	return Campo.certo(certo)
