extends RefCounted
# O triturador de verdade (tarefa A26): posto, ligado, aberto e olhado como quem joga faz.

const Campo := preload("res://tests/campo_da_farm.gd")
const C := Vector3i(6, 0, 5)

var campo: Campo
var f: Fabrica
var e: Estrutura
var t: Triturador
var vivo: TrituradorVivo
var tela: TelaMaquina
var cam: Camera3D
var _tela: Vector2i

func _abrir(geradores := 2, toque := false) -> void:
	_tela = Engine.get_main_loop().root.size
	if toque:
		Engine.get_main_loop().root.size = Vector2i(1600, 720)
		Toque.usando = true
	campo = Campo.new()
	await campo.abrir()
	campo.p.jogador._pular_pra(Vector3(Campo.Q + Vector3i(8, 0, 8)) + Vector3(0.5, 0, 0.5))
	campo.p.jogador.set_physics_process(false)
	f = Jogo.fabrica
	f.set_physics_process(false)
	e = campo.construir(&"triturador", C)
	t = f.peca(e)
	t.sorte.seed = 5
	vivo = e.find_children("*", "TrituradorVivo", true, false)[0]
	vivo.set_process(false)
	for i in geradores:
		var g := campo.construir(&"gerador", Vector3i(5 + i * 3, 0, 1))
		(f.peca(g) as Maquina).entrada[&"madeira"] = 100000
		f.ligar(g, e)
	tela = campo.p.tela_maquina
	cam = Camera3D.new()
	campo.p.add_child(cam)
	_olhar(Vector3(1, 2, 5))
	_andar(0.3)

func _olhar(de: Vector3) -> void:
	cam.look_at_from_position(e.position + de, e.position)
	cam.make_current()

func _andar(segundos: float) -> void:
	for i in roundi(segundos * 20):
		f.passo(0.05)
		vivo._process(0.05)

func _fechar() -> void:
	if tela.visible:
		tela.fechar()
	campo.fechar()
	Toque.usando = false
	Engine.get_main_loop().root.size = _tela

func _certo(nome: String, valor: bool, veio: Variant = "") -> bool:
	if not valor:
		print("   ", nome, ": ", veio)
	return valor

# Minério numa ponta, lingote na outra, e ninguém põe a mão: esteira, triturador, esteira, fornalha elétrica, esteira, baú.
func test_a_linha_inteira_sozinha() -> bool:
	await _abrir()
	for x: int in [4, 5, 8, 10]:
		campo.construir(&"esteira", Vector3i(x, 0, 6), 1)
	var forno := campo.construir(&"fornalha_eletrica", Vector3i(9, 0, 6))
	var bau: Bau = f.peca(campo.construir(&"bau", Vector3i(11, 0, 6)))
	f.ligar(e, forno)
	var dobros := [0]
	var ouve := func(oque: String) -> void: dobros[0] += int(oque == "dobrou")
	Eventos.automatizou.connect(ouve)
	var comeco: Esteira = f.peca(Jogo.construcao.em(Campo.Q + Vector3i(4, 0, 6)))
	var falta := 24
	for i in 20 * 120:
		if falta > 0 and comeco.inserir(&"cobre", 1) == 0:
			falta -= 1
		f.passo(0.05)
	Eventos.automatizou.disconnect(ouve)
	var lingotes: int = bau.conteudo().get(&"lingote_cobre", 0)
	var certo := _certo("lingotes", falta == 0 and dobros[0] > 0 and lingotes == (24 + dobros[0]) / 2 and bau.conteudo().size() == 1, [falta, dobros, bau.conteudo(), t.conteudo()])
	certo = _certo("sobrou 2 na rede", is_equal_approx(t.chance, 0.375), t.chance) and certo
	_fechar()
	return certo

