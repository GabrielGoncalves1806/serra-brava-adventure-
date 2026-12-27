extends RefCounted
# O plano da ravina, e a partida que já existe (tarefa T1): o mesmo plano dá sempre a mesma ravina, e a ilha de casa de quem já joga não muda um bloco.

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _abrir(semente: int, nasce: bool) -> Principal:
	Jogo.semente = semente
	Berco.ligado = nasce
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	return p

func _fechar(p: Principal, apaga := false) -> void:
	if apaga:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	p.get_parent().remove_child(p)
	p.free()
	Berco.ligado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

func test_o_plano_e_sempre_o_mesmo() -> bool:
	var r := Ravina.new(Vector2i(410, 420), 0.7, 78, 991)
	var de_volta := Ravina.ler(JSON.parse_string(JSON.stringify(r.salvar())))
	var certo := [de_volta.meio == r.meio, de_volta.longo == 78]
	for u in range(-38, 39, 5):
		certo.append(de_volta.coluna(u, 2.0) == r.coluna(u, 2.0))
	return _deu(certo)

# Partida antiga: sem ravina no save. A de casa fica igual, bloco a bloco, e a da Terra Grande nasce longe do que a pessoa fez.
func test_na_partida_que_ja_existe() -> bool:
	var certo := []
	for semente: int in [12345, 777]:
		var p := _abrir(semente, false)
		Jogo.masmorras.tentou = {"mina": 2}   # só a ravina, que é o que se confere aqui
		Jogo.masmorras.add_to_group("persistente")
		certo.append(Jogo.ravinas.lista.is_empty())
		certo.append(Salvar.salvar() == OK)
		certo.append(not FileAccess.get_file_as_string(Salvar.caminho).contains("ravinas"))
		var antes := hash(Jogo.mundo.blocos)
		_fechar(p)
		p = _abrir(semente, true)
		certo.append_array([hash(Jogo.mundo.blocos) == antes, antes == hash(Gerador.gerar(semente)), Jogo.ravinas.lista.is_empty()])
		_fechar(p, true)
	return _deu(certo, "partida antiga")
