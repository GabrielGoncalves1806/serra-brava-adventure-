extends RefCounted
# O que a geleira dá (tarefa L140): a presa no baú do dragão, e só nele; as escamas de vez em quando, a conta certa pra uma armadura; e o que ele deixa dá pra chamar ele de novo.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const QUAL := "gelada"

var t := Dungeon.new()

func _deu(certo: Array, o_que: Variant = "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _custo(id: String) -> Dictionary:
	return Dados.receitas().filter(func(r: Dictionary) -> bool: return r["saida"] == id)[0]["custo"]

func test_a_presa_so_no_bau_do_dragao() -> bool:
	var raros := 0
	var baus := 0
	for s in 60:
		var d := Masmorra.new()
		d.planta = Planta.gerar(QUAL, s * 7 + 1)
		var do_chefe: Dictionary = Saque.do_bau(d, Planta.CHEFE, s * 7 + 1)
		var certo := [do_chefe["tem"].get("presa_em_brasa", 0) == 1, do_chefe["raridade"] == "unico", do_chefe["tem"].size() >= 4]
		for k in d.planta.salas.size():
			if d.planta.salas[k].bau >= 0:
				var bau := Saque.do_bau(d, k, s * 7 + 1)
				baus += 1
				raros += int(bau["raridade"] == "raro")
				certo.append_array([not bau["tem"].has("presa_em_brasa"), bau["tem"].size() >= 2])
		d.free()
		if certo.has(false):
			return _deu(certo, s)
	return _deu([baus == 120, raros > 40, raros < 100], [baus, raros])

func test_uma_escama_rara_da_as_tres_pecas() -> bool:
	var altar: Dictionary = Dados.masmorra(QUAL)["altar"]
	var leva: int = Armadura.as_tres("escama").reduce(func(n: int, id: StringName) -> int: return n + int(_custo(String(id))["escama_dragao"]), 0)
	return _deu([altar["raro"]["escama_dragao"] == leva, altar["chance"] <= 0.25, altar["sobe"] > 0.0])

# Cada vitória paga a próxima chamada, e sem vencer não se tem com que chamar.
func test_o_que_ele_deixa_chama_ele_de_novo() -> bool:
	var d := Dados.masmorra(QUAL)
	var custo := _custo(d["altar"]["invocador"])
	return _deu([d["chefe"]["solta"]["gelo_antigo"] >= custo["gelo_antigo"], Dados.icone(&"trompa_do_dragao") != null, not Dados.saque(QUAL).values().any(func(l: Array) -> bool: return l.any(func(x: Array) -> bool: return x[0] in ["gelo_antigo", "escama_dragao", "trompa_do_dragao"]))])

# Vencido, o altar pede a trompa, espera os dias, e com ela o dragão volta e a trompa se gasta.
func test_o_altar_aceita_a_trompa() -> bool:
	var d := t.montar(5, 1, {}, QUAL)
	d.estado.abertas[d.planta.portas_de(Planta.CHEFE)[0]] = true
	t.ir(t.dentro(Planta.CHEFE))
	var certo := [d.vivas.salas[Planta.CHEFE].bichos.size() == 1]
	d.vivas.salas[Planta.CHEFE].bichos[0].ponto.aberto = true
	t.matar(Planta.CHEFE)
	certo.append(d.estado.vitorias == 1 and not d.estado.selada())
	t.j.inventario.adicionar(&"trompa_do_dragao", 1)
	certo.append(d.vivas.chamar(t.j) != "")  # cedo demais
	Jogo.tempo = d.estado.pronto_em + 1.0
	certo.append(d.vivas.chamar(t.j) == "" and t.j.inventario.contar(&"trompa_do_dragao") == 0)
	for k in 30:
		t.olhar()
	certo.append(d.vivas.salas[Planta.CHEFE].bichos.size() == 1)
	t.limpar()
	return _deu(certo)
