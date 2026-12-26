extends RefCounted
# Desmaiar na dungeon, e salvar e abrir em qualquer ponto dela (tarefa W15).

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const Vivo := preload("res://tests/robo_de_dungeon.gd")

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _com_caidos() -> void:
	Jogo.caidos = Caidos.new()
	Jogo.caidos.montar(t.mundo)

func _sem_caidos() -> void:
	Jogo.caidos.free()
	Jogo.caidos = null

# Acorda na sala da entrada; o que abriu continua aberto, a sala volta a ter inimigo, e dá pra ir a pé até o corpo.
func test_acorda_na_entrada_e_o_corpo_se_alcanca() -> bool:
	for semente: int in [3, 40]:
		var d := t.montar(semente, semente % 4)
		_com_caidos()
		Vivo.new(t).jogar(1, 9)
		var luta: int = range(d.planta.salas.size()).filter(func(s: int) -> bool: return d.planta.salas[s].tipo == "luta" and not d.estado.feitas.has(s)).front() if range(d.planta.salas.size()).any(func(s: int) -> bool: return d.planta.salas[s].tipo == "luta" and not d.estado.feitas.has(s)) else -1
		if luta >= 0:
			for k in d.planta.portas_de(luta):  # dá pra chegar nela
				d.estado.abertas[k] = true
		else:
			luta = range(d.planta.salas.size()).filter(func(s: int) -> bool: return d.planta.salas[s].tipo == "luta")[0]
			d.estado.feitas.erase(luta)
		t.ir(t.dentro(luta))
		t.olhar()
		t.j.inventario.adicionar(&"madeira", 20)
		var antes: Dictionary = d.estado.abertas.duplicate()
		var certo := [d.vivas.salas[luta].presa]
		t.j.renascer()
		t.olhar()
		certo.append_array([d.sala_em(t.j.corpo.position + Vector3.UP * 0.5) == Planta.ENTRADA, not t.mundo.barra(Vector3i(t.j.corpo.position.floor())), t.j.status.vida == 100.0])
		certo.append_array([d.estado.abertas == antes, not d.vivas.salas[luta].presa, not d.estado.feitas.has(luta)])
		certo.append_array([Jogo.caidos.lista.size() == 1, Jogo.caidos.lista[0].tem.any(func(s: Dictionary) -> bool: return s["id"] == &"madeira" and s["n"] == 10)])
		var corpo: Vector3 = Jogo.caidos.lista[0].position
		certo.append(d.sala_em(corpo + Vector3.UP * 0.5) == luta)
		t.ir(t.dentro(luta))
		t.matar(luta)
		var chao: Dictionary = t.chao()
		certo.append(chao.keys().any(func(c: Vector3i) -> bool: return Trilha.meio(c).distance_to(corpo) < 2.0))
		_sem_caidos()
		t.limpar()
		if not _deu(certo, "semente %d" % semente):
			return false
	return true

# Fora dela, desmaiar é como sempre foi.
func test_la_fora_nao_muda() -> bool:
	var d := t.montar(3)
	var certo := [Jogo.masmorras.onde_acordar(t.j).has("onde")]
	t.j._pular_pra(Trilha.meio(d.porta_de_fora() + Vector3i(5, 0, 5)))
	certo.append(Jogo.masmorras.onde_acordar(t.j).is_empty())
	t.limpar()
	return _deu(certo)

# O robô salva, fecha e abre depois de cada coisa que faz: chega no chefe do mesmo jeito, sem ganhar nem perder chave.
func test_salvar_e_abrir_a_cada_passo() -> bool:
	for semente: int in [3, 32, 61]:
		t.montar(semente, semente % 4)
		var fim := ""
		for passo in 60:
			fim = Vivo.new(t).jogar(semente + passo, 1)
			if fim != "largou no meio":
				break
			var chaves: int = t.d.estado.chaves()
			var estado := JSON.stringify(t.d.estado.salvar())
			var salvo: Dictionary = t.salvo()
			var onde: Vector3 = t.j.corpo.position
			t.limpar()
			t.montar(semente, semente % 4, salvo)
			t.j._pular_pra(onde)
			t.olhar()
			if t.d.estado.chaves() != chaves or JSON.stringify(t.d.estado.salvar()) != estado:
				fim = "mudou ao abrir: %s, era %s" % [t.d.estado.salvar(), estado]
				break
		t.limpar()
		if fim != "":
			push_error("semente %d: %s" % [semente, fim])
			return false
	return true
