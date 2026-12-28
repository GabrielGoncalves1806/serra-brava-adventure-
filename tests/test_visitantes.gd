extends RefCounted
# O que é de quem visita fica na partida de quem hospeda, pelo número dele: sai, fecha, abre e volta, e está tudo lá. Quem nunca recebeu visita grava como sempre.

const Dois := preload("res://tests/dois_jogos.gd")

var PASTA := "user://partidas_visitantes_%d" % OS.get_process_id()

func _abrir() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	return p

func _comecar() -> Principal:
	Junto.sair()
	DirAccess.make_dir_recursive_absolute(PASTA)
	Salvar.pasta = PASTA
	Salvar.comecar("Ilha 1", 777)
	return _abrir()

func _limpar() -> void:
	for a in DirAccess.get_files_at(PASTA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PASTA + "/" + a))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PASTA))
	Salvar.pasta = "user://partidas_teste_%d" % OS.get_process_id()
	Salvar.caminho = Salvar.antigo
	Salvar.nome = ""
	Jogo.em_rede = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

static func _soma(tem: Array) -> Dictionary:
	var tudo := {}
	for s: Variant in tem:
		if s != null:
			tudo[String(s[0])] = int(tudo.get(String(s[0]), 0)) + int(s[1])
	return tudo

func test_sem_visita_a_partida_nao_muda() -> bool:
	var p := _comecar()
	var certo := [not Salvar.retrato()["sistemas"].has("visitantes")]
	Jogo.visitantes.de("abc")  # pediu a ilha e nem chegou a aparecer
	certo.append(not Salvar.retrato()["sistemas"].has("visitantes"))
	p.free()
	_limpar()
	return not certo.has(false)

func test_guarda_e_abre_igual() -> bool:
	var p := _comecar()
	var dele := Jogo.visitantes.de("abc")
	var m: Inventario = dele["mochila"]
	m.slots[Inventario.COSTAS] = {"id": Inventario.DAS_COSTAS, "n": 1}
	m.slots[Inventario.BOLSO[2]] = {"id": &"ferro", "n": 8}
	m.slots[7] = {"id": &"pedra", "n": 31}
	m.slots[Inventario.CINTURA] = {"id": &"lampiao", "n": 1}
	m.slots[20] = {"id": &"tabua", "n": 12}
	dele.merge({"nome": "Ana", "pos": Vector3(150.5, 41.0, 90.25), "olhar": Vector2(1.5, -0.25), "selecionado": 7, "lampiao": false}, true)
	Jogo.visitantes.anotar("abc", {"estamina": 9.5, "status": {"vida": 44.0, "fome": 12.5, "calor": 80.0, "males": {"veneno": 6.0}}, "sono": {"cama": [4, 40, -9]}})
	var tinha := MochilasNaRede.retratar(m)
	Jogo.visitantes.de("outro").merge({"nome": "Zé", "pos": Vector3(130, 40, 130)}, true)
	Jogo.visitantes.de("outro")["mochila"].preso = {"id": &"pedra", "n": 5}
	var soma := _soma(MochilasNaRede.retratar(Jogo.visitantes.de("outro")["mochila"]))
	Salvar.salvar()
	var gravou := FileAccess.get_file_as_string(Salvar.caminho)
	p.free()
	p = _abrir()
	var agora := Jogo.visitantes.de("abc")
	var certo := [Jogo.visitantes.gente.size() == 2 and agora["nome"] == "Ana" and agora["pos"] == Vector3(150.5, 41.0, 90.25) and agora["olhar"] == Vector2(1.5, -0.25) and agora["selecionado"] == 7 and agora["lampiao"] == false]
	certo.append(MochilasNaRede.retratar(agora["mochila"]) == tinha and agora["mochila"].calada)
	certo.append(agora["estamina"] == 9.5 and agora["status"]["vida"] == 44.0 and agora["status"]["males"]["veneno"] == 6.0 and str(agora["sono"]["cama"]) == str([4.0, 40.0, -9.0]))
	certo.append(_soma(MochilasNaRede.retratar(Jogo.visitantes.de("outro")["mochila"])) == soma)
	certo.append(JSON.parse_string(JSON.stringify(Salvar.retrato()["sistemas"]["visitantes"]["lista"][0])) == JSON.parse_string(gravou)["sistemas"]["visitantes"]["lista"][0])  # e grava de novo sem mudar nada
	# o retrato de quem chega leva o que é dele, e o número de ninguém
	var pra_ela := Visita.retrato("abc")
	certo.append(not JSON.stringify(pra_ela).contains("outro") and not pra_ela["sistemas"].has("visitantes") and pra_ela["sistemas"]["status"]["vida"] == 44.0)
	if certo.has(false):
		print("guarda: ", certo)
	p.free()
	_limpar()
	return not certo.has(false)

# Quem saiu da ilha de casa leva a partida pra versão do mapa grande, e está só de passagem: não segura ilha nova.
func test_quem_ficou_longe() -> bool:
	var perto := {"visitantes": {"lista": [{"jogador": {"pos": [130.0, 40.0, 130.0]}}]}}
	var longe := {"visitantes": {"lista": [{"jogador": {"pos": [400.0, 33.0, 40.0]}}]}}
	return Salvar.fora_de_casa(perto).is_empty() and Salvar.fora_de_casa(longe) == [[400.0, 33.0, 40.0]]

