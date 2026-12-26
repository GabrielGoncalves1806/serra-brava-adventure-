extends RefCounted
# O que sai dos baús da mina (tarefa W22): o do chefe sempre tem arma única, o sorteio não muda ao abrir de novo, e cada arma única tem o seu jeito.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const SEMENTES := 400

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _unicas(tem: Dictionary) -> Array:
	return tem.keys().filter(func(id: String) -> bool: return Dados.item(StringName(id)).get("raridade", "") == "unico")

func _mina(semente: int) -> Masmorra:
	var m := Masmorra.new()
	m.planta = Planta.gerar("mina", semente)
	return m

func test_o_bau_do_chefe_sempre_tem_arma_unica() -> bool:
	var no_caminho := 0
	var baus := 0
	var raros := 0
	var vistas := {}
	for s in SEMENTES:
		var d := _mina(s * 13 + 1)
		var chefe := Saque.do_bau(d, Planta.CHEFE, s * 13 + 1)
		var minhas := _unicas(chefe["tem"])
		if minhas.size() != 1 or chefe["raridade"] != "unico" or str(chefe) != str(Saque.do_bau(d, Planta.CHEFE, s * 13 + 1)):
			push_error("semente %d: %s" % [s * 13 + 1, chefe])
			return false
		vistas[minhas[0]] = true
		for k in d.planta.salas.size():
			if d.planta.salas[k].bau < 0:
				continue
			var bau := Saque.do_bau(d, k, s * 13 + 1)
			baus += 1
			raros += 1 if bau["raridade"] == "raro" else 0
			no_caminho += _unicas(bau["tem"]).size()
			if minhas[0] in bau["tem"] or bau["tem"].size() < 2:
				push_error("semente %d, sala %d: %s" % [s * 13 + 1, k, bau])
				return false
		d.free()
	return _deu([vistas.size() == 2, no_caminho > 0, no_caminho < baus * 0.09, raros > baus * 0.25, raros < baus * 0.6], "%d baús, %d raros, %d únicas" % [baus, raros, no_caminho])

func test_tudo_que_sai_existe() -> bool:
	var saque: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/saque.json"))
	for d: String in saque:
		for r: String in Saque.RARIDADES:
			if saque[d][r].is_empty():
				return false
			for l: Array in saque[d][r]:
				if l.size() != 4 or Dados.item(StringName(l[0])).is_empty() or Dados.icone(StringName(l[0])) == null or l[1] < 1 or l[2] < l[1] or l[3] <= 0:
					push_error("%s %s %s" % [d, r, l])
					return false
				if (r == "unico") != (Dados.item(StringName(l[0])).get("raridade", "") == "unico"):
					return false
	return true

# A de prova continua com as listas fixas dela.
func test_lista_fixa_ainda_vale() -> bool:
	var d := t.montar(3)
	var certo := [Saque.do_bau(d, Planta.CHEFE, 3) == {"tem": d.dados()["bau_do_chefe"], "raridade": "comum"}]
	t.limpar()
	return _deu(certo)

func _cercado(arma: StringName) -> Array:
	t.montar(5, 0, {}, "mina")
	t.j.inventario.slots[0] = {"id": arma, "n": 1}
	t.j.selecionar(0)
	var lista := []
	for giro in 4:
		lista.append(Jogo.fauna.criar("lobo", t.j.corpo.position + Vector3(1.7, 0, 0).rotated(Vector3.UP, giro * PI / 2.0)))
	return lista

# O malho pega quem está dos quatro lados; a espada, só quem está na frente.
func test_o_malho_bate_em_volta() -> bool:
	var pegou := {}
	for arma: StringName in [&"malho_da_mina", &"espada_ferro"]:
		_cercado(arma)
		t.j.golpe.comecar(arma, null)
		pegou[arma] = t.j.golpe.pegos().size()
		if arma == &"malho_da_mina" and (not t.j.golpe.forte() or Golpe.sequencia(arma) != [Golpe.Jeito.CIMA]):
			return false
		t.limpar()
	return _deu([pegou[&"malho_da_mina"] == 4, pegou[&"espada_ferro"] < 3], str(pegou))

# O ferrão tira o dobro de quem acabou de atacar.
func test_o_ferrao_fura_a_guarda_aberta() -> bool:
	var a: Animal = _cercado(&"ferrao_de_cristal")[0]
	var alvo := {"bloco": Vector3i(a.corpo.position.floor()), "normal": Vector3i.ZERO, "objeto": null, "bicho": a}
	var tirou := []
	for fase: int in [Ataque.Fase.NADA, Ataque.Fase.DESCANSA]:
		a.ataque.golpe = a.dados()["golpe"]
		a.ataque.fase = fase as Ataque.Fase
		var antes := a.vida
		t.j.acoes.golpear(alvo, t.j)
		tirou.append(antes - a.vida)
	var certo := [is_equal_approx(tirou[0], 4.5), is_equal_approx(tirou[1], 9.0)]
	t.limpar()
	return _deu(certo, str(tirou))

func test_arma_achada_nao_esconde_receita() -> bool:
	var inv := Inventario.new()
	inv.adicionar(&"malho_da_mina", 1)
	var de_ferro: Dictionary = Dados.receitas().filter(func(r: Dictionary) -> bool: return r["saida"] == "espada_ferro")[0]
	return not Craft.superada(de_ferro, inv)
