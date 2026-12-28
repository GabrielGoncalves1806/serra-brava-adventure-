extends RefCounted
# A composteira de verdade (tarefa X8): posta, aberta e olhada como quem joga faz.

const Campo := preload("res://tests/campo_da_farm.gd")
const C := Vector3i(5, 0, 5)

var campo: Campo
var f: Fabrica
var e: Estrutura
var c: Composteira
var viva: ComposteiraViva
var tela: TelaMaquina
var cam: Camera3D

func _abrir() -> void:
	campo = Campo.new()
	await campo.abrir()
	campo.p.jogador._pular_pra(Vector3(Campo.Q + Vector3i(8, 0, 3)) + Vector3(0.5, 0, 0.5))
	campo.p.jogador.set_physics_process(false)
	f = Jogo.fabrica
	f.set_physics_process(false)
	e = campo.construir(&"composteira", C)
	c = f.peca(e)
	viva = e.find_children("*", "ComposteiraViva", true, false)[0]
	viva.set_process(false)
	tela = campo.p.tela_maquina
	cam = Camera3D.new()
	campo.p.add_child(cam)
	_olhar(Vector3(3, 2, 4))

func _olhar(de: Vector3) -> void:
	cam.look_at_from_position(e.position + de, e.position)
	cam.make_current()

func _fechar() -> void:
	if tela.visible:
		tela.fechar()
	campo.fechar()

func _andar(segundos: float) -> void:
	for i in roundi(segundos * 10):
		f.passo(0.1)
		viva._process(0.1)

func test_enche_e_tira_pela_tela() -> bool:
	await _abrir()
	var inv := campo.p.jogador.inventario
	inv.slots[0] = {"id": &"cipo", "n": 3}
	inv.slots[1] = {"id": &"madeira", "n": 2}
	var certo := [e.texto_acao() == "Abrir composteira"]
	e.interagir(campo.p.jogador)
	certo.append(tela.visible and tela.dentro.size() == Composteira.TIPOS + 1)
	tela.mochila[1].clicado.emit(false, true)
	tela.mochila[0].clicado.emit(false, true)
	certo.append(c.conteudo() == {&"cipo": 3} and inv.contar(&"madeira") == 2)
	_andar(125.0)
	tela._atualizar()
	tela.dentro[1].clicado.emit(false, true)
	certo.append(inv.contar(&"composto") == 1 and c.conteudo() == {&"cipo": 2})
	_fechar()
	return Campo.certo(certo)

func test_a_altura_da_pedra_e_a_conta() -> bool:
	await _abrir()
	_andar(0.5)
	var certo := [is_equal_approx(viva.pedra_em(), ComposteiraViva.ALTO), not viva.verde.visible and not viva.terra.visible and not viva.pronta.visible]
	c.inserir(&"cipo", 2)
	var antes := viva.pedra_em()
	for parte in 11:
		_andar(10.0)
		certo.append(viva.pedra_em() < antes and is_equal_approx(viva.pedra_em(), lerpf(ComposteiraViva.ALTO, ComposteiraViva.BAIXO, c.feito())))
		antes = viva.pedra_em()
	certo.append(viva.verde.visible and viva.terra.visible and viva.terra.scale.y > viva.verde.scale.y and not viva.pronta.visible)
	_andar(12.0)  # ficou pronto: a pedra volta pro alto, e recomeça
	certo.append(viva.pronta.visible and c.proximo() == &"composto" and is_equal_approx(viva.pedra_em(), lerpf(ComposteiraViva.ALTO, ComposteiraViva.BAIXO, c.feito())))
	certo.append(viva.verde.scale.y > viva.terra.scale.y)
	_fechar()
	return Campo.certo(certo)

# Quatro voltas inteiras no caminho todo, e na maior parte do tempo a janela está na frente.
func test_a_janela_para_sempre_na_frente() -> bool:
	var na_frente := 0
	var certo := [ComposteiraViva.volta(0.0) == 0.0, is_equal_approx(fposmod(ComposteiraViva.volta(0.99999) + 0.01, 1.0), 0.01)]
	var antes := 0.0
	for i in 1000:
		var v := ComposteiraViva.volta(i / 1000.0)
		certo.append(v >= antes)
		antes = v
		na_frente += int(is_zero_approx(fposmod(v + 0.0001, 1.0) - 0.0001))
	certo.append(na_frente >= 700 and antes > 3.9)
	return Campo.certo([not certo.has(false)])

func test_longe_ela_para_e_volta_no_lugar() -> bool:
	await _abrir()
	c.inserir(&"cipo", 1)
	_andar(10.0)
	var parada := viva.pedra_em()
	_olhar(Vector3(3, 2, 90))
	_andar(80.0)
	var certo := [viva.pedra_em() == parada and c.feito() > 0.7]
	_olhar(Vector3(3, 2, 4))
	viva._process(0.016)
	certo.append(is_equal_approx(viva.pedra_em(), lerpf(ComposteiraViva.ALTO, ComposteiraViva.BAIXO, c.feito())))
	_fechar()
	return Campo.certo(certo)

func test_cabe_na_celula_e_se_faz_a_mao() -> bool:
	await _abrir()
	c.inserir(&"cipo", 1)
	_andar(110.0)
	var certo := []
	for m: MeshInstance3D in e.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null and m.is_visible_in_tree():
			var caixa := m.global_transform * m.mesh.get_aabb()
			certo.append(caixa.position.x > Campo.Q.x + C.x - 0.03 and caixa.end.x < Campo.Q.x + C.x + 1.03 and caixa.end.y < Campo.Q.y + 2.0)
	var receita: Dictionary = Dados.receitas().filter(func(r: Dictionary) -> bool: return r["id"] == "composteira")[0]
	certo.append(receita["estacao"] == "" and not receita["custo"].has("bronze"))
	_fechar()
	return Campo.certo(certo)

func test_o_save_e_a_dica() -> bool:
	await _abrir()
	c.inserir(&"semente_milho", 4)
	_andar(130.0)
	var obras: Dictionary = JSON.parse_string(JSON.stringify(Jogo.construcao.salvar()))
	var dentro: Dictionary = JSON.parse_string(JSON.stringify(f.salvar()))
	var tinha := c.conteudo()
	Jogo.construcao.carregar(obras)
	f.carregar(dentro)
	var certo := [tinha == {&"semente_milho": 3, &"composto": 1}, f.peca(Jogo.construcao.em(Campo.Q + C)).conteudo() == tinha]
	var d: Dicas = campo.p.barra.find_children("*", "Dicas", true, false)[0]
	for passo: Array in Dicas.PASSOS:
		Jogo.progressao.marcar("dica:" + passo[0])
	campo.p.jogador.inventario.slots[0] = {"id": &"composteira", "n": 1}
	campo.p.jogador.selecionar(0)
	Jogo.progressao._feitos.erase("construiu:composteira")
	certo.append(d._qual() == Dicas.COMPOSTEIRA)
	Jogo.progressao.marcar("construiu:composteira")
	certo.append(d._qual() != Dicas.COMPOSTEIRA)
	_fechar()
	return Campo.certo(certo)
