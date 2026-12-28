extends RefCounted
# O quadro de força (tarefa A24): a conta da rede numa tela, e a chave de cada grupo.

const Campo := preload("res://tests/campo_da_farm.gd")

var campo: Variant
var quadro: Estrutura
var gera: Estrutura
var serras: Array = []

# Um gerador aceso, um moinho de cinco pás, duas serrarias, um quebrador e uma esteira, tudo no mesmo quadro.
func _montar() -> void:
	campo = Campo.new()
	await campo.abrir()
	Jogo.fabrica.set_physics_process(false)
	quadro = campo.construir(&"quadro_forca", Vector3i(12, 0, 3))
	gera = campo.construir(&"gerador", Vector3i(6, 0, 2))
	Jogo.fabrica.peca(gera).inserir(&"madeira", 9)
	var moinho: Estrutura = campo.construir(&"moinho", Vector3i(16, 0, 7))
	Jogo.fabrica.peca(moinho).inserir(&"pa_moinho", 5)
	serras = [campo.construir(&"serraria", Vector3i(8, 0, 7)), campo.construir(&"serraria", Vector3i(12, 0, 7))]
	var quebrador: Estrutura = campo.construir(&"quebrador", Vector3i(5, 0, 7))
	campo.construir(&"esteira", Vector3i(5, 0, 8))
	for e: Estrutura in [gera, moinho, serras[0], serras[1], quebrador]:
		Jogo.fabrica.ligar(quadro, e)
	_passos(4)
	campo.p.jogador.corpo.position = quadro.position + Vector3(0, 0, 2)
	campo.p.jogador.selecionar(0)

func _passos(n: int) -> void:
	for i in n:
		Jogo.fabrica.passo(0.05)

func _resumo(lista: Array) -> Array:
	return lista.map(func(g: Dictionary) -> Array: return [g["tipo"], g["n"], g["forca"], g["ligado"], g["chave"]])

func test_a_lista() -> bool:
	await _montar()
	var r := Jogo.fabrica.energia.rede(quadro)
	var certo := [r.gera == 9, r.usa == 7]
	certo.append(_resumo(r.grupos()) == [["moinho", 1, 5, true, false], ["gerador", 1, 4, true, true], ["serraria", 2, 6, true, true], ["quebrador", 1, 1, true, true]])
	# uma só desligada: vira outra linha, no fim, e sai da conta
	Jogo.fabrica.desligar(serras[0], true)
	Jogo.fabrica.desligar(gera, true)
	_passos(3)
	r = Jogo.fabrica.energia.rede(quadro)
	certo.append_array([r.gera == 5, r.usa == 4])
	certo.append(_resumo(r.grupos()) == [["moinho", 1, 5, true, false], ["serraria", 1, 3, true, true], ["quebrador", 1, 1, true, true], ["gerador", 1, 0, false, true], ["serraria", 1, 0, false, true]])
	campo.fechar()
	return Campo.certo(certo)

func test_a_chave_desliga_o_grupo() -> bool:
	await _montar()
	var j: Jogador = campo.p.jogador
	var certo := [j.interacao.desligar(quadro, "serraria", true) == ""]
	_passos(2)
	certo.append_array([serras.all(func(e: Estrutura) -> bool: return e.desligada and not Jogo.fabrica.trabalhando(e)), Jogo.fabrica.energia.rede(quadro).usa == 1])
	certo.append_array([j.interacao.desligar(quadro, "serraria", false) == "", serras.all(func(e: Estrutura) -> bool: return not e.desligada)])
	j.interacao.desligar(quadro, "gerador", true)
	certo.append(LinhaDaRede.de(gera).contains("desligada"))
	# vento e água não têm chave, e quadro longe não obedece
	certo.append(j.interacao.desligar(quadro, "moinho", true) != "")
	j.corpo.position += Vector3(0, 0, 12)
	certo.append(j.interacao.desligar(quadro, "serraria", true) != "" and not serras[0].desligada)
	campo.fechar()
	return Campo.certo(certo)

