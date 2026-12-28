extends RefCounted
# Se um aparelho montou algum bloco diferente, quem chega recebe o pedaço certo de quem hospeda.

const Dois := preload("res://tests/dois_jogos.gd")

func _abrir() -> Principal:
	Junto.sair()
	Jogo.semente = 4321
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func test_o_que_nasceu_diferente_e_corrigido() -> bool:
	var dois := Dois.new()
	var p := _abrir()
	Jogo.arquipelago.garantir("farol")
	var certo := [dois.hospedar()]
	var entrou := [false]
	Junto.entrou.connect(func(_id: int) -> void: entrou[0] = true, CONNECT_ONE_SHOT)
	dois.abrir("visita_torta", {"nome": "Ana"})
	certo.append(await dois.ate(func() -> bool: return entrou[0]))
	var dele: Dictionary = await dois.contou(60.0)
	var info: Dictionary = Ilhas.lista(4321)[0]
	var farol := Jogo.mundo.fora.trecho(int(info["centro"].x), int(info["centro"].y))
	certo.append(dele.get("de_primeira") == 0.0)
	certo.append(info["id"] == "farol" and dele.get("achou_o_farol") == true and dele.get("trocados") == 6.0)
	certo.append(dele.get("blocos") == str(hash(Jogo.mundo.blocos)) and dele.get("farol") == str(hash(farol.blocos)))
	if certo.has(false):
		print("conferir: ", certo, dele.get("de_primeira"), " ", dele.get("trocados"), " ", info["id"], " ", dele.get("acabou"))
	dois.fechar()
	_fechar(p)
	return not certo.has(false)

# Recado torto não derruba quem hospeda, e quem hospeda nunca aceita pedaço de ninguém.
func test_quem_hospeda_nao_troca_nada() -> bool:
	var p := _abrir()
	var antes := hash(Jogo.mundo.blocos)
	var outro := PackedByteArray()
	outro.resize(Conferencia.TAMANHO)
	Junto.conferencia._certo(Vector2i(3, 3), outro.compress(FileAccess.COMPRESSION_ZSTD))
	Junto.conferencia._certo(Vector2i(900, 900), PackedByteArray([1, 2, 3]))
	var certo := hash(Jogo.mundo.blocos) == antes
	_fechar(p)
	return certo