# O que vem de fora vai pro arquivo de quem hospeda: torto não entra.
func test_o_que_vem_torto_nao_entra_na_partida() -> bool:
	var p := _comecar()
	var v := Jogo.visitantes
	for torto: Dictionary in [{}, {"status": 3, "sono": "x", "estamina": [1]}, {"status": {"vida": NAN, "fome": "muita", "calor": INF, "prato": "veneno puro", "males": {"fogo": "sim", "x": 3}}, "sono": {"cama": [1, NAN, 2]}},
			{"status": {"vida": -5, "fome": 1e30, "prato": 7, "espera": {}, "males": []}, "sono": {"cama": [1, 2]}, "outra coisa": "a".repeat(9000)}]:
		v.anotar("abc", torto)
		v.de("abc")["pos"] = Vector3(130, 40, 130)
		var s: Dictionary = v.salvar()["lista"][0]
		var json := JSON.new()
		if json.parse(JSON.stringify(s)) != OK or s["status"]["vida"] < 1.0 or s["status"]["fome"] > 100.0 or s["status"].has("prato") or not s["sono"].is_empty() or JSON.stringify(s).length() > 3000:
			print("torto: ", torto.keys(), s["status"], s["sono"])
			p.free()
			_limpar()
			return false
	p.free()
	_limpar()
	return true

# De verdade: a Ana chega, ganha coisas, anda, sai. A ilha se salva e fecha. No outro dia abre, e ela volta.
func test_sai_fecha_abre_e_volta() -> bool:
	var p := _comecar()
	var dois := Dois.new()
	var onde := Vector3(140.5, Jogo.mundo.altura(140, 131), 131.5)
	var certo := [Sono._cabe(Vector3i(onde.floor())), dois.hospedar()]
	dois.abrir("visita_e_muda", {"nome": "Ana", "numero": "a1b2", "x": onde.x, "y": onde.y, "z": onde.z})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	if certo.has(false):
		print("volta: ", certo)
		dois.fechar()
		p.free()
		_limpar()
		return false
	var id: int = Junto.corpos.amigos.keys()[0]
	var a: Amigo = Junto.corpos.amigos[id]
	var m := Junto.mochilas.de(id)
	m.adicionar(&"pedra", 120)
	m.slots[2] = {"id": &"picareta2", "n": 1}
	certo.append(await dois.ate(func() -> bool: return a.onde_esta().distance_to(onde) < 0.1 and a.mao() == &"picareta2" and Jogo.visitantes.de("a1b2")["status"].get("fome") == 33.0))
	dois.dispensar()
	certo.append(await dois.ate(func() -> bool: return Junto.gente.size() == 1))
	var tinha := MochilasNaRede.retratar(m)
	Salvar.salvar()
	dois.fechar()
	p.free()
	p = _abrir()
	certo.append(dois.hospedar())
	dois.abrir("visita_e_mostra", {"nome": "Ana", "numero": "a1b2"})
	var dele: Dictionary = await dois.contou()
	certo.append(dele.get("tem") == JSON.parse_string(JSON.stringify(tinha)))
	var pos: Array = dele.get("pos", [0, 0, 0])
	certo.append(Vector3(pos[0], pos[1], pos[2]).distance_to(onde) < 0.6 and dele.get("mao") == "picareta2" and dele.get("cama") == str(Vector3i(140, 40, 120)))
	certo.append(absf(dele.get("vida", 0.0) - 61.0) < 2.0 and absf(dele.get("fome", 0.0) - 33.0) < 2.0 and dele.get("prato") == "torta_fruta")
	if certo.has(false):
		print("volta: ", certo, " ", dele.get("pos"), onde, dele.get("mao"), dele.get("cama"), dele.get("vida"), dele.get("fome"), dele.get("prato"), dele.get("acabou"), "\n ", dele.get("tem"), "\n ", tinha)
	dois.fechar()
	p.free()
	_limpar()
	return not certo.has(false)

# O celular fechou o jogo e abriu de novo antes de a conexão velha cair: fica o novo, com a mesma mochila.
func test_volta_antes_de_darem_por_falta() -> bool:
	var p := _comecar()
	var um := Dois.new()
	var certo := [um.hospedar()]
	um.abrir("visita", {"nome": "Ana", "numero": "a1b2", "fica": 100})
	certo.append(await um.ate(func() -> bool: return Junto.gente.size() == 2))
	var velho: int = Junto.gente.keys()[-1]
	um.congelar(true)
	var outro := Dois.new()
	outro.porta = um.porta
	var saiu := []
	var anota := func(id: int, _motivo: String) -> void: saiu.append(id)
	Junto.saiu.connect(anota)
	Junto.cabem = 2  # e a ilha cheia dele mesmo não o deixa de fora
	outro.abrir("visita", {"nome": "Ana", "numero": "a1b2", "fica": 100})
	certo.append(await um.ate(func() -> bool: return Junto.gente.size() == 2 and not Junto.gente.has(velho)))
	certo.append(saiu == [velho] and Jogo.visitantes.gente.size() <= 1)
	Junto.saiu.disconnect(anota)
	Junto.cabem = Junto.MAX
	if certo.has(false):
		print("falta: ", certo, saiu, Junto.gente)
	outro.fechar()
	um.fechar()
	p.free()
	_limpar()
	return not certo.has(false)