func test_faltando_forca_anda_devagar_e_com_a_chance_menor() -> bool:
	await _abrir(1)
	t.inserir(&"ferro", 20)
	_andar(1.0)
	var cheio := t.feito()
	var certo := _certo("sozinho no gerador", f.quanto(e) == 1.0 and t.chance == 0.25, [f.quanto(e), t.chance])
	var serra := campo.construir(&"serraria", Vector3i(10, 0, 5))
	f.ligar(e, serra)
	_andar(0.1)
	var de := t.feito()
	_andar(0.5)
	certo = _certo("na proporção", absf((t.feito() - de) / 0.5 - cheio * 4.0 / 7.0) < 0.03 and t.chance == 0.25, [t.feito() - de, cheio, t.chance]) and certo
	f.desligar(serra, true)  # a chave de quem está sobrando também muda a sorte
	var outro := campo.construir(&"gerador", Vector3i(12, 0, 1))
	(f.peca(outro) as Maquina).entrada[&"madeira"] = 1000
	f.ligar(outro, e)
	_andar(0.3)
	certo = _certo("com sobra", is_equal_approx(t.chance, 0.5), t.chance) and certo
	f.desligar(e, true)
	_andar(0.1)
	de = t.feito()
	_andar(1.0)
	certo = _certo("desligado para", t.feito() == de and "chave" in f.motivo(e), f.motivo(e)) and certo
	_fechar()
	return certo

func test_no_quadro_de_forca_e_na_mira() -> bool:
	await _abrir()
	var g: Array = f.energia.rede(e).grupos().filter(func(x: Dictionary) -> bool: return x["tipo"] == "triturador")
	var certo := _certo("grupo", g.size() == 1 and g[0]["forca"] == 4 and g[0]["chave"] and not g[0]["da"], g)
	certo = _certo("mira", "50%" in LinhaDaRede.de(e) and "gera 8, usa 4" in LinhaDaRede.de(e), LinhaDaRede.de(e)) and certo
	_fechar()
	return certo

# Pela tela, no mouse e no dedo: põe, vê a chance, tira.
func test_a_tela_diz_a_chance() -> bool:
	var certo := true
	for toque: bool in [false, true]:
		await _abrir(2, toque)
		var inv := campo.p.jogador.inventario
		inv.slots.fill(null)
		inv.slots[0] = {"id": &"ferro", "n": 4}
		inv.slots[1] = {"id": &"ferro_triturado", "n": 2}
		certo = _certo("abre", e.texto_acao() == "Abrir triturador", e.texto_acao()) and certo
		e.interagir(campo.p.jogador)
		await Engine.get_main_loop().process_frame
		tela.mochila[1].clicado.emit(false, true)
		tela.mochila[0].clicado.emit(false, true)
		certo = _certo("só o minério entra", t.entrada == {&"ferro": 4} and inv.contar(&"ferro_triturado") == 2, t.conteudo()) and certo
		var roleta: Roleta = tela.find_children("*", "Roleta", true, false)[0]
		await Engine.get_main_loop().process_frame
		await Engine.get_main_loop().process_frame
		certo = _certo("a chance", "50%" in roleta.dizer() and "Mais sorte" in roleta.dizer(), roleta.dizer()) and certo
		campo.construir(&"serraria", Vector3i(10, 0, 5))
		f.ligar(e, Jogo.construcao.em(Campo.Q + Vector3i(10, 0, 5)))
		_andar(0.1)
		certo = _certo("com sobra 1", "31%" in roleta.dizer() and "3" in roleta.dizer(), roleta.dizer()) and certo
		var painel := Rect2(Vector2.ZERO, Engine.get_main_loop().root.get_visible_rect().size)
		for c: Control in [roleta] + tela.dentro + tela.mochila:
			certo = _certo("cabe", painel.encloses(c.get_global_rect()), [toque, c.get_global_rect()]) and certo
		_andar(12.0)
		tela._atualizar()
		var pronto: int = t.saida.get(&"ferro_triturado", 0)
		tela.dentro[tela._ids.find(&"ferro_triturado")].clicado.emit(false, true)
		certo = _certo("tira", pronto >= 4 and inv.contar(&"ferro_triturado") == 2 + pronto and t.saida.is_empty(), [pronto, t.conteudo()]) and certo
		_fechar()
	return certo

