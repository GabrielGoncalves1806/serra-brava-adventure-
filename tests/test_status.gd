extends RefCounted
# Regra da tarefa B5. Enquanto status.gd não existe, não cobra nada.

const ARQUIVO := "res://scripts/sistemas/status.gd"

func _novo() -> Object:
	return load(ARQUIVO).new() if ResourceLoader.exists(ARQUIVO) else null

func test_fome_cai_e_so_machuca_no_zero() -> bool:
	var s := _novo()
	if s == null:
		return true
	s.passar(100.0)
	var certo: bool = is_equal_approx(s.fome, 78.0) and s.vida == 100.0
	s.fome = 0.0
	s.passar(10.0)
	certo = certo and s.fome == 0.0 and is_equal_approx(s.vida, 85.0)
	s.passar(1000.0)
	certo = certo and s.vida == 0.0
	s.fome = 90.0  # de barriga cheia (80 ou mais) se recupera
	s.vida = 50.0
	s.passar(10.0)
	certo = certo and is_equal_approx(s.vida, 56.0)
	s.free()
	return certo

func test_comer_enche_a_fome_e_nao_cura() -> bool:
	var s := _novo()
	if s == null:
		return true
	var certo := true
	# comida e prato só enchem; o cru faz mal; remédio e curativo curam na hora
	for caso: Array in [["assada", 45, 0], ["milho", 30, 0], ["batata", 24, 0], ["cenoura", 18, 0], ["fruta", 12, 0], ["cogumelo", 14, 0], ["figo_cacto", 14, 0],
			["peixe_assado", 30, 0], ["ensopado", 75, 0], ["espeto_cogumelo", 50, 0], ["carne", 15, -8], ["peixe", 10, -2], ["remedio", 0, 60], ["curativo", 0, 30]]:
		s.fome = 20.0
		s.vida = 30.0
		s.prato = &""
		s.espera = 0.0  # a espera entre poções é de test_espera_da_pocao
		if s.comer(StringName(caso[0])) != "" or s.fome != minf(100.0, 20.0 + caso[1]) or s.vida != 30.0 + caso[2]:
			print(caso, " deu fome ", s.fome, " e vida ", s.vida)
			certo = false
	s.free()
	return certo

func test_so_se_come_o_que_faz_alguma_coisa() -> bool:
	var s := _novo()
	if s == null:
		return true
	s.fome = 100.0
	s.vida = 20.0
	# de barriga cheia, carne assada não cura: recusa, e não gasta
	var certo: bool = s.comer(&"assada") == "Tá de bucho cheio. A vida volta sozinha" and s.vida == 20.0
	certo = certo and s.comer(&"carne") != "" and s.vida == 20.0
	certo = certo and s.comer(&"curativo") == "" and s.vida == 50.0
	s.vida = 100.0
	s.fome = 30.0
	certo = certo and s.comer(&"remedio") == "Tá com a vida inteira"
	certo = certo and s.comer(&"assada") == "" and s.fome == 75.0
	certo = certo and s.comer(&"pedra") == "Isso não é comida" and s.fome == 75.0
	s.free()
	return certo

func test_salva_e_carrega() -> bool:
	var s := _novo()
	if s == null:
		return true
	s.fome = 33.0
	s.vida = 44.0
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(s.salvar()))
	s.carregar({})
	var certo: bool = s.fome == 100.0 and s.vida == 100.0
	s.carregar(salvo)
	certo = certo and s.fome == 33.0 and s.vida == 44.0
	s.free()
	return certo