func test_a_tela() -> bool:
	await _montar()
	var j: Jogador = campo.p.jogador
	var t: TelaQuadro = campo.p.tela_quadro
	var certo := [quadro.texto_acao() == "Abrir quadro de força", not t.visible]
	quadro.interagir(j)
	await Engine.get_main_loop().process_frame
	certo.append_array([t.visible, Jogo.pausado, not campo.p.tela_maquina.visible, t.linhas.size() == 4, t.barra.gera == 9, t.barra.usa == 7])
	certo.append(t.linhas.map(func(l: LinhaDoQuadro) -> bool: return l.chave.visible) == [false, true, true, true])
	certo.append(t.recado.text == "Tudo anda na velocidade cheia")
	# desliga as serrarias pela chave: a conta muda, e a linha fica onde estava
	t.linhas[2].chave.button_pressed = false
	for i in 3:
		await Engine.get_main_loop().process_frame
	certo.append_array([serras[0].desligada and serras[1].desligada, t.barra.usa == 1, t.linhas[2].tipo == "serraria", t.linhas[2].numero.text == "", t.linhas[2].faz.text == "desligada"])
	t.linhas[2].chave.button_pressed = true
	t.linhas[1].chave.button_pressed = false  # o gerador: agora falta
	for i in 3:
		await Engine.get_main_loop().process_frame
	certo.append_array([t.barra.gera == 5, t.barra.usa == 7, t.recado.text == "Falta força: tudo anda a 71%", not Jogo.fabrica.peca(gera).trabalhando])
	t.fechar()
	certo.append_array([not t.visible, not Jogo.pausado])
	campo.fechar()
	return Campo.certo(certo)

func test_sem_fio_diz_o_que_falta() -> bool:
	await _montar()
	var solto: Estrutura = campo.construir(&"quadro_forca", Vector3i(20, 0, 2))
	_passos(2)
	var t: TelaQuadro = campo.p.tela_quadro
	solto.interagir(campo.p.jogador)
	await Engine.get_main_loop().process_frame
	var certo := [t.visible, t.linhas.is_empty(), t.recado.text.contains("fio"), LinhaDaRede.de(solto).contains("fio")]
	t.fechar()
	campo.fechar()
	return Campo.certo(certo)

# O direcional do controle leva o cursor de chave em chave, e pula quem não tem.
func test_o_direcional() -> bool:
	await _montar()
	var t: TelaQuadro = campo.p.tela_quadro
	quadro.interagir(campo.p.jogador)
	for i in 3:
		await Engine.get_main_loop().process_frame
	var certo := [Controle.direcional.is_valid()]
	var foi := []
	for passo: Vector2i in [Vector2i.DOWN, Vector2i.DOWN, Vector2i.DOWN, Vector2i.DOWN, Vector2i.UP]:
		Controle.direcional.call(passo)
		foi.append(t.marcada)
	certo.append(foi == [1, 2, 3, 3, 2])
	t.fechar()
	certo.append(not Controle.direcional.is_valid())
	campo.fechar()
	return Campo.certo(certo + ([] if foi == [1, 2, 3, 3, 2] else [foi]))

func test_o_ponteiro() -> bool:
	var certo := []
	# [gera, usa, luz]
	for c: Array in [[10, 0, "luz_d_"], [10, 8, "luz_d_"], [20, 17, "luz_l_"], [10, 10, "luz_l_"], [10, 11, "luz_f_"], [4, 40, "luz_f_"], [0, 5, ""], [0, 0, ""]]:
		var r := Rede.new()
		r.gera = c[0]
		r.usa = c[1]
		certo.append(QuadroVivo.luz_de(r) == c[2])
	var antes := -INF
	for usa in range(0, 40):  # quanto mais se usa, mais ele cai pro vermelho
		var r := Rede.new()
		r.gera = 10
		r.usa = usa
		var g := QuadroVivo.grau_de(r)
		certo.append(g >= antes and g >= 5.0 and g <= 205.0 and (g < 61.0) == (usa * 100 < 85 * 10) and (g > 119.0) == (usa > 10))
		antes = g
	certo.append(QuadroVivo.luz_de(null) == "" and QuadroVivo.grau_de(null) > 195.0)
	return Campo.certo(certo)

static func _triangulos(m: Mesh) -> int:
	var n := 0
	for i in m.get_surface_count():
		n += m.surface_get_array_index_len(i) / 3
	return n

func test_magro() -> bool:
	var antes: int = Opcoes.pegar("qualidade")
	var peso := {}
	for q: int in [Qualidade.LEVE, Qualidade.ALTA]:
		Opcoes.mudar("qualidade", q)
		peso[q] = _triangulos(Obras.fixa(&"quadro_forca"))
		for comeco: String in Obras.VIVAS["quadro_forca"]:
			var peca := _triangulos(Obras.viva(&"quadro_forca", comeco, Vector3.ZERO))
			peso[q] = peso[q] + peca if peca > 0 else 1_000_000
	Opcoes.mudar("qualidade", antes)
	return Campo.certo([peso[Qualidade.LEVE] <= 1500, peso[Qualidade.ALTA] <= 2200])
