extends RefCounted
# O que dá motivo pra voltar na mina (tarefa W22): os goblins que voltam, a sineta que chama o rei e a lanterna dele.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

# [sala de luta, sala do lado], com todas as portas abertas
func _mina() -> Array:
	var d := t.montar(5, 1, {}, "mina")
	for p in d.planta.portas.size():
		d.estado.abertas[p] = true
	d.estado.feitas[Planta.ENTRADA] = true
	var k := d.planta.salas.find_custom(func(s: Planta.Sala) -> bool: return s.tipo == "luta")
	return [k, d.planta.portas[d.planta.portas_de(k)[0]].outra(k)]

func _caidos(id: StringName) -> int:
	var n := 0
	for i in Jogo.drops.get_children():
		n += i.n if i is Drop and i.id == id and not i.is_queued_for_deletion() else 0
	return n

func test_os_goblins_voltam_e_a_sala_nao_tranca() -> bool:
	var salas := _mina()
	var d := t.d
	var viva: SalasVivas.Viva = d.vivas.salas[salas[0]]
	t.ir(t.dentro(salas[0]))
	t.olhar()
	t.matar(salas[0])
	var certo := [d.estado.feitas.has(salas[0]), _caidos(&"cristal_mina") == 0]
	t.ir(t.dentro(salas[1]))
	certo.append(viva.bichos.is_empty())
	Jogo.tempo += 3.0 * 240.0 - 5.0
	t.olhar()
	certo.append(viva.bichos.is_empty())  # ainda não
	Jogo.tempo += 10.0
	var salvo := t.salvo()
	t.ir(t.dentro(salas[0]))  # com gente dentro não aparece ninguém do nada
	certo.append(viva.bichos.is_empty())
	t.ir(t.dentro(salas[1]))
	certo.append(viva.bichos.size() >= 2)
	t.ir(t.dentro(salas[0]))
	certo.append_array([not viva.presa, d.estado.feitas.has(salas[0]), viva.chave != null or d.planta.salas[salas[0]].guarda == ""])
	t.matar(salas[0])
	certo.append(_caidos(&"cristal_mina") == 1)
	t.ir(t.dentro(salas[1]))
	certo.append(viva.bichos.is_empty())  # e a espera recomeça
	t.limpar()
	d = t.montar(5, 1, salvo)
	Jogo.tempo = 3.0 * 240.0 + 20.0
	t.ir(t.dentro(salas[1]))
	certo.append(d.vivas.salas[salas[0]].bichos.size() >= 2)  # a espera foi pro save
	t.limpar()
	return _deu(certo)

# Quem vence o chefe fica com o lugar: onde se construiu, ninguém volta.
func test_onde_se_mora_eles_nao_voltam() -> bool:
	var salas := _mina()
	var d := t.d
	t.ir(t.dentro(salas[0]))
	t.olhar()
	t.matar(salas[0])
	d.estado.vitorias = 1
	t.mundo.definir_bloco(t.dentro(salas[0]), Mundo.Bloco.TABUA)
	Jogo.tempo += 3000.0
	t.ir(t.dentro(salas[1]))
	var certo := [d.vivas.salas[salas[0]].bichos.is_empty()]
	t.mundo.definir_bloco(t.dentro(salas[0]) + Vector3i.ZERO, Mundo.Bloco.AR)
	for i: int in t.mundo.diferencas.keys():
		if t.mundo.diferencas[i] == Mundo.Bloco.TABUA:
			t.mundo.definir_bloco(Mundo.lugar(i), Mundo.Bloco.AR)
	t.olhar()
	certo.append(d.vivas.salas[salas[0]].bichos.size() >= 2)
	t.limpar()
	return _deu(certo)

