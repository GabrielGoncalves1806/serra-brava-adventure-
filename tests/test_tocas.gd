extends RefCounted
# Onde os goblins moram (tarefa L45). Ilha de verdade, com a partida inteira montada.

const DT := 0.1
const ILHAS := [12345, 777, 4242]

var p: Principal
var t: Tocas

func _montar(semente := 12345) -> void:
	Jogo.semente = semente
	Jogo.tempo = 5.0
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	t = Jogo.tocas
	t.set_physics_process(false)
	p.objetos.terminar()
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	_passar(0.6)

func _limpar() -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _passar(segundos: float) -> void:
	for i in int(segundos / DT):
		Jogo.tempo += DT
		t._physics_process(DT)

func _goblins() -> Array:
	return Jogo.fauna.bichos.filter(func(a: Animal) -> bool: return a is Goblin)

# Um ponto do mesmo andar, a uns 20 m da toca e sem ver ninguém dela; o canto mais perto disso que a caverna tiver.
func _ao_lado(toca: Tocas.Toca) -> Vector3:
	var melhor := Vector3.INF
	var falta := INF
	for c in Terreno.da(Jogo.semente).cavernas.pisos:
		var q := Trilha.meio(c)
		if absf(q.y - toca.lugar.y) > 1.5 or Jogo.mundo.barra(c) or Atencao.ve_daqui(Jogo.mundo, q + Vector3.UP * 1.6, toca.lugar + Vector3.UP):
			continue
		var d := absf(Fauna._distancia(q, toca.lugar) - 20.0)
		if d < falta:
			falta = d
			melhor = q
	return melhor

func _fundo() -> Tocas.Toca:
	return t.lista.filter(func(x: Tocas.Toca) -> bool: return x.lugar.y < 18.0)[0]

func test_moram_no_fundo_e_a_entrada_e_de_paz() -> bool:
	var certo := true
	for semente: int in ILHAS:
		_montar(semente)
		var bocas: Array = Terreno.da(semente).cavernas.bocas
		var rasas_perto := t.lista.filter(func(x: Tocas.Toca) -> bool:
			return x.lugar.y > 19.0 and bocas.any(func(b: Dictionary) -> bool: return Fauna._distancia(Vector3(b["pos"]), x.lugar) < 40.0))
		var de := t.lista.map(func(x: Tocas.Toca) -> String: return "%s %s" % [x.lugar, x.quantos])
		if t.lista.size() < 5 or t.lista.size() > 14 or not rasas_perto.is_empty() or t.lista.any(func(x: Tocas.Toca) -> bool: return x.quantos < 3 or x.quantos > 4):
			print("ilha ", semente, ": ", t.lista.size(), " tocas, ", rasas_perto.size(), " perto da boca: ", de)
			certo = false
		_limpar()
	_montar()
	var antes := t.lista.map(func(x: Tocas.Toca) -> Vector3: return x.lugar)
	_limpar()
	_montar()
	certo = certo and antes == t.lista.map(func(x: Tocas.Toca) -> Vector3: return x.lugar)
	_limpar()
	return certo

# Em toda toca: em pé no chão certo, com rocha em cima, ligado ao meio da sala, fora da vista, e no máximo 8 ao todo.
func test_nasce_so_em_chao_de_caverna_no_escuro_e_fora_da_vista() -> bool:
	var certo := true
	for semente: int in ILHAS:
		_montar(semente)
		var nasceram := 0
		for toca in t.lista:
			Jogo.jogador._pular_pra(_ao_lado(toca))
			_passar(1.5)
			nasceram += 1 if toca.bichos.size() == toca.quantos else 0
			certo = certo and _goblins().size() <= Tocas.MAXIMO
			var chao := Trilha.chao(Jogo.mundo, Vector3i(toca.meio().floor()), 30)
			for g in toca.bichos:
				var c := Vector3i(g.corpo.position.floor())
				var ve := g.corpo.position.distance_to(Jogo.jogador.corpo.position) < Tocas.NO_ESCURO and Atencao.ve_daqui(Jogo.mundo, Jogo.jogador.corpo.position + Vector3.UP * 1.6, g.corpo.position + Vector3.UP)
				if Jogo.mundo.barra(c) or not Jogo.mundo.barra(c + Vector3i.DOWN) or Jogo.mundo.fundo(g.corpo.position + Vector3.UP) < 3.0 or not chao.has(c) or ve or Fauna._distancia(g.corpo.position, toca.lugar) > toca.raio + 1.0:
					print("ilha ", semente, " toca ", toca.lugar, ": nasceu em ", g.corpo.position, ", ligado ", chao.has(c), ", à vista ", ve)
					certo = false
		if nasceram < t.lista.size() - 1:
			print("ilha ", semente, ": só ", nasceram, " de ", t.lista.size(), " tocas encheram")
			certo = false
		_limpar()
	return certo

func test_de_outro_andar_ou_de_longe_ninguem_nasce() -> bool:
	_montar()
	var toca := _fundo()
	Jogo.jogador._pular_pra(Vector3(toca.lugar.x, Jogo.mundo.altura(int(toca.lugar.x), int(toca.lugar.z)), toca.lugar.z))
	_passar(4.0)
	var em_cima := _goblins().size()
	Jogo.jogador._pular_pra(_ao_lado(toca))
	_passar(4.0)
	var perto := toca.bichos.size()
	Jogo.jogador._pular_pra(Jogo.mundo.comeco())
	_passar(4.0)
	var certo := em_cima == 0 and perto == toca.quantos and _goblins().is_empty() and toca.vivos == toca.quantos
	if not certo:
		print("em cima ", em_cima, ", perto ", perto, ", depois ", _goblins().size())
	_limpar()
	return certo

