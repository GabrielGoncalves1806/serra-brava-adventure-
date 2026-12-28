extends RefCounted
# A jornada e as receitas são da ilha: o que um cumpre, aprende, veste ou pisa vale pros dois. O que cada um segue e as dicas que já leu são de cada um.

const Dois := preload("res://tests/dois_jogos.gd")
const Outro := preload("res://tests/segundo_jogo.gd")
const Coisas := preload("res://tests/test_coisas_na_rede.gd")

func test_um_cumpre_e_vale_pros_dois() -> bool:
	var t := Coisas.new()
	var p := t._abrir()
	var j := Jogo.jogador
	j.set_physics_process(false)
	var pr := Jogo.progressao
	pr.marcar("dica:jornada")
	var acabaram := []
	var avisos := []
	var acabou := func(id: String) -> void: acabaram.append(id)
	var ouve := func(texto: String) -> void: avisos.append(texto)
	Eventos.objetivo_concluido.connect(acabou)
	Eventos.aviso.connect(ouve)
	var dois := Dois.new()
	var certo := [dois.hospedar() and not Jogo.receitas.has("machado1")]
	dois.abrir("visita_e_aprende", {"nome": "Ana", "numero": "ana"})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	if certo.has(false):
		print("jornada: ", certo)
		dois.fechar()
		t._fechar(p)
		return false
	var a: Amigo = Junto.corpos.amigos.values()[0]
	var m := Junto.mochilas.de(a.id)
	# o que cai na mochila dela ensina a ilha, e o que ela fabrica cumpre a missão dos dois
	for r: Dictionary in Dados.receitas().filter(func(x: Dictionary) -> bool: return x["id"] in ["machado1", "picareta1"]):
		for id: String in r["custo"]:
			m.adicionar(StringName(id), int(r["custo"][id]))
	m.adicionar(&"carvao_pedra", 1)
	certo.append(await dois.ate(func() -> bool: return Jogo.concluidos.has("ferramentas")))
	certo.append(Jogo.receitas.has("machado1") and avisos.any(func(s: String) -> bool: return s.begins_with("Receita")) and acabaram == ["ferramentas"])
	# o que ela veste conta; a mesa que ela abre ensina; o que ela inventa, não
	certo.append(not pr.feito("vestiu:casaco"))  # o casaco dela é emprestado, até alguém fazer um
	pr.marcar("fabricou:casaco")
	certo.append(await dois.ate(func() -> bool: return pr.feito("vestiu:casaco") and Jogo.descobertas.visto(&"mesa_pedreiro")))
	certo.append(await dois.ate(func() -> bool: return dois.pronto()))
	certo.append(not pr.feito("fabricou:espada_cobre"))  # a que ela trouxe é emprestada
	certo.append(not pr.feito("matou:ogro") and not pr.feito("vestiu:coisa_que_nao_existe") and not pr.feito("dica:arco"))
	# daqui, outra missão, e uma que não acaba e dá a volta
	for c: String in Caminhos.no("fogo")["condicoes"]:
		pr.marcar(c.get_slice("|", 0))
	pr.marcar("descobriu", 7)
	await dois.ate(func() -> bool: return Junto.jornada.parada())
	m.adicionar(&"assada", 1)
	var dele: Dictionary = await dois.contou()
	var aqui := Outro._a_jornada()
	certo.append(aqui == dele.get("jornada"))
	certo.append(dele.get("dica_dele") == false and dele.get("seguia") == "" and dele.get("acabaram") == ["ferramentas", "casaco", "fogo"])
	certo.append(dele.get("avisos", []).any(func(s: String) -> bool: return s.begins_with("Receita")))
	# o que ela segue e a dica que leu ficam guardados pra ela, e não mexem no que eu sigo
	certo.append(pr.seguindo() == "" and dele.get("segue") != "")
	var volta: Dictionary = Visita.retrato("ana")["sistemas"]["progressao"]
	certo.append(volta["seguindo"] == dele.get("segue") and volta["feitos"].has("dica:arco") and not volta["feitos"].has("dica:jornada"))
	Eventos.objetivo_concluido.disconnect(acabou)
	Eventos.aviso.disconnect(ouve)
	if certo.has(false):
		var la: Dictionary = dele.get("jornada", {})
		print("jornada: ", certo, acabaram, avisos, " difere ", aqui.keys().filter(func(k: String) -> bool: return aqui[k] != la.get(k)), " volta ", volta["seguindo"])
		dele.erase("jornada")
		print("  ", dele)
	dois.fechar()
	t._fechar(p)
	return not certo.has(false)

# O que vem de fora torto não vira jornada nem vai pro arquivo.
func test_o_torto_nao_entra() -> bool:
	var certo := []
	for torto: Variant in [null, 3, {}, {"seguindo": 1, "ramo": "tronco", "dicas": []}, {"seguindo": "", "ramo": "", "dicas": "x"}]:
		certo.append(Progressao.da_pessoa_conferida(torto) == {})
	var d := Progressao.da_pessoa_conferida({"seguindo": "nao_existe", "ramo": "nem_eu", "dicas": ["dica:arco", "matou:ogro", 4, "dica:" + "a".repeat(400)]})
	certo.append(d == {"seguindo": "", "ramo": Caminhos.TRONCO, "dicas": ["dica:arco"]})
	var dicas := range(500).map(func(k: int) -> String: return "dica:%d" % k)
	certo.append(Progressao.da_pessoa_conferida({"seguindo": "", "ramo": "luta", "dicas": dicas})["dicas"].size() == 64)
	if certo.has(false):
		print("torto: ", certo, d)
	return not certo.has(false)
