extends RefCounted
# O prêmio da missão espera na Jornada até a pessoa pegar (D317, D318): inteiro pra cada um que estava na ilha, uma vez só, e não se perde.

const Dois := preload("res://tests/dois_jogos.gd")
const Coisas := preload("res://tests/test_coisas_na_rede.gd")

var t := Coisas.new()

func _fazer(id: String) -> void:
	for c: String in Caminhos.no(id)["condicoes"]:
		Jogo.progressao.marcar(c.get_slice("|", 0).get_slice("*", 0), int(c.get_slice("|", 0).get_slice("*", 1)) if c.get_slice("|", 0).contains("*") else 1)

func _encher(inv: Inventario, com: Variant) -> void:
	for i: int in inv.guardam():
		inv.slots[i] = com.duplicate() if com != null else null

func _diz(certo: Array, extra: Variant = "") -> bool:
	if certo.has(false):
		print("premio: ", certo, " ", extra)
	return not certo.has(false)

func test_espera_e_vem_uma_vez() -> bool:
	var p := t._abrir()
	var j := Jogo.jogador
	var inv := j.inventario
	var pr := Jogo.progressao
	_encher(inv, null)
	var limpa := not pr.salvar().has("premios")
	_fazer("ferramentas")
	var certo := [limpa and pr.esperam() == ["ferramentas"] and inv.contar(&"madeira") == 0]
	certo.append(j.interacao.resgatar("fogo") != "" and pr.esperam() == ["ferramentas"])
	certo.append(j.interacao.resgatar("ferramentas") == "" and inv.contar(&"madeira") == 2 and pr.esperam().is_empty())
	certo.append(j.interacao.resgatar("ferramentas") != "" and j.interacao.resgatar("") != "" and inv.contar(&"madeira") == 2)
	# mochila cheia: nada cai no chão, e continua esperando, mesmo salvando e abrindo
	_encher(inv, {"id": &"terra", "n": 99})
	_fazer("fogo")
	var no_chao := Jogo.drops.lista().size()
	certo.append(j.interacao.resgatar("fogo") == Progressao.NAO_COUBE and Jogo.drops.lista().size() == no_chao)
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(pr.salvar()))
	pr.carregar(salvo)
	certo.append(pr.esperam() == ["fogo"])
	_encher(inv, null)
	certo.append(j.interacao.resgatar("") == "" and inv.contar(&"tocha") == 2 and not pr.salvar().has("premios"))
	# o que não acaba espera uma vez por volta, e se pega tudo junto
	for id: String in ["horta", "colheita", "mudas", "pomar"]:
		_fazer(id)
	j.interacao.resgatar("")
	var tinha := inv.contar(&"semente_milho")
	pr.marcar("colheu", 20)
	pr.marcar("colheu", 20)
	var volta: Array = pr.esperam()
	certo.append(volta.size() == 1 and pr.premios_de(j)[volta[0]] == 2 and j.interacao.resgatar(volta[0]) == "" and inv.contar(&"semente_milho") == tinha + 6)
	# partida de antes: o que já se cumpriu já deu o prêmio
	salvo.erase("premios")
	pr.carregar(salvo)
	certo.append(pr.esperam().is_empty() and Jogo.concluidos.has("fogo"))
	t._fechar(p)
	return _diz(certo, volta)

# Prêmio de duas coisas em que só cabe uma: vai inteiro ou não vai. E o "todos" leva os que cabem.
func test_vai_inteiro_ou_nao_vai() -> bool:
	var p := t._abrir()
	var j := Jogo.jogador
	var inv := j.inventario
	var duplo: Dictionary = Dados.objetivos().filter(func(n: Dictionary) -> bool: return n["recompensa"].size() == 2)[0]
	var ids: Array = duplo["recompensa"].keys()
	_encher(inv, {"id": &"terra", "n": 99})
	inv.slots[5] = null
	Jogo.progressao._premios = {duplo["id"]: 1, "ferramentas": 1}
	var certo := [j.interacao.resgatar(duplo["id"]) == Progressao.NAO_COUBE and ids.all(func(i: String) -> bool: return inv.contar(StringName(i)) == 0) and inv.slots[5] == null]
	certo.append(j.interacao.resgatar("") == Progressao.NAO_COUBE and Jogo.progressao.esperam() == [duplo["id"]] and inv.contar(&"madeira") == 2)
	certo.append(Progressao.premios_conferidos({"ferramentas": 2.0, "nao_existe": 1, 3: 1, "fogo": -1, "pedra": "x"}) == {"ferramentas": 2} and Progressao.premios_conferidos([1]) == {})
	t._fechar(p)
	return _diz(certo, duplo["id"])

