extends RefCounted
# Dois jogos de verdade, em dois processos: sumir sem avisar, e voltar de onde estava.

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

func test_o_amigo_some_sem_avisar() -> bool:
	_comecar()
	Junto.cala_ms = 2000
	Junto.cai_ms = 5000
	var certo := [_dois.hospedar()]
	_dois.abrir("visita", {"nome": "Ana", "fica": 60})
	certo.append(await _dois.ate(func() -> bool: return _viu["entrou"].size() == 1))
	_dois.matar()
	certo.append(await _dois.ate(func() -> bool: return _viu["calou"] == [true]))
	certo.append(await _dois.ate(func() -> bool: return _viu["saiu"] == ["A conexão de Ana caiu"]))
	certo.append(not Jogo.em_rede and Junto.ligado() and Junto.gente.size() == 1)
	return _acabar(certo)

func test_a_tela_apaga_um_pouco_e_ele_volta() -> bool:
	_comecar()
	Junto.cala_ms = 2000
	Junto.cai_ms = 20000
	var certo := [_dois.hospedar()]
	_dois.abrir("visita", {"nome": "Ana", "fica": 90, "cala_ms": 2000, "cai_ms": 20000})
	certo.append(await _dois.ate(func() -> bool: return _viu["entrou"].size() == 1))
	var ouviu: int = Junto._ouvi.values()[0] if not Junto._ouvi.is_empty() else 0
	certo.append(await _dois.ate(func() -> bool: return Junto._ouvi.values().any(func(t: int) -> bool: return t > ouviu)))  # já dentro, com os dois se falando
	_dois.congelar(true)
	certo.append(await _dois.ate(func() -> bool: return _viu["calou"] == [true]))
	await _dois.passar(1.5)
	_dois.congelar(false)
	certo.append(await _dois.ate(func() -> bool: return _viu["calou"] == [true, false]))
	certo.append(_viu["saiu"].is_empty() and Junto.gente.size() == 2)
	_dois.dispensar()
	var dele: Dictionary = await _dois.contou()
	certo.append(dele.get("acabou") == "")
	return _acabar(certo, dele)

func test_quem_hospeda_some() -> bool:
	_comecar()
	Junto.cala_ms = 2000
	Junto.cai_ms = 5000
	_dois.abrir("hospeda", {"nome": "Beto", "fica": 60})
	var certo := [await _entrar_quando_abrir()]
	certo.append(await _dois.ate(func() -> bool: return Junto.visitando() and Junto.gente.size() == 2))
	certo.append(Junto.gente.get(1, {}).get("nome") == "Beto" and not Junto.gente.get(1, {}).has("numero"))
	_dois.matar()
	certo.append(await _dois.ate(func() -> bool: return _viu["acabou"] == [Junto.CAIU]))
	certo.append(not Junto.ligado())
	return _acabar(certo)
