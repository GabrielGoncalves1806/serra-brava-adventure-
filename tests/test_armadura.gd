extends RefCounted
# A armadura (tarefa L103): o que entra no lugar dela, quanto do golpe ela segura, com escudo e sem, e o que não passa por ela. Save novo, antigo e desmaio.

const A := Inventario.ARMADURA
const SEGURA := {&"armadura_couro": 0.2, &"armadura_ferro": 0.35, &"armadura_ogro": 0.5, &"armadura_escama": 0.62}

var p: Principal
var j: Jogador

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	await _quadros(3)

func _fechar() -> void:
	p.free()
	Jogo.pausar(false)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _por(i: int, id: StringName, n := 1) -> void:
	j.inventario.slots[i] = {"id": id, "n": n} if id != &"" else null
	Eventos.inventario_mudou.emit()

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func test_no_lugar_dela_so_entra_armadura() -> bool:
	var inv := Inventario.do_jogador()
	var entram := []
	for id: String in Dados.itens:
		inv.preso = {"id": StringName(id), "n": 1}
		inv.slots[A] = null
		inv.clicar(A)
		if inv.slots[A] != null:
			entram.append(id)
	entram.sort()
	var certo := [entram == ["armadura_couro", "armadura_escama", "armadura_ferro", "armadura_ogro"]]
	# uma troca com a outra, e ela não vai no lugar de mais ninguém
	inv.slots[A] = {"id": &"armadura_couro", "n": 1}
	inv.preso = {"id": &"armadura_ogro", "n": 1}
	for i: int in [Inventario.CASACO, Inventario.SEGUNDA, Inventario.CINTURA]:
		inv.clicar(i)
		certo.append(inv.slots[i] == null)
	inv.clicar(A)
	certo.append(inv.no(A) == &"armadura_ogro" and inv.preso["id"] == &"armadura_couro")
	certo.append(inv.contar(&"armadura_ogro") == 0 and inv.veste() == {"armadura": &"armadura_ogro"})
	return _certo(certo, entram)

func test_shift_veste_e_guarda() -> bool:
	var inv := Inventario.do_jogador()
	inv.slots[8] = {"id": &"armadura_ferro", "n": 1}
	inv.slots[9] = {"id": &"casaco", "n": 1}
	inv.trocar_de_fileira(8)
	inv.trocar_de_fileira(9)
	var certo := [inv.no(A) == &"armadura_ferro", inv.slots[8] == null, inv.no(Inventario.CASACO) == &"casaco"]  # as duas juntas
	inv.trocar_de_fileira(A)
	return _certo(certo + [inv.slots[A] == null, inv.contar(&"armadura_ferro") == 1])

func _leva(golpe: Dictionary, de := Vector3.FORWARD) -> float:
	j.status.vida = 100.0
	j.receber(golpe, j.corpo.position + de)
	return 100.0 - j.status.vida

func test_segura_a_parte_dela_de_todo_golpe() -> bool:
	await _abrir()
	var certo := []
	for id: StringName in SEGURA:
		_por(A, id)
		for especie: String in Animal.ESPECIES:
			var dele: Dictionary = Animal.ESPECIES[especie]
			for g: Dictionary in dele["golpes"].values() if dele.has("golpes") else [dele["golpe"]] if dele.has("golpe") else []:
				certo.append(is_equal_approx(_leva(g), g["dano"] * (1.0 - SEGURA[id])))
	_por(A, &"")
	certo.append(is_equal_approx(_leva({"dano": 9.0}), 9.0))
	_por(8, &"armadura_ogro")  # guardada não segura nada
	certo.append(is_equal_approx(_leva({"dano": 9.0}), 9.0))
	_fechar()
	return _certo(certo)

# Primeiro o escudo, e do que passou nele, a armadura.
func test_com_escudo_vale_o_que_ele_deixou_passar() -> bool:
	await _abrir()
	var certo := []
	_por(A, &"armadura_ferro")
	_por(Inventario.SEGUNDA, &"escudo_madeira")
	j.camera_rig._yaw = 0.0
	j.escudo.erguido = true
	j.escudo._ha = 1.0
	j.estamina = j.estamina_max
	certo.append(is_equal_approx(_leva({"dano": 10.0}), 10.0 * 0.2 * 0.65))
	j.escudo.erguido = true
	certo.append(is_equal_approx(_leva({"dano": 10.0}, Vector3.BACK), 6.5))  # pelas costas
	j.escudo.erguido = true
	j.estamina = j.estamina_max
	certo.append(is_equal_approx(_leva({"dano": 34.0, "esmaga": true}), 34.0 * 0.65) and not j.escudo.erguido)
	j.escudo.erguido = true  # aparado não dói nada
	j.escudo._ha = 0.1
	j.escudo._fora = 9.0
	j.escudo._aperto = 0.1
	certo.append(_leva({"dano": 10.0}) == 0.0)
	_fechar()
	return _certo(certo)

