extends RefCounted
# A geleira do começo ao fim (tarefa L136), com o mesmo robô das outras dungeons: só anda por onde dá, só mexe no que está do lado.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const Robo := preload("res://tests/robo_de_dungeon.gd")
const QUAL := "gelada"

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _nomes() -> Array:
	return Dados.planta(QUAL)["salas"].map(func(s: Dictionary) -> String: return s["nome"])

# O robô joga a geleira inteira, da rua ao ninho, virada pra todo lado e espelhada: derrete, congela, gira espelho, briga trancado, pega as três chaves.
func test_o_robo_joga_a_geleira_inteira() -> bool:
	for k in 8:
		var d := t.montar(k * 11 + 3, k % 4, {}, QUAL)
		t.fechar_a_rua()
		var parou: String = Robo.new(t).jogar(k)
		var certo := [parou == "", d.estado.tem_mestra(), d.estado.chaves() == 0]
		for nome: String in ["salão", "costelas", "lago", "espelhos"]:
			certo.append(d.estado.feitas.has(_nomes().find(nome)))
		t.limpar()
		if not _deu(certo, "ilha %d, giro %d: %s" % [k * 11 + 3, k % 4, parou]):
			return false
	return true

# Salvou no meio e abriu: tudo no lugar, e dá pra terminar.
func test_salva_no_meio_e_termina() -> bool:
	for ate: int in [2, 5, 8]:
		var d := t.montar(3, 2, {}, QUAL)
		t.fechar_a_rua()
		Robo.new(t).jogar(1, ate)
		var estado := JSON.stringify(d.estado.salvar())
		var salvo := t.salvo()
		var aqui := t.j.corpo.position
		t.limpar()
		d = t.montar(3, 2, salvo, QUAL)
		t.fechar_a_rua()
		var certo := [JSON.stringify(d.estado.salvar()) == estado]
		t.j._pular_pra(aqui)
		t.olhar()
		certo.append(Robo.new(t).jogar(2) == "")
		t.limpar()
		if not _deu(certo, "largou depois de %d" % ate):
			return false
	return true
