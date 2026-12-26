extends RefCounted
# Dungeon na Terra Grande (tarefa W17): cabe em volta do terreiro guardado pra ela, vai no save, e na partida aberta espera a ilha chegar, sem levantar a ilha à toa.

const SEMENTE := 777

func _abrir() -> Principal:
	Jogo.semente = SEMENTE
	Jogo.tempo = 60.0
	var p := Principal.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	return p

func _blocos(d: Masmorra) -> int:
	var tudo := []
	for x in range(int(d.caixa.position.x), int(d.caixa.end.x)):
		for y in range(int(d.caixa.position.y), int(d.caixa.end.y), 2):
			tudo.append(Jogo.mundo.linha(x, y, int(d.caixa.position.z), 1)[0])
			for z in range(int(d.caixa.position.z), int(d.caixa.end.z), 3):
				tudo.append(Jogo.mundo.bloco(Vector3i(x, y, z)))
	return hash(tudo)

func test_na_terra_grande_com_save() -> bool:
	var p := _abrir()
	Jogo.arquipelago.garantir("grande")
	var terreiro: Vector3i = Jogo.arquipelago.prontas["grande"].terreiros[0]["pos"]
	var perto := func(l: Dictionary) -> float: return -Vector2(l["canto"].x - terreiro.x, l["canto"].z - terreiro.z).length()
	var d := Jogo.masmorras.nova("prova", Rect2i(terreiro.x - 90, terreiro.z - 90, 180, 180), perto)
	var certo := [d != null]
	if d == null:
		p.free()
		return false
	certo.append_array([not Mundo.em_casa(d.canto.x, d.canto.z), Fauna._distancia(Vector3(d.porta_de_fora()), Vector3(terreiro)) < 90.0, d.vivas != null])
	d.estado.pegos[range(d.planta.salas.size()).filter(func(k: int) -> bool: return d.planta.salas[k].guarda == "chave")[0]] = true
	var parede := Vector3i(d.miolo(Planta.CENTRO).position) + Vector3i(-1, 1, 1)
	certo.append_array([Jogo.mundo.selado(parede), Jogo.mundo.bloco(parede) == Mundo.Bloco.RUINA, Jogo.mundo.diferencas.is_empty()])
	var era := _blocos(d)
	var estado := JSON.stringify(d.estado.salvar())
	var canto := d.canto
	certo.append(Salvar.salvar() == OK)
	p.free()
	p = _abrir()
	d = Jogo.masmorras.lista[0] if Jogo.masmorras.lista.size() == 1 else null
	certo.append_array([d != null and d.canto == canto and d.vivas == null, not Jogo.arquipelago.prontas.has("grande")])
	if d != null:
		certo.append(JSON.stringify(d.estado.salvar()) == estado)
		Jogo.arquipelago.garantir("grande")
		certo.append_array([d.vivas != null, _blocos(d) == era, d.estado.chaves() == 1, Jogo.mundo.diferencas.is_empty()])
		d.estado.vitorias = 1
		var entrada := d.no_mundo(Alvenaria.pe_da_escada(d.planta) + Vector3i(0, 0, -5))
		certo.append(Trilha.chao(Jogo.mundo, d.porta_de_fora(), 60, 9000).has(entrada))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	if certo.has(false):
		push_error(str(certo))
	return not certo.has(false)
