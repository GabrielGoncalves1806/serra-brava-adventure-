extends RefCounted
# Regra da tarefa B13: fechar o jogo não pode comer a plantação. Enquanto não existe plantar(), não cobra.

func test_plantacao_sobrevive_ao_save() -> bool:
	var sonda: Object = Estrutura.new()
	var existe := sonda.has_method("plantar")
	sonda._malha.free()
	sonda.free()
	if not existe:
		return true
	var p := Vector3i(60, 1, 60)
	var mundo := Mundo.new()
	mundo.definir_bloco(p + Vector3i.DOWN, Mundo.Bloco.TERRA)
	Jogo.jogador = null
	Jogo.tempo = 100.0
	var c: Variant = Construcao.new()
	c.montar(mundo)
	c.colocar(&"canteiro", p, 0)
	c.em(p).plantar("cenoura", 100.0)
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	c.carregar(salvo)
	Jogo.tempo = 121.0
	var certo: bool = c.em(p).cultura == "cenoura" and is_equal_approx(c.em(p).crescimento(), 0.5)
	Jogo.tempo = 142.0
	certo = certo and c.em(p).crescimento() == 1.0
	c.carregar({"lista": [["canteiro", 60, 1, 60, 0]]})  # save de antes do plantio
	certo = certo and c.em(p).cultura == ""
	Jogo.tempo = 0.0
	c.free()
	mundo.free()
	return certo

# Um adubo adianta metade da espera, uma vez só pra cada um; em canteiro vazio ou no ponto ele não se gasta à toa (tarefa L122).
func test_adubo_adianta_metade() -> bool:
	var p := Vector3i(60, 1, 60)
	var mundo := Mundo.new()
	mundo.definir_bloco(p + Vector3i.DOWN, Mundo.Bloco.TERRA)
	Jogo.tempo = 100.0
	var c := Construcao.new()
	c.montar(mundo)
	c.colocar(&"canteiro", p, 0)
	var e: Estrutura = c.em(p)
	var certo := [e.adubar() != ""]
	e.plantar("milho", 100.0)
	certo.append_array([e.crescimento() == 0.0, e.adubar() == "", is_equal_approx(e.crescimento(), 0.5), e.adubar() == "", e.crescimento() == 1.0, e.adubar() != ""])
	Jogo.tempo = 0.0
	c.free()
	mundo.free()
	return not certo.has(false)
