extends RefCounted
# A geleira no jogo (tarefa L141): nasce na neve da Terra Grande com a boca de gelo em cima da escada, dá pra entrar, e nas salas de gelo faz frio.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const QUAL := "gelada"
const DT := 1.0 / 20.0

var t := Dungeon.new()

func _deu(certo: Array, o_que: Variant = "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _nomes() -> Array:
	return Dados.planta(QUAL)["salas"].map(func(s: Dictionary) -> String: return s["nome"])

# Numa ilha de verdade, pela mesma conta do jogo: na serra, com a porta na neve ou no pé dela, e a escada com degraus que não cansam.
func test_nasce_na_neve() -> bool:
	var nasce: Dictionary = Dados.masmorra(QUAL)["nasce"]
	for semente: int in [777, 12345]:
		var info: Dictionary = Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "grande")[0]
		var ilha := Ilha.new(info, semente).levantar()
		var lote := Lote.new(TerraDeIlha.new(ilha), Berco._janela(ilha, nasce))
		var achou := Masmorras.achar_em(lote, QUAL, semente, Berco.nota_na_ilha(nasce, Berco.alvo(ilha, nasce), [] as Array[Vector2], ilha.trecho), float(nasce["basta"]), true)
		if achou.is_empty():
			return _deu([false], semente)
		var porta: Vector3i = achou[1]["porta"]
		if not _deu([ilha.trecho.bioma[ilha.trecho.coluna(porta.x, porta.z)] == Terreno.Bioma.SERRA, porta.y >= Frio.ALTURA - 3, achou[1]["desce"] <= nasce["degraus"][1]], [semente, achou[1]]):
			return false
	return true

# De dentro dela não se vê a serra, e a serra não se desenha (tarefa L143): a mesma prova da árvore oca, sala por sala, porta por porta, e com buraco na casca. A neve que cai lá fora vai junto.
func test_do_fundo_nao_se_desenha_a_serra() -> bool:
	Jogo.semente = 12345
	Jogo.tempo = 60.0
	Berco.ligado = false
	var p := Principal.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Jogo.masmorras.tentou["mina"] = Berco.TENTA
	Berco.ligado = true
	Jogo.arquipelago.garantir("grande")
	Berco.ligado = false
	var dela := Jogo.masmorras.lista.filter(func(m: Masmorra) -> bool: return m.planta.id == QUAL)
	var certo := [dela.size() == 1]
	if dela.size() == 1:
		var d: Masmorra = dela[0]
		certo.append(load("res://tests/test_arvore_no_jogo.gd").new()._do_fundo_nao_se_ve_a_mata(p, d))
		for k: int in [Planta.CENTRO, Planta.ENTRADA]:
			p.jogador._pular_pra(d.meio_da_sala(k))
			p._process(0.0)
			certo.append(p._clima.visible == (k == Planta.ENTRADA))
	p.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	return _deu(certo)

# Virada pra todo lado: a boca está lá, não tapa a escada, e ninguém a quebra.
func test_a_boca_deixa_entrar() -> bool:
	for giro in 4:
		var d := t.montar(5, giro, {}, QUAL)
		var bocas := d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m is EntradaDaGeleira)
		var certo := [bocas.size() == 1]
		if not certo.has(false):
			var ate := Trilha.chao(t.mundo, d.porta_de_fora(), 90, 9000)
			certo.append(ate.has(d.no_mundo(d.planta.acorda())))
			certo.append(bocas[0].celulas().all(func(c: Vector3i) -> bool: return c != d.porta_de_fora()) and bocas[0].golpear(&"picareta4") != "")
		t.limpar()
		if not _deu(certo, giro):
			return false
	return true

# Sem casaco, o frio pega nas salas de gelo. Nas de brasa, na rua e na mina, não.
func test_so_nas_salas_de_gelo_faz_frio() -> bool:
	var d := t.montar(5, 0, {}, QUAL)
	var certo := []
	for par: Array in [["entrada", true], ["salão", true], ["lago", true], ["costelas", true], ["descida", false], ["poço", false], ["ninho", false]]:
		certo.append(Frio.aqui(d.meio_da_sala(_nomes().find(par[0]))) == par[1])
	certo.append(not Frio.aqui(Vector3(d.porta_de_fora()) + Vector3(20, 0, 20)))
	t.limpar()
	d = t.montar(5, 0, {}, "mina")
	certo.append(not Frio.aqui(d.meio_da_sala(Planta.ENTRADA)))
	t.limpar()
	return _deu(certo)

# As três quests dela nascem da mesma porta da mina, e o texto diz pra que lado ela fica, ou só "horizonte" se ainda não há lugar.
func test_as_quests_dela() -> bool:
	var certo := [Caminhos.no("gelada")["pede"] == ["entrada"], Caminhos.no("gelada_dragao")["pede"] == ["gelada"], Caminhos.no("gelada_escama")["pede"] == ["gelada_dragao"]]
	certo.append(["gelada", "gelada_dragao", "gelada_escama"].all(func(id: String) -> bool: return Caminhos.no(id)["ramo"] == "dungeons" and Dados.icone(StringName(Caminhos.no(id)["icone"])) != null))
	var como: String = Caminhos.no("gelada")["como"]
	certo.append(Berco.dizer(como).contains("pro horizonte"))
	var d := t.montar(5, 0, {}, QUAL)
	t.j._pular_pra(Vector3(d.porta_de_fora()) + Vector3(0, 0, 60))
	certo.append(Berco.dizer(como).contains("pro norte"))
	t.limpar()
	return _deu(certo, Berco.dizer(como))

func _sentir(s: float) -> float:
	for k in roundi(s / DT):
		Frio.passar(t.j, DT)
	return t.j.status.calor

func test_braseiro_esquenta_e_casaco_segura() -> bool:
	var d := t.montar(5, 0, {}, QUAL)
	var braseiros := d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.tipo == "braseiro" and m.sala == _nomes().find("salão"))
	var longe := d.meio_da_sala(_nomes().find("salão"))
	var certo := [not braseiros.is_empty(), braseiros.all(func(m: MovelDeMasmorra) -> bool: return m.position.distance_to(longe) > Frio.FORNALHA)]
	t.j._pular_pra(longe)
	t.j.status.calor = 100.0
	var esfriou := _sentir(20.0)
	certo.append(esfriou < 75.0)
	t.j._pular_pra(braseiros[0].position + Vector3(1.5, 0, 0))
	certo.append(_sentir(4.0) >= 99.0)
	t.j._pular_pra(longe)
	t.j.inventario.slots[Inventario.CASACO] = {"id": &"casaco", "n": 1}
	certo.append(_sentir(20.0) >= 99.0)
	t.limpar()
	return _deu(certo, esfriou)
