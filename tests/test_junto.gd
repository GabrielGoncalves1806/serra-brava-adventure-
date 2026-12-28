extends RefCounted
# Dois jogos de verdade, em dois processos: entrar, sair, ser recusado e ser tirado.

const Dois := preload("res://tests/dois_jogos.gd")

var _dois: Dois
var _viu := {}

func _comecar() -> void:
	Junto.sair()
	Junto.cabem = Junto.MAX
	Junto.chama_ms = 8000
	Junto.cala_ms = 3000
	Junto.cai_ms = 30000
	_dois = Dois.new()
	_viu = {"entrou": [], "saiu": [], "calou": [], "acabou": []}
	Junto.entrou.connect(_entrou)
	Junto.saiu.connect(_saiu)
	Junto.calou.connect(_calou)
	Junto.acabou.connect(_acabou)

func _entrou(id: int) -> void:
	_viu["entrou"].append(id)
	_viu["ao_entrar"] = [Jogo.em_rede, Junto.gente.size(), Junto.gente[id]["nome"], Junto.gente[id].get("numero", "").length()]  # na hora: ele pode já ter saído quando o teste olhar

func _saiu(_id: int, motivo: String) -> void:
	_viu["saiu"].append(motivo)

func _calou(_id: int, sim: bool) -> void:
	_viu["calou"].append(sim)

func _acabou(motivo: String) -> void:
	_viu["acabou"].append(motivo)

func _acabar(certo: Array, dele := {}) -> bool:
	_dois.fechar()
	Junto.entrou.disconnect(_entrou)
	Junto.saiu.disconnect(_saiu)
	Junto.calou.disconnect(_calou)
	Junto.acabou.disconnect(_acabou)
	if certo.has(false):
		print("junto: ", certo, " aqui ", _viu, " lá ", dele)
	return not certo.has(false)

# O outro jogo leva um segundo e pouco pra abrir: tenta de novo até ele atender.
func _entrar_quando_abrir() -> bool:
	Junto.chama_ms = 2500
	for vez in 12:
		if Junto.entrar("127.0.0.1", _dois.porta) == OK and await _dois.ate(func() -> bool: return Junto.visitando(), 2.7):
			_viu["acabou"].clear()
			return true
	return false

func test_sozinho_nada_liga() -> bool:
	var rede := Junto.multiplayer as SceneMultiplayer
	return not Junto.ligado() and not Junto.is_processing() and rede.multiplayer_peer is OfflineMultiplayerPeer and not Jogo.em_rede and Jogo.mando

func test_entra_e_sai() -> bool:
	_comecar()
	var certo := [_dois.hospedar(), not Jogo.em_rede]
	_dois.abrir("visita", {"nome": "Zé da Ilha", "fica": 60})
	certo.append(await _dois.ate(func() -> bool: return _viu["entrou"].size() == 1))
	_dois.dispensar()
	certo.append(_viu.get("ao_entrar") == [true, 2, "Zé da Ilha", 16])
	var dele: Dictionary = await _dois.contou()
	certo.append(await _dois.ate(func() -> bool: return _viu["saiu"] == ["Zé da Ilha saiu da ilha"]))
	certo.append(not Jogo.em_rede and Junto.gente.size() == 1 and Junto.estado == Junto.Estado.HOSPEDA)
	certo.append(dele.get("conectou") == true and dele.get("acabou") == "" and dele.get("entrou", []).size() == 1)
	return _acabar(certo, dele)

# Aparelho lento engasgando na chegada não faz as posições dele se perderem na saída.
func test_quem_engasga_nao_perde_posicao() -> bool:
	_comecar()
	var certo := [_dois.hospedar()]
	_dois.abrir("visita_e_engasga")
	var dele: Dictionary = await _dois.contou()
	certo.append(dele.get("conectou") == true and dele.get("menor") == 32.0)
	return _acabar(certo, dele)

func test_versao_diferente_nao_entra() -> bool:
	_comecar()
	var certo := [_dois.hospedar()]
	_dois.abrir("visita", {"versao": "outra"})
	var dele: Dictionary = await _dois.contou()
	certo.append(dele.get("conectou") == false and dele.get("acabou") == Junto.VERSAO_OUTRA)
	certo.append(_viu["entrou"].is_empty() and not Jogo.em_rede)
	return _acabar(certo, dele)

func test_ilha_cheia_nao_entra() -> bool:
	_comecar()
	Junto.cabem = 1
	var certo := [_dois.hospedar()]
	_dois.abrir("visita")
	var dele: Dictionary = await _dois.contou()
	certo.append(dele.get("conectou") == false and dele.get("acabou") == Junto.CHEIA and _viu["entrou"].is_empty())
	return _acabar(certo, dele)

func test_quem_e_tirado_fica_sabendo_e_nao_volta() -> bool:
	_comecar()
	var certo := [_dois.hospedar()]
	_dois.abrir("visita_duas_vezes", {"nome": "Ana", "fica": 30})
	certo.append(await _dois.ate(func() -> bool: return _viu["entrou"].size() == 1))
	Junto.tirar(1)  # a si mesmo não
	if _viu["entrou"].size() == 1:
		Junto.tirar(_viu["entrou"][0])
	certo.append(await _dois.ate(func() -> bool: return _viu["saiu"].size() == 1 and Junto.gente.size() == 1))
	var dele: Dictionary = await _dois.contou()
	certo.append(dele.get("entrou_de_novo") == false and dele.get("primeira") == Junto.TIRARAM and dele.get("acabou") == Junto.TIRARAM)
	certo.append(_viu["entrou"].size() == 1 and Junto.estado == Junto.Estado.HOSPEDA)
	return _acabar(certo, dele)

func test_quem_hospeda_fecha_a_ilha() -> bool:
	_comecar()
	_dois.abrir("hospeda", {"fica": 0.5})
	var certo := [await _entrar_quando_abrir()]
	certo.append(await _dois.ate(func() -> bool: return _viu["acabou"] == [Junto.FECHOU]))
	return _acabar(certo)

func test_sair_da_partida_fecha_a_ilha() -> bool:
	_comecar()
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	# ninguém aqui além de mim: nada disto roda por quadro, nem depois de abrir e fechar a pausa
	p.pausa.alternar()
	p.pausa.alternar()
	var placas: Node = p.find_children("*", "NomeDoAmigo", true, false)[0]
	var certo := [not Junto.is_processing() and not placas.is_processing() and not p.pausa.ilha.is_processing()]
	certo.append_array([not Junto.ligado(), _dois.hospedar(), Junto.ligado()])
	p.free()
	certo.append(not Junto.ligado() and not Junto.is_processing() and not Jogo.em_rede)
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return _acabar(certo)

func test_ninguem_atende() -> bool:
	_comecar()
	Junto.chama_ms = 1000
	var certo := [Junto.entrar("127.0.0.1", _dois.porta) == OK]
	certo.append(await _dois.ate(func() -> bool: return _viu["acabou"] == [Junto.NAO_ACHEI]))
	certo.append(not Junto.ligado() and not Junto.is_processing())
	return _acabar(certo)

func test_o_nome_de_fora_vira_uma_linha_curta() -> bool:
	return Junto.limpo("  Zé\nda\tIlha, o grande navegador ") == "Zé da Ilha, o gr" and Junto.limpo("\n\t ") == ""
