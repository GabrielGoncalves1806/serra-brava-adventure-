extends RefCounted
# Salvar o mapa refaz só as linhas que mudaram, e o save sai igual ao de sempre (tarefa L78).

var mapa: Mapa

func _novo() -> void:
	mapa = Mapa.new()
	mapa.folhas._mundo = Mundo.new()

func _limpar() -> void:
	mapa.folhas._mundo.free()
	mapa.free()

# A conta de antes, inteira: agrupa por linha, ordena e junta as seguidas.
func _como_era() -> Dictionary:
	var linhas := {}
	for q: Vector2i in mapa._vistas:
		linhas.get_or_add(q.y, []).append(q.x)
	var visto := {}
	for z: int in linhas:
		linhas[z].sort()
		var pares: Array[int] = []
		for x: int in linhas[z]:
			if not pares.is_empty() and pares[-2] + pares[-1] == x:
				pares[-1] += 1
			else:
				pares.append_array([x, 1])
		visto[str(z)] = pares
	return visto

func _igual(quando: String) -> bool:
	if JSON.stringify(mapa.salvar()["visto"]) == JSON.stringify(_como_era()):
		return true
	print("saiu diferente ", quando)
	return false

func test_sai_igual_andando_salvando_e_abrindo() -> bool:
	_novo()
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 78
	var certo := _igual("sem nada visto")
	for volta in 12:
		var onde := Vector2(sorte.randf_range(Mundo.DE, Mundo.ATE), sorte.randf_range(Mundo.DE, Mundo.ATE))
		for passo in 15:  # anda, pula pra longe, volta, e às vezes é só o pedacinho da caverna
			mapa.revelar(onde, Mapa.RAIO if sorte.randf() < 0.7 else Mapa.RAIO_EMBAIXO)
			onde += Vector2.from_angle(sorte.randf() * TAU) * sorte.randf_range(3.0, 60.0)
		certo = _igual("na volta %d" % volta) and _igual("salvando de novo sem andar") and certo
	for quina: Vector2 in [Vector2(Mundo.DE, Mundo.DE), Vector2(Mundo.ATE - 1, Mundo.ATE - 1), Vector2(Mundo.DE, Mundo.ATE - 1)]:
		mapa.revelar(quina, Mapa.RAIO)
	certo = _igual("na beira do mundo") and certo
	var texto := JSON.stringify(mapa.salvar())
	mapa.carregar(JSON.parse_string(texto))
	certo = _igual("depois de abrir") and JSON.stringify(mapa.salvar()) == texto and certo
	mapa.revelar(Vector2(100, 100), Mapa.RAIO)
	certo = _igual("andando depois de abrir") and certo
	mapa.carregar({"visto": {"3": [4, 3, 2, 3, 40, 1], "-7": [-9, 2]}})  # fora de ordem e por cima: vale o que foi visto
	certo = _igual("de um save torto") and mapa.salvar()["visto"]["3"] == [2, 5, 40, 1] and certo
	mapa.carregar({})
	certo = _igual("de partida antiga") and mapa.salvar()["visto"].is_empty() and certo
	_limpar()
	return certo

func test_so_refaz_a_linha_que_mudou() -> bool:
	_novo()
	for x in range(Mundo.DE, Mundo.ATE, 40):
		for z in range(Mundo.DE, Mundo.ATE, 40):
			if x < 500:
				mapa.revelar(Vector2(x, z), 40.0)
	var antes: Dictionary = mapa.salvar()["visto"]
	var texto := JSON.stringify(antes)
	mapa.revelar(Vector2(700, 300), Mapa.RAIO_EMBAIXO)
	var depois: Dictionary = mapa.salvar()["visto"]
	var refeitas := 0
	for z: String in depois:
		refeitas += 0 if antes.has(z) and is_same(antes[z], depois[z]) else 1
	var certo := antes.size() > 300 and refeitas >= 3 and refeitas <= 5 and JSON.stringify(antes) == texto  # quem guardou o save de antes não vê ele mudar
	if not certo:
		print(refeitas, " de ", antes.size(), " linhas refeitas")
	_limpar()
	return certo
