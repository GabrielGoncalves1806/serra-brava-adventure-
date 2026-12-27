extends RefCounted
# Onde moram os mini chefes (tarefa H15). Ilha de verdade, com a partida inteira montada.

const ILHAS := [12345, 777, 4242]

var p: Principal
var r: Redutos

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(semente: int) -> void:
	Jogo.semente = semente
	Jogo.tempo = 5.0
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	p.objetos.terminar()
	for no: Node in [Jogo.fauna, Jogo.tocas, Jogo.covil, Jogo.redutos]:
		no.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	r = Jogo.redutos

func _limpar() -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _olhar(vezes := 4) -> void:
	for i in vezes:
		r._physics_process(1.0)

func test_cada_um_tem_o_seu_canto_e_sempre_o_mesmo() -> bool:
	var certo := []
	for semente: int in ILHAS:
		var onde := {}
		for vez in 2:
			_montar(semente)
			var antes := Jogo.mundo.diferencas.size()
			_olhar()
			for especie: String in Redutos.QUEM:
				var l: Vector3 = r.todos[especie].lugar
				var como: Dictionary = Redutos.QUEM[especie]
				var meio := Fauna._distancia(l, Vector3(Mundo.MEIO, 0, Mundo.MEIO))
				certo.append_array([l != Vector3.INF, Jogo.mundo.bioma(l) in como["biomas"], meio >= como["meio"][0] - 1.0 and meio <= como["meio"][1] + 1.0, r._serve(l, como["obra"][1])])
				certo.append(vez == 0 or onde[especie] == l)
				onde[especie] = l
			certo.append(Jogo.mundo.diferencas.size() == antes)   # nem um bloco muda
			_limpar()
	return _deu(certo)

func test_quem_chega_perto_acha_ele_e_vencido_demora() -> bool:
	_montar(12345)
	_olhar()
	var certo := []
	for especie: String in Redutos.QUEM:
		var u: Redutos.Um = r.todos[especie]
		var pra := Vector3(Mundo.MEIO + 0.5 - u.lugar.x, 0, Mundo.MEIO + 0.5 - u.lugar.z).normalized()
		var onde := u.lugar + pra * 40.0
		Jogo.jogador._pular_pra(Vector3(onde.x, Jogo.mundo.altura(floori(onde.x), floori(onde.z)), onde.z))
		Jogo.jogador.camera_rig._yaw = atan2(-pra.x, -pra.z)   # de costas
		_olhar()
		certo.append(u.bicho != null and u.bicho.especie == especie and u.bicho.casa == u.lugar)
		if u.bicho == null:
			continue
		u.bicho.apanhar(9999.0, onde)
		certo.append_array([u.bicho == null, u.visto, not r.em_casa(especie)])
		var guardado: Dictionary = JSON.parse_string(JSON.stringify(r.salvar()))
		_olhar()
		certo.append(u.bicho == null)
		var era := u.lugar
		r.carregar(guardado)
		certo.append_array([u.lugar == era, not r.em_casa(especie), u.visto])
		Jogo.tempo += Redutos.QUEM[especie]["dias"] * float(Dados.const_("dia_segundos")) + 1.0
		_olhar()
		certo.append(u.bicho != null)
	_limpar()
	return _deu(certo)

func test_partida_de_antes_abre_e_quem_constroi_ali_muda_ele_de_lugar() -> bool:
	_montar(777)
	r.carregar({})
	_olhar()
	var certo := []
	for especie: String in Redutos.QUEM:
		var u: Redutos.Um = r.todos[especie]
		var era := u.lugar
		certo.append(era != Vector3.INF)
		if u.bicho != null:
			Jogo.fauna.sumir(u.bicho)
			u.bicho = null
		Jogo.construcao.colocar(&"bau", Vector3i(era.floor()) + Vector3i(2, 0, 0), 0)
		u.procurou = false
		_olhar()
		certo.append(u.lugar != Vector3.INF and Fauna._distancia(u.lugar, era) > Redutos.EM_CIMA)
	_limpar()
	return _deu(certo)