# Na Jornada: a ficha da missão mostra o prêmio e o botão, e o de pegar todos só aparece com mais de um esperando. No mouse e no dedo.
func test_na_tela() -> bool:
	var certo := []
	var tela := Engine.get_main_loop().root.size as Vector2i
	for dedo: bool in [false, true]:
		Toque.usando = dedo
		if dedo:
			Engine.get_main_loop().root.size = Vector2i(1600, 720)
		var p := t._abrir()
		var j := Jogo.jogador
		var inv := j.inventario
		_encher(inv, null)
		_fazer("ferramentas")
		p.mochila.abrir()
		p.mochila.abas.current_tab = Jornada.ABA
		await _quadros(4)
		var jo: Jornada = p.mochila._jornada
		certo.append(not jo.todos.visible and not jo.ficha.pegar.is_visible_in_tree())  # um só, e a ficha está na missão de agora
		jo.ir_pra("ferramentas")
		_fazer("fogo")
		_fazer("pedra")
		await _quadros(4)
		certo.append(jo.ficha.pegar.is_visible_in_tree() and not jo.ficha._pe.visible and jo.todos.is_visible_in_tree() and jo.todos.text == "Pegar\ntodos (3)")
		for b: Button in [jo.ficha.pegar, jo.todos]:
			certo.append(jo.get_global_rect().encloses(b.get_global_rect()) and b.size.y >= (56.0 if dedo else 30.0))
		await _clicar(jo.ficha.pegar)
		certo.append(inv.contar(&"madeira") == 2 and not jo.ficha.pegar.is_visible_in_tree() and jo.ficha._pe.visible and jo.todos.text == "Pegar\ntodos (2)")
		_encher(inv, {"id": &"terra", "n": 99})
		jo.ir_pra("fogo")
		await _clicar(jo.ficha.pegar)
		certo.append(jo.ficha.recado.text == Progressao.NAO_COUBE and jo.ficha.recado.is_visible_in_tree() and jo.ficha.pegar.is_visible_in_tree())
		await _clicar(jo.todos)
		certo.append(jo.ficha.recado.text == Progressao.NAO_COUBE and Jogo.progressao.esperam() == ["fogo", "pedra"])
		_encher(inv, null)
		await _clicar(jo.todos)
		certo.append(Jogo.progressao.esperam().is_empty() and jo.ficha.recado.text == "" and not jo.todos.visible and not jo.ficha.pegar.is_visible_in_tree() and inv.contar(&"tocha") > 0)
		p.mochila.fechar()
		Toque.usando = false
		Engine.get_main_loop().root.size = tela
		t._fechar(p)
	return _diz(certo)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _clicar(b: Button) -> void:
	for apertado: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = Engine.get_main_loop().root.get_final_transform() * (b.get_global_transform_with_canvas() * (b.size / 2.0))
		e.global_position = e.position
		e.pressed = apertado
		Input.parse_input_event(e)
		await _quadros(2)
	await _quadros(2)

func test_um_pra_cada() -> bool:
	var p := t._abrir()
	var j := Jogo.jogador
	j.set_physics_process(false)
	_encher(j.inventario, null)
	var dois := Dois.new()
	var certo := [dois.hospedar()]
	dois.abrir("visita_e_resgata", {"nome": "Ana", "numero": "ana"})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	if certo.has(false):
		dois.fechar()
		t._fechar(p)
		return _diz(certo)
	var m := Junto.mochilas.de(Junto.corpos.amigos.keys()[0])
	_fazer("ferramentas")
	certo.append(await dois.ate(func() -> bool: return dois.pronto()))
	certo.append(m.contar(&"madeira") == 2 and Jogo.progressao.esperam() == ["ferramentas"] and j.inventario.contar(&"madeira") == 0)
	certo.append(j.interacao.resgatar("") == "" and j.inventario.contar(&"madeira") == 2)
	_fazer("fogo")
	m.adicionar(&"carvao_pedra", 1)
	var dele: Dictionary = await dois.contou()
	certo.append(await dois.ate(func() -> bool: return Junto.gente.size() == 1))
	certo.append(dele.get("festejou") == ["ferramentas"] and dele.get("ja_esperava") == true and dele.get("madeira") == 2.0 and dele.get("depois") == [] and dele.get("no_fim") == ["fogo"])
	certo.append(dele.get("respostas", []).size() == 3 and dele["respostas"][0] == "" and dele["respostas"][1] != "" and dele["respostas"][2] != "")
	# foi embora sem pegar: o dele fica guardado, e o que se cumpre sem ele não é dele
	_fazer("pedra")
	var volta: Dictionary = JSON.parse_string(JSON.stringify(Visita.retrato("ana")["sistemas"]["progressao"]))
	certo.append(volta["premios"] == {"fogo": 1.0})
	Jogo.visitantes.carregar(JSON.parse_string(JSON.stringify(Jogo.visitantes.salvar())))
	certo.append(Jogo.visitantes.de("ana")["premios"] == {"fogo": 1} and Jogo.progressao.esperam() == ["fogo", "pedra"])
	dois.fechar()
	t._fechar(p)
	return _diz(certo, dele)
