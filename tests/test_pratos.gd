extends RefCounted
# Os pratos (tarefa X4): cada um mata mais fome que o que foi nele, faz um bem por um tempo, e esse bem é o que a ficha diz.

const DT := 1.0 / 60.0
const CHAO := Vector3i(128, 40, 128)

var p: Principal
var j: Jogador

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _receita(id: String) -> Dictionary:
	for r: Dictionary in Dados.receitas():
		if r["id"] == id:
			return r
	return {}

func _com_fome() -> Status:
	var s := Status.new()
	s.fome = 30.0
	s.vida = 40.0
	return s

func test_cada_prato_se_faz_na_fogueira_e_mata_mais_fome_que_as_partes() -> bool:
	var certo := [Pratos.PRATOS.size() == 5]
	var efeitos := {}
	for id: String in Pratos.PRATOS:
		var r := _receita(id)
		var partes := 0.0
		for parte: String in r["custo"]:
			partes += Status.COMIDA.get(parte, {"fome": 0})["fome"] * r["custo"][parte]
		efeitos[Pratos.PRATOS[id]["efeito"]] = true
		var ok: bool = r["estacao"] == "fire" and Dados.item(StringName(id)).has("food") and Status.COMIDA[id]["fome"] > partes and Pratos.PRATOS[id]["dura"] >= 120.0
		if not ok:
			print("   ", id, " tem ", partes, " de fome nas partes")
		certo.append(ok)
	certo.append(efeitos.size() == 5)  # nenhum repete o do outro
	return _certo(certo)

func test_todo_item_que_se_come_esta_na_tabela() -> bool:
	var fora := Dados.itens.keys().filter(func(id: StringName) -> bool: return Dados.item(id).has("food") and not Status.COMIDA.has(String(id)))
	return _certo([fora.is_empty()], fora)

func test_um_efeito_por_vez_e_ele_acaba() -> bool:
	var s := _com_fome()
	var certo := [s.prato == &"", s.da("folego") == 1.0, s.comer(&"ensopado") == "", s.prato == &"ensopado", s.da("folego") > 1.0, s.da("corre") == 1.0]
	s.comer(&"torta_fruta")
	certo.append_array([s.prato == &"torta_fruta", s.da("folego") == 1.0, s.da("corre") > 1.0])
	s.fome = 50.0
	s.comer(&"cenoura")  # comida comum não tira o prato
	certo.append(s.prato == &"torta_fruta")
	s.passar(Pratos.PRATOS["torta_fruta"]["dura"] - 1.0)
	certo.append(s.da("corre") > 1.0)
	s.passar(1.1)
	certo.append_array([s.prato == &"", s.da("corre") == 1.0])
	s.free()
	return _certo(certo)

func test_de_bucho_cheio_so_pelo_efeito() -> bool:
	var s := Status.new()
	var certo := [s.comer(&"assada") != "", s.comer(&"moqueca") == "", s.comer(&"moqueca") != "", s.comer(&"ensopado") == ""]
	s.passar(Pratos.PRATOS["ensopado"]["dura"] * 0.6)
	s.vida = 100.0
	s.fome = 100.0
	certo.append(s.comer(&"ensopado") == "" and is_equal_approx(s.prato_por, Pratos.PRATOS["ensopado"]["dura"]))
	s.free()
	return _certo(certo)

func test_a_moqueca_segura_a_fome_e_o_espetinho_sara() -> bool:
	var s := _com_fome()
	s.comer(&"moqueca")
	var fome := s.fome
	s.passar(60.0)
	var certo := [s.fome == fome]
	s.prato = &""
	s.vida = 40.0
	s.fome = 30.0  # com pouca fome a vida não volta sozinha: é só do espetinho
	s.comer(&"espeto_cogumelo")
	s.fome = 30.0
	var vida := s.vida
	s.passar(10.0)
	certo.append(is_equal_approx(s.vida - vida, 10.0 * Pratos.PRATOS["espeto_cogumelo"]["quanto"]) and s.fome < 30.0)
	s.free()
	return _certo(certo)

func test_nenhum_prato_esquenta() -> bool:
	var certo := []
	for id: String in Pratos.PRATOS:
		var com := _com_fome()
		var sem := _com_fome()
		com.comer(StringName(id))
		certo.append(com.calor == sem.calor)
		com.sentir(5.0, true, false, false, false)
		sem.sentir(5.0, true, false, false, false)
		certo.append(com.calor == sem.calor)
		com.free()
		sem.free()
	return _certo(certo)

