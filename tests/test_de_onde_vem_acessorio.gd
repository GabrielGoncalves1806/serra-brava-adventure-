extends RefCounted
# De onde cada acessório vem, e o que apresenta os três lugares (tarefa O4).

const LUGAR := Inventario.ACESSORIOS[0]
const FEITOS := ["chapeu_de_pena", "mochila_de_viajante", "bota_de_mola", "coracao_de_pedra", "ima_de_cobre"]
const SOLTOS := {"coelho": "pe_de_coelho", "lobo": "colar_de_presas", "goblin": "luva_de_arqueiro", "morcego": "capa_de_morcego", "sapo": "nadadeira", "aranha": "garra_de_escalada"}

var p: Principal
var j: Jogador

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	j.set_physics_process(false)

func _fechar() -> void:
	Input.action_release("pular")
	p.free()
	Jogo.pausar(false)

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _veste(id: StringName, lugar := LUGAR) -> void:
	j.inventario.slots[lugar] = {"id": id, "n": 1} if id != &"" else null
	Eventos.inventario_mudou.emit()

func test_todo_acessorio_vem_de_algum_lugar() -> bool:
	var certo := []
	var receitas := {}
	for r: Dictionary in Dados.receitas():
		receitas[r["saida"]] = r
	for id: String in FEITOS:
		certo.append(receitas.has(id) and Dados.item(StringName(id)).get("raridade", "") == "")
	for bicho: String in SOLTOS:
		var chance: float = Raros.de(bicho).get(SOLTOS[bicho], 0.0)
		certo.append(chance >= 0.01 and chance <= 0.1 and not receitas.has(SOLTOS[bicho]) and Raros.raridade(StringName(SOLTOS[bicho])) == "raro" and Dados.item(StringName(SOLTOS[bicho])).get("raridade", "") == "raro")
	for id: String in Dados.itens:
		if Dados.item(StringName(id)).has("acessorio"):
			certo.append(id in FEITOS or id in SOLTOS.values())
	# um dá pra fazer no primeiro dia: só com o que se cata e se caça perto de casa, sem mesa
	var facil: Dictionary = receitas["chapeu_de_pena"]
	certo.append(facil["estacao"] == "" and facil["exige"] == null and facil["custo"].keys().all(func(m: String) -> bool: return m in ["pele", "cipo", "graveto", "carne", "fruta"]))
	# e os caros pedem metal e oficina
	for id: String in ["bota_de_mola", "coracao_de_pedra", "ima_de_cobre"]:
		certo.append(receitas[id]["estacao"] == "workshop" and receitas[id]["custo"].has("lingote_ferro"))
	return _certo(certo)

func test_os_baus_de_dungeon_tambem_dao() -> bool:
	var certo := []
	for par: Array in [["mina", "garra_de_escalada"], ["arvore_oca", "capa_de_morcego"], ["gelada", "luva_de_arqueiro"]]:
		certo.append(Dados.saque(par[0])["raro"].any(func(l: Array) -> bool: return l[0] == par[1] and l[1] == 1 and l[2] == 1))
	return _certo(certo)

# Mil coelhos com o pé e mil sem.
func test_o_pe_de_coelho_dobra_o_raro() -> bool:
	await _abrir()
	var saiu := {}
	for id: StringName in [&"", &"pe_de_coelho"]:
		_veste(id)
		Jogo.fauna.sorte.seed = 7
		var n := 0
		for k in 1000:
			n += Raros.sortear("coelho", Jogo.fauna.sorte, Raros.vezes(j)).size()
		saiu[id] = n
	_fechar()
	return _certo([saiu[&""] > 0, saiu[&"pe_de_coelho"] > saiu[&""] * 1.5, saiu[&"pe_de_coelho"] < saiu[&""] * 2.6], saiu)

