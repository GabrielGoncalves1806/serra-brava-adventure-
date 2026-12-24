extends RefCounted
# O gerador (tarefa A9): madeira vira energia, em qualquer lugar da ilha. Acabou a madeira, acabou a energia.

const Y := Mundo.NIVEL_AGUA + 1
const QUEIMA := Maquina.QUEIMA_S

var c: Construcao
var f: Fabrica

func _montar() -> void:
	var m := Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.TERRA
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

func _por(id: StringName, x: int, z: int, giro := 0) -> Estrutura:
	c.colocar(id, Vector3i(x, Y, z), giro)
	return c.em(Vector3i(x, Y, z))

func _andar(segundos: float) -> void:
	for i in int(segundos * 20):
		f.passo(0.05)

func test_liga_com_madeira_e_apaga_sem() -> bool:
	_montar()
	var g := _por(&"gerador", 60, 60)
	var serra := _por(&"serraria", 66, 60)
	f.ligar(g, serra)
	f.peca(serra).inserir(&"madeira", 30)
	_andar(1.0)
	var certo := not f.energia.energizado(serra) and f.motivo(g) == "Falta madeira"
	certo = certo and f.peca(g).inserir(&"madeira", 2) == 0 and f.peca(g).inserir(&"pedra", 1) == 1
	_andar(QUEIMA * 2 - 0.5)
	certo = certo and f.energia.energizado(serra) and f.trabalhando(g) and f.motivo(g) == ""
	_andar(1.0)
	var feitas: int = f.peca(serra).saida[&"tabua"]
	certo = certo and not f.energia.energizado(serra) and f.peca(g).conteudo().is_empty() and not f.trabalhando(g)
	_andar(10.0)
	certo = certo and f.peca(serra).saida[&"tabua"] == feitas
	_limpar()
	return certo

# Com o primeiro toco na mão, a esteira encostada nele traz o resto sozinha.
func test_se_alimenta_pela_esteira() -> bool:
	_montar()
	var g := _por(&"gerador", 60, 60)
	var bau := _por(&"bau", 57, 60)
	_por(&"esteira", 58, 60, 1)
	_por(&"esteira", 59, 60, 1)
	f.peca(bau).inserir(&"madeira", 3)
	_andar(5.0)
	var certo: bool = f.peca(bau).conteudo() == {&"madeira": 3}  # apagado, a esteira não anda
	f.peca(g).inserir(&"madeira", 1)
	_andar(5.0)
	certo = certo and f.peca(bau).conteudo().is_empty() and f.peca(g).conteudo() == {&"madeira": 4}
	_andar(QUEIMA * 4 - 6.0)
	certo = certo and f.trabalhando(g)
	_andar(2.0)
	certo = certo and not f.trabalhando(g)
	_limpar()
	return certo

func test_salva_queimando() -> bool:
	_montar()
	var g := _por(&"gerador", 60, 60)
	f.peca(g).inserir(&"madeira", 2)
	_andar(QUEIMA * 1.5)
	var obras: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	var dentro: Dictionary = JSON.parse_string(JSON.stringify(f.salvar()))
	c.carregar(obras)
	f.carregar(dentro)
	g = c.em(Vector3i(60, Y, 60))
	_andar(QUEIMA * 0.5 - 1.0)
	var certo := f.trabalhando(g)
	_andar(2.0)
	certo = certo and not f.trabalhando(g) and f.peca(g).conteudo().is_empty()
	_limpar()
	return certo