func test_luz_acesa_ou_construcao_na_sala_impede() -> bool:
	var certo := true
	for id: StringName in [&"tocha", &"lampiao", &"fogueira", &"bau"]:
		_montar()
		var toca := _fundo()
		var lado := _ao_lado(toca)
		Jogo.jogador._pular_pra(lado)
		Jogo.construcao.colocar(id, Vector3i(toca.meio().floor()), 0)
		_passar(4.0)
		var com := toca.bichos.size()
		(Jogo.construcao.em(Vector3i(toca.meio().floor())) as Estrutura).destruido.emit(Jogo.construcao.em(Vector3i(toca.meio().floor())))
		_passar(4.0)
		if com != 0 or toca.bichos.size() != toca.quantos:
			print(id, ": com ela ", com, ", sem ela ", toca.bichos.size())
			certo = false
		_limpar()
	return certo

func test_quem_caiu_demora_a_voltar_e_o_save_lembra() -> bool:
	_montar()
	var toca := _fundo()
	var lado := _ao_lado(toca)
	Jogo.jogador._pular_pra(lado)
	_passar(4.0)
	var avisos := []
	var ouve := func(texto: String) -> void: avisos.append(texto)
	Eventos.aviso.connect(ouve)
	for g: Goblin in toca.bichos.duplicate():
		g.apanhar(99.0, lado)
	Eventos.aviso.disconnect(ouve)
	_passar(4.0)
	var vazia := toca.bichos.is_empty() and toca.vivos == 0
	var falou := avisos.any(func(texto: String) -> bool: return "tocha" in texto)
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(t.salvar()))
	t.carregar({})  # partida de antes das tocas: todas cheias
	_passar(4.0)
	var antiga := _fundo().bichos.size() == _fundo().quantos
	t.carregar(guardado)
	_passar(4.0)
	var lembra := _fundo().vivos == 0 and _fundo().bichos.is_empty()
	Jogo.tempo += float(Dados.const_("dia_segundos")) * (Tocas.DIAS + 0.1)
	_passar(4.0)
	var voltou := _fundo().bichos.size() == _fundo().quantos
	var certo := vazia and falou and antiga and lembra and voltou and Tocas.DIAS >= 2
	if not certo:
		print("vazia ", vazia, ", falou ", falou, " ", avisos, ", antiga ", antiga, ", lembra ", lembra, ", voltou ", voltou)
	_limpar()
	return certo

# Uma sala fechada em cima da terra, como a de uma ruína: a mesma peça serve.
func test_serve_pra_sala_de_ruina() -> bool:
	_montar()
	var y := Mundo.NIVEL_AGUA + 14
	var o := Vector3i(150, y, 150)
	for x in range(-6, 7):
		for z in range(-6, 7):
			for h in range(-1, 5):
				var casca := absi(x) == 6 or absi(z) == 6 or h == -1 or h >= 3
				Jogo.mundo.definir_bloco(o + Vector3i(x, h, z), Mundo.Bloco.RUINA if casca else Mundo.Bloco.AR)
	t.lista.clear()
	t.morar(Trilha.meio(o), 5.0, 3)
	Jogo.jogador._pular_pra(Trilha.meio(o + Vector3i(18, 0, 0)))
	_passar(4.0)
	var certo := t.lista[0].bichos.size() == 3 and t.lista[0].bichos.all(func(g: Goblin) -> bool: return absi(int(g.corpo.position.x) - 150) < 6 and absf(g.corpo.position.y - y) < 0.1)
	for g: Goblin in t.lista[0].bichos.duplicate():
		Jogo.fauna.sumir(g)
	for x in range(-3, 4):  # sem teto, entra a luz do dia
		for z in range(-6, 7):
			for h in [3, 4]:
				Jogo.mundo.definir_bloco(o + Vector3i(x, h, z), Mundo.Bloco.AR)
	t.lista.clear()
	t.morar(Trilha.meio(o), 2.5, 3)
	_passar(4.0)
	certo = certo and t.lista[0].bichos.is_empty()
	_limpar()
	return certo

# Túnel reto de 32 m até a sala: ele enxergaria o meio dela, se não fosse escuro. O bando está lá quando ele chega.
func test_tunel_reto_e_comprido_nao_deixa_a_sala_vazia() -> bool:
	_montar()
	var o := Vector3i(128, 8, 128)  # embaixo do começo nunca tem caverna
	for x in range(-6, 7):
		for z in range(-6, 7):
			for h in 4:
				Jogo.mundo.definir_bloco(o + Vector3i(x, h, z), Mundo.Bloco.AR)
	for x in range(6, 36):
		for z in range(-1, 2):
			for h in 3:
				Jogo.mundo.definir_bloco(o + Vector3i(x, h, z), Mundo.Bloco.AR)
			Jogo.mundo.definir_bloco(o + Vector3i(x, -1, z), Mundo.Bloco.PEDRA)
	t.lista.clear()
	t.morar(Trilha.meio(o), 5.5, 4)
	Jogo.jogador._pular_pra(Trilha.meio(o + Vector3i(14, 0, 0)))
	_passar(4.0)
	var na_cara := t.lista[0].bichos.size()
	Jogo.jogador._pular_pra(Trilha.meio(o + Vector3i(32, 0, 0)))
	_passar(4.0)
	var certo := na_cara == 0 and t.lista[0].bichos.size() == 4
	if not certo:
		print("a 14 m ", na_cara, ", a 32 m ", t.lista[0].bichos.size())
	_limpar()
	return certo
