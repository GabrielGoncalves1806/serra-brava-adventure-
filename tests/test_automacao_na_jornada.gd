extends RefCounted
# Os objetivos 8 a 10 contam o que as máquinas fazem de verdade (tarefa A10).

const Y := Mundo.NIVEL_AGUA + 1

var c: Construcao
var f: Fabrica
var pr: Progressao

func _montar() -> void:
	var m := Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			var molhado := absi(z - 75) <= 1
			m.blocos[Mundo.indice(Vector3i(x, Y - 2, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.AGUA if molhado else Mundo.Bloco.TERRA
			if molhado:
				m.rio[Vector2i(x, z)] = Vector2i.RIGHT
	Jogo.concluidos = []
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
	pr = Progressao.new()
	Engine.get_main_loop().root.add_child(pr)

func _limpar() -> void:
	pr.free()
	f.free()
	c.free()
	Jogo.concluidos = []
	Jogo.fabrica = null
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()

func _por(id: StringName, x: int, z: int, giro := 0) -> Estrutura:
	c.colocar(id, Vector3i(x, Y, z), giro)
	return c.em(Vector3i(x, Y, z))

func _andar(segundos: float) -> void:
	for i in int(segundos * 20):
		f.passo(0.05)

func test_nada_mais_e_em_breve() -> bool:
	return Dados.objetivos().all(func(o: Dictionary) -> bool: return not o.get("em_breve", false))

func test_da_roda_a_fornalha() -> bool:
	_montar()
	c.colocar(&"roda_agua", Vector3i(60, Y - 1, 75), 0)
	var roda := c.em(Vector3i(60, Y, 75))
	var serra := _por(&"serraria", 60, 66)
	f.peca(serra).inserir(&"madeira", 3)
	_andar(5.0)
	var certo := pr.passo_feito("obj_08", 0) and pr.passo_feito("obj_08", 1) and not pr.passo_feito("obj_08", 2)  # sem fio não serra
	f.ligar(roda, serra)
	_andar(5.0)
	certo = certo and Jogo.concluidos.has("obj_08") and not pr.feito("serrou_sozinha") and not pr.feito("transportou")
	# madeira que chega pela esteira
	var bau := _por(&"bau", 57, 66)
	_por(&"esteira", 58, 66, 1)
	_por(&"esteira", 59, 66, 1)
	f.peca(bau).inserir(&"madeira", 3)
	_andar(2.5)
	certo = certo and pr.feito("transportou") and not pr.feito("serrou_sozinha")
	_andar(6.0)
	certo = certo and pr.feito("serrou_sozinha") and not Jogo.concluidos.has("obj_09")
	pr.marcar("fabricou:correia")
	certo = certo and Jogo.concluidos.has("obj_09")
	# a de lenha conta o lingote, mas não a fornalha elétrica
	var forno := _por(&"fornalha", 64, 70)
	f.peca(forno).inserir(&"cobre", 2)
	f.peca(forno).inserir(&"madeira", 1)
	certo = certo and not pr.feito("fabricou:lingote_cobre")
	_andar(5.0)
	certo = certo and pr.feito("fabricou:lingote_cobre") and not pr.feito("fundiu_sozinha")
	var eletrica := _por(&"fornalha_eletrica", 64, 66)
	f.ligar(serra, eletrica)
	f.peca(eletrica).inserir(&"cobre", 2)
	_andar(1.0)
	certo = certo and not pr.feito("fundiu_sozinha")
	_andar(2.0)
	certo = certo and pr.feito("fundiu_sozinha")
	_limpar()
	return certo

# O fio e o poste precisam estar liberados quando a roda e a serraria estão.
func test_fio_e_poste_liberam_com_a_roda() -> bool:
	var pede := {}
	for r: Dictionary in Dados.receitas():
		pede[r["id"]] = r["requer_objetivo"]
	return pede["fio_cobre"] == pede["roda_agua"] and pede["poste"] == pede["roda_agua"]