func test_fome_frio_e_afogamento_nao_passam_por_ela() -> bool:
	var perdeu := []
	for id: StringName in [&"", &"armadura_ogro"]:
		await _abrir()
		_por(A, id)
		var veio := []
		for como: String in ["fome", "frio", "agua"]:
			j.status.vida = 80.0
			j.status.fome = 0.0 if como == "fome" else 30.0
			j.status.calor = 0.0
			match como:
				"fome":
					j.status.passar(1.0)
				"frio":
					j.status.sentir(1.0, true, false, false, false)
				"agua":
					j._pular_pra(Vector3(330.5, Nado.BOIA, 40.5))
					j.estamina = 0.0
					for k in 60:
						Nado.passar(j, 1.0, 1.0 / 60.0)
			veio.append(snappedf(80.0 - j.status.vida, 0.01))
		perdeu.append(veio)
		_fechar()
		await _quadros(2)
	return _certo([perdeu[0] == perdeu[1], not perdeu[0].any(func(x: float) -> bool: return x <= 0.0)], perdeu)

func test_save_novo_e_antigo() -> bool:
	await _abrir()
	_por(A, &"armadura_ogro")
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.salvar()))
	_por(A, &"")
	j.carregar(d)
	var certo := [j.inventario.slots[A] == {"id": &"armadura_ogro", "n": 1}, j.inventario.no(Inventario.CINTURA) == &""]
	d["corpo"] = [["casaco", 1], ["escudo_ferro", 1], ["lampiao", 1]]  # de antes da armadura
	j.carregar(d)
	certo.append(j.inventario.slots[A] == null and j.inventario.no(Inventario.CINTURA) == &"lampiao" and j.vestido())
	certo.append(JSON.parse_string(JSON.stringify(j.salvar()))["corpo"] == JSON.parse_string('[["casaco",1],["escudo_ferro",1],["lampiao",1]]'))
	_fechar()
	return _certo(certo)

func test_desmaiar_nao_tira() -> bool:
	await _abrir()
	_por(A, &"armadura_couro")
	_por(3, &"madeira", 10)
	_por(4, &"armadura_ferro")
	j.renascer()
	var c: Caido = Jogo.caidos.lista[0]
	var certo := [j.inventario.no(A) == &"armadura_couro", j.inventario.no(4) == &"armadura_ferro", c.tem == [{"id": &"madeira", "n": 5}], c.veste == {"armadura": &"armadura_couro"}]
	Jogo.caidos.carregar(JSON.parse_string(JSON.stringify(Jogo.caidos.salvar())))
	certo.append(StringName(Jogo.caidos.lista[0].veste.get("armadura", "")) == &"armadura_couro")
	_fechar()
	return _certo(certo)

# Quem já tem a de ogro ainda pode fazer a de couro; a que ele tem, vestida ou guardada, some da lista.
func test_ter_uma_melhor_nao_esconde_a_outra() -> bool:
	var inv := Inventario.do_jogador()
	var de := {}
	for r: Dictionary in Dados.receitas():
		if String(r["saida"]).begins_with("armadura_"):
			de[r["saida"]] = r
	inv.slots[A] = {"id": &"armadura_ogro", "n": 1}
	var certo := [de.size() == 4, not Craft.superada(de["armadura_couro"], inv), not Craft.superada(de["armadura_ferro"], inv), Craft.superada(de["armadura_ogro"], inv)]
	certo.append(de["armadura_ogro"]["custo"].has("couro_ogro") and int(de["armadura_ogro"]["custo"]["couro_ogro"]) <= int(Animal.ESPECIES["ogro"]["solta"]["couro_ogro"]))  # um ogro dá pra uma
	certo.append(not Craft.superada(de["armadura_escama"], inv) and de["armadura_escama"]["custo"].has("escama_dragao"))
	inv.slots[A] = null
	inv.adicionar(&"armadura_couro", 1)
	certo.append(Craft.superada(de["armadura_couro"], inv) and Inventario.pilha(&"armadura_couro") == 1)
	return _certo(certo)
