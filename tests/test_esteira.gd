extends RefCounted
# Baú e esteira (tarefa A7): o item anda, vira na curva, espera quando não cabe, e nunca some nem dobra.

const Y := Mundo.NIVEL_AGUA + 1
const PRA_Z := 0   # giros: pra onde a esteira leva
const PRA_X := 1
const PRA_MENOS_Z := 2

var c: Construcao
var f: Fabrica

func _montar() -> void:
	var m := Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			var molhado := absi(z - 75) <= 1
			m.blocos[Mundo.indice(Vector3i(x, Y - 2, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.AGUA if molhado else Mundo.Bloco.TERRA
			if molhado:
				m.rio[Vector2i(x, z)] = Vector2i.RIGHT
	Jogo.mundo = m
	Jogo.jogador = null
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	c = Construcao.new()
	c.montar(m)
	Jogo.construcao = c
	f = Fabrica.new()
	f.montar(c)
	Jogo.fabrica = f

func _limpar() -> void:
	f.free()
	c.free()
	Jogo.fabrica = null
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()

func _por(id: StringName, x: int, z: int, giro := 0, y := Y) -> Estrutura:
	c.colocar(id, Vector3i(x, y, z), giro)
	return c.em(Vector3i(x, y, z))

func _dentro(e: Estrutura) -> Dictionary:
	return f.peca(e).conteudo()

func _andar(segundos: float) -> void:
	for i in int(segundos * 20):
		f.passo(0.05)

func _roda() -> Estrutura:
	c.colocar(&"roda_agua", Vector3i(60, Y - 1, 75), 0)
	return c.em(Vector3i(60, Y, 75))

# Tudo que existe do item: em máquina, baú, esteira e chão.
func _total(id: StringName) -> int:
	var n := 0
	for e: Estrutura in c.todas():
		if f.peca(e) != null:
			n += _dentro(e).get(id, 0)
	for d in Jogo.drops.lista():
		n += d.n if d.id == id else 0
	return n

# serraria (60..61, 66..67) → 2 pra +x, curva, 2 pra -z → baú
func _linha() -> Array[Estrutura]:
	var serra := _por(&"serraria", 60, 66)
	_por(&"esteira", 62, 66, PRA_X)
	_por(&"esteira", 63, 66, PRA_X)
	for z in [66, 65, 64]:
		_por(&"esteira", 64, z, PRA_MENOS_Z)
	var bau := _por(&"bau", 64, 63)
	f.ligar(_roda(), serra)
	return [serra, bau]

func test_da_serraria_ao_bau_com_curva() -> bool:
	_montar()
	var linha := _linha()
	f.peca(linha[0]).inserir(&"madeira", 9)
	var certo := true
	for i in 400:
		f.passo(0.05)
		var feitas := _total(&"tabua")
		if feitas != (9 - _total(&"madeira")) / 3 * 5:
			print("passo ", i, ": tábuas=", feitas, " madeira=", _total(&"madeira"))
			certo = false
			break
	certo = certo and _dentro(linha[1]) == {&"tabua": 15} and _dentro(linha[0]).is_empty()
	if not certo:
		print("no fim: ", _dentro(linha[1]), " serraria: ", _dentro(linha[0]))
	_limpar()
	return certo

func test_sem_lugar_segura_o_item() -> bool:
	_montar()
	var serra := _por(&"serraria", 60, 66)
	var a := _por(&"esteira", 62, 66, PRA_X)
	var b := _por(&"esteira", 63, 66, PRA_X)  # não dá em nada
	f.ligar(_roda(), serra)
	f.peca(serra).inserir(&"madeira", 3)
	_andar(15.0)
	var certo := _dentro(a) == {&"tabua": 1} and _dentro(b) == {&"tabua": 1} and _dentro(serra) == {&"tabua": 3}
	# de frente uma pra outra não trocam
	var contra := _por(&"esteira", 64, 66, 3)
	_andar(5.0)
	certo = certo and _dentro(contra).is_empty() and _total(&"tabua") == 5
	# abriu caminho, volta a andar
	c.quebrar(contra.celula)
	var bau := _por(&"bau", 64, 66)
	_andar(10.0)
	certo = certo and _dentro(bau) == {&"tabua": 5}
	_limpar()
	return certo

# Baú de madeira → serraria, sem ninguém encostar.
func test_do_bau_pra_maquina() -> bool:
	_montar()
	var bau := _por(&"bau", 57, 66)
	_por(&"esteira", 58, 66, PRA_X)
	_por(&"esteira", 59, 66, PRA_X)
	var serra := _por(&"serraria", 60, 66)
	f.ligar(_roda(), serra)
	f.peca(bau).inserir(&"madeira", 6)
	_andar(20.0)
	var certo := _dentro(serra) == {&"tabua": 10} and _dentro(bau).is_empty()
	_limpar()
	return certo

func test_energia_passa_pela_esteira() -> bool:
	_montar()
	var bau := _por(&"bau", 60, 60)
	var a := _por(&"esteira", 61, 60, PRA_X)
	var b := _por(&"esteira", 62, 60, PRA_X)
	var longe := _por(&"esteira", 64, 60, PRA_X)
	f.peca(bau).inserir(&"pedra", 2)
	_andar(3.0)
	var certo := _dentro(bau) == {&"pedra": 2} and not f.energia.energizado(a)  # parada
	var roda := _roda()
	var poste := _por(&"poste", 60, 67)
	f.ligar(roda, poste)
	f.ligar(poste, b)  # o fio na segunda move as duas; a solta, não
	_andar(5.0)
	certo = certo and f.energia.energizado(a) and f.energia.energizado(b) and not f.energia.energizado(longe) and _dentro(bau).is_empty()
	# encostou máquina na esteira ligada, ligou a máquina
	var serra := _por(&"serraria", 62, 61)
	_andar(0.2)
	certo = certo and f.energia.energizado(serra)
	f.soltar(poste, b)
	_andar(0.2)
	certo = certo and not f.energia.energizado(a) and not f.energia.energizado(serra)
	_limpar()
	return certo

# Item largado em cima anda; de pilha, sobe um por vez.
func test_item_solto_anda_nela() -> bool:
	_montar()
	var serra := _por(&"serraria", 58, 61)
	var a := _por(&"esteira", 60, 60, PRA_X)
	_por(&"esteira", 59, 60, PRA_X)
	_por(&"esteira", 61, 60, PRA_X)
	var bau := _por(&"bau", 62, 60)
	f.ligar(_roda(), _por(&"poste", 60, 68))
	f.ligar(c.em(Vector3i(60, Y, 68)), serra)
	Jogo.drops.soltar(&"cobre", 4, a.position + Vector3(0, 0.1, 0), 2.0)
	_andar(0.5)
	var certo := Jogo.drops.lista()[0].n == 3
	_andar(8.0)
	await Engine.get_main_loop().process_frame
	certo = certo and _dentro(bau) == {&"cobre": 4} and Jogo.drops.lista().is_empty()
	_limpar()
	return certo

# Do degrau de cima, o item cai na esteira de baixo. Pra cima ela não leva.
func test_desce_degrau_e_nao_sobe() -> bool:
	_montar()
	for x in range(55, 61):
		Jogo.mundo.blocos[Mundo.indice(Vector3i(x, Y, 60))] = Mundo.Bloco.TERRA
	var alto := _por(&"bau", 59, 60, 0, Y + 1)
	var cima := _por(&"esteira", 60, 60, PRA_X, Y + 1)
	var baixo := _por(&"esteira", 61, 60, PRA_X)
	var bau := _por(&"bau", 62, 60)
	var roda := _roda()
	f.ligar(roda, _por(&"poste", 60, 68))
	f.ligar(c.em(Vector3i(60, Y, 68)), cima)
	f.ligar(c.em(Vector3i(60, Y, 68)), baixo)
	f.peca(alto).inserir(&"pedra", 2)
	_andar(8.0)
	var certo := _dentro(bau) == {&"pedra": 2}
	_limpar()
	return certo

func test_bau_guarda_e_devolve() -> bool:
	var b := Bau.new()
	var certo := b.inserir(&"pedra", 200) == 0 and b.inserir(&"machado1", 2) == 0 and b.conteudo() == {&"pedra": 200, &"machado1": 2}
	certo = certo and b.tirar(&"pedra", 50) == 50 and b.tirar(&"machado1", 9) == 2 and b.tirar(&"cobre", 1) == 0
	certo = certo and b.inserir(&"terra", 99 * 30) == 99 * 30 - 99 * (Inventario.TAMANHO - 2) and not b.aceita(&"cobre") and b.aceita(&"pedra")
	var d := Bau.new()
	d.carregar(JSON.parse_string(JSON.stringify(b.salvar())))
	return certo and d.conteudo() == b.conteudo()

func test_salva_no_meio_do_caminho() -> bool:
	_montar()
	var linha := _linha()
	f.peca(linha[0]).inserir(&"madeira", 9)
	_andar(4.5)
	var obras: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	var dentro: Dictionary = JSON.parse_string(JSON.stringify(f.salvar()))
	var tinha := _total(&"tabua")
	c.carregar(obras)
	f.carregar(dentro)
	var certo := _total(&"tabua") == tinha and tinha == 5 and Jogo.drops.lista().is_empty()
	_andar(20.0)
	certo = certo and _dentro(c.em(Vector3i(64, Y, 63))) == {&"tabua": 15}
	c.quebrar(Vector3i(64, Y, 63))
	certo = certo and _total(&"tabua") == 15  # agora no chão
	_limpar()
	return certo

# A curva aparece sozinha, pro lado certo, e volta a ser reta.
func test_a_curva_se_desenha() -> bool:
	_montar()
	var reta := Modelos.malha("esteira")
	var alvo := _por(&"esteira", 60, 60, PRA_Z)
	var certo := alvo._malha.mesh == reta
	var lado := _por(&"esteira", 59, 60, PRA_X)
	certo = certo and alvo._malha.mesh == Modelos.obra(&"esteira_da_esquerda") and lado._malha.mesh == reta
	_por(&"esteira", 60, 59, PRA_Z)  # agora também vem uma de trás: cruzamento é reto
	certo = certo and alvo._malha.mesh == reta
	c.quebrar(Vector3i(60, Y, 59))
	c.quebrar(lado.celula)
	_por(&"esteira", 61, 60, 3)
	certo = certo and alvo._malha.mesh == Modelos.obra(&"esteira_da_direita")
	_limpar()
	return certo