# O desenho só lê a conta: a fatia é do tamanho da chance, os rolos puxam pra baixo, e o sino toca uma vez por dobro.
func test_o_desenho_e_a_conta() -> bool:
	await _abrir()
	var certo := _certo("parado", vivo.sinos == 0 and not vivo.luz.visible)
	t.inserir(&"cobre", 12)
	var dobros := 0
	var giros := [vivo.rolo_e.rotation.z, vivo.rolo_d.rotation.z]
	_andar(0.2)
	giros = [angle_difference(giros[0], vivo.rolo_e.rotation.z), angle_difference(giros[1], vivo.rolo_d.rotation.z)]
	certo = _certo("um contra o outro, pra dentro", giros[0] < -0.01 and is_equal_approx(giros[0], -giros[1]) and vivo.luz.visible, giros) and certo
	var ultimo := t.moidos
	var balancou := false
	for i in 20 * 40:
		f.passo(0.05)
		vivo._process(0.05)
		if t.moidos != ultimo:
			ultimo = t.moidos
			dobros += int(t.dobrou)
		balancou = balancou or dobros > 0 and absf(vivo.sino.rotation.z) > 0.2
		if not is_equal_approx(vivo.ponteiro.rotation.z, TrituradorVivo.grau(t.ponteiro(), t.chance)):
			certo = _certo("ponteiro", false, [vivo.ponteiro.rotation.z, t.ponteiro()])
	certo = _certo("sino", ultimo == 12 and dobros > 0 and vivo.sinos == dobros and balancou, [ultimo, dobros, vivo.sinos]) and certo
	var antes := Qualidade.nivel()
	for nivel: int in [Qualidade.ALTA, Qualidade.LEVE]:  # o eixo de cada peça é o meio dela, senão ela gira torta
		Opcoes.mudar("qualidade", nivel)
		for par: Array in [["rolo_e_", TrituradorVivo.ROLO_E], ["rolo_d_", TrituradorVivo.ROLO_D], ["pinhao_", TrituradorVivo.PINHAO]]:
			var meio := Obras.viva(&"triturador", par[0], par[1]).get_aabb().get_center()
			certo = _certo("eixo de " + par[0], Vector2(meio.x, meio.y).length() < 0.03, meio) and certo
	Opcoes.mudar("qualidade", antes)
	for chance: float in [0.25, 0.375, 0.5]:
		var pontos := TrituradorVivo.fatia(chance).get_faces()
		var maior := 0.0
		for p in pontos:
			maior = maxf(maior, absf(Vector2(p.x, p.y).angle_to(Vector2.UP * -1.0)) if Vector2(p.x, p.y).length() > 0.1 else 0.0)
		certo = _certo("fatia de %s" % chance, absf(maior - chance * PI) < 0.01, maior) and certo
	_fechar()
	return certo

func test_longe_da_camera_para_e_nao_toca_sino_atrasado() -> bool:
	await _abrir()
	t.inserir(&"cobre", 20)
	_olhar(Vector3(0, 2, 90))
	_andar(45.0)
	var certo := _certo("longe", t.moidos == 20 and vivo.sinos == 0 and not vivo.a_vista(), [t.moidos, vivo.sinos])
	_olhar(Vector3(1, 2, 5))
	_andar(0.2)
	certo = _certo("voltou", vivo.sinos == 0 and is_equal_approx(vivo.ponteiro.rotation.z, TrituradorVivo.grau(t.ponteiro(), t.chance)), vivo.sinos) and certo
	_fechar()
	return certo

func test_quebrado_devolve_e_o_save_volta() -> bool:
	await _abrir()
	t.inserir(&"estanho", 5)
	_andar(3.0)
	var tem := t.conteudo()
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(f.salvar()))
	t.carregar({})
	f.carregar(guardado)
	var certo := _certo("save", t.conteudo() == tem and t.feito() > 0.0, [t.conteudo(), tem])
	for d: Drop in Jogo.drops.lista():
		d.free()
	Jogo.construcao.quebrar(e.celula)
	var caiu := {}
	for d: Drop in Jogo.drops.lista():
		caiu[d.id] = caiu.get(d.id, 0) + d.n
	for id: StringName in tem:
		certo = _certo("devolve %s" % id, caiu.get(id, 0) == tem[id], caiu) and certo
	certo = _certo("e os fios", caiu.get(&"fio_cobre", 0) == 2, caiu) and certo
	_fechar()
	return certo

