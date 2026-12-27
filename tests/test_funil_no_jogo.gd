extends RefCounted
# Funil e filtro de verdade (tarefa A18): postos, abertos e ligados como quem joga faz; e o save.

const Campo := preload("res://tests/campo_da_farm.gd")
const X := 1  # giros
const MENOS_Z := 2

var campo: Campo
var f: Fabrica
var tela: TelaMaquina

func _abrir() -> void:
	campo = Campo.new()
	await campo.abrir()
	campo.p.jogador._pular_pra(Vector3(Campo.Q + Vector3i(7, 0, 4)) + Vector3(0.5, 0, 0.5))
	campo.p.jogador.set_physics_process(false)
	f = Jogo.fabrica
	f.set_physics_process(false)
	Jogo.drops.process_mode = Node.PROCESS_MODE_DISABLED
	tela = campo.p.tela_maquina

func _fechar() -> void:
	if tela.visible:
		tela.fechar()
	campo.fechar()

func _andar(segundos: float) -> void:
	for i in roundi(segundos * 20):
		f.passo(0.05)

func test_o_funil_entrega_atras_e_so_se_tira_dele() -> bool:
	await _abrir()
	var e := campo.construir(&"funil", Vector3i(5, 0, 5), MENOS_Z)
	var funil: Funil = f.peca(e)
	var certo := [funil.dir == Vector3i.FORWARD, f.energia.pode_ligar(e, campo.construir(&"poste", Vector3i(9, 0, 5))) != ""]
	Jogo.drops.soltar(&"madeira", 5, Vector3(Campo.Q + Vector3i(5, 0, 3)) + Vector3(0.5, 0.5, 0.5))
	_andar(3.0)
	certo.append(funil.conteudo() == {&"madeira": 5})
	var inv := campo.p.jogador.inventario
	inv.slots[0] = {"id": &"pedra", "n": 2}
	e.interagir(campo.p.jogador)
	tela.mochila[0].clicado.emit(false, true)
	certo.append(inv.contar(&"pedra") == 2)
	tela.dentro[0].clicado.emit(false, true)
	certo.append(inv.contar(&"madeira") == 5 and funil.conteudo().is_empty())
	tela.fechar()
	var bau := campo.construir(&"bau", Vector3i(5, 0, 6))
	Jogo.drops.soltar(&"madeira", 2, Vector3(Campo.Q + Vector3i(4, 0, 4)) + Vector3(0.5, 0.5, 0.5))
	_andar(5.0)
	certo.append(f.peca(bau).conteudo() == {&"madeira": 2} and Jogo.progressao.feito("juntou_sozinho"))
	_fechar()
	return Campo.certo(certo)

func test_escolher_no_filtro_nao_gasta() -> bool:
	await _abrir()
	var e := campo.construir(&"filtro", Vector3i(5, 0, 5), X)
	var filtro: Filtro = f.peca(e)
	var inv := campo.p.jogador.inventario
	inv.slots[0] = {"id": &"muda_arvore", "n": 3}
	var certo := [e.texto_acao().begins_with("Abrir")]
	e.interagir(campo.p.jogador)
	certo.append(tela.visible and tela.dentro.size() == 1)
	tela.mochila[0].clicado.emit(false, false)
	tela.dentro[0].clicado.emit(false, false)
	certo.append(filtro.escolhido == &"muda_arvore" and inv.preso["n"] == 3)
	tela.mochila[0].clicado.emit(false, false)
	certo.append(inv.contar(&"muda_arvore") == 3)
	tela.dentro[0].clicado.emit(false, false)  # de mão vazia, limpa
	certo.append(filtro.escolhido == &"")
	tela.mochila[0].clicado.emit(false, true)
	certo.append(filtro.escolhido == &"muda_arvore" and inv.contar(&"muda_arvore") == 3)
	_fechar()
	return Campo.certo(certo)

# esteira -> filtro -> esteira -> baú, com um fio só, e outra linha saindo do lado
func test_o_filtro_e_esteira_pra_tudo() -> bool:
	await _abrir()
	var g := campo.construir(&"gerador", Vector3i(2, 0, 2))
	(f.peca(g) as Maquina).entrada[&"madeira"] = 1000
	var origem := campo.construir(&"bau", Vector3i(3, 0, 8))
	f.peca(origem).inserir(&"madeira", 3)
	f.peca(origem).inserir(&"muda_arvore", 2)
	campo.construir(&"esteira", Vector3i(4, 0, 8), X)
	var filtro := campo.construir(&"filtro", Vector3i(5, 0, 8), X)
	(f.peca(filtro) as Filtro).escolhido = &"muda_arvore"
	campo.construir(&"esteira", Vector3i(6, 0, 8), X)
	var frente := campo.construir(&"bau", Vector3i(7, 0, 8))
	var do_lado := campo.construir(&"esteira", Vector3i(5, 0, 9), 0)
	var resto := campo.construir(&"bau", Vector3i(5, 0, 10))
	f.ligar(g, Jogo.construcao.em(Campo.Q + Vector3i(4, 0, 8)))
	_andar(20.0)
	var certo := [f.energia.energizado(filtro) and f.energia.energizado(do_lado)]
	certo.append(f.peca(frente).conteudo() == {&"muda_arvore": 2} and f.peca(resto).conteudo() == {&"madeira": 3})
	certo.append(Jogo.progressao.feito("separou"))
	_fechar()
	return Campo.certo(certo)

func test_o_save_guarda_os_dois() -> bool:
	await _abrir()
	(f.peca(campo.construir(&"filtro", Vector3i(5, 0, 5), 3)) as Filtro).escolhido = &"cipo"
	(f.peca(campo.construir(&"funil", Vector3i(8, 0, 5), X)) as Funil).tem[&"pedra"] = 4
	var obras: Dictionary = JSON.parse_string(JSON.stringify(Jogo.construcao.salvar()))
	var dentro: Dictionary = JSON.parse_string(JSON.stringify(f.salvar()))
	Jogo.construcao.carregar(obras)
	f.carregar(dentro)
	var a: Filtro = f.peca(Jogo.construcao.em(Campo.Q + Vector3i(5, 0, 5)))
	var b: Funil = f.peca(Jogo.construcao.em(Campo.Q + Vector3i(8, 0, 5)))
	var certo := [a.escolhido == &"cipo" and a.dir == Esteira.DIRECOES[3], b.conteudo() == {&"pedra": 4} and b.dir == Esteira.DIRECOES[X]]
	_fechar()
	return Campo.certo(certo)

func test_o_visor_mostra_o_escolhido_e_a_porta_fecha_pro_resto() -> bool:
	await _abrir()
	var e := campo.construir(&"filtro", Vector3i(5, 0, 5), X)
	var filtro: Filtro = f.peca(e)
	var vivo: FiltroVivo = e.find_children("*", "FiltroVivo", true, false)[0]
	await Engine.get_main_loop().process_frame
	var certo := [not vivo.visores[0].visible]
	filtro.escolhido = &"madeira"
	await Engine.get_main_loop().process_frame
	certo.append(vivo.visores.all(func(v: MeshInstance3D) -> bool: return v.visible and v.mesh == Modelos.item(&"madeira")))
	for caso: Array in [[&"pedra", true], [&"madeira", false]]:
		filtro.item = caso[0]
		for i in 40:
			await Engine.get_main_loop().process_frame
		certo.append(vivo.fechada() == caso[1])
	_fechar()
	return Campo.certo(certo)
