extends RefCounted
# Dormir pula a noite, e quem desmaia acorda na cama (tarefa L70).

const NOITE := 170.0

var p: Principal
var j: Jogador
var avisos: Array[String] = []

func _ouvir(texto: String) -> void:
	avisos.append(texto)

func _abrir(tempo := NOITE) -> void:
	Jogo.semente = 777
	Jogo.tempo = tempo
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Jogo.tempo = tempo
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	j.status.set_process(false)
	avisos.clear()
	Eventos.aviso.connect(_ouvir)

func _fechar() -> void:
	Eventos.aviso.disconnect(_ouvir)
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _diz(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo, avisos)
	return not certo.has(false)

# Uma laje limpa em c, com a cama no meio.
func _por_cama(c: Vector3i) -> Estrutura:
	for x in range(-3, 4):
		for z in range(-3, 5):
			for y in range(0, 5):
				var q := c + Vector3i(x, y, z)
				if Jogo.mundo.ocupados.has(q):
					var o: ObjetoMundo = Jogo.mundo.ocupados[q]
					o.destruido.emit(o)
					o.arrancar()
				Jogo.mundo.definir_bloco(q, Mundo.Bloco.AR)
			Jogo.mundo.definir_bloco(c + Vector3i(x, -1, z), Mundo.Bloco.PEDRA)
	Jogo.construcao.colocar(&"cama", c, 0)
	return Jogo.construcao.em(c)

func _aqui() -> Vector3i:
	return Vector3i(150, Jogo.mundo.altura(150, 128), 128)

func _usar(cama: Estrutura) -> void:
	j._pular_pra(cama.position + Vector3(1.5, 0, 0))
	cama.interagir(j)

func _passar(segundos: float) -> void:
	for k in int(segundos * 60):
		Jogo.sono._process(1.0 / 60.0)

func test_dorme_e_acorda_de_manha() -> bool:
	_abrir()
	var cama := _por_cama(_aqui())
	j.status.fome = 90.0
	j.status.vida = 50.0
	_usar(cama)
	var certo := [j.dormindo, j.intocavel()]
	j.ferir(50.0)
	certo.append(j.status.vida == 50.0)
	_passar(8.0)
	certo.append_array([not j.dormindo, not j.intocavel(), Relogio.dia() == 2, not Relogio.e_noite(), Relogio.fracao() < 0.05,
		j.status.fome < 80.0, j.status.vida > 60.0, FileAccess.file_exists(Salvar.caminho)])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	_fechar()
	return _diz(certo)

func test_nao_dorme_de_dia_nem_com_bicho_atras() -> bool:
	_abrir(60.0)
	var cama := _por_cama(_aqui())
	_usar(cama)
	var certo := [not j.dormindo, avisos.size() == 1]
	Jogo.tempo = NOITE
	var lobo := Jogo.fauna.criar("lobo", cama.position + Vector3(6, 0, 0))
	lobo.set_physics_process(false)
	lobo.atencao.fase = Atencao.Fase.BRAVO
	_usar(cama)
	certo.append_array([not j.dormindo, avisos.size() == 2])
	lobo.atencao.fase = Atencao.Fase.ENCARA
	_usar(cama)
	certo.append(not j.dormindo)
	lobo.atencao.fase = Atencao.Fase.CALMO  # nem reparou nele
	_usar(cama)
	certo.append(j.dormindo)
	_fechar()
	return _diz(certo)

func test_desmaiou_acorda_na_cama() -> bool:
	_abrir(60.0)
	var cama := _por_cama(_aqui())
	var certo := []
	j._pular_pra(Vector3(100.5, 45, 100.5))
	j.renascer()  # nunca usou cama nenhuma
	certo.append(j.corpo.position.distance_to(Jogo.mundo.comeco()) < 1.0)
	_usar(cama)  # de dia já vale
	j._pular_pra(Vector3(100.5, 45, 100.5))
	j.renascer()
	var onde := j.corpo.position
	certo.append_array([onde.distance_to(cama.position) < 2.6, not j.corpo._colide_em(onde), j.corpo._colide_em(onde + Vector3.DOWN * 0.1), j.status.vida == 100.0])
	_fechar()
	return _diz(certo)

