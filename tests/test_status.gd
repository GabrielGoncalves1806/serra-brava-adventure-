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
	s.fome = 80.0  # bem alimentado se recupera
	s.vida = 50.0
	s.passar(10.0)
	certo = certo and is_equal_approx(s.vida, 56.0)
	s.free()
	return certo

func test_comer_segue_a_tabela_e_nao_passa_de_100() -> bool:
	var s := _novo()
	if s == null:
		return true
	var certo := true
	for caso: Array in [["assada", 45, 20], ["milho", 30, 7], ["batata", 24, 5], ["cenoura", 18, 4], ["fruta", 12, 3], ["carne", 15, -8]]:
		s.fome = 50.0
		s.vida = 50.0
		if s.comer(StringName(caso[0])) != "" or s.fome != 50.0 + caso[1] or s.vida != 50.0 + caso[2]:
			print(caso, " deu fome ", s.fome, " e vida ", s.vida)
			certo = false
	s.fome = 90.0
	s.vida = 90.0
	s.comer(&"assada")
	certo = certo and s.fome == 100.0 and s.vida == 100.0
	certo = certo and s.comer(&"fruta") != ""  # cheio
	s.fome = 50.0
	certo = certo and s.comer(&"pedra") != "" and s.fome == 50.0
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