# A receita só aparece com o cristal que o rei solta, e a sineta é o que o altar pede.
func test_a_sineta_chama_o_rei() -> bool:
	var receita: Dictionary = Dados.receitas().filter(func(r: Dictionary) -> bool: return r["saida"] == "sineta_do_rei")[0]
	var chefe: Dictionary = Dados.masmorra("mina")["chefe"]
	var altar: Dictionary = Dados.masmorra("mina")["altar"]
	return _deu([altar["invocador"] == "sineta_do_rei", int(chefe["solta"]["cristal_mina"]) >= int(receita["custo"]["cristal_mina"]), Dados.masmorra("mina")["de_volta"].has("cristal_mina"),
		altar["raro"].has("lanterna_do_rei"), not FileAccess.get_file_as_string("res://data/saque.json").contains("lanterna_do_rei")])

# Na cintura ela alcança mais que o lampião, e o minério perto brilha. Apagada, não.
func test_a_lanterna_do_rei() -> bool:
	t.montar(5, 0, {}, "mina")
	var faro := Faro.new(t.j)
	var passar := func() -> void:
		for k in 40:
			faro.passar()
	t.j.inventario.slots[Inventario.CINTURA] = {"id": &"lampiao", "n": 1}
	passar.call()
	var certo := [Inventario.lugar_de(&"lanterna_do_rei") == Inventario.CINTURA, faro.brilham.is_empty(), Fogo.na_cintura_vai(&"lanterna_do_rei") > Fogo.NA_CINTURA]
	t.j.inventario.slots[Inventario.CINTURA] = {"id": &"lanterna_do_rei", "n": 1}
	var ferro := Vector3i(t.j.corpo.position.floor()) + Vector3i(0, 4, 7)
	t.mundo.definir_bloco(ferro, Mundo.Bloco.FERRO)
	passar.call()
	var viu := faro.brilham.duplicate()
	certo.append_array([viu.has(ferro), viu.size() <= Faro.QUANTOS, viu.all(func(c: Vector3i) -> bool: return Faro.COR.has(t.mundo.bloco(c)) or _veio(c))])
	t.j.lampiao.aceso = false
	passar.call()
	certo.append(faro.brilham.is_empty())
	faro.free()
	t.limpar()
	return _deu(certo)

func _veio(c: Vector3i) -> bool:
	return t.mundo.ocupados.has(c) and String(t.mundo.ocupados[c].tipo).begins_with("veio_")

# O veio do chão também é minério: brilha uma vez só, mesmo tendo duas células de altura. Graveto não, e o que está longe também não.
func test_o_veio_do_chao_brilha() -> bool:
	t.montar(5, 0, {}, "mina")
	var faro := Faro.new(t.j)
	t.j.inventario.slots[Inventario.CINTURA] = {"id": &"lanterna_do_rei", "n": 1}
	var aqui := Vector3i(t.j.corpo.position.floor()) + Vector3i(0, 3, 0)
	var postos: Array[ObjetoMundo] = []
	for q: Array in [["veio_ferro", Vector3i(5, 0, 0)], ["graveto", Vector3i(0, 0, 5)], ["veio_carvao", Vector3i(-Faro.ATE - 2, 0, 0)]]:
		for y in 2:
			t.mundo.definir_bloco(aqui + q[1] + Vector3i(0, y, 0), Mundo.Bloco.AR)
		var o := ObjetoMundo.new()
		o.configurar(q[0], aqui + q[1])
		o.fincar(t.mundo)
		postos.append(o)
	var olhar := func() -> Array:
		for k in 40:
			faro.passar()
		return postos.map(func(o: ObjetoMundo) -> int: return faro.brilham.count(o.celula) + faro.brilham.count(o.celula + Vector3i.UP))
	var certo := [olhar.call() == [1, 0, 0]]
	postos[0]._mundo.ocupados.erase(postos[0].celula)
	certo.append(olhar.call()[0] == 0)
	for o in postos:
		for c in o.celulas():
			t.mundo.ocupados.erase(c)
		o.free()
	faro.free()
	t.limpar()
	return _deu(certo)