func test_cama_quebrada_ou_tapada_cai_no_comeco() -> bool:
	_abrir(60.0)
	var c := _aqui()
	var cama := _por_cama(c)
	_usar(cama)
	for x in range(-1, 2):
		for z in range(-1, 3):
			for y in range(0, 4):
				if Jogo.mundo.ocupados.get(c + Vector3i(x, y, z)) == null:
					Jogo.mundo.definir_bloco(c + Vector3i(x, y, z), Mundo.Bloco.PEDRA)
	j._pular_pra(Vector3(100.5, 45, 100.5))
	j.renascer()
	var certo := [j.corpo.position.distance_to(Jogo.mundo.comeco()) < 1.0, avisos.back().contains("cama")]
	Jogo.mundo.definir_bloco(c + Vector3i(1, 0, 0), Mundo.Bloco.AR)
	Jogo.mundo.definir_bloco(c + Vector3i(1, 1, 0), Mundo.Bloco.AR)
	j.renascer()  # destaparam: volta a valer
	certo.append(j.corpo.position.distance_to(cama.position) < 2.6)
	Jogo.construcao.quebrar(c)
	j.renascer()
	certo.append_array([j.corpo.position.distance_to(Jogo.mundo.comeco()) < 1.0, avisos.back().contains("cama")])
	_fechar()
	return _diz(certo)

func test_vai_e_volta_no_save() -> bool:
	_abrir(60.0)
	var c := _aqui()
	_usar(_por_cama(c))
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(Jogo.sono.salvar()))
	var certo := [Salvar.fora_de_casa({"sono": guardado}).is_empty(), Salvar.fora_de_casa({"sono": {"cama": [400, 33, 0]}}).size() == 1]
	Jogo.sono.carregar({})  # partida de antes da cama
	j.renascer()
	certo.append(j.corpo.position.distance_to(Jogo.mundo.comeco()) < 1.0)
	Jogo.sono.carregar(guardado)
	j.renascer()
	certo.append(j.corpo.position.distance_to(Vector3(c)) < 3.0)
	_fechar()
	return _diz(certo)

func test_acorda_em_outra_ilha() -> bool:
	_abrir(60.0)
	Jogo.arquipelago.garantir("farol")
	var centro: Vector2 = Ilhas.lista(777).filter(func(i: Dictionary) -> bool: return i["id"] == "farol")[0]["centro"]
	var x := floori(centro.x) + 6
	var z := floori(centro.y) + 6
	var cama := _por_cama(Vector3i(x, Jogo.mundo.altura(x, z), z))
	_usar(cama)
	j._pular_pra(Jogo.mundo.comeco())
	j.renascer()
	var certo := [Ilhas.em(j.corpo.position).get("id") == "farol", j.corpo.position.distance_to(cama.position) < 2.6]
	_fechar()
	return _diz(certo)

func test_quem_acorda_na_cama_tem_sossego() -> bool:
	_abrir()
	var cama := _por_cama(_aqui())
	_usar(cama)
	Jogo.sono.carregar(Jogo.sono.salvar())  # levanta sem dormir
	var lobo := Jogo.fauna.criar("lobo", cama.position + Vector3(6, 0, 0))
	lobo.set_physics_process(false)
	lobo.atencao.fase = Atencao.Fase.BRAVO
	j.renascer()
	var certo := [not j.dormindo, lobo.atencao.fase == Atencao.Fase.CALMO]
	_fechar()
	return _diz(certo)

func test_a_noite_espera_todo_mundo() -> bool:
	_abrir()
	var cama := _por_cama(_aqui())
	var outra := Pessoa.new()
	outra.montar(Jogo.mundo)
	p.add_child(outra)
	Jogo.pessoas.append(outra)
	_usar(cama)
	_passar(5.0)
	var certo := [j.dormindo, Relogio.dia() == 1, not j.intocavel()]
	Jogo.sono.levantar(j)
	certo.append(not j.dormindo)
	_usar(cama)
	outra.dormindo = true
	_passar(8.0)
	certo.append_array([not j.dormindo, not outra.dormindo, Relogio.dia() == 2])
	Jogo.pessoas.erase(outra)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	_fechar()
	return _diz(certo)