func test_vai_no_save_e_o_antigo_abre_sem() -> bool:
	var s := _com_fome()
	certo_sem_prato(s)
	s.comer(&"figo_em_calda")
	s.passar(30.0)
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(s.salvar()))
	var o := Status.new()
	o.carregar(salvo)
	var certo := [o.prato == &"figo_em_calda", is_equal_approx(o.prato_por, s.prato_por)]
	o.carregar({"vida": 50.0, "fome": 50.0, "calor": 100.0})
	certo.append(o.prato == &"" and o.da("luta") == 1.0)
	o.carregar({"vida": 50.0, "prato": "sopa_de_pedra", "prato_por": 99.0})  # prato que não existe mais
	certo.append(o.prato == &"")
	o.comer(&"ensopado")
	o.dormir(Pratos.PRATOS["ensopado"]["dura"] + 1.0)
	certo.append(o.prato == &"")
	s.free()
	o.free()
	return _certo(certo)

func certo_sem_prato(s: Status) -> void:
	assert(not s.salvar().has("prato"))  # quem não comeu não engorda o save

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	j.set_physics_process(false)
	j.set_process(false)
	for x in range(-4, 24):
		for z in range(-4, 5):
			for y in range(-1, 6):
				Jogo.mundo.definir_bloco(CHAO + Vector3i(x, y, z), Mundo.Bloco.PEDRA if y == -1 else Mundo.Bloco.AR)
	j.camera_rig.usar(CameraRig.Modo.TERCEIRA)
	j.camera_rig._yaw = -PI / 2.0
	j.camera_rig.rotation = Vector3(0, -PI / 2.0, 0)

func _fechar() -> void:
	for acao in ["correr", "mover_frente", "rolar", "quebrar"]:
		Input.action_release(acao)
	p.free()
	Jogo.pausar(false)

func _corre(prato: StringName) -> float:
	j.status.prato = &""
	if prato != &"":
		j.status.fome = 50.0
		j.status.comer(prato)
	j._pular_pra(Vector3(CHAO) + Vector3(0.5, 0, 0.5))
	j.estamina = j.estamina_max
	Input.action_press("mover_frente")
	Input.action_press("correr")
	for k in 60:
		j._physics_process(DT)
	Input.action_release("mover_frente")
	Input.action_release("correr")
	return j.corpo.position.x - CHAO.x - 0.5

func test_no_corpo_dele_cada_efeito_e_o_que_a_ficha_diz() -> bool:
	await _abrir()
	var normal := _corre(&"")
	var doce := _corre(&"torta_fruta")
	var certo := [absf(doce / normal - Pratos.PRATOS["torta_fruta"]["quanto"]) < 0.02]
	# o fôlego cheio fica maior, e quando passa volta ao que era
	j.status.prato = &""
	var cheio := j.estamina_max
	j.status.fome = 50.0
	j.status.comer(&"ensopado")
	certo.append(is_equal_approx(j.estamina_max, cheio * Pratos.PRATOS["ensopado"]["quanto"]))
	for k in 120:
		j._physics_process(DT)
	certo.append(is_equal_approx(j.estamina, j.estamina_max))
	j.status.passar(9999.0)
	j.status.vida = 100.0
	j._physics_process(DT)
	certo.append(j.estamina == cheio and j.estamina_max == cheio)
	# rolar e defender
	var gasto := {}
	for prato: StringName in [&"", &"figo_em_calda"]:
		j.status.prato = &""
		if prato != &"":
			j.status.fome = 50.0
			j.status.comer(prato)
		j.estamina = j.estamina_max
		j.rolamento._comecar(Vector3.RIGHT)
		j.rolamento.parar()
		var rolou := j.estamina_max - j.estamina
		j.inventario.slots[Inventario.SEGUNDA] = {"id": &"escudo_madeira", "n": 1}
		j.estamina = j.estamina_max
		j.escudo._segurar({"dano": 8.0}, 8.0)
		gasto[prato] = Vector2(rolou, j.estamina_max - j.estamina)
	var menos: float = Pratos.PRATOS["figo_em_calda"]["quanto"]
	certo.append(gasto[&""].x == Rolamento.CUSTO and gasto[&""].y > 0.0 and gasto[&"figo_em_calda"].is_equal_approx(gasto[&""] * menos) and menos < 1.0)
	# desmaiou, acabou
	j.renascer()
	certo.append(j.status.prato == &"")
	_fechar()
	return _certo(certo, [normal, doce, gasto])

func test_a_ficha_diz_o_que_faz_e_por_quanto_tempo() -> bool:
	var certo := []
	for id: String in Pratos.PRATOS:
		var n := Ficha.numeros(StringName(id))
		certo.append(Ficha.tipo(StringName(id)) == "prato" and n.size() == 2 and n[0]["nome"] == Pratos.PRATOS[id]["ficha"][0] and n[1]["valor"] == Pratos.PRATOS[id]["dura"] / 60.0)
		certo.append(Pratos.frase(StringName(id)).contains("min"))
	certo.append(Ficha.numeros(&"assada").is_empty())
	return _certo(certo)