# No campo a capa abre e a garra crava; na sala de dungeon nenhuma das duas, e cada uma diz por quê uma vez só.
func test_na_dungeon_a_capa_nao_abre_e_a_garra_nao_crava() -> bool:
	await _abrir()
	var d := Jogo.masmorras.nova("mina", Berco.QUAIS["mina"], Berco.nota([] as Array[Vector2])) if Jogo.masmorras.lista.is_empty() else Jogo.masmorras.lista[0]
	var avisos := []
	var anota := func(t: String) -> void: avisos.append(t)
	Eventos.aviso.connect(anota)
	var fora := Jogo.mundo.comeco() + Vector3.UP * 12.0
	var muro := Vector3i(fora.floor())
	for y in range(-6, 7):
		for z in range(-2, 3):
			Jogo.mundo.definir_bloco(muro + Vector3i(2, y, z), Mundo.Bloco.PEDRA)
	var dentro := d.meio_da_sala(Planta.ENTRADA) + Vector3.UP * 1.2
	var fez := []
	for id: StringName in [&"capa_de_morcego", &"garra_de_escalada"]:
		_veste(id)
		for onde: Vector3 in [fora, dentro, dentro]:
			j._pular_pra(onde)
			if id == &"garra_de_escalada":  # encosta na parede pra +X
				for k in 400:
					j.corpo._andar(Vector3(0.05, 0, 0))
			j.camera_rig._yaw = -PI / 2.0
			j.corpo.no_chao = false
			var viu := false
			Input.action_press("mover_frente")
			for k in 14:
				if k == 3:
					Input.action_press("pular")
				j._physics_process(1.0 / 60.0)
				viu = viu or j.acessorios.planando() or j.acessorios.agarrado()
			Input.action_release("pular")
			Input.action_release("mover_frente")
			fez.append(viu)
	Eventos.aviso.disconnect(anota)
	var certo := [fez == [true, false, false, true, false, false], avisos.filter(func(t: String) -> bool: return "capa" in t).size() == 1, avisos.filter(func(t: String) -> bool: return "garra" in t).size() == 1]
	_fechar()
	return _certo(certo, [fez, avisos])

# Lá dentro a mola ainda ajuda, mas não passa por cima do parapeito, que tem 2 blocos.
func test_na_dungeon_a_mola_nao_passa_de_dois_blocos() -> bool:
	await _abrir()
	var d := Jogo.masmorras.nova("mina", Berco.QUAIS["mina"], Berco.nota([] as Array[Vector2])) if Jogo.masmorras.lista.is_empty() else Jogo.masmorras.lista[0]
	_veste(&"bota_de_mola")
	var avisos := []
	var anota := func(t: String) -> void: avisos.append(t)
	Eventos.aviso.connect(anota)
	var fora := Jogo.mundo.comeco()
	for x in range(-1, 2):
		for z in range(-1, 2):
			for y in 6:
				Jogo.mundo.definir_bloco(Vector3i(fora.floor()) + Vector3i(x, y, z), Mundo.Bloco.AR)
	var subiu := []
	for onde: Vector3 in [fora, d.meio_da_sala(Planta.ENTRADA) + Vector3.UP * 0.2, fora]:
		Input.action_release("pular")
		j._pular_pra(onde)
		for k in 30:
			j._physics_process(1.0 / 60.0)
		var chao := j.corpo.position.y
		var topo := chao
		Input.action_press("pular")
		for k in 40:
			j._physics_process(1.0 / 60.0)
			topo = maxf(topo, j.corpo.position.y)
		subiu.append(topo - chao)
	Eventos.aviso.disconnect(anota)
	var certo := [subiu[0] > 2.1, subiu[1] > 1.45 and subiu[1] < 1.9, subiu[2] > 2.1, avisos.filter(func(t: String) -> bool: return "mola" in t).size() == 1]
	_fechar()
	return _certo(certo, [subiu, avisos])

func test_a_quest_e_a_dica_dos_tres_lugares() -> bool:
	await _abrir()
	var certo := [not Caminhos.no("acessorio").is_empty(), not Caminhos.no("tres_acessorios").is_empty()]
	certo.append(Caminhos.no("acessorio")["ramo"] == "exploracao" and Caminhos.no("tres_acessorios")["pede"] == ["acessorio"])
	for d: Array in Dicas.PASSOS:
		Jogo.progressao.marcar("dica:" + d[0])
	Jogo.progressao.marcar("dica:noite")
	Jogo.progressao.marcar("fabricou:barco")
	var dicas: Dicas = p.find_children("*", "Dicas", true, false)[0]
	var tem := func() -> bool: return "acessório" in dicas._qual().to_lower()
	certo.append(not tem.call())
	j.inventario.adicionar(&"chapeu_de_pena", 1)
	certo.append(tem.call())
	_veste(&"chapeu_de_pena")
	var pegadas: Pegadas = p.find_children("*", "Pegadas", true, false)[0]
	pegadas.olhar()
	certo.append(Jogo.progressao.feito("vestiu:acessorio") and not Jogo.progressao.feito("vestiu:tres_acessorios") and not tem.call())
	_veste(&"")
	certo.append(not tem.call())  # quem já vestiu um sabe
	for k in 3:
		_veste([&"chapeu_de_pena", &"bota_de_mola", &"ima_de_cobre"][k], LUGAR + k)
	pegadas.olhar()
	certo.append(Jogo.progressao.feito("vestiu:tres_acessorios"))
	_fechar()
	return _certo(certo)
