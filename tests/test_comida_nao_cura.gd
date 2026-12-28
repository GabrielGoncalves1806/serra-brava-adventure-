extends RefCounted
# Tarefa P4: comida não cura. A vida só volta sozinha de barriga cheia (80 ou mais), e a tela mostra onde fica esse ponto.

const MEIO := Vector3(128.5, 60, 128.5)

func _diz(certo: Array) -> bool:
	var falhou := range(certo.size()).filter(func(i: int) -> bool: return not certo[i])
	if not falhou.is_empty():
		print("   falhou: ", falhou, " de ", certo)
	return falhou.is_empty()

func _em(fome: float, segundos := 10.0) -> float:
	var s := Status.new()
	s.fome = fome
	s.vida = 40.0
	s.passar(segundos)
	var ganhou := s.vida - 40.0
	s.free()
	return ganhou

func test_a_vida_so_volta_de_barriga_cheia() -> bool:
	# a fome cai antes da conta: 82,2 menos 10 s de queda dá 80
	var queda: float = Dados.const_("fome_por_s") * 10.0
	return _diz([Status.FOME_CHEIA == 80.0, is_equal_approx(_em(100.0), 6.0), is_equal_approx(_em(80.0 + queda + 0.01), 6.0),
		_em(79.0) == 0.0, _em(60.0) == 0.0, _em(51.0) == 0.0])

func test_dormir_segue_curando_e_o_prato_segue_sarando() -> bool:
	var s := Status.new()
	s.fome = 40.0
	s.vida = 30.0
	s.dormir(100.0)
	var certo := [is_equal_approx(s.vida, 30.0 + 100.0 * Status.SARA_DORMINDO)]
	s.fome = 30.0
	s.vida = 40.0
	s.comer(&"espeto_cogumelo")
	s.fome = 30.0
	s.passar(10.0)
	certo.append(is_equal_approx(s.vida, 40.0 + 10.0 * Pratos.PRATOS["espeto_cogumelo"]["quanto"]))
	s.free()
	return _diz(certo)

func test_nenhuma_comida_tem_vida_na_tabela() -> bool:
	var curam := Status.COMIDA.keys().filter(func(id: String) -> bool: return Status.COMIDA[id].get("vida", 0) > 0)
	curam.sort()
	return _diz([curam == ["curativo", "remedio"]])

func test_a_ficha_diz_o_que_a_comida_faz() -> bool:
	return _diz([Ficha.serve(&"assada").contains("fome"), Ficha.serve(&"carne").contains("faz mal"), Ficha.serve(&"peixe").contains("faz mal"),
		Ficha.serve(&"remedio").contains("Cura 60"), Ficha.serve(&"curativo").contains("Cura 30"), not Ficha.serve(&"assada").contains("Cura")])

func test_a_barra_de_fome_marca_o_ponto_na_tela_e_na_mochila() -> bool:
	Jogo.semente = 12345
	Salvar.caminho = "user://save_comida.json"
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Salvar.automatico = false
	var barra: Barra = p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Barra)[0]
	var mochila: Mochila = p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Mochila)[0]
	var marcas := [barra._barra_fome.marca, mochila._medidores[1].marca, barra._barra_vida.marca]
	p.free()
	Jogo.pausar(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save_comida.json"))
	return _diz([is_equal_approx(marcas[0], 0.8), is_equal_approx(marcas[1], 0.8), marcas[2] < 0.0])
