extends RefCounted
# Quem tenta burlar a mina (tarefa W23): picareta de ferro em tudo, bloco e tocha em todo canto, passar pela grade, bater no rei fechado, abrir o save pra trocar o baú.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const TENTATIVAS := 500

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _golpear(c: Vector3i, vezes := 14) -> void:
	for golpe in vezes:
		var movel: Variant = t.mundo.ocupados.get(c)  # direto na regra: o pedido também recusa quem bate de longe, e aqui isso esconderia a falha
		if movel != null:
			(movel as ObjetoMundo).golpear(&"picareta4", t.j)
		else:
			t.j.acoes._aplicar_pedido({"tipo": &"quebrar", "celula": c, "face": Vector3i.UP, "item": &"picareta4", "quem": t.j})

# Parede, escora, minério, chão, vagonete, cristal, lanterna: nada sai do lugar, e nada entra.
func test_nada_da_mina_cede() -> bool:
	var d := t.montar(5, 1, {}, "mina")
	t.j.inventario.slots[0] = {"id": &"picareta4", "n": 1}
	t.j.selecionar(0)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 9
	var tinha := t.mundo.blocos.duplicate()
	var moveis := d.vivas.moveis.size()
	var escoras := 0
	for k in TENTATIVAS:
		var m := d.miolo(sorte.randi() % d.planta.salas.size()).grow(1.0)
		var c := Vector3i((m.position + Vector3(sorte.randf(), sorte.randf(), sorte.randf()) * m.size).floor())
		escoras += 1 if Formas.de_obra(t.mundo.bloco(c)) else 0
		if t.mundo.bloco(c) == Mundo.Bloco.AR:
			for id: int in [Mundo.Bloco.PEDRA, Mundo.Bloco.TABUA]:
				if t.j.acoes.cabe(c, id, t.j) == "":
					push_error("coube bloco em %s" % c)
					t.limpar()
					return false
		else:
			_golpear(c)
	for mv: MovelDeMasmorra in d.vivas.moveis.duplicate():
		if mv.texto_acao() == "":
			_golpear(mv.celula, 6)
	var certo := [t.mundo.blocos == tinha, d.vivas.moveis.size() == moveis, escoras > 0, Jogo.drops.get_child_count() == 0, d.estado.feitas.is_empty()]
	t.limpar()
	return _deu(certo)

# Vencido o rei, a escora, o minério e a parede são de quem venceu. A sala dele, nunca.
func test_depois_do_rei_a_mina_e_sua() -> bool:
	var d := t.montar(5, 0, {}, "mina")
	t.j.inventario.slots[0] = {"id": &"picareta4", "n": 1}
	t.j.selecionar(0)
	d.estado.vitorias = 1
	var minerio := func(sala: int) -> Variant:
		var m := d.miolo(sala).grow(1.0)
		for x in range(int(m.position.x), int(m.end.x)):
			for y in range(int(m.position.y) + 1, int(m.position.y) + 4):
				for z in range(int(m.position.z), int(m.end.z)):
					if t.mundo.bloco(Vector3i(x, y, z)) in [Mundo.Bloco.CARVAO, Mundo.Bloco.COBRE, Mundo.Bloco.FERRO, Mundo.Bloco.ESTANHO]:
						return Vector3i(x, y, z)
		return null
	var do_salao: Variant = minerio.call(Planta.CENTRO)
	var da_arena: Variant = minerio.call(Planta.CHEFE)
	var certo := [do_salao != null, da_arena != null]
	_golpear(do_salao, 20)
	_golpear(da_arena, 20)
	certo.append_array([t.mundo.bloco(do_salao) == Mundo.Bloco.AR, t.mundo.bloco(da_arena) != Mundo.Bloco.AR, Jogo.drops.get_child_count() > 0])
	t.limpar()
	return _deu(certo)

# O que tem no baú já estava decidido: salvar, abrir e tentar de novo dá o mesmo, em qualquer ordem.
func test_abrir_o_save_nao_troca_o_bau() -> bool:
	var d := t.montar(5, 0, {}, "mina")
	var antes := range(d.planta.salas.size()).filter(func(k: int) -> bool: return d.planta.salas[k].bau >= 0 or k == Planta.CHEFE).map(func(k: int) -> String: return str(d.vivas.do_bau(k)))
	var salvo := t.salvo()
	t.limpar()
	seed(12)
	d = t.montar(5, 0, salvo)
	var depois := range(d.planta.salas.size()).filter(func(k: int) -> bool: return d.planta.salas[k].bau >= 0 or k == Planta.CHEFE).map(func(k: int) -> String: return str(d.vivas.do_bau(k)))
	t.limpar()
	return _deu([antes == depois, antes.size() >= 1])