# A tela fechada guarda a última máquina que abriu: quebrou, ninguém mais olha pra ela.
func test_quebrar_depois_de_fechar_a_tela() -> bool:
	await _abrir()
	e.interagir(campo.p.jogador)
	await Engine.get_main_loop().process_frame
	var roleta: Roleta = tela.find_children("*", "Roleta", true, false)[0]
	tela.fechar()
	Jogo.construcao.quebrar(e.celula)
	for i in 3:
		await Engine.get_main_loop().process_frame
	var certo := _certo("quebrou", not is_instance_valid(e) and is_instance_valid(roleta))
	roleta._process(0.1)
	campo.fechar()
	return certo

# A quest do gerador e a da fornalha elétrica viraram uma: quem parou entre as duas continua dali, e quem fez as duas já vê a do triturador.
func test_quem_ja_tinha_as_quests_velhas() -> bool:
	await _abrir()
	var pr := Jogo.progressao
	var ate := ["ferramentas", "fogo", "pedra", "cobre", "bronze", "ferro", "oficina", "pecas", "roda", "esteira", "gerador"]
	pr.carregar({"feitos": ["fabricou:motor", "construiu:gerador"], "concluidos": ate, "seguindo": "gerador", "ramo": "automacao"})
	var certo := _certo("no meio", Caminhos.estado(Caminhos.no("eletrica"), Jogo.concluidos) == Caminhos.Estado.ABERTO and pr.passo_de_agora(Caminhos.no("eletrica")) == 2 and not pr.atual().is_empty(), [Jogo.concluidos, pr.atual().get("id")])
	pr.carregar({"feitos": ["fabricou:motor", "construiu:gerador", "fundiu_sozinha"], "concluidos": ate + ["eletrica"], "ramo": "automacao"})
	certo = _certo("as duas", Caminhos.estado(Caminhos.no("triturador"), Jogo.concluidos) == Caminhos.Estado.ABERTO, Jogo.concluidos) and certo
	_fechar()
	return certo

# As doze canecas são um desenho só, mas o celular desenha doze.
func test_magro_na_leve_com_todas_as_canecas() -> bool:
	await _abrir()
	var antes := Qualidade.nivel()
	Opcoes.mudar("qualidade", Qualidade.LEVE)
	var n := 0
	for m: Mesh in [Obras.fixa(&"triturador")] + Obras.VIVAS["triturador"].map(func(c: String) -> Mesh: return Obras.viva(&"triturador", c, Vector3.ZERO)):
		n += m.get_faces().size() / 3
	n += (TrituradorVivo.CANECAS - 1) * Obras.viva(&"triturador", "caneca_", Vector3.ZERO).get_faces().size() / 3
	Opcoes.mudar("qualidade", antes)
	_fechar()
	return _certo("triângulos", n <= 1500, n)

# A quest é o lugar em que se fica sabendo da peça que só se ganha lutando.
func test_a_quest_da_a_pista_da_peca() -> bool:
	await _abrir()
	campo.p.jogador.inventario.slots.fill(null)
	for id: String in ["ferramentas", "fogo", "pedra", "cobre", "bronze", "ferro", "oficina", "pecas", "roda", "esteira", "eletrica"]:
		if not Jogo.concluidos.has(id):
			Jogo.concluidos.append(id)
	Jogo.progressao._feitos.erase("construiu:triturador")  # o campo do teste já pôs um
	var ficha := FichaDoNo.new()
	campo.p.add_child(ficha)
	ficha.abrir("triturador")
	var textos := "\n".join(ficha.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	var certo := _certo("pista", Animal.linha("golem")["pista"] in textos and not "olem" in textos, textos.replace("\n", " / "))
	_fechar()
	return certo
