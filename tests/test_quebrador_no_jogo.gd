extends RefCounted
# O quebrador de verdade (tarefa A17): posto, aberto e ligado como quem joga faz; e o save.

const Campo := preload("res://tests/campo_da_farm.gd")
const C := Vector3i(5, 0, 5)
const FRENTE := Vector3i(5, 0, 6)

var campo: Campo
var e: Estrutura
var tela: TelaMaquina

func _abrir() -> void:
	campo = Campo.new()
	await campo.abrir()
	campo.p.jogador._pular_pra(Vector3(Campo.Q + Vector3i(7, 0, 4)) + Vector3(0.5, 0, 0.5))
	campo.p.jogador.set_physics_process(false)
	Jogo.fabrica.set_physics_process(false)
	Jogo.drops.process_mode = Node.PROCESS_MODE_DISABLED
	e = campo.construir(&"quebrador", C)
	tela = campo.p.tela_maquina

func _fechar() -> void:
	if tela.visible:
		tela.fechar()
	campo.fechar()

func _ligar() -> void:
	var g := campo.construir(&"gerador", Vector3i(10, 0, 5))
	(Jogo.fabrica.peca(g) as Maquina).entrada[&"madeira"] = 1000
	Jogo.fabrica.ligar(g, e)

func _andar(segundos: float) -> void:
	for i in roundi(segundos * 20):
		Jogo.fabrica.passo(0.05)

func test_por_a_ferramenta_pela_tela() -> bool:
	await _abrir()
	var inv := campo.p.jogador.inventario
	inv.slots[0] = {"id": &"machado2", "n": 1}
	inv.slots[1] = {"id": &"madeira", "n": 5}
	e.interagir(campo.p.jogador)
	var q: Quebrador = Jogo.fabrica.peca(e)
	var certo := [tela.visible, tela.dentro.size() == 1]
	tela.mochila[1].clicado.emit(false, false)  # madeira não entra, e continua na mão
	tela.dentro[0].clicado.emit(false, false)
	certo.append(q.ferramenta == &"" and inv.preso != null and inv.preso["id"] == &"madeira")
	tela.mochila[1].clicado.emit(false, false)
	tela.mochila[0].clicado.emit(false, false)
	tela.dentro[0].clicado.emit(false, false)
	certo.append(q.ferramenta == &"machado2" and inv.preso == null and inv.contar(&"machado2") == 0)
	tela.dentro[0].clicado.emit(false, true)  # shift: volta direto pra mochila
	certo.append(q.ferramenta == &"" and inv.contar(&"machado2") == 1)
	var onde := inv.slots.find_custom(func(s: Variant) -> bool: return s != null and s["id"] == &"machado2")
	tela.mochila[onde].clicado.emit(false, true)
	certo.append(q.ferramenta == &"machado2" and inv.contar(&"machado2") == 0)
	_fechar()
	return Campo.certo(certo)

func test_so_anda_com_energia_e_derruba() -> bool:
	await _abrir()
	(Jogo.fabrica.peca(e) as Quebrador).inserir(&"machado4", 1)
	var arvore := campo.objeto("arvore", FRENTE)
	_andar(20.0)
	var certo := [arvore.vida_restante() == 1.0, Jogo.fabrica.motivo(e).contains("energia"), not Jogo.fabrica.trabalhando(e)]
	_ligar()
	_andar(1.0)
	certo.append(Jogo.fabrica.trabalhando(e) and Jogo.fabrica.motivo(e) == "")
	_andar(9.0)
	certo.append(not campo.m.ocupados.has(Campo.Q + FRENTE) and campo.no_chao(&"madeira") == 5)
	certo.append(Jogo.progressao.feito("derrubou_sozinho"))
	_fechar()
	return Campo.certo(certo)

func test_esteira_encostada_passa_energia() -> bool:
	await _abrir()
	(Jogo.fabrica.peca(e) as Quebrador).inserir(&"machado4", 1)
	campo.objeto("arvore", FRENTE)
	campo.construir(&"esteira", C + Vector3i.LEFT, 0)
	campo.ligar_tudo()
	_andar(1.5)
	var certo := [Jogo.fabrica.trabalhando(e)]
	_fechar()
	return Campo.certo(certo)

func test_o_giro_vira_a_frente_e_o_save_guarda() -> bool:
	await _abrir()
	Jogo.construcao.quebrar(Campo.Q + C)
	e = campo.construir(&"quebrador", C, 3)
	var q: Quebrador = Jogo.fabrica.peca(e)
	q.inserir(&"picareta3", 1)
	var certo := [q.frente() == Campo.Q + C + Esteira.DIRECOES[3]]
	var obras: Dictionary = JSON.parse_string(JSON.stringify(Jogo.construcao.salvar()))
	var dentro: Dictionary = JSON.parse_string(JSON.stringify(Jogo.fabrica.salvar()))
	Jogo.construcao.carregar(obras)
	Jogo.fabrica.carregar(dentro)
	var outro: Quebrador = Jogo.fabrica.peca(Jogo.construcao.em(Campo.Q + C))
	certo.append(outro != q and outro.ferramenta == &"picareta3" and outro.frente() == q.frente())
	_fechar()
	return Campo.certo(certo)

func test_quebrado_devolve_a_ferramenta() -> bool:
	await _abrir()
	(Jogo.fabrica.peca(e) as Quebrador).inserir(&"machado4", 1)
	Jogo.construcao.quebrar(Campo.Q + C)
	var certo := [campo.no_chao(&"machado4") == 1, campo.no_chao(&"quebrador") == 1]
	_fechar()
	return Campo.certo(certo)

# O desenho só lê a conta: o braço está embaixo na hora do golpe, e a ferramenta que se vê é a de dentro.
func test_o_braco_segue_a_conta() -> bool:
	await _abrir()
	var vivo: QuebradorVivo = e.find_children("*", "QuebradorVivo", true, false)[0]
	var q: Quebrador = Jogo.fabrica.peca(e)
	await Engine.get_main_loop().process_frame
	var certo := [not vivo.ferramenta.visible]
	q.inserir(&"machado4", 1)
	await Engine.get_main_loop().process_frame
	certo.append(vivo.ferramenta.visible and vivo.ferramenta.mesh == Modelos.item(&"machado4"))
	certo.append(QuebradorVivo.angulo(1.0, 50.0) == 50.0 and QuebradorVivo.angulo(0.0, 50.0) == 50.0 and QuebradorVivo.angulo(0.6, 50.0) < -20.0)
	for i in 100:  # nunca dá salto de um quadro pro outro
		certo.append(absf(QuebradorVivo.angulo(i / 100.0, 50.0) - QuebradorVivo.angulo((i + 1) / 100.0, 50.0)) < 25.0)
	_fechar()
	return Campo.certo(certo)
